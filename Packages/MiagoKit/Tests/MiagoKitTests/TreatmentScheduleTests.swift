import Foundation
import Testing
@testable import MiagoKit

@Suite struct TreatmentScheduleTests {
    let calendar = Fixture.utc
    let now = Fixture.now

    func interval(_ start: Date, _ end: Date) -> DateInterval {
        DateInterval(start: start, end: end)
    }

    @Test func dailyAndTwiceDailyOccurrences() {
        let daily = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 1, 8), minutesOfDay: [480])
        let week = interval(Fixture.date(2026, 12, 1), Fixture.date(2026, 12, 7, 23, 59))
        let dates = TreatmentScheduling.scheduledDates(for: daily, in: week, calendar: calendar)
        #expect(dates.count == 7)
        #expect(dates.first == Fixture.date(2026, 12, 1, 8))
        #expect(dates.last == Fixture.date(2026, 12, 7, 8))
        let twice = TreatmentSchedule(kind: .medicine, frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2), startDate: Fixture.date(2026, 12, 1), minutesOfDay: [1200, 480])
        let twiceDates = TreatmentScheduling.scheduledDates(for: twice, in: week, calendar: calendar)
        #expect(twiceDates.count == 14)
        #expect(Array(twiceDates.prefix(3)) == [Fixture.date(2026, 12, 1, 8), Fixture.date(2026, 12, 1, 20), Fixture.date(2026, 12, 2, 8)])
        let everyOtherDay = TreatmentSchedule(kind: .medicine, frequency: Frequency(unit: .day, interval: 2), startDate: Fixture.date(2026, 12, 1, 8))
        #expect(TreatmentScheduling.scheduledDates(for: everyOtherDay, in: week, calendar: calendar).map { Fixture.ymd($0)[2] } == [1, 3, 5, 7])
    }

    @Test func startTimeAndEndDateBoundTheCourse() {
        let lateStart = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 1, 10), minutesOfDay: [480])
        let week = interval(Fixture.date(2026, 12, 1), Fixture.date(2026, 12, 7, 23, 59))
        #expect(TreatmentScheduling.scheduledDates(for: lateStart, in: week, calendar: calendar).first == Fixture.date(2026, 12, 2, 8))
        let short = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 1, 8), endDate: Fixture.date(2026, 12, 3))
        #expect(TreatmentScheduling.scheduledDates(for: short, in: week, calendar: calendar).count == 3)
        let once = TreatmentSchedule(kind: .vetVisit, frequency: .once, startDate: Fixture.date(2026, 12, 5, 14, 30), minutesOfDay: [870])
        #expect(TreatmentScheduling.scheduledDates(for: once, in: interval(Fixture.date(2026, 11, 1), Fixture.date(2027, 3, 1)), calendar: calendar) == [Fixture.date(2026, 12, 5, 14, 30)])
    }

    @Test func everyThreeWeeks() {
        let schedule = TreatmentSchedule(kind: .medicine, frequency: Frequency(unit: .week, interval: 3), startDate: Fixture.date(2026, 12, 1, 9), minutesOfDay: [540])
        let dates = TreatmentScheduling.scheduledDates(for: schedule, in: interval(Fixture.date(2026, 12, 1), Fixture.date(2027, 2, 15)), calendar: calendar)
        #expect(dates == [Fixture.date(2026, 12, 1, 9), Fixture.date(2026, 12, 22, 9), Fixture.date(2027, 1, 12, 9), Fixture.date(2027, 2, 2, 9)])
        let later = TreatmentScheduling.scheduledDates(for: schedule, in: interval(Fixture.date(2028, 1, 1), Fixture.date(2028, 1, 31)), calendar: calendar)
        #expect(later.count >= 1)
        for date in later {
            #expect(calendar.dayCount(from: Fixture.date(2026, 12, 1), to: date) % 21 == 0)
        }
    }

    @Test func monthlyFromMonthEndClampsToShorterMonths() {
        let schedule = TreatmentSchedule(kind: .parasite, frequency: .monthly, startDate: Fixture.date(2026, 1, 31, 9), minutesOfDay: [540])
        let dates = TreatmentScheduling.scheduledDates(for: schedule, in: interval(Fixture.date(2026, 1, 1), Fixture.date(2026, 5, 15)), calendar: calendar)
        #expect(dates.map { Fixture.ymd($0) } == [[2026, 1, 31], [2026, 2, 28], [2026, 3, 31], [2026, 4, 30]])
        let leapYear = TreatmentScheduling.scheduledDates(for: schedule, in: interval(Fixture.date(2028, 2, 1), Fixture.date(2028, 3, 31, 23)), calendar: calendar)
        #expect(leapYear.map { Fixture.ymd($0) } == [[2028, 2, 29], [2028, 3, 31]])
        let quarterly = TreatmentSchedule(kind: .parasite, frequency: Frequency(unit: .month, interval: 3), startDate: Fixture.date(2026, 11, 30, 9), minutesOfDay: [540])
        let quarterDates = TreatmentScheduling.scheduledDates(for: quarterly, in: interval(Fixture.date(2026, 11, 1), Fixture.date(2027, 9, 1)), calendar: calendar)
        #expect(quarterDates.map { Fixture.ymd($0) } == [[2026, 11, 30], [2027, 2, 28], [2027, 5, 30], [2027, 8, 30]])
        let yearly = TreatmentSchedule(kind: .vaccine, frequency: .yearly, startDate: Fixture.date(2024, 2, 29, 10), minutesOfDay: [600])
        let yearDates = TreatmentScheduling.scheduledDates(for: yearly, in: interval(Fixture.date(2024, 1, 1), Fixture.date(2028, 12, 31)), calendar: calendar)
        #expect(yearDates.map { Fixture.ymd($0) } == [[2024, 2, 29], [2025, 2, 28], [2026, 2, 28], [2027, 2, 28], [2028, 2, 29]])
    }

    func dailyCourse() -> TreatmentCourse {
        let schedule = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 20, 8), minutesOfDay: [480])
        let logs = [
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 20, 8), status: .given, givenAt: Fixture.date(2026, 12, 20, 8, 5)),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 21, 8), status: .given, givenAt: Fixture.date(2026, 12, 22, 7)),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 22, 8), status: .skipped, skipReason: .refused)
        ]
        return TreatmentCourse(schedule: schedule, logs: logs)
    }

    @Test func doseStatesForADailyMedicine() {
        let course = dailyCourse()
        let all = TreatmentScheduling.occurrences(course: course, in: interval(Fixture.date(2026, 12, 20), Fixture.date(2026, 12, 28, 23, 59)), now: now, calendar: calendar)
        #expect(all.map(\.state) == [.given, .givenLate(daysLate: 1), .skipped, .missed, .missed, .missed, .missed, .due, .upcoming])
        #expect(all[0].minutesLate == 5)
        #expect(all[1].minutesLate == 23 * 60)
        #expect(all[2].skipReason == .refused)
        #expect(all[7].daysOverdue == 0)
        #expect(all[7].scheduledDate == Fixture.date(2026, 12, 27, 8))
        #expect(Set(all.map(\.id)).count == all.count)
        #expect(all.allSatisfy { !$0.isUnscheduled })
        let beforeDoseTime = TreatmentScheduling.occurrences(course: course, in: interval(Fixture.date(2026, 12, 27), Fixture.date(2026, 12, 27, 23, 59)), now: Fixture.date(2026, 12, 27, 7), calendar: calendar)
        #expect(beforeDoseTime.map(\.state) == [.upcoming])
    }

    @Test func twiceDailyMorningDoseIsMissedOnceTheEveningDoseIsDue() {
        let schedule = TreatmentSchedule(kind: .medicine, frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2), startDate: Fixture.date(2026, 12, 26), minutesOfDay: [480, 1200])
        let evening = Fixture.date(2026, 12, 27, 21)
        let today = TreatmentScheduling.occurrences(schedule: schedule, logs: [], in: interval(Fixture.date(2026, 12, 27), Fixture.date(2026, 12, 27, 23, 59)), now: evening, calendar: calendar)
        #expect(today.map(\.state) == [.missed, .due])
        #expect(TreatmentScheduling.nextDue(schedule: schedule, logs: [], now: evening, calendar: calendar)?.scheduledDate == Fixture.date(2026, 12, 27, 20))
    }

    @Test func monthlyDoseStaysDueUntilTheNextOne() throws {
        let schedule = TreatmentSchedule(kind: .parasite, frequency: .monthly, startDate: Fixture.date(2026, 11, 17, 9), minutesOfDay: [540])
        let logs = [DoseRecord(scheduledDate: Fixture.date(2026, 11, 17, 9), status: .given, givenAt: Fixture.date(2026, 11, 17, 9, 30))]
        let due = try #require(TreatmentScheduling.nextDue(schedule: schedule, logs: logs, now: now, calendar: calendar))
        #expect(due.scheduledDate == Fixture.date(2026, 12, 17, 9))
        #expect(due.state == .due)
        #expect(due.daysOverdue == 10)
        let afterNext = Fixture.date(2027, 1, 18, 12)
        let later = TreatmentScheduling.occurrences(schedule: schedule, logs: logs, in: interval(Fixture.date(2026, 11, 1), afterNext), now: afterNext, calendar: calendar)
        #expect(later.map(\.state) == [.given, .missed, .due])
        let logged = logs + [DoseRecord(scheduledDate: Fixture.date(2026, 12, 17, 9), status: .given, givenAt: Fixture.date(2026, 12, 19, 10))]
        let next = try #require(TreatmentScheduling.nextDue(schedule: schedule, logs: logged, now: now, calendar: calendar))
        #expect(next.state == .upcoming)
        #expect(next.scheduledDate == Fixture.date(2027, 1, 17, 9))
        #expect(TreatmentScheduling.daysSinceLastGiven(logs: logged, now: now, calendar: calendar) == 8)
        let history = TreatmentScheduling.lastOccurrences(schedule: schedule, logs: logged, count: 6, now: now, calendar: calendar)
        #expect(history.map(\.state) == [.given, .givenLate(daysLate: 2)])
    }

    @Test func doseSkippedBeforeItsTimeCountsAsRecent() {
        let schedule = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 20, 8), minutesOfDay: [480])
        let early = Fixture.date(2026, 12, 27, 0, 40)
        let logs = [DoseRecord(scheduledDate: Fixture.date(2026, 12, 27, 8), status: .skipped, skipReason: .refused)]
        let last = TreatmentScheduling.lastOccurrences(schedule: schedule, logs: logs, count: 3, now: early, calendar: calendar)
        #expect(last.last?.scheduledDate == Fixture.date(2026, 12, 27, 8))
        #expect(last.last?.state == .skipped)
    }

    @Test func doseLaterTodayIsListedAsComingUpAndTomorrowIsNot() {
        let schedule = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 20, 8), minutesOfDay: [480])
        let early = Fixture.date(2026, 12, 27, 0, 40)
        let last = TreatmentScheduling.lastOccurrences(schedule: schedule, logs: [], count: 3, now: early, calendar: calendar)
        #expect(last.last?.scheduledDate == Fixture.date(2026, 12, 27, 8))
        #expect(last.last?.state == .upcoming)
        #expect(last.allSatisfy { $0.scheduledDate < Fixture.date(2026, 12, 28) })
    }

    @Test func courseStartingLaterTodayListsADoseGivenEarly() {
        let schedule = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 27, 8), minutesOfDay: [480])
        let early = Fixture.date(2026, 12, 27, 0, 40)
        let logs = [DoseRecord(scheduledDate: Fixture.date(2026, 12, 27, 8), status: .given, givenAt: Fixture.date(2026, 12, 27, 0, 30))]
        let last = TreatmentScheduling.lastOccurrences(schedule: schedule, logs: logs, count: 6, now: early, calendar: calendar)
        #expect(last.count == 1)
        #expect(last.first?.state.isGiven == true)
    }

    @Test func lastSixAdherenceAndDaysSinceLastGiven() {
        let course = dailyCourse()
        let lastSix = TreatmentScheduling.lastOccurrences(schedule: course.schedule, logs: course.logs, count: 6, now: now, calendar: calendar)
        #expect(lastSix.count == 6)
        #expect(lastSix.map(\.state) == [.skipped, .missed, .missed, .missed, .missed, .due])
        #expect(lastSix.last?.scheduledDate == Fixture.date(2026, 12, 27, 8))
        let summary = TreatmentScheduling.adherence(schedule: course.schedule, logs: course.logs, from: Fixture.date(2026, 12, 20), to: now, now: now, calendar: calendar)
        #expect(summary.givenOnTime == 1)
        #expect(summary.givenLate == 1)
        #expect(summary.skipped == 1)
        #expect(summary.missed == 4)
        #expect(summary.pending == 1)
        #expect(summary.counted == 7)
        #expect(Fixture.near(summary.onTimeRate, 1.0 / 7.0, tolerance: 0.0001))
        #expect(Fixture.near(summary.givenRate, 2.0 / 7.0, tolerance: 0.0001))
        #expect(TreatmentScheduling.daysSinceLastGiven(logs: course.logs, now: now, calendar: calendar) == 5)
        #expect(TreatmentScheduling.daysSinceLastGiven(logs: [], now: now, calendar: calendar) == nil)
        var excused = course
        excused.logs[2].skipReason = .vetAdvised
        let excusedSummary = TreatmentScheduling.adherence(course: excused, lastDays: 30, now: now, calendar: calendar)
        #expect(excusedSummary.skipped == 0)
        #expect(excusedSummary.skippedOnVetAdvice == 1)
        #expect(excusedSummary.counted == 6)
    }

    @Test func dailyDoseKeepsItsLocalTimeAcrossDaylightSavingChanges() {
        let zone = Fixture.newYork
        let schedule = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 3, 6, 8, in: zone), minutesOfDay: [480])
        let spring = TreatmentScheduling.scheduledDates(for: schedule, in: DateInterval(start: Fixture.date(2026, 3, 7, in: zone), end: Fixture.date(2026, 3, 9, 23, in: zone)), calendar: zone)
        #expect(spring.count == 3)
        #expect(spring.map { Fixture.hour($0, in: zone) } == [8, 8, 8])
        #expect(spring[1].timeIntervalSince(spring[0]) == 23 * 3600)
        #expect(spring[2].timeIntervalSince(spring[1]) == 24 * 3600)
        let autumn = TreatmentScheduling.scheduledDates(for: schedule, in: DateInterval(start: Fixture.date(2026, 10, 31, in: zone), end: Fixture.date(2026, 11, 2, 23, in: zone)), calendar: zone)
        #expect(autumn.map { Fixture.hour($0, in: zone) } == [8, 8, 8])
        #expect(autumn[1].timeIntervalSince(autumn[0]) == 25 * 3600)

        let nightDose = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 3, 6, in: zone), minutesOfDay: [150])
        let skippedHour = TreatmentScheduling.scheduledDates(for: nightDose, in: DateInterval(start: Fixture.date(2026, 3, 7, in: zone), end: Fixture.date(2026, 3, 9, 23, in: zone)), calendar: zone)
        #expect(skippedHour.count == 3)
        #expect(skippedHour.map { Fixture.ymd($0, in: zone)[2] } == [7, 8, 9])

        let states = TreatmentScheduling.occurrences(schedule: schedule, logs: [], in: DateInterval(start: Fixture.date(2026, 3, 7, in: zone), end: Fixture.date(2026, 3, 9, 23, in: zone)), now: Fixture.date(2026, 3, 8, 9, in: zone), calendar: zone)
        #expect(states.map(\.state) == [.missed, .due, .upcoming])
    }

    @Test func logsMatchByDayWhenTheScheduledTimeWasChanged() {
        let schedule = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 20), minutesOfDay: [540])
        let logs = [DoseRecord(scheduledDate: Fixture.date(2026, 12, 26, 8), status: .given, givenAt: Fixture.date(2026, 12, 26, 8, 10))]
        let day = TreatmentScheduling.occurrences(schedule: schedule, logs: logs, in: interval(Fixture.date(2026, 12, 26), Fixture.date(2026, 12, 26, 23, 59)), now: now, calendar: calendar)
        #expect(day.count == 1)
        #expect(day[0].state == .given)
        #expect(day[0].scheduledDate == Fixture.date(2026, 12, 26, 9))
        #expect(!day[0].isUnscheduled)
    }

    @Test func extraLogsAndInactiveSchedules() {
        let schedule = TreatmentSchedule(kind: .medicine, frequency: Frequency(unit: .week, interval: 3), startDate: Fixture.date(2026, 12, 1, 9), minutesOfDay: [540])
        let logs = [
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 1, 9), status: .given),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 10, 9), status: .given, givenAt: Fixture.date(2026, 12, 10, 9))
        ]
        let range = interval(Fixture.date(2026, 12, 1), now)
        let all = TreatmentScheduling.occurrences(schedule: schedule, logs: logs, in: range, now: now, calendar: calendar)
        #expect(all.map(\.state) == [.given, .given, .due])
        #expect(all.map(\.isUnscheduled) == [false, true, false])
        var stopped = schedule
        stopped.isActive = false
        let stoppedOccurrences = TreatmentScheduling.occurrences(schedule: stopped, logs: logs, in: range, now: now, calendar: calendar)
        #expect(stoppedOccurrences.map(\.state) == [.given, .given])
        #expect(TreatmentScheduling.nextDue(schedule: stopped, logs: logs, now: now, calendar: calendar) == nil)
        let finished = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 1, 8), endDate: Fixture.date(2026, 12, 3))
        let ended = TreatmentScheduling.occurrences(schedule: finished, logs: [], in: range, now: now, calendar: calendar)
        #expect(ended.map(\.state) == [.missed, .missed, .missed])
        #expect(TreatmentScheduling.nextDue(schedule: finished, logs: [], now: now, calendar: calendar) == nil)
    }

    @Test func nextDueForFutureAndOneOffSchedules() throws {
        let future = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2027, 2, 1, 8), minutesOfDay: [480])
        #expect(TreatmentScheduling.nextDue(schedule: future, logs: [], now: now, calendar: calendar)?.scheduledDate == Fixture.date(2027, 2, 1, 8))
        let visit = TreatmentSchedule(kind: .vetVisit, frequency: .once, startDate: Fixture.date(2026, 12, 10, 15), minutesOfDay: [900])
        let overdue = try #require(TreatmentScheduling.nextDue(schedule: visit, logs: [], now: now, calendar: calendar))
        #expect(overdue.state == .due)
        #expect(overdue.daysOverdue == 17)
        let done = [DoseRecord(scheduledDate: Fixture.date(2026, 12, 10, 15), status: .given)]
        #expect(TreatmentScheduling.nextDue(schedule: visit, logs: done, now: now, calendar: calendar) == nil)
    }
}
