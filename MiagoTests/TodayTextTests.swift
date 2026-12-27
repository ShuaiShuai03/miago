import Foundation
import MiagoKit
import Testing
@testable import Miago

@Suite struct TodayTextTests {
    private let calendar = Calendar.current

    private func date(day: Int = 0, hour: Int, minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 12, day: 16 + day, hour: hour, minute: minute)) ?? .distantPast
    }

    private var now: Date { date(hour: 15) }

    private func dose(due: Date, state: DoseState = .due, overdueDays: Int = 0) -> ReminderItem {
        ReminderItem(
            id: "dose.\(due.timeIntervalSince1970)",
            category: .medical,
            kind: .dose(.parasite),
            sourceID: nil,
            dueDate: due,
            isDone: state.isGiven || state == .skipped,
            isOverdue: state == .missed || overdueDays >= 1,
            doseState: state,
            reason: overdueDays >= 1
                ? .overdueDose(daysOverdue: overdueDays, lastGivenDaysAgo: nil, lastGivenDate: nil)
                : .scheduledDose(lastGivenDaysAgo: nil, lastGivenDate: nil)
        )
    }

    private func routine(_ kind: RoutineKind = .brushing, due: Date, original: Date? = nil, done: Bool = false, overdue: Bool = false, timesDone: Int = 0, timesPlanned: Int = 1) -> ReminderItem {
        ReminderItem(
            id: "routine.\(kind.rawValue).\(due.timeIntervalSince1970)",
            category: .routine,
            kind: .routine(kind),
            sourceID: nil,
            dueDate: due,
            originalDueDate: original,
            isDone: done,
            isOverdue: overdue,
            timesDone: timesDone,
            timesPlanned: timesPlanned,
            reason: .neverLogged(kind: kind)
        )
    }

    private func snack(due: Date, done: Bool = false, kcal: Double = 10) -> ReminderItem {
        ReminderItem(
            id: "snack.\(due.timeIntervalSince1970)",
            category: .snack,
            kind: .snack,
            sourceID: nil,
            dueDate: due,
            isDone: done,
            reason: .plannedSnack(withinAllowance: true, plannedKcal: kcal, remainingKcal: 20)
        )
    }

    private func vaccine(due: Date, overdue: Bool = false) -> ReminderItem {
        ReminderItem(
            id: "vaccine.\(due.timeIntervalSince1970)",
            category: .medical,
            kind: .vaccine(.coreSeriesDose),
            sourceID: nil,
            dueDate: due,
            isDone: false,
            isOverdue: overdue,
            reason: .vaccineSeries(step: .coreSeriesDose, doseNumber: 3, reference: .wsava2024Vaccination)
        )
    }

    private func followUp(due: Date, overdue: Bool = false) -> ReminderItem {
        ReminderItem(
            id: "followUp.\(due.timeIntervalSince1970)",
            category: .checkIn,
            kind: .symptomFollowUp,
            sourceID: nil,
            dueDate: due,
            isDone: false,
            isOverdue: overdue,
            reason: .followUpSymptomCheck(checkDate: due.addingTimeInterval(-86400), urgency: .monitor)
        )
    }

    private func diary(done: Bool) -> ReminderItem {
        ReminderItem(
            id: "dayDiary",
            category: .checkIn,
            kind: .dayDiary,
            sourceID: nil,
            dueDate: date(hour: 20),
            isDone: done,
            reason: .comfortCareDiary(lastEntryDaysAgo: 1)
        )
    }

    private func plan(attention: [ReminderItem] = [], care: [ReminderItem] = [], completed: [ReminderItem] = [], status: PetStatus = .active) -> TodayPlan {
        TodayPlan(
            date: calendar.startOfDay(for: now),
            needsAttention: attention,
            todaysCare: care,
            completed: completed,
            allowedCategories: ReminderEngine.allowedCategories(for: status)
        )
    }

    private func summary(_ plan: TodayPlan, status: PetStatus = .active) -> String {
        TodayText.summary(plan: plan, status: status, now: now, calendar: calendar)
    }

    private func timing(_ item: ReminderItem, _ detail: TodayItemDetail = TodayItemDetail()) -> String {
        TodayText.timing(for: item, detail: detail, now: now, calendar: calendar)
    }

    @Test func greetingFollowsTheTimeOfDay() {
        #expect(TodayText.greeting(name: "Mochi", now: date(hour: 8), calendar: calendar) == "Good morning, Mochi")
        #expect(TodayText.greeting(name: "Mochi", now: date(hour: 13), calendar: calendar) == "Good afternoon, Mochi")
        #expect(TodayText.greeting(name: "Mochi", now: date(hour: 19), calendar: calendar) == "Good evening, Mochi")
        #expect(TodayText.greeting(name: "Mochi", now: date(hour: 2), calendar: calendar) == "Good evening, Mochi")
        #expect(TodayText.greeting(name: "  ", now: date(hour: 8), calendar: calendar) == "Good morning")
    }

    @Test func summaryCountsTreatmentsAndCareTasks() {
        let mixed = plan(
            attention: [dose(due: date(hour: 8))],
            care: [routine(due: date(hour: 19)), routine(.play, due: date(hour: 18)), snack(due: date(hour: 19, minute: 30))],
            completed: [snack(due: date(hour: 8), done: true)]
        )
        #expect(summary(mixed) == "One treatment and two care tasks left today.")
        #expect(summary(plan(attention: [dose(due: date(hour: 8)), dose(due: date(hour: 9))])) == "Two treatments left today.")
        #expect(summary(plan(care: [routine(due: date(hour: 19))])) == "One care task left today.")
        #expect(summary(plan(care: [routine(due: date(hour: 19)), routine(.play, due: date(hour: 18)), followUp(due: date(hour: 17))])) == "Three care tasks left today.")
    }

    @Test func summaryLeadsWithAVaccineWhenNoDoseIsDue() {
        let care = [routine(.walk, due: date(hour: 12, minute: 30)), routine(.toothBrushing, due: date(hour: 20))]
        #expect(summary(plan(attention: [vaccine(due: date(day: -1, hour: 9))], care: care)) == "A vaccine is due this week.")
        #expect(summary(plan(attention: [vaccine(due: date(hour: 9))], care: care)) == "A vaccine is due today.")
        #expect(summary(plan(attention: [vaccine(due: date(day: -10, hour: 9))], care: care)) == "A vaccine is due.")
        #expect(summary(plan(attention: [vaccine(due: date(day: -30, hour: 9), overdue: true)], care: care)) == "A vaccine is overdue.")
        #expect(summary(plan(attention: [vaccine(due: date(hour: 9)), dose(due: date(hour: 8))])) == "Two treatments left today.")
    }

    @Test func summaryForQuietDays() {
        #expect(summary(plan(completed: [routine(due: date(hour: 8), done: true)])) == "All done for today.")
        #expect(summary(plan()) == "Nothing is planned for today.")
        #expect(summary(plan(care: [snack(due: date(hour: 19))])) == "Just a planned treat left today.")
        #expect(summary(plan(care: [snack(due: date(hour: 19)), snack(due: date(hour: 20))])) == "Just two planned treats left today.")
    }

    @Test func summaryIsGentlerInComfortCare() {
        let evening = dose(due: date(hour: 20), state: .upcoming)
        #expect(summary(plan(care: [evening, diary(done: false)], status: .comfortCare), status: .comfortCare) == "One dose still to give, and a note about the day when you are ready.")
        #expect(summary(plan(care: [evening], completed: [diary(done: true)], status: .comfortCare), status: .comfortCare) == "One dose still to give today.")
        #expect(summary(plan(care: [diary(done: false)], status: .comfortCare), status: .comfortCare) == "A moment to note how today went, whenever you are ready.")
        #expect(summary(plan(completed: [diary(done: true)], status: .comfortCare), status: .comfortCare) == "Everything for today is done.")
        #expect(summary(plan(status: .comfortCare), status: .comfortCare) == "Nothing is due today.")
    }

    @Test func summaryForPetsWithoutReminders() {
        #expect(summary(plan(status: .preparing), status: .preparing) == "No rush. Get ready before they arrive.")
        #expect(summary(plan(status: .remembered), status: .remembered) == "Always part of the family.")
    }

    @Test func countsIgnoreCompletedItems() {
        let counts = TodayCounts(plan: plan(
            attention: [dose(due: date(hour: 8)), vaccine(due: date(hour: 9), overdue: true)],
            care: [routine(due: date(hour: 19)), snack(due: date(hour: 19)), diary(done: false)],
            completed: [routine(.litterBox, due: date(hour: 7), done: true)]
        ))
        #expect(counts.doses == 1)
        #expect(counts.vaccines == 1)
        #expect(counts.overdueVaccines == 1)
        #expect(counts.careTasks == 2)
        #expect(counts.snacks == 1)
        #expect(counts.completed == 1)
        #expect(counts.remaining == 5)
    }

    @Test func doseTimingNamesTheScheduleAndState() {
        let monthly = TodayItemDetail(frequency: .monthly)
        #expect(timing(dose(due: date(hour: 8)), monthly) == "Due today · monthly")
        #expect(timing(dose(due: date(day: -1, hour: 8), overdueDays: 1), monthly) == "Overdue since yesterday · monthly")
        #expect(timing(dose(due: date(day: -3, hour: 8), overdueDays: 3), monthly) == "Overdue by 3 days · monthly")
        let twiceDaily = TodayItemDetail(frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2))
        #expect(timing(dose(due: date(hour: 20), state: .upcoming), twiceDaily) == "Due at \(Fmt.time(date(hour: 20)))")
        #expect(timing(dose(due: date(hour: 8)), twiceDaily) == "Due since \(Fmt.time(date(hour: 8)))")
        #expect(timing(dose(due: date(hour: 8), state: .missed), twiceDaily) == "Missed at \(Fmt.time(date(hour: 8)))")
        #expect(timing(dose(due: date(hour: 8), state: .skipped), twiceDaily) == "Skipped today")
        let given = TodayItemDetail(frequency: .daily, completedAt: date(hour: 8, minute: 10))
        #expect(timing(dose(due: date(hour: 8), state: .given), given) == "Given \(Fmt.time(date(hour: 8, minute: 10)))")
        #expect(timing(dose(due: date(hour: 8), state: .givenLate(daysLate: 1))) == "Given today")
    }

    @Test func routineTimingShowsWhenDurationAndProgress() {
        #expect(timing(routine(due: date(hour: 19)), TodayItemDetail(durationMinutes: 5)) == "This evening · about 5 min")
        #expect(timing(routine(.walk, due: date(hour: 12, minute: 30))) == "Around \(Fmt.time(date(hour: 12, minute: 30)))")
        #expect(timing(routine(due: date(hour: 19), original: date(day: -2, hour: 19), overdue: true), TodayItemDetail(durationMinutes: 5)) == "Due 2 days ago · about 5 min")
        #expect(timing(routine(due: date(hour: 19), original: date(day: -1, hour: 19), overdue: true)) == "Due yesterday")
        #expect(timing(routine(.walk, due: date(hour: 12, minute: 30), timesDone: 1, timesPlanned: 3), TodayItemDetail(durationMinutes: 20)) == "1 of 3 done today · about 20 min")
        #expect(timing(routine(.walk, due: date(hour: 12, minute: 30), done: true, timesDone: 3, timesPlanned: 3), TodayItemDetail(durationMinutes: 20)) == "3 of 3 done today")
        #expect(timing(routine(.litterBox, due: date(hour: 7, minute: 30), done: true, timesDone: 1), TodayItemDetail(completedAt: date(hour: 7, minute: 35))) == "Done \(Fmt.time(date(hour: 7, minute: 35)))")
        #expect(timing(routine(.litterBox, due: date(hour: 7, minute: 30), done: true, timesDone: 1)) == "Done today")
    }

    @Test func snackTimingStaysQuiet() {
        #expect(timing(snack(due: date(hour: 19, minute: 30))) == "This evening · about \(Fmt.kcal(10))")
        #expect(timing(snack(due: date(hour: 8), kcal: 0)) == "Around \(Fmt.time(date(hour: 8)))")
        let logged = TodayItemDetail(completedAt: date(hour: 8, minute: 10), kcal: 12)
        #expect(timing(snack(due: date(hour: 8), done: true), logged) == "Given \(Fmt.time(date(hour: 8, minute: 10))) · \(Fmt.kcal(12))")
        #expect(timing(snack(due: date(hour: 8), done: true)) == "Given today · \(Fmt.kcal(10))")
    }

    @Test func vaccineAndCheckInTiming() {
        #expect(timing(vaccine(due: date(day: -30, hour: 9), overdue: true)) == "Overdue")
        #expect(timing(vaccine(due: date(hour: 9))) == "Due today")
        #expect(timing(vaccine(due: date(day: -1, hour: 9))) == "Due this week")
        #expect(timing(vaccine(due: date(day: -10, hour: 9))) == "Due now")
        #expect(timing(followUp(due: date(day: -1, hour: 14), overdue: true)) == "Due yesterday")
        #expect(timing(followUp(due: date(day: -4, hour: 14), overdue: true)) == "Due 4 days ago")
        #expect(timing(followUp(due: date(hour: 14))) == "Due now")
        #expect(timing(followUp(due: date(hour: 16, minute: 30))) == "Around \(Fmt.time(date(hour: 16, minute: 30)))")
        #expect(timing(diary(done: false)) == "This evening")
        #expect(timing(diary(done: true)) == "Noted today")
    }

    @Test func repeatModeMapsToFrequencies() {
        #expect(ReminderRepeatMode(Frequency.daily) == .daily)
        #expect(ReminderRepeatMode(Frequency(unit: .day, interval: 3)) == .everyFewDays)
        #expect(ReminderRepeatMode(Frequency.weekly) == .weekly)
        #expect(ReminderRepeatMode(Frequency(unit: .week, interval: 3)) == .everyFewWeeks)
        #expect(ReminderRepeatMode(Frequency.monthly) == .monthly)
        #expect(ReminderRepeatMode(Frequency.yearly) == nil)
        let twiceDaily = Frequency(unit: .day, interval: 1, timesPerDay: 2)
        #expect(ReminderRepeatMode.daily.frequency(from: twiceDaily) == twiceDaily)
        #expect(ReminderRepeatMode.weekly.frequency(from: twiceDaily) == Frequency.weekly)
        #expect(ReminderRepeatMode.everyFewDays.frequency(from: twiceDaily) == Frequency(unit: .day, interval: 2))
        #expect(ReminderRepeatMode.everyFewWeeks.frequency(from: Frequency(unit: .week, interval: 3)) == Frequency(unit: .week, interval: 3))
        #expect(ReminderRepeatMode.daily.frequency(from: Frequency(unit: .week, interval: 3)) == Frequency.daily)
    }

    @Test func activityChoicesFollowTheSpecies() {
        #expect(LogActivitySheet.choices(for: .dog, including: nil).first == .walk)
        #expect(!LogActivitySheet.choices(for: .dog, including: nil).contains(.litterBox))
        #expect(LogActivitySheet.choices(for: .cat, including: nil).first == .litterBox)
        #expect(!LogActivitySheet.choices(for: .cat, including: nil).contains(.walk))
        #expect(LogActivitySheet.choices(for: .cat, including: nil).last == .custom)
        #expect(LogActivitySheet.choices(for: .cat, including: .weighIn).first == .weighIn)
        #expect(LogActivitySheet.choices(for: .cat, including: .custom).filter { $0 == .custom }.count == 1)
    }

    @Test func noteSplitsIntoTitleAndDetail() {
        #expect(LogNoteSheet.split("  Slept in the sun  ").title == "Slept in the sun")
        #expect(LogNoteSheet.split("Slept in the sun").detail == "")
        let long = LogNoteSheet.split("Quiet day\nAte well.\nPlayed after dinner.")
        #expect(long.title == "Quiet day")
        #expect(long.detail == "Ate well.\nPlayed after dinner.")
        #expect(LogNoteSheet.split("   ").title == "")
    }
}
