import Foundation
import MiagoKit
import SwiftData

extension Treatment {
    var schedule: TreatmentSchedule {
        TreatmentSchedule(
            id: id,
            kind: kind,
            frequency: frequency,
            startDate: startDate,
            minutesOfDay: minutesOfDay.isEmpty ? [480] : minutesOfDay,
            endDate: endDate,
            isActive: isActive,
            isTimeSensitive: isTimeSensitive,
            isComfortCare: isComfortCare
        )
    }

    var doseRecords: [DoseRecord] {
        (doses ?? []).map { DoseRecord(scheduledDate: $0.scheduledDate, status: $0.status, givenAt: $0.givenAt, skipReason: $0.skipReason) }
    }

    var course: TreatmentCourse {
        TreatmentCourse(schedule: schedule, logs: doseRecords)
    }

    var isDosed: Bool {
        kind == .medicine || kind == .parasite
    }

    var lastGivenDate: Date? {
        TreatmentScheduling.lastGivenDate(logs: doseRecords)
    }

    func nextDue(now: Date = .now, calendar: Calendar = .current) -> DoseOccurrence? {
        TreatmentScheduling.nextDue(schedule: schedule, logs: doseRecords, now: now, calendar: calendar)
    }

    var doseSummary: String {
        var parts: [String] = []
        if !form.isEmpty { parts.append(form) }
        if !doseUnit.isEmpty { parts.append("\(Fmt.number(doseAmount, maxFraction: 2)) \(doseUnit)") }
        return parts.joined(separator: " · ")
    }
}

extension RoutineReminder {
    var suggestionReason: RoutineSuggestionReason? {
        get {
            guard let data = suggestionReasonRaw.data(using: .utf8), !data.isEmpty else { return nil }
            return try? JSONDecoder().decode(RoutineSuggestionReason.self, from: data)
        }
        set {
            guard let newValue, let data = try? JSONEncoder().encode(newValue) else {
                suggestionReasonRaw = ""
                return
            }
            suggestionReasonRaw = String(decoding: data, as: UTF8.self)
        }
    }

    var schedule: RoutineSchedule {
        RoutineSchedule(
            id: id,
            kind: kind,
            customTitle: customTitle,
            frequency: frequency,
            weekday: weekday,
            minuteOfDay: minuteOfDay,
            adaptsToLog: adaptsToLog,
            notify: notify,
            isEnabled: isEnabled,
            snoozedUntil: snoozedUntil,
            createdAt: createdAt,
            suggestionReason: suggestionReason
        )
    }

    @MainActor
    var title: String {
        kind == .custom && !customTitle.isEmpty ? customTitle : kind.label
    }
}

extension Pet {
    var weightSamples: [WeightSample] {
        (weights ?? []).map { WeightSample(date: $0.date, kilograms: $0.kilograms) }
    }

    var dosedCourses: [TreatmentCourse] {
        (treatments ?? []).filter { $0.kind != .vaccine }.map(\.course)
    }

    var vaccineRecords: [VaccineRecord] {
        (treatments ?? [])
            .filter { $0.kind == .vaccine }
            .flatMap { treatment in
                (treatment.doses ?? [])
                    .filter { $0.status == .given }
                    .map { VaccineRecord(type: treatment.vaccineType, date: $0.givenAt ?? $0.scheduledDate) }
            }
    }

    var activityRecords: [ActivityRecord] {
        (activities ?? []).map { ActivityRecord(date: $0.date, kind: $0.kind, routineID: nil, customTitle: $0.customTitle) }
    }

    var symptomFollowUps: [SymptomFollowUp] {
        (symptomChecks ?? []).compactMap { check in
            guard let due = check.followUpDate else { return nil }
            return SymptomFollowUp(id: check.id, checkDate: check.date, dueDate: due, urgency: check.urgency, isDone: check.followUpDone)
        }
    }

