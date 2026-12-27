import Foundation
import Testing
@testable import MiagoKit

@Suite struct ReminderTests {
    let calendar = Fixture.utc
    let now = Fixture.now
    let cat = PetProfile(species: .cat, sex: .male, isNeutered: true, birthDate: Fixture.date(2023, 10, 3), weightKg: 4.6, region: .mainlandChina, lifestyle: .indoors)

    func routine(_ kind: RoutineKind, _ frequency: Frequency, minute: Int, adaptive: Bool = true, weekday: Int? = nil, created: Date = Fixture.date(2026, 12, 1, 9), snoozedUntil: Date? = nil, enabled: Bool = true) -> RoutineSchedule {
        RoutineSchedule(kind: kind, frequency: frequency, weekday: weekday, minuteOfDay: minute, adaptsToLog: adaptive, isEnabled: enabled, snoozedUntil: snoozedUntil, createdAt: created)
    }

    func medicine(minutes: [Int], start: Date = Fixture.date(2026, 12, 20), timeSensitive: Bool = true, kind: TreatmentKind = .medicine, frequency: Frequency = .daily) -> TreatmentSchedule {
        TreatmentSchedule(kind: kind, frequency: frequency, startDate: start, minutesOfDay: minutes, isTimeSensitive: timeSensitive)
    }

    @Test func routineReasonsCarryTheFactsBehindThem() throws {
        let brushing = routine(.brushing, .weekly, minute: 1140)
        let logDate = Fixture.date(2026, 12, 24, 9)
        let due = try #require(ReminderEngine.routineDue(routine: brushing, activities: [ActivityRecord(date: logDate, kind: .brushing)], now: now, calendar: calendar))
        #expect(due.reason == .lastLogged(kind: .brushing, daysAgo: 3, date: logDate))
        #expect(due.dueDate == Fixture.date(2026, 12, 31, 19))
        #expect(!due.isOverdue)
        #expect(due.nextAlertDate == Fixture.date(2026, 12, 31, 19))

        let nails = routine(.nailTrim, Frequency(unit: .week, interval: 3), minute: 600, created: Fixture.date(2026, 12, 20, 9))
        let never = try #require(ReminderEngine.routineDue(routine: nails, activities: [], now: now, calendar: calendar))
        #expect(never.reason == .neverLogged(kind: .nailTrim))
        #expect(never.isOverdue)
        #expect(never.daysOverdue == 7)
        #expect(never.originalDueDate == Fixture.date(2026, 12, 20, 10))
        #expect(never.dueDate == Fixture.date(2026, 12, 27, 10))
        #expect(never.nextAlertDate == Fixture.date(2026, 12, 28, 10))
    }

