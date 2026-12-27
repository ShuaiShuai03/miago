import Foundation

public enum ReminderEngine {
    public static let doseFollowUpMinutes = 30
    public static let notificationLimit = 64
    public static let defaultHorizonDays = 14
    public static let defaultDayDiaryMinuteOfDay = 1200
    public static let vaccineNoticeMinuteOfDay = 540

    public static func allowedCategories(for status: PetStatus) -> [ReminderCategory] {
        switch status {
        case .preparing, .remembered: []
        case .comfortCare: [.medical, .checkIn]
        case .active: [.medical, .snack, .routine, .checkIn]
        }
    }

    public static func suggestedRoutines(profile: PetProfile, status: PetStatus = .active, now: Date, calendar: Calendar) -> [RoutineSuggestion] {
        guard status == .active else { return [] }
        let stage = LifeStages.stage(for: profile, at: now, calendar: calendar)
        var result: [RoutineSuggestion] = []
        result.append(RoutineSuggestion(kind: .toothBrushing, frequency: .daily, minuteOfDay: 1200, reason: .dentalGuideline, reference: .wsavaDental, frequencyIsGuidelineBacked: true))
        switch profile.species {
        case .cat:
            result.append(RoutineSuggestion(kind: .litterBox, frequency: .daily, minuteOfDay: 480, reason: .litterBoxGuideline, reference: .aafpIsfmHouseSoiling, frequencyIsGuidelineBacked: true))
            if profile.lifestyle != .outdoors {
                result.append(RoutineSuggestion(kind: .play, frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2), minuteOfDay: 1080, durationMinutes: 15, reason: .indoorCat))
            }
        case .dog:
            result.append(RoutineSuggestion(kind: .walk, frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2), minuteOfDay: 450, durationMinutes: 20, reason: .dogExercise))
        }
        let brushingFrequency: Frequency = profile.coatLength == .long ? .daily : .weekly
        result.append(RoutineSuggestion(kind: .brushing, frequency: brushingFrequency, minuteOfDay: 1140, reason: .coat(profile.coatLength)))
        result.append(RoutineSuggestion(kind: .nailTrim, frequency: Frequency(unit: .week, interval: 3), minuteOfDay: 600, reason: .nailCare))
        result.append(RoutineSuggestion(kind: .weighIn, frequency: Frequency(unit: .week, interval: 2), minuteOfDay: 600, reason: .weightTracking))
        if stage?.stage == .senior {
            result.append(RoutineSuggestion(kind: .seniorCheckIn, frequency: .monthly, minuteOfDay: 1080, reason: .seniorLifeStage, reference: .aahaSeniorPetHandout))
        }
        result.append(RoutineSuggestion(kind: .healthCheck, frequency: .monthly, minuteOfDay: 600, reason: .regularHealthCheck))
        return result
    }

    static func matches(_ record: ActivityRecord, _ routine: RoutineSchedule) -> Bool {
        if let routineID = record.routineID { return routineID == routine.id }
        guard record.kind == routine.kind else { return false }
        return routine.kind != .custom || record.customTitle == routine.customTitle
    }

    static func anchorDay(for routine: RoutineSchedule, calendar: Calendar) -> Date {
        let created = calendar.startOfDay(for: routine.createdAt)
        guard routine.frequency.unit == .week, let weekday = routine.weekday, (1...7).contains(weekday) else { return created }
        let current = calendar.component(.weekday, from: created)
        return calendar.adding(days: (weekday - current + 7) % 7, to: created)
    }

    static func nextDay(after day: Date, frequency: Frequency, calendar: Calendar) -> Date? {
        switch frequency.unit {
        case .once: nil
        case .day: calendar.adding(days: frequency.interval, to: day)
        case .week: calendar.adding(days: frequency.interval * 7, to: day)
        case .month: calendar.adding(.month, frequency.interval, to: day)
        case .year: calendar.adding(.year, frequency.interval, to: day)
        }
    }

    public static func routineDue(routine: RoutineSchedule, activities: [ActivityRecord], weights: [WeightSample] = [], now: Date, calendar: Calendar) -> RoutineDue? {
        guard routine.isEnabled else { return nil }
        var logs = activities.filter { matches($0, routine) }.map(\.date)
        if routine.kind == .weighIn { logs += weights.map(\.date) }
        logs = logs.filter { $0 <= now }.sorted()
        let last = logs.last
        let today = calendar.startOfDay(for: now)
        let doneToday = logs.filter { calendar.startOfDay(for: $0) == today }.count
        let isDaily = routine.frequency.unit == .day && routine.frequency.interval == 1
        let planned = isDaily ? routine.frequency.timesPerDay : 1
        let anchor = anchorDay(for: routine, calendar: calendar)
        func at(_ day: Date) -> Date { calendar.date(onDayOf: day, minuteOfDay: routine.minuteOfDay) }

        var raw: Date?
        if routine.adaptsToLog {
            if let last {
                let lastDay = calendar.startOfDay(for: last)
                if isDaily, lastDay == today, doneToday < planned {
                    raw = at(today)
                } else {
                    raw = nextDay(after: lastDay, frequency: routine.frequency, calendar: calendar).map(at)
                }
            } else {
                raw = at(anchor)
            }
        } else if routine.frequency.unit == .once {
            raw = last == nil ? at(anchor) : nil
        } else {
            let index = Recurrence.firstIndex(onOrAfter: today, frequency: routine.frequency, anchorDay: anchor, calendar: calendar)
            let onOrAfterToday = Recurrence.day(index: index, frequency: routine.frequency, anchorDay: anchor, calendar: calendar) ?? anchor
            var currentIndex = index
            if onOrAfterToday > today, index > 0 { currentIndex = index - 1 }
            let current = Recurrence.day(index: currentIndex, frequency: routine.frequency, anchorDay: anchor, calendar: calendar) ?? anchor
            let done = logs.contains { $0 >= current } && (!isDaily || doneToday >= planned)
            if done {
                raw = Recurrence.day(index: currentIndex + 1, frequency: routine.frequency, anchorDay: anchor, calendar: calendar).map(at)
            } else {
                raw = at(current)
            }
        }

        let reason: ReminderReason = last.map { .lastLogged(kind: routine.kind, daysAgo: max(0, calendar.dayCount(from: $0, to: now)), date: $0) } ?? .neverLogged(kind: routine.kind)
        let isDoneToday = doneToday > 0 && doneToday >= planned
        let snooze = routine.snoozedUntil.flatMap { $0 > now ? $0 : nil }

        guard let raw else {
            guard isDoneToday else { return nil }
            let due = at(today)
            return RoutineDue(routineID: routine.id, kind: routine.kind, dueDate: due, originalDueDate: due, nextAlertDate: nil, isOverdue: false, daysOverdue: 0, isDoneToday: true, timesDoneToday: doneToday, timesPlanned: planned, lastLogged: last, isSnoozed: false, reason: reason)
        }

        let rawDay = calendar.startOfDay(for: raw)
        let isOverdue = rawDay < today
        var dueDate = isOverdue ? at(today) : raw
        if let snooze { dueDate = max(dueDate, snooze) }
        var alert = dueDate
        if alert <= now {
            alert = at(today)
            if alert <= now { alert = at(calendar.adding(days: 1, to: today)) }
        }
        if let snooze { alert = max(alert, snooze) }
        return RoutineDue(
            routineID: routine.id,
            kind: routine.kind,
            dueDate: dueDate,
            originalDueDate: raw,
            nextAlertDate: alert,
            isOverdue: isOverdue,
            daysOverdue: isOverdue ? calendar.dayCount(from: rawDay, to: today) : 0,
            isDoneToday: isDoneToday,
            timesDoneToday: doneToday,
            timesPlanned: planned,
            lastLogged: last,
            isSnoozed: snooze != nil,
            reason: reason
        )
    }

    static func latestWeightKg(input: ReminderInput, now: Date) -> Double? {
        let logged = input.weights.filter { $0.kilograms.isFinite && $0.kilograms > 0 && $0.date <= now }.max { $0.date < $1.date }
        return logged?.kilograms ?? input.profile.weightKg
    }

    static func doseReason(course: TreatmentCourse, occurrence: DoseOccurrence?, now: Date, calendar: Calendar) -> ReminderReason {
        let lastGiven = TreatmentScheduling.lastGivenDate(logs: course.logs)
        let daysAgo = lastGiven.map { max(0, calendar.dayCount(from: $0, to: now)) }
        if let occurrence, occurrence.state == .due, let overdue = occurrence.daysOverdue, overdue >= 1 {
            return .overdueDose(daysOverdue: overdue, lastGivenDaysAgo: daysAgo, lastGivenDate: lastGiven)
        }
        return .scheduledDose(lastGivenDaysAgo: daysAgo, lastGivenDate: lastGiven)
    }

    static func doseItem(course: TreatmentCourse, occurrence: DoseOccurrence, now: Date, calendar: Calendar) -> ReminderItem {
        ReminderItem(
            id: "dose.\(occurrence.id)",
            category: .medical,
            kind: .dose(course.schedule.kind),
            sourceID: course.schedule.id,
            dueDate: occurrence.scheduledDate,
            isDone: occurrence.state.isGiven || occurrence.state == .skipped,
            isOverdue: occurrence.state == .missed || (occurrence.state == .due && (occurrence.daysOverdue ?? 0) >= 1),
            doseState: occurrence.state,
            timesDone: occurrence.state.isGiven ? 1 : 0,
            isTimeSensitive: course.schedule.isTimeSensitive,
            reason: doseReason(course: course, occurrence: occurrence, now: now, calendar: calendar)
        )
    }

    static func vaccineItems(input: ReminderInput, now: Date, calendar: Calendar) -> [(VaccineStep, ReminderItem)] {
        guard input.vaccineRemindersEnabled else { return [] }
        if let snoozedUntil = input.vaccineRemindersSnoozedUntil, snoozedUntil > now { return [] }
        let loggedTypes = Set(input.vaccineRecords.map(\.type))
        guard !loggedTypes.isEmpty else { return [] }
        let plan = Vaccines.plan(profile: input.profile, records: input.vaccineRecords, now: now, calendar: calendar)
        return plan.steps.filter { $0.dueWindow != nil && $0.state != .done && $0.state != .askVet && loggedTypes.contains($0.vaccine) }.map { step in
            let due = step.dueWindow?.earliest ?? now
            let item = ReminderItem(
                id: "vaccine.\(step.id)",
                category: .medical,
                kind: .vaccine(step.kind),
                sourceID: nil,
                dueDate: due,
                isDone: false,
                isOverdue: step.state == .overdue,
                reason: .vaccineSeries(step: step.kind, doseNumber: step.doseNumber, reference: step.references.first ?? .wsava2024Vaccination)
            )
            return (step, item)
        }
    }

    public static func today(input: ReminderInput, now: Date, calendar: Calendar) -> TodayPlan {
        let allowed = allowedCategories(for: input.status)
        let today = calendar.startOfDay(for: now)
        let endOfToday = calendar.endOfDay(now)
        var attention: [ReminderItem] = []
        var care: [ReminderItem] = []
        var completed: [ReminderItem] = []
        guard !allowed.isEmpty else {
            return TodayPlan(date: today, needsAttention: [], todaysCare: [], completed: [], allowedCategories: allowed)
        }

        if allowed.contains(.medical) {
            for course in input.treatments {
                let todays = TreatmentScheduling.occurrences(course: course, in: DateInterval(start: today, end: endOfToday), now: now, calendar: calendar)
                for occurrence in todays {
                    let item = doseItem(course: course, occurrence: occurrence, now: now, calendar: calendar)
                    switch occurrence.state {
                    case .given, .givenLate, .skipped:
                        completed.append(item)
                    case .missed:
                        attention.append(item)
                    case .due:
                        let grace = occurrence.scheduledDate.addingTimeInterval(Double(doseFollowUpMinutes) * 60)
                        if now >= grace { attention.append(item) } else { care.append(item) }
                    case .upcoming:
                        care.append(item)
                    }
                }
                if let due = TreatmentScheduling.nextDue(schedule: course.schedule, logs: course.logs, now: now, calendar: calendar), due.state == .due, due.scheduledDate < today {
                    attention.append(doseItem(course: course, occurrence: due, now: now, calendar: calendar))
                }
            }
            for (step, item) in vaccineItems(input: input, now: now, calendar: calendar) where step.state == .dueNow || step.state == .overdue {
                attention.append(item)
            }
        }

        if allowed.contains(.routine) {
            for routine in input.routines {
                guard let due = routineDue(routine: routine, activities: input.activities, weights: input.weights, now: now, calendar: calendar) else { continue }
                let scheduledToday = calendar.date(onDayOf: today, minuteOfDay: routine.minuteOfDay)
                if due.isDoneToday {
                    completed.append(ReminderItem(id: "routine.\(routine.id.uuidString)", category: .routine, kind: .routine(routine.kind), sourceID: routine.id, dueDate: scheduledToday, isDone: true, timesDone: due.timesDoneToday, timesPlanned: due.timesPlanned, reason: due.reason, origin: routine.suggestionReason))
                } else if calendar.startOfDay(for: due.dueDate) == today {
                    care.append(ReminderItem(id: "routine.\(routine.id.uuidString)", category: .routine, kind: .routine(routine.kind), sourceID: routine.id, dueDate: due.dueDate, originalDueDate: due.originalDueDate, isDone: false, isOverdue: due.isOverdue, timesDone: due.timesDoneToday, timesPlanned: due.timesPlanned, reason: due.reason, origin: routine.suggestionReason))
                }
            }
        }

        if allowed.contains(.snack) {
            let todaysLogs = input.snackLogs.filter { calendar.startOfDay(for: $0.date) == today && $0.date <= now }
            let used = todaysLogs.reduce(0) { $0 + max(0, $1.kcal) }
            let allowance = latestWeightKg(input: input, now: now).flatMap { Nutrition.treatAllowance(profile: input.profile, weightKg: $0, now: now, calendar: calendar) }
            for entry in input.snackPlan where entry.isEnabled {
                let due = calendar.date(onDayOf: today, minuteOfDay: entry.minuteOfDay)
                let isDone = todaysLogs.contains { $0.planItemID == entry.id }
                let remaining = allowance.map { max(0, $0.kcal - used) }
                let within: Bool? = allowance.map { isDone ? used <= $0.kcal : used + entry.approxKcal <= $0.kcal }
                let item = ReminderItem(id: "snack.\(entry.id.uuidString)", category: .snack, kind: .snack, sourceID: entry.id, dueDate: due, isDone: isDone, timesDone: isDone ? 1 : 0, reason: .plannedSnack(withinAllowance: within, plannedKcal: entry.approxKcal, remainingKcal: remaining))
                if isDone { completed.append(item) } else { care.append(item) }
            }
        }

        if allowed.contains(.checkIn) {
            for followUp in input.symptomFollowUps where !followUp.isDone {
                let item = ReminderItem(id: "followUp.\(followUp.id.uuidString)", category: .checkIn, kind: .symptomFollowUp, sourceID: followUp.id, dueDate: followUp.dueDate, isDone: false, isOverdue: calendar.startOfDay(for: followUp.dueDate) < today, reason: .followUpSymptomCheck(checkDate: followUp.checkDate, urgency: followUp.urgency))
                if followUp.dueDate <= now {
                    attention.append(item)
                } else if followUp.dueDate <= endOfToday {
                    care.append(item)
                }
            }
            if input.status == .comfortCare {
                let entries = input.dayDiaryDates.filter { $0 <= now }
                let doneToday = entries.contains { calendar.startOfDay(for: $0) == today }
                let lastBeforeToday = entries.filter { calendar.startOfDay(for: $0) < today }.max()
                let item = ReminderItem(id: "dayDiary", category: .checkIn, kind: .dayDiary, sourceID: nil, dueDate: calendar.date(onDayOf: today, minuteOfDay: input.dayDiaryMinuteOfDay), isDone: doneToday, timesDone: doneToday ? 1 : 0, reason: .comfortCareDiary(lastEntryDaysAgo: lastBeforeToday.map { calendar.dayCount(from: $0, to: now) }))
                if doneToday { completed.append(item) } else { care.append(item) }
            }
        }

        return TodayPlan(date: today, needsAttention: sorted(attention, medicalFirst: true), todaysCare: sorted(care), completed: sorted(completed), allowedCategories: allowed)
    }

    static func rank(_ category: ReminderCategory) -> Int {
        switch category {
        case .medical: 0
        case .checkIn: 1
        case .routine: 2
        case .snack: 3
        }
    }

    static func sorted(_ items: [ReminderItem], medicalFirst: Bool = false) -> [ReminderItem] {
        items.sorted { lhs, rhs in
            let leftMedical = lhs.category == .medical
            let rightMedical = rhs.category == .medical
            if medicalFirst, leftMedical != rightMedical { return leftMedical }
            if lhs.dueDate != rhs.dueDate { return lhs.dueDate < rhs.dueDate }
            if lhs.category != rhs.category { return rank(lhs.category) < rank(rhs.category) }
            return lhs.id < rhs.id
        }
    }

    static func identifier(category: ReminderCategory, key: String, date: Date, isFollowUp: Bool) -> String {
        "miago.\(category.rawValue).\(key).\(Int((date.timeIntervalSince1970 / 60).rounded(.down)))\(isFollowUp ? ".followUp" : "")"
    }

    static func quietAdjusted(_ date: Date, preferences: NotificationPreferences, calendar: Calendar) -> (date: Date, moved: Bool) {
        guard preferences.isQuiet(minuteOfDay: calendar.minuteOfDay(date)) else { return (date, false) }
        let sameDay = calendar.date(onDayOf: date, minuteOfDay: preferences.quietEndMinute)
        if sameDay > date { return (sameDay, true) }
        return (calendar.date(onDayOf: calendar.adding(days: 1, to: date), minuteOfDay: preferences.quietEndMinute), true)
    }

    public static func notifications(
        input: ReminderInput,
        settings preferences: NotificationPreferences,
        now: Date,
        calendar: Calendar,
        horizonDays: Int = defaultHorizonDays,
        limit: Int = notificationLimit
    ) -> [PlannedNotification] {
        let allowed = allowedCategories(for: input.status).filter { preferences.isEnabled($0) }
        guard !allowed.isEmpty, limit > 0 else { return [] }
        let today = calendar.startOfDay(for: now)
        let horizonEnd = calendar.adding(days: max(1, horizonDays), to: now)
        var planned: [PlannedNotification] = []

        func add(category: ReminderCategory, kind: ReminderKind, key: String, sourceID: UUID?, date: Date, identifiedBy identifierDate: Date? = nil, timeSensitive: Bool, isFollowUp: Bool, reason: ReminderReason) {
            guard date > now, date <= horizonEnd else { return }
            var fire = date
            var moved = false
            if category != .medical {
                let adjusted = quietAdjusted(date, preferences: preferences, calendar: calendar)
                fire = adjusted.date
                moved = adjusted.moved
            }
            planned.append(PlannedNotification(
                id: identifier(category: category, key: key, date: identifierDate ?? date, isFollowUp: isFollowUp),
                fireDate: fire,
                originalFireDate: date,
                category: category,
                kind: kind,
                sourceID: sourceID,
                isTimeSensitive: category == .medical && timeSensitive && preferences.timeSensitiveEnabled,
                isFollowUp: isFollowUp,
                wasMovedOutOfQuietHours: moved,
                reason: reason
            ))
        }

        if allowed.contains(.medical) {
            let followUp = Double(doseFollowUpMinutes) * 60
            for course in input.treatments where course.schedule.isActive {
                let schedule = course.schedule
                let repeats = preferences.followUpRepeatEnabled && (schedule.kind == .medicine || schedule.kind == .parasite)
                let interval = DateInterval(start: now.addingTimeInterval(-followUp), end: horizonEnd)
                let reason = doseReason(course: course, occurrence: nil, now: now, calendar: calendar)
                for occurrence in TreatmentScheduling.occurrences(course: course, in: interval, now: now, calendar: calendar) where !occurrence.isUnscheduled {
                    guard occurrence.state == .upcoming || occurrence.state == .due else { continue }
                    let key = schedule.id.uuidString
                    if occurrence.state == .upcoming {
                        add(category: .medical, kind: .dose(schedule.kind), key: key, sourceID: schedule.id, date: occurrence.scheduledDate, timeSensitive: schedule.isTimeSensitive, isFollowUp: false, reason: reason)
                    }
                    if repeats {
                        add(category: .medical, kind: .dose(schedule.kind), key: key, sourceID: schedule.id, date: occurrence.scheduledDate.addingTimeInterval(followUp), identifiedBy: occurrence.scheduledDate, timeSensitive: schedule.isTimeSensitive, isFollowUp: true, reason: reason)
                    }
                }
            }
            for (step, item) in vaccineItems(input: input, now: now, calendar: calendar) {
                guard let earliest = step.dueWindow?.earliest else { continue }
                add(category: .medical, kind: item.kind, key: step.id, sourceID: nil, date: calendar.date(onDayOf: earliest, minuteOfDay: vaccineNoticeMinuteOfDay), timeSensitive: false, isFollowUp: false, reason: item.reason)
            }
        }

        if allowed.contains(.routine) {
            for routine in input.routines where routine.notify {
                guard let due = routineDue(routine: routine, activities: input.activities, weights: input.weights, now: now, calendar: calendar), let first = due.nextAlertDate else { continue }
                var dates: [Date] = [first]
                if routine.frequency.unit != .once {
                    if routine.adaptsToLog {
                        var day = calendar.startOfDay(for: first)
                        var guardCount = 0
                        while guardCount < horizonDays + 1, let next = nextDay(after: day, frequency: routine.frequency, calendar: calendar) {
                            let date = calendar.date(onDayOf: next, minuteOfDay: routine.minuteOfDay)
                            if date > horizonEnd { break }
                            dates.append(date)
                            day = next
                            guardCount += 1
                        }
                    } else {
                        let anchor = anchorDay(for: routine, calendar: calendar)
                        let days = Recurrence.days(frequency: routine.frequency, anchorDay: anchor, from: today, through: horizonEnd, calendar: calendar)
                        for day in days {
                            let date = calendar.date(onDayOf: day, minuteOfDay: routine.minuteOfDay)
                            if date > first { dates.append(date) }
                        }
                    }
                }
                for date in dates {
                    add(category: .routine, kind: .routine(routine.kind), key: routine.id.uuidString, sourceID: routine.id, date: date, timeSensitive: false, isFollowUp: false, reason: due.reason)
                }
            }
        }

        if allowed.contains(.snack) {
            let todaysLogs = input.snackLogs.filter { calendar.startOfDay(for: $0.date) == today && $0.date <= now }
            let used = todaysLogs.reduce(0) { $0 + max(0, $1.kcal) }
            let allowance = latestWeightKg(input: input, now: now).flatMap { Nutrition.treatAllowance(profile: input.profile, weightKg: $0, now: now, calendar: calendar) }
            for entry in input.snackPlan where entry.isEnabled && entry.notify {
                for offset in 0...max(1, horizonDays) {
                    let day = calendar.adding(days: offset, to: today)
                    if offset == 0, todaysLogs.contains(where: { $0.planItemID == entry.id }) { continue }
                    let usedThatDay = offset == 0 ? used : 0
                    let within = allowance.map { usedThatDay + entry.approxKcal <= $0.kcal }
                    let remaining = allowance.map { max(0, $0.kcal - usedThatDay) }
                    add(category: .snack, kind: .snack, key: entry.id.uuidString, sourceID: entry.id, date: calendar.date(onDayOf: day, minuteOfDay: entry.minuteOfDay), timeSensitive: false, isFollowUp: false, reason: .plannedSnack(withinAllowance: within, plannedKcal: entry.approxKcal, remainingKcal: remaining))
                }
            }
        }

        if allowed.contains(.checkIn) {
            for followUp in input.symptomFollowUps where !followUp.isDone {
                add(category: .checkIn, kind: .symptomFollowUp, key: followUp.id.uuidString, sourceID: followUp.id, date: followUp.dueDate, timeSensitive: false, isFollowUp: false, reason: .followUpSymptomCheck(checkDate: followUp.checkDate, urgency: followUp.urgency))
            }
            if input.status == .comfortCare {
                let entries = input.dayDiaryDates.filter { $0 <= now }
                let last = entries.max()
                for offset in 0...max(1, horizonDays) {
                    let day = calendar.adding(days: offset, to: today)
                    if offset == 0, entries.contains(where: { calendar.startOfDay(for: $0) == today }) { continue }
                    add(category: .checkIn, kind: .dayDiary, key: "dayDiary", sourceID: nil, date: calendar.date(onDayOf: day, minuteOfDay: input.dayDiaryMinuteOfDay), timeSensitive: false, isFollowUp: false, reason: .comfortCareDiary(lastEntryDaysAgo: last.map { calendar.dayCount(from: $0, to: now) }))
                }
            }
        }

        var seen = Set<String>()
        let unique = planned.filter { seen.insert($0.id).inserted }
        let ordered = unique.sorted { lhs, rhs in
            if lhs.fireDate != rhs.fireDate { return lhs.fireDate < rhs.fireDate }
            if lhs.category != rhs.category { return rank(lhs.category) < rank(rhs.category) }
            return lhs.id < rhs.id
        }
        return Array(ordered.prefix(limit))
    }
}