    func reminderInput() -> ReminderInput {
        ReminderInput(
            profile: profile,
            status: status,
            treatments: dosedCourses,
            routines: (routines ?? []).map(\.schedule),
            activities: activityRecords,
            snackPlan: (snackPlan ?? []).map { SnackPlanEntry(id: $0.id, minuteOfDay: $0.minuteOfDay, approxKcal: $0.approxKcal, isEnabled: $0.isEnabled, notify: $0.notify) },
            snackLogs: (snackLogs ?? []).map { SnackRecord(date: $0.date, kcal: $0.kcal, planItemID: $0.planItemID) },
            vaccineRecords: vaccineRecords,
            symptomFollowUps: symptomFollowUps,
            weights: weightSamples,
            dayDiaryDates: (dayEntries ?? []).map(\.date)
        )
    }

    func assessmentInput() -> AssessmentInput {
        let events = healthEvents ?? []
        let latestCondition = latestBodyCondition.map {
            BodyConditionSample(
                date: $0.date,
                ribs: RibFeel(rawValue: $0.ribsRaw) ?? .easyToFeel,
                waist: WaistView(rawValue: $0.waistRaw) ?? .clear,
                tummy: TummyView(rawValue: $0.tummyRaw) ?? .tucked,
                score: $0.score
            )
        }
        return AssessmentInput(
            profile: profile,
            weights: weightSamples,
            bodyCondition: latestCondition,
            snackDays: (snackLogs ?? []).map { SnackDayTotal(day: $0.date, kcal: $0.kcal) },
            treatments: dosedCourses,
            vaccineRecords: vaccineRecords,
            symptomChecks: (symptomChecks ?? []).map {
                SymptomCheckSample(date: $0.date, symptomIDs: $0.symptomIDs, duration: $0.duration, urgency: $0.urgency, followUpDone: $0.followUpDone)
            },
            appetiteLogs: events.filter { $0.kind == .appetite }.compactMap { event in event.level.map { IntakeSample(date: event.date, level: $0) } },
            waterLogs: events.filter { $0.kind == .water }.compactMap { event in event.level.map { IntakeSample(date: event.date, level: $0) } },
            toothBrushingDates: (activities ?? []).filter { $0.kind == .toothBrushing }.map(\.date)
        )
    }

    func todayPlan(now: Date = .now, calendar: Calendar = .current) -> TodayPlan {
        ReminderEngine.today(input: reminderInput(), now: now, calendar: calendar)
    }

    func lifeStageResult(now: Date = .now, calendar: Calendar = .current) -> LifeStageResult? {
        LifeStages.stage(for: profile, at: passedDate ?? now, calendar: calendar)
    }

    @MainActor
    func lifeStageLabel(now: Date = .now) -> String? {
        lifeStageResult(now: now).map { $0.stage.label(for: species) }
    }

    func journey(now: Date = .now, calendar: Calendar = .current) -> Journey {
        LifeStages.journey(profile: profile, status: status, homeDate: homeDate, welcomeFinished: welcomeFinished, now: now, calendar: calendar)
    }

    func energyEstimate(now: Date = .now, calendar: Calendar = .current) -> EnergyEstimate? {
        Nutrition.energyEstimate(profile: profile, weightKg: latestWeight?.kilograms, now: now, calendar: calendar)
    }

    func treatAllowance(now: Date = .now, calendar: Calendar = .current) -> TreatAllowance? {
        Nutrition.treatAllowance(profile: profile, weightKg: latestWeight?.kilograms, now: now, calendar: calendar)
    }

    func snackKcal(on day: Date = .now, calendar: Calendar = .current) -> Double {
        (snackLogs ?? []).filter { calendar.isDate($0.date, inSameDayAs: day) }.reduce(0) { $0 + $1.kcal }
    }

    func snackDay(now: Date = .now, calendar: Calendar = .current) -> SnackDay? {
        guard let allowance = treatAllowance(now: now, calendar: calendar) else { return nil }
        return Nutrition.snackDay(usedKcal: snackKcal(on: now, calendar: calendar), allowanceKcal: allowance.kcal, day: now)
    }

    @MainActor
    func contextLine(now: Date = .now, settings: AppSettings) -> String {
        var parts: [String] = []
        if let stage = lifeStageLabel(now: now) {
            parts.append(status == .preparing ? species.label : "\(stage) \(species.label.lowercased())")
        } else {
            parts.append(species.label)
        }
        if let age = ageText(now: now) { parts.append(age) }
        if let weight = latestWeight { parts.append(Fmt.weight(weight.kilograms, unit: settings.weightUnit)) }
        return parts.joined(separator: " · ")
    }
}