    @Test func doseReasonsAndTodaySections() throws {
        let daily = medicine(minutes: [480])
        let dailyLogs = (1...7).map { DoseRecord(scheduledDate: Fixture.daysAgo($0, hour: 8), status: .given, givenAt: Fixture.daysAgo($0, hour: 8, minute: 5)) }
        let evening = medicine(minutes: [1200])
        let eveningLogs = (1...7).map { DoseRecord(scheduledDate: Fixture.daysAgo($0, hour: 20), status: .given) }
        let dewormer = medicine(minutes: [540], start: Fixture.date(2026, 11, 17, 9), kind: .parasite, frequency: .monthly)
        let dewormerLogs = [DoseRecord(scheduledDate: Fixture.date(2026, 11, 17, 9), status: .given, givenAt: Fixture.date(2026, 11, 17, 9, 30))]
        let morningSnack = SnackPlanEntry(minuteOfDay: 480, approxKcal: 12)
        let eveningSnack = SnackPlanEntry(minuteOfDay: 1170, approxKcal: 12)
        let bigSnack = SnackPlanEntry(minuteOfDay: 1260, approxKcal: 20)
        let offSnack = SnackPlanEntry(minuteOfDay: 900, approxKcal: 5, isEnabled: false)
        let teeth = routine(.toothBrushing, .daily, minute: 1200)
        let litter = routine(.litterBox, .daily, minute: 480)
        let input = ReminderInput(
            profile: cat,
            treatments: [TreatmentCourse(schedule: daily, logs: dailyLogs), TreatmentCourse(schedule: evening, logs: eveningLogs), TreatmentCourse(schedule: dewormer, logs: dewormerLogs)],
            routines: [teeth, litter],
            activities: [ActivityRecord(date: Fixture.date(2026, 12, 27, 8, 30), kind: .litterBox), ActivityRecord(date: Fixture.daysAgo(1, hour: 20), kind: .toothBrushing)],
            snackPlan: [morningSnack, eveningSnack, bigSnack, offSnack],
            snackLogs: [SnackRecord(date: Fixture.date(2026, 12, 27, 8, 10), kcal: 12, planItemID: morningSnack.id)]
        )
        let plan = ReminderEngine.today(input: input, now: now, calendar: calendar)

        #expect(plan.needsAttention.map(\.sourceID) == [dewormer.id, daily.id])
        let overdue = try #require(plan.needsAttention.first)
        #expect(overdue.category == .medical)
        #expect(overdue.kind == .dose(.parasite))
        #expect(overdue.reason == .overdueDose(daysOverdue: 10, lastGivenDaysAgo: 40, lastGivenDate: Fixture.date(2026, 11, 17, 9, 30)))
        #expect(overdue.isOverdue)
        #expect(overdue.dueDate == Fixture.date(2026, 12, 17, 9))
        let late = plan.needsAttention[1]
        #expect(late.reason == .scheduledDose(lastGivenDaysAgo: 1, lastGivenDate: Fixture.daysAgo(1, hour: 8, minute: 5)))
        #expect(late.doseState == .due)
        #expect(late.isTimeSensitive)
        #expect(!late.isDone)

        #expect(plan.todaysCare.map(\.sourceID) == [eveningSnack.id, evening.id, teeth.id, bigSnack.id])
        #expect(plan.todaysCare.map(\.category) == [.snack, .medical, .routine, .snack])
        #expect(plan.todaysCare[0].reason == .plannedSnack(withinAllowance: true, plannedKcal: 12, remainingKcal: Nutrition.restingEnergy(weightKg: 4.6)! * 1.2 * 0.1 - 12))
        guard case let .plannedSnack(within, plannedKcal, _) = plan.todaysCare[3].reason else {
            Issue.record("expected a planned snack reason")
            return
        }
        #expect(within == false)
        #expect(plannedKcal == 20)
        #expect(plan.todaysCare[1].doseState == .upcoming)
        #expect(plan.todaysCare[2].reason == .lastLogged(kind: .toothBrushing, daysAgo: 1, date: Fixture.daysAgo(1, hour: 20)))

        #expect(plan.completed.map(\.sourceID) == [litter.id, morningSnack.id])
        #expect(plan.completed.allSatisfy { $0.isDone })
        #expect(Set(plan.all.map(\.id)).count == plan.all.count)
        #expect(plan.allowedCategories == [.medical, .snack, .routine, .checkIn])
    }

    @Test func dueDoseStaysInTodaysCareUntilTheFollowUpWindowPasses() {
        let dose = medicine(minutes: [710])
        let input = ReminderInput(profile: cat, treatments: [TreatmentCourse(schedule: dose)])
        let soon = ReminderEngine.today(input: input, now: Fixture.date(2026, 12, 27, 12), calendar: calendar)
        #expect(soon.todaysCare.map(\.doseState) == [.due])
        #expect(soon.needsAttention.isEmpty)
        let later = ReminderEngine.today(input: input, now: Fixture.date(2026, 12, 27, 12, 20), calendar: calendar)
        #expect(later.needsAttention.map(\.doseState) == [.due])
        #expect(later.todaysCare.isEmpty)
        let given = ReminderInput(profile: cat, treatments: [TreatmentCourse(schedule: dose, logs: [DoseRecord(scheduledDate: Fixture.date(2026, 12, 27, 11, 50), status: .given, givenAt: Fixture.date(2026, 12, 27, 11, 55))])])
        let done = ReminderEngine.today(input: given, now: Fixture.date(2026, 12, 27, 12, 20), calendar: calendar)
        #expect(done.completed.map(\.doseState) == [.given])
        #expect(done.needsAttention.isEmpty)
    }

    @Test func loggingEarlyPushesTheNextAdaptiveDueDateOut() throws {
        let brushing = routine(.brushing, .weekly, minute: 1140)
        let sunday = ActivityRecord(date: Fixture.date(2026, 12, 13, 18), kind: .brushing)
        let before = try #require(ReminderEngine.routineDue(routine: brushing, activities: [sunday], now: Fixture.date(2026, 12, 17, 12), calendar: calendar))
        #expect(before.dueDate == Fixture.date(2026, 12, 20, 19))
        let early = ActivityRecord(date: Fixture.date(2026, 12, 18, 21), kind: .brushing)
        let after = try #require(ReminderEngine.routineDue(routine: brushing, activities: [sunday, early], now: Fixture.date(2026, 12, 19, 12), calendar: calendar))
        #expect(after.dueDate == Fixture.date(2026, 12, 25, 19))
        #expect(after.reason == .lastLogged(kind: .brushing, daysAgo: 1, date: early.date))
        let fixed = routine(.brushing, .weekly, minute: 1140, adaptive: false, weekday: 1)
        let fixedDue = try #require(ReminderEngine.routineDue(routine: fixed, activities: [sunday, early], now: Fixture.date(2026, 12, 19, 12), calendar: calendar))
        #expect(fixedDue.dueDate == Fixture.date(2026, 12, 20, 19))
    }

    @Test func adaptiveDueDatesAreNeverInThePast() throws {
        let brushing = routine(.brushing, .weekly, minute: 600)
        let old = ActivityRecord(date: Fixture.date(2026, 11, 2, 9), kind: .brushing)
        for hour in [0, 6, 9, 10, 11, 18, 23] {
            let moment = Fixture.date(2026, 12, 27, hour, 30)
            let due = try #require(ReminderEngine.routineDue(routine: brushing, activities: [old], now: moment, calendar: calendar))
            #expect(due.isOverdue)
            #expect(calendar.startOfDay(for: due.dueDate) == calendar.startOfDay(for: moment))
            let alert = try #require(due.nextAlertDate)
            #expect(alert > moment)
            #expect(alert.timeIntervalSince(moment) <= 24 * 3600)
            let planned = ReminderEngine.notifications(input: ReminderInput(profile: cat, routines: [brushing], activities: [old]), settings: NotificationPreferences(quietHoursEnabled: false), now: moment, calendar: calendar)
            #expect(!planned.isEmpty)
            #expect(planned.allSatisfy { $0.fireDate > moment })
        }
    }

    @Test func snoozedAndDisabledRoutines() throws {
        let snoozeUntil = Fixture.date(2026, 12, 28, 10)
        let snoozed = routine(.toothBrushing, .daily, minute: 1200, snoozedUntil: snoozeUntil)
        let due = try #require(ReminderEngine.routineDue(routine: snoozed, activities: [], now: now, calendar: calendar))
        #expect(due.isSnoozed)
        #expect(due.dueDate == snoozeUntil)
        #expect(due.nextAlertDate == snoozeUntil)
        let disabled = routine(.play, .daily, minute: 1080, enabled: false)
        #expect(ReminderEngine.routineDue(routine: disabled, activities: [], now: now, calendar: calendar) == nil)
        let input = ReminderInput(profile: cat, routines: [snoozed, disabled])
        let plan = ReminderEngine.today(input: input, now: now, calendar: calendar)
        #expect(plan.isEmpty)
        let planned = ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 4)
        #expect(planned.map(\.fireDate) == [snoozeUntil, Fixture.date(2026, 12, 29, 20), Fixture.date(2026, 12, 30, 20)])
        #expect(planned.allSatisfy { $0.sourceID == snoozed.id })
        let expired = routine(.toothBrushing, .daily, minute: 1200, snoozedUntil: Fixture.date(2026, 12, 26, 10))
        let expiredDue = try #require(ReminderEngine.routineDue(routine: expired, activities: [], now: now, calendar: calendar))
        #expect(!expiredDue.isSnoozed)
        #expect(expiredDue.dueDate == Fixture.date(2026, 12, 27, 20))
        #expect(ReminderEngine.today(input: ReminderInput(profile: cat, routines: [expired]), now: now, calendar: calendar).todaysCare.count == 1)
    }

    @Test func fixedWeeklyRoutineAnchorsToItsWeekday() throws {
        let nails = routine(.nailTrim, .weekly, minute: 600, adaptive: false, weekday: 4)
        let open = try #require(ReminderEngine.routineDue(routine: nails, activities: [], now: now, calendar: calendar))
        #expect(open.originalDueDate == Fixture.date(2026, 12, 23, 10))
        #expect(open.isOverdue)
        #expect(open.daysOverdue == 4)
        let tooEarly = try #require(ReminderEngine.routineDue(routine: nails, activities: [ActivityRecord(date: Fixture.date(2026, 12, 22, 9), kind: .nailTrim)], now: now, calendar: calendar))
        #expect(tooEarly.originalDueDate == Fixture.date(2026, 12, 23, 10))
        let done = try #require(ReminderEngine.routineDue(routine: nails, activities: [ActivityRecord(date: Fixture.date(2026, 12, 24, 9), kind: .nailTrim)], now: now, calendar: calendar))
        #expect(done.dueDate == Fixture.date(2026, 12, 30, 10))
        #expect(calendar.component(.weekday, from: done.dueDate) == 4)
        let planned = ReminderEngine.notifications(input: ReminderInput(profile: cat, routines: [nails]), settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 14)
        #expect(planned.map(\.fireDate) == [Fixture.date(2026, 12, 28, 10), Fixture.date(2026, 12, 30, 10), Fixture.date(2027, 1, 6, 10)])
    }

    @Test func timesPerDayRoutinesAndWeighInsFromWeightLogs() throws {
        let play = routine(.play, Frequency(unit: .day, interval: 1, timesPerDay: 2), minute: 1080)
        let once = [ActivityRecord(date: Fixture.date(2026, 12, 27, 9), kind: .play)]
        let half = try #require(ReminderEngine.routineDue(routine: play, activities: once, now: now, calendar: calendar))
        #expect(!half.isDoneToday)
        #expect(half.timesDoneToday == 1)
        #expect(half.timesPlanned == 2)
        #expect(half.dueDate == Fixture.date(2026, 12, 27, 18))
        let twice = once + [ActivityRecord(date: Fixture.date(2026, 12, 27, 11), kind: .play)]
        let full = try #require(ReminderEngine.routineDue(routine: play, activities: twice, now: now, calendar: calendar))
        #expect(full.isDoneToday)
        #expect(full.dueDate == Fixture.date(2026, 12, 28, 18))
        let weigh = routine(.weighIn, Frequency(unit: .week, interval: 2), minute: 600)
        let weighed = try #require(ReminderEngine.routineDue(routine: weigh, activities: [], weights: [WeightSample(date: Fixture.date(2026, 12, 23, 9), kilograms: 4.6)], now: now, calendar: calendar))
        #expect(weighed.dueDate == Fixture.date(2027, 1, 6, 10))
        #expect(weighed.reason == .lastLogged(kind: .weighIn, daysAgo: 4, date: Fixture.date(2026, 12, 23, 9)))
        let first = RoutineSchedule(kind: .custom, customTitle: "A", frequency: .daily, minuteOfDay: 600, createdAt: Fixture.date(2026, 12, 1))
        let second = RoutineSchedule(kind: .custom, customTitle: "B", frequency: .daily, minuteOfDay: 600, createdAt: Fixture.date(2026, 12, 1))
        let logs = [ActivityRecord(date: Fixture.date(2026, 12, 27, 9), kind: .custom, customTitle: "A"), ActivityRecord(date: Fixture.date(2026, 12, 27, 9, 30), kind: .custom, routineID: second.id)]
        #expect(ReminderEngine.routineDue(routine: first, activities: [logs[0]], now: now, calendar: calendar)?.isDoneToday == true)
        #expect(ReminderEngine.routineDue(routine: second, activities: [logs[0]], now: now, calendar: calendar)?.isDoneToday == false)
        #expect(ReminderEngine.routineDue(routine: second, activities: logs, now: now, calendar: calendar)?.isDoneToday == true)
    }

    @Test func quietHoursMoveQuietCategoriesButNeverMedicalOnes() throws {
        let lateSnack = SnackPlanEntry(minuteOfDay: 1380, approxKcal: 5)
        let earlyRoutine = routine(.litterBox, .daily, minute: 360)
        let lateDose = medicine(minutes: [1380])
        let followUp = SymptomFollowUp(checkDate: Fixture.date(2026, 12, 27, 2), dueDate: Fixture.date(2026, 12, 28, 2))
        let input = ReminderInput(profile: cat, treatments: [TreatmentCourse(schedule: lateDose)], routines: [earlyRoutine], snackPlan: [lateSnack], symptomFollowUps: [followUp])
        let planned = ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 1)

        let snack = try #require(planned.first { $0.category == .snack })
        #expect(snack.originalFireDate == Fixture.date(2026, 12, 27, 23))
        #expect(snack.fireDate == Fixture.date(2026, 12, 28, 7))
        #expect(snack.wasMovedOutOfQuietHours)
        #expect(!snack.isTimeSensitive)

        let routineNotice = try #require(planned.first { $0.category == .routine })
        #expect(routineNotice.originalFireDate == Fixture.date(2026, 12, 28, 6))
        #expect(routineNotice.fireDate == Fixture.date(2026, 12, 28, 7))
        #expect(routineNotice.wasMovedOutOfQuietHours)

        let check = try #require(planned.first { $0.category == .checkIn })
        #expect(check.fireDate == Fixture.date(2026, 12, 28, 7))
        #expect(check.kind == .symptomFollowUp)
        #expect(check.reason == .followUpSymptomCheck(checkDate: followUp.checkDate, urgency: .monitor))

        let dose = try #require(planned.first { $0.category == .medical && !$0.isFollowUp })
        #expect(dose.fireDate == Fixture.date(2026, 12, 27, 23))
        #expect(!dose.wasMovedOutOfQuietHours)
        #expect(dose.isTimeSensitive)
        let doseFollowUp = try #require(planned.first { $0.category == .medical && $0.isFollowUp })
        #expect(doseFollowUp.fireDate == Fixture.date(2026, 12, 27, 23, 30))
        #expect(planned.filter { $0.category != .medical }.allSatisfy { !NotificationPreferences().isQuiet(minuteOfDay: calendar.minuteOfDay($0.fireDate)) })

        let noQuiet = ReminderEngine.notifications(input: input, settings: NotificationPreferences(quietHoursEnabled: false), now: now, calendar: calendar, horizonDays: 1)
        #expect(noQuiet.first { $0.category == .snack }?.fireDate == Fixture.date(2026, 12, 27, 23))
        #expect(noQuiet.allSatisfy { !$0.wasMovedOutOfQuietHours })

        let afternoon = NotificationPreferences(quietStartMinute: 780, quietEndMinute: 900)
        let napSnack = SnackPlanEntry(minuteOfDay: 840, approxKcal: 5)
        let nap = ReminderEngine.notifications(input: ReminderInput(profile: cat, snackPlan: [napSnack]), settings: afternoon, now: now, calendar: calendar, horizonDays: 1)
        #expect(nap.first?.fireDate == Fixture.date(2026, 12, 27, 15))
        #expect(afternoon.isQuiet(minuteOfDay: 780))
        #expect(!afternoon.isQuiet(minuteOfDay: 900))
        #expect(NotificationPreferences().isQuiet(minuteOfDay: 1320))
        #expect(NotificationPreferences().isQuiet(minuteOfDay: 30))
        #expect(!NotificationPreferences().isQuiet(minuteOfDay: 420))
    }

    @Test func timeSensitiveFlagsFollowTheCategory() {
        let sensitive = medicine(minutes: [1200])
        let relaxed = medicine(minutes: [1230], timeSensitive: false)
        let input = ReminderInput(
            profile: cat,
            treatments: [TreatmentCourse(schedule: sensitive), TreatmentCourse(schedule: relaxed)],
            routines: [routine(.toothBrushing, .daily, minute: 1140)],
            snackPlan: [SnackPlanEntry(minuteOfDay: 1170, approxKcal: 12)],
            symptomFollowUps: [SymptomFollowUp(checkDate: now, dueDate: Fixture.date(2026, 12, 28, 12))]
        )
        let planned = ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 2)
        #expect(Set(planned.map(\.category)) == Set(ReminderCategory.allCases))
        for notification in planned {
            switch notification.category {
            case .medical:
                #expect(notification.isTimeSensitive == (notification.sourceID == sensitive.id))
            case .snack, .routine, .checkIn:
                #expect(!notification.isTimeSensitive)
            }
        }
        let muted = ReminderEngine.notifications(input: input, settings: NotificationPreferences(timeSensitiveEnabled: false), now: now, calendar: calendar, horizonDays: 2)
        #expect(muted.allSatisfy { !$0.isTimeSensitive })
        #expect(muted.count == planned.count)
    }

    @Test func categoryTogglesFilterNotifications() {
        let input = ReminderInput(
            profile: cat,
            treatments: [TreatmentCourse(schedule: medicine(minutes: [1200]))],
            routines: [routine(.toothBrushing, .daily, minute: 1140)],
            snackPlan: [SnackPlanEntry(minuteOfDay: 1170, approxKcal: 12), SnackPlanEntry(minuteOfDay: 1000, approxKcal: 12, notify: false)],
            symptomFollowUps: [SymptomFollowUp(checkDate: now, dueDate: Fixture.date(2026, 12, 28, 12)), SymptomFollowUp(checkDate: now, dueDate: Fixture.date(2026, 12, 28, 13), isDone: true)]
        )
        func categories(_ preferences: NotificationPreferences) -> Set<ReminderCategory> {
            Set(ReminderEngine.notifications(input: input, settings: preferences, now: now, calendar: calendar, horizonDays: 2).map(\.category))
        }
        #expect(categories(NotificationPreferences(snackEnabled: false)) == [.medical, .routine, .checkIn])
        #expect(categories(NotificationPreferences(medicalEnabled: false)) == [.snack, .routine, .checkIn])
        #expect(categories(NotificationPreferences(routineEnabled: false, checkInEnabled: false)) == [.medical, .snack])
        #expect(categories(NotificationPreferences(medicalEnabled: false, snackEnabled: false, routineEnabled: false, checkInEnabled: false)).isEmpty)
        let all = ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 2)
        #expect(all.filter { $0.category == .snack }.count == 2)
        #expect(all.filter { $0.category == .checkIn }.count == 1)
    }

    @Test func pendingNotificationsAreCappedAtSixtyFour() {
        let kinds: [RoutineKind] = [.toothBrushing, .litterBox, .play, .brushing, .walk, .custom]
        let routines = kinds.enumerated().map { routine($0.element, .daily, minute: 480 + $0.offset * 60) }
        let snacks = [SnackPlanEntry(minuteOfDay: 480, approxKcal: 5), SnackPlanEntry(minuteOfDay: 780, approxKcal: 5), SnackPlanEntry(minuteOfDay: 1140, approxKcal: 5)]
        let dose = medicine(minutes: [480, 1200])
        let input = ReminderInput(profile: cat, treatments: [TreatmentCourse(schedule: dose)], routines: routines, snackPlan: snacks)
        let preferences = NotificationPreferences()
        let everything = ReminderEngine.notifications(input: input, settings: preferences, now: now, calendar: calendar, horizonDays: 14, limit: 10_000)
        #expect(everything.count > 64)
        let capped = ReminderEngine.notifications(input: input, settings: preferences, now: now, calendar: calendar, horizonDays: 14)
        #expect(capped.count == 64)
        #expect(capped == Array(everything.prefix(64)))
        #expect(capped.map(\.fireDate) == capped.map(\.fireDate).sorted())
        #expect(Set(capped.map(\.id)).count == 64)
        #expect(capped.last!.fireDate <= everything[64].fireDate)
        let tomorrowEight = everything.filter { $0.fireDate == Fixture.date(2026, 12, 28, 8) }
        #expect(tomorrowEight.map(\.category) == [.medical, .routine, .snack])
        let first = ReminderEngine.notifications(input: input, settings: preferences, now: Fixture.date(2026, 12, 28, 7, 59), calendar: calendar, horizonDays: 14, limit: 1)
        #expect(first.map(\.category) == [.medical])
        #expect(ReminderEngine.notifications(input: input, settings: preferences, now: now, calendar: calendar) == capped)
    }

    @Test func comfortCareKeepsOnlyMedicalAndCheckInReminders() {
        let dose = medicine(minutes: [1200], start: Fixture.date(2026, 12, 27))
        var input = ReminderInput(
            profile: cat,
            status: .comfortCare,
            treatments: [TreatmentCourse(schedule: dose)],
            routines: [routine(.toothBrushing, .daily, minute: 1140), routine(.play, .daily, minute: 1080)],
            snackPlan: [SnackPlanEntry(minuteOfDay: 1170, approxKcal: 12)],
            dayDiaryDates: [Fixture.daysAgo(2, hour: 21)]
        )
        let plan = ReminderEngine.today(input: input, now: now, calendar: calendar)
        #expect(plan.allowedCategories == [.medical, .checkIn])
        #expect(plan.all.map(\.category) == [.medical, .checkIn])
        #expect(plan.todaysCare.last?.kind == .dayDiary)
        #expect(plan.todaysCare.last?.reason == .comfortCareDiary(lastEntryDaysAgo: 2))
        #expect(plan.todaysCare.last?.dueDate == Fixture.date(2026, 12, 27, 20))
        let planned = ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 2)
        #expect(Set(planned.map(\.category)) == [.medical, .checkIn])
        #expect(planned.filter { $0.category == .checkIn }.allSatisfy { !$0.isTimeSensitive && $0.kind == .dayDiary })
        input.dayDiaryDates.append(Fixture.date(2026, 12, 27, 11))
        let logged = ReminderEngine.today(input: input, now: now, calendar: calendar)
        #expect(logged.completed.map(\.kind) == [.dayDiary])
        let afterLog = ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 3)
        #expect(afterLog.filter { $0.kind == .dayDiary }.map(\.fireDate) == [Fixture.date(2026, 12, 28, 20), Fixture.date(2026, 12, 29, 20)])
        input.status = .active
        #expect(!ReminderEngine.today(input: input, now: now, calendar: calendar).all.contains { $0.kind == .dayDiary })
    }

    @Test func rememberedAndPreparingPetsGetNoReminders() {
        for status in [PetStatus.remembered, .preparing] {
            let input = ReminderInput(
                profile: cat,
                status: status,
                treatments: [TreatmentCourse(schedule: medicine(minutes: [480, 1200]))],
                routines: [routine(.toothBrushing, .daily, minute: 1140)],
                snackPlan: [SnackPlanEntry(minuteOfDay: 1170, approxKcal: 12)],
                vaccineRecords: [VaccineRecord(type: .coreCombination, date: Fixture.date(2024, 1, 23))],
                symptomFollowUps: [SymptomFollowUp(checkDate: now, dueDate: now.addingTimeInterval(3600))]
            )
            #expect(ReminderEngine.today(input: input, now: now, calendar: calendar).isEmpty)
            #expect(ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar).isEmpty)
            #expect(ReminderEngine.suggestedRoutines(profile: cat, status: status, now: now, calendar: calendar).isEmpty)
            #expect(ReminderEngine.allowedCategories(for: status).isEmpty)
        }
        #expect(ReminderEngine.suggestedRoutines(profile: cat, status: .comfortCare, now: now, calendar: calendar).isEmpty)
    }

    @Test func unloggedDosesGetAFollowUpAfterThirtyMinutes() throws {
        let dose = medicine(minutes: [1200])
        let visit = medicine(minutes: [900], start: Fixture.date(2026, 12, 28, 15), kind: .vetVisit, frequency: .once)
        let input = ReminderInput(profile: cat, treatments: [TreatmentCourse(schedule: dose), TreatmentCourse(schedule: visit)])
        let planned = ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 2)
        let doses = planned.filter { $0.sourceID == dose.id }
        #expect(doses.map(\.fireDate) == [Fixture.date(2026, 12, 27, 20), Fixture.date(2026, 12, 27, 20, 30), Fixture.date(2026, 12, 28, 20), Fixture.date(2026, 12, 28, 20, 30)])
        #expect(doses.map(\.isFollowUp) == [false, true, false, true])
        #expect(doses[1].id == doses[0].id + ".followUp")
        #expect(doses[1].category == .medical)
        #expect(doses[1].reason == .scheduledDose(lastGivenDaysAgo: nil, lastGivenDate: nil))
        let visits = planned.filter { $0.sourceID == visit.id }
        #expect(visits.map(\.isFollowUp) == [false])
        #expect(visits.first?.kind == .dose(.vetVisit))

        let noRepeat = ReminderEngine.notifications(input: input, settings: NotificationPreferences(followUpRepeatEnabled: false), now: now, calendar: calendar, horizonDays: 2)
        #expect(noRepeat.allSatisfy { !$0.isFollowUp })
        #expect(noRepeat.count == 3)

        let justDue = medicine(minutes: [710])
        let dueInput = ReminderInput(profile: cat, treatments: [TreatmentCourse(schedule: justDue)])
        let pending = ReminderEngine.notifications(input: dueInput, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 2)
        #expect(pending.map(\.fireDate) == [Fixture.date(2026, 12, 27, 12, 20), Fixture.date(2026, 12, 28, 11, 50), Fixture.date(2026, 12, 28, 12, 20), Fixture.date(2026, 12, 29, 11, 50)])
        #expect(pending.map(\.isFollowUp) == [true, false, true, false])
        let logged = ReminderInput(profile: cat, treatments: [TreatmentCourse(schedule: justDue, logs: [DoseRecord(scheduledDate: Fixture.date(2026, 12, 27, 11, 50), status: .given)])])
        let afterLog = ReminderEngine.notifications(input: logged, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 2)
        #expect(afterLog.map(\.fireDate) == [Fixture.date(2026, 12, 28, 11, 50), Fixture.date(2026, 12, 28, 12, 20), Fixture.date(2026, 12, 29, 11, 50)])
        #expect(ReminderEngine.doseFollowUpMinutes == 30)
    }

    @Test func vaccineAndFollowUpItems() throws {
        let dog = PetProfile(species: .dog, birthDate: Fixture.date(2022, 3, 1), region: .mainlandChina)
        let overdueFollowUp = SymptomFollowUp(checkDate: Fixture.date(2026, 12, 26, 11), dueDate: Fixture.date(2026, 12, 27, 11))
        let laterFollowUp = SymptomFollowUp(checkDate: Fixture.date(2026, 12, 26, 18), dueDate: Fixture.date(2026, 12, 27, 18), urgency: .sameDay)
        let input = ReminderInput(profile: dog, vaccineRecords: [VaccineRecord(type: .rabies, date: Fixture.date(2025, 12, 20))], symptomFollowUps: [overdueFollowUp, laterFollowUp])
        let plan = ReminderEngine.today(input: input, now: now, calendar: calendar)
        #expect(plan.needsAttention.map(\.kind) == [.vaccine(.rabiesBooster), .symptomFollowUp])
        let vaccine = try #require(plan.needsAttention.first)
        #expect(vaccine.reason == .vaccineSeries(step: .rabiesBooster, doseNumber: 1, reference: .chinaAnimalEpidemicPreventionLaw))
        #expect(vaccine.category == .medical)
        #expect(vaccine.isOverdue)
        #expect(plan.needsAttention[1].reason == .followUpSymptomCheck(checkDate: overdueFollowUp.checkDate, urgency: .monitor))
        #expect(plan.todaysCare.map(\.sourceID) == [laterFollowUp.id])
        let noRecords = ReminderEngine.today(input: ReminderInput(profile: dog), now: now, calendar: calendar)
        #expect(noRecords.isEmpty)
        var quiet = input
        quiet.vaccineRemindersEnabled = false
        #expect(ReminderEngine.today(input: quiet, now: now, calendar: calendar).needsAttention.map(\.kind) == [.symptomFollowUp])
        quiet.vaccineRemindersEnabled = true
        quiet.vaccineRemindersSnoozedUntil = Fixture.date(2027, 1, 3)
        #expect(ReminderEngine.today(input: quiet, now: now, calendar: calendar).needsAttention.map(\.kind) == [.symptomFollowUp])
        #expect(ReminderEngine.today(input: quiet, now: Fixture.date(2027, 1, 3, 12), calendar: calendar).needsAttention.first?.kind == .vaccine(.rabiesBooster))
        let upcoming = ReminderInput(profile: dog, vaccineRecords: [VaccineRecord(type: .rabies, date: Fixture.date(2026, 1, 2))])
        let planned = ReminderEngine.notifications(input: upcoming, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 14)
        #expect(planned.map(\.fireDate) == [Fixture.date(2027, 1, 2, 9)])
        #expect(planned.first?.kind == .vaccine(.rabiesBooster))
        #expect(planned.first?.isTimeSensitive == false)
        #expect(planned.first?.category == .medical)
    }

    @Test func suggestedRoutinesExplainThemselves() throws {
        let suggestions = ReminderEngine.suggestedRoutines(profile: cat, now: now, calendar: calendar)
        #expect(suggestions.map(\.kind) == [.toothBrushing, .litterBox, .play, .brushing, .nailTrim, .weighIn, .healthCheck])
        let teeth = try #require(suggestions.first { $0.kind == .toothBrushing })
        #expect(teeth.frequency == .daily)
        #expect(teeth.reason == .dentalGuideline)
        #expect(teeth.reference == .wsavaDental)
        #expect(teeth.frequencyIsGuidelineBacked)
        let litter = try #require(suggestions.first { $0.kind == .litterBox })
        #expect(litter.reference == .aafpIsfmHouseSoiling)
        #expect(litter.frequency == .daily)
        #expect(suggestions.first { $0.kind == .play }?.reason == .indoorCat)
        #expect(suggestions.first { $0.kind == .brushing }?.frequency == .weekly)
        #expect(cat.coatLength == nil)
        #expect(suggestions.first { $0.kind == .brushing }?.reason == .coat(nil))
        let shortHaired = PetProfile(species: .dog, birthDate: Fixture.date(2022, 1, 1), coatLength: .short)
        #expect(ReminderEngine.suggestedRoutines(profile: shortHaired, now: now, calendar: calendar).first { $0.kind == .brushing }?.reason == .coat(.short))
        let routineFromSuggestion = RoutineSchedule(kind: .brushing, frequency: .weekly, minuteOfDay: 1140, createdAt: Fixture.date(2026, 12, 27, 9), suggestionReason: .coat(nil))
        let brushingItem = ReminderEngine.today(input: ReminderInput(profile: cat, routines: [routineFromSuggestion]), now: now, calendar: calendar).todaysCare.first
        #expect(brushingItem?.origin == .coat(nil))
        #expect(brushingItem?.reason == .neverLogged(kind: .brushing))
        #expect(suggestions.filter { !$0.frequencyIsGuidelineBacked }.allSatisfy { $0.kind != .toothBrushing && $0.kind != .litterBox })

        let longHairedSenior = PetProfile(species: .cat, birthDate: Fixture.date(2013, 1, 1), lifestyle: .outdoors, coatLength: .long)
        let seniorSuggestions = ReminderEngine.suggestedRoutines(profile: longHairedSenior, now: now, calendar: calendar)
        #expect(seniorSuggestions.contains { $0.kind == .seniorCheckIn && $0.reason == .seniorLifeStage && $0.reference == .aahaSeniorPetHandout })
        #expect(!seniorSuggestions.contains { $0.kind == .play })
        #expect(seniorSuggestions.first { $0.kind == .brushing }?.frequency == .daily)
        #expect(seniorSuggestions.first { $0.kind == .brushing }?.reason == .coat(.long))

        let dog = PetProfile(species: .dog, birthDate: Fixture.date(2014, 1, 1))
        let dogSuggestions = ReminderEngine.suggestedRoutines(profile: dog, now: now, calendar: calendar)
        #expect(dogSuggestions.contains { $0.kind == .walk && $0.reason == .dogExercise })
        #expect(!dogSuggestions.contains { $0.kind == .litterBox })
        #expect(!dogSuggestions.contains { $0.kind == .seniorCheckIn })
    }

    @Test func inputsAndPlansAreCodable() throws {
        let input = ReminderInput(
            profile: cat,
            treatments: [TreatmentCourse(schedule: medicine(minutes: [480]))],
            routines: [routine(.brushing, .weekly, minute: 1140)],
            snackPlan: [SnackPlanEntry(minuteOfDay: 1170, approxKcal: 12)]
        )
        let plan = ReminderEngine.today(input: input, now: now, calendar: calendar)
        let decodedPlan = try JSONDecoder().decode(TodayPlan.self, from: JSONEncoder().encode(plan))
        #expect(decodedPlan == plan)
        let planned = ReminderEngine.notifications(input: input, settings: NotificationPreferences(), now: now, calendar: calendar, horizonDays: 3)
        let decodedPlanned = try JSONDecoder().decode([PlannedNotification].self, from: JSONEncoder().encode(planned))
        #expect(decodedPlanned == planned)
        #expect(!planned.isEmpty)
        let decodedInput = try JSONDecoder().decode(ReminderInput.self, from: JSONEncoder().encode(input))
        #expect(decodedInput == input)
        let decodedPreferences = try JSONDecoder().decode(NotificationPreferences.self, from: JSONEncoder().encode(NotificationPreferences()))
        #expect(decodedPreferences == NotificationPreferences())
    }
}