extension Notification.Name {
    static let miagoCareDataChanged = Notification.Name("MiagoCareDataChanged")
    static let miagoNotificationSettingsChanged = Notification.Name("MiagoNotificationSettingsChanged")
}

enum CareActions {
    static func saved(_ context: ModelContext) {
        try? context.save()
        NotificationCenter.default.post(name: .miagoCareDataChanged, object: nil)
    }

    @discardableResult
    static func logWeight(_ kilograms: Double, date: Date = .now, note: String = "", for pet: Pet, in context: ModelContext) -> WeightEntry {
        let entry = WeightEntry(date: date, kilograms: kilograms, note: note)
        entry.pet = pet
        context.insert(entry)
        saved(context)
        return entry
    }

    @discardableResult
    static func logActivity(_ kind: RoutineKind, date: Date = .now, durationMinutes: Int = 0, customTitle: String = "", note: String = "", for pet: Pet, in context: ModelContext) -> ActivityLog {
        let log = ActivityLog(date: date, kind: kind, durationMinutes: durationMinutes, customTitle: customTitle)
        log.note = note
        log.pet = pet
        context.insert(log)
        saved(context)
        return log
    }

    static func markDone(_ routine: RoutineReminder, for pet: Pet, in context: ModelContext, now: Date = .now) {
        routine.snoozedUntil = nil
        logActivity(routine.kind, date: now, durationMinutes: routine.durationMinutes, customTitle: routine.customTitle, for: pet, in: context)
    }

    static func undoDone(_ routine: RoutineReminder, for pet: Pet, in context: ModelContext, now: Date = .now, calendar: Calendar = .current) {
        let todays = (pet.activities ?? [])
            .filter { $0.kind == routine.kind && $0.customTitle == routine.customTitle && calendar.isDate($0.date, inSameDayAs: now) }
            .sorted { $0.date > $1.date }
        if let latest = todays.first {
            context.delete(latest)
            saved(context)
        }
    }

    @discardableResult
    static func logDose(
        for treatment: Treatment,
        scheduled: Date,
        status: DoseStatus,
        givenAt: Date? = nil,
        skipReason: SkipReason? = nil,
        note: String = "",
        in context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> DoseLog {
        let existing = (treatment.doses ?? []).first { calendar.isDate($0.scheduledDate, equalTo: scheduled, toGranularity: .minute) }
        let log = existing ?? DoseLog(scheduledDate: scheduled, status: status)
        if existing != nil { log.wasEdited = true }
        log.status = status
        log.givenAt = status == .given ? (givenAt ?? now) : nil
        log.skipReason = status == .skipped ? skipReason : nil
        log.note = note
        log.loggedAt = now
        if existing == nil {
            log.treatment = treatment
            context.insert(log)
        }
        saved(context)
        return log
    }

    @discardableResult
    static func logSnack(name: String, pieces: Double, kcal: Double, date: Date = .now, planItemID: UUID? = nil, for pet: Pet, in context: ModelContext) -> SnackLog {
        let log = SnackLog(date: date, name: name, pieces: pieces, kcal: kcal, planItemID: planItemID)
        log.pet = pet
        context.insert(log)
        saved(context)
        return log
    }

    static func snooze(_ routine: RoutineReminder, until date: Date, in context: ModelContext) {
        routine.snoozedUntil = date
        saved(context)
    }

    static func addSuggestedRoutines(to pet: Pet, in context: ModelContext, now: Date = .now, calendar: Calendar = .current) {
        let existing = Set((pet.routines ?? []).map(\.kindRaw))
        for suggestion in ReminderEngine.suggestedRoutines(profile: pet.profile, status: pet.status, now: now, calendar: calendar) where !existing.contains(suggestion.kind.rawValue) {
            let routine = RoutineReminder(kind: suggestion.kind, frequency: suggestion.frequency, minuteOfDay: suggestion.minuteOfDay, weekday: suggestion.weekday, durationMinutes: suggestion.durationMinutes)
            routine.adaptsToLog = suggestion.adaptsToLog
            routine.wasSuggested = true
            routine.suggestionReason = suggestion.reason
            routine.pet = pet
            context.insert(routine)
        }
        saved(context)
    }
}
