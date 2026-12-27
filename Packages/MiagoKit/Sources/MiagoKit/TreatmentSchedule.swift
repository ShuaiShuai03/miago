import Foundation

public struct TreatmentSchedule: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var kind: TreatmentKind
    public var frequency: Frequency
    public var startDate: Date
    public var minutesOfDay: [Int]
    public var endDate: Date?
    public var isActive: Bool
    public var isTimeSensitive: Bool
    public var isComfortCare: Bool

    public init(
        id: UUID = UUID(),
        kind: TreatmentKind,
        frequency: Frequency,
        startDate: Date,
        minutesOfDay: [Int] = [480],
        endDate: Date? = nil,
        isActive: Bool = true,
        isTimeSensitive: Bool = true,
        isComfortCare: Bool = false
    ) {
        self.id = id
        self.kind = kind
        self.frequency = frequency
        self.startDate = startDate
        self.minutesOfDay = minutesOfDay
        self.endDate = endDate
        self.isActive = isActive
        self.isTimeSensitive = isTimeSensitive
        self.isComfortCare = isComfortCare
    }
}

public struct DoseRecord: Codable, Hashable, Sendable {
    public var scheduledDate: Date
    public var status: DoseStatus
    public var givenAt: Date?
    public var skipReason: SkipReason?

    public init(scheduledDate: Date, status: DoseStatus, givenAt: Date? = nil, skipReason: SkipReason? = nil) {
        self.scheduledDate = scheduledDate
        self.status = status
        self.givenAt = givenAt
        self.skipReason = skipReason
    }
}

public struct TreatmentCourse: Codable, Hashable, Sendable, Identifiable {
    public var schedule: TreatmentSchedule
    public var logs: [DoseRecord]

    public var id: UUID { schedule.id }

    public init(schedule: TreatmentSchedule, logs: [DoseRecord] = []) {
        self.schedule = schedule
        self.logs = logs
    }
}

public enum DoseState: Codable, Hashable, Sendable {
    case upcoming
    case due
    case given
    case givenLate(daysLate: Int)
    case skipped
    case missed

    public var isGiven: Bool {
        switch self {
        case .given, .givenLate: true
        case .upcoming, .due, .skipped, .missed: false
        }
    }

    public var isResolved: Bool {
        switch self {
        case .given, .givenLate, .skipped, .missed: true
        case .upcoming, .due: false
        }
    }
}

public struct DoseOccurrence: Codable, Hashable, Sendable, Identifiable {
    public var scheduleID: UUID
    public var scheduledDate: Date
    public var state: DoseState
    public var givenAt: Date?
    public var skipReason: SkipReason?
    public var minutesLate: Int?
    public var daysOverdue: Int?
    public var isUnscheduled: Bool

    public var id: String { "\(scheduleID.uuidString).\(Int(scheduledDate.timeIntervalSince1970 / 60))" }

    public init(scheduleID: UUID, scheduledDate: Date, state: DoseState, givenAt: Date? = nil, skipReason: SkipReason? = nil, minutesLate: Int? = nil, daysOverdue: Int? = nil, isUnscheduled: Bool = false) {
        self.scheduleID = scheduleID
        self.scheduledDate = scheduledDate
        self.state = state
        self.givenAt = givenAt
        self.skipReason = skipReason
        self.minutesLate = minutesLate
        self.daysOverdue = daysOverdue
        self.isUnscheduled = isUnscheduled
    }
}

public struct AdherenceSummary: Codable, Hashable, Sendable {
    public var from: Date
    public var to: Date
    public var givenOnTime: Int
    public var givenLate: Int
    public var skipped: Int
    public var skippedOnVetAdvice: Int
    public var missed: Int
    public var pending: Int
    public var counted: Int
    public var onTimeRate: Double?
    public var givenRate: Double?

    public init(from: Date, to: Date, givenOnTime: Int, givenLate: Int, skipped: Int, skippedOnVetAdvice: Int, missed: Int, pending: Int) {
        self.from = from
        self.to = to
        self.givenOnTime = givenOnTime
        self.givenLate = givenLate
        self.skipped = skipped
        self.skippedOnVetAdvice = skippedOnVetAdvice
        self.missed = missed
        self.pending = pending
        self.counted = givenOnTime + givenLate + skipped + missed
        self.onTimeRate = counted > 0 ? Double(givenOnTime) / Double(counted) : nil
        self.givenRate = counted > 0 ? Double(givenOnTime + givenLate) / Double(counted) : nil
    }
}

public enum TreatmentScheduling {
    public static let exactMatchToleranceSeconds = 60.0

    public static func timesOfDay(for schedule: TreatmentSchedule, calendar: Calendar) -> [Int] {
        let valid = Set(schedule.minutesOfDay.filter { (0...1439).contains($0) }).sorted()
        let times = valid.isEmpty ? [calendar.minuteOfDay(schedule.startDate)] : valid
        return schedule.frequency.unit == .once ? Array(times.prefix(1)) : times
    }

    public static func scheduledDates(for schedule: TreatmentSchedule, in interval: DateInterval, calendar: Calendar) -> [Date] {
        let anchor = calendar.startOfDay(for: schedule.startDate)
        var upper = interval.end
        if let endDate = schedule.endDate { upper = min(upper, calendar.endOfDay(endDate)) }
        guard upper >= interval.start, upper >= schedule.startDate else { return [] }
        let times = timesOfDay(for: schedule, calendar: calendar)
        let days = Recurrence.days(frequency: schedule.frequency, anchorDay: anchor, from: calendar.adding(days: -1, to: interval.start), through: upper, calendar: calendar)
        var result: [Date] = []
        for day in days {
            for minute in times {
                let date = calendar.date(onDayOf: day, minuteOfDay: minute)
                if date >= schedule.startDate, date >= interval.start, date <= upper {
                    result.append(date)
                }
            }
        }
        return result
    }

    public static func nextScheduledDate(for schedule: TreatmentSchedule, after date: Date, calendar: Calendar) -> Date? {
        let horizonDays = max(2, Recurrence.periodDays(schedule.frequency) + 2)
        let from = max(date, schedule.startDate.addingTimeInterval(-1))
        let interval = DateInterval(start: from, end: calendar.adding(days: horizonDays, to: from))
        return scheduledDates(for: schedule, in: interval, calendar: calendar).first { $0 > date }
    }

    public static func occurrences(schedule: TreatmentSchedule, logs: [DoseRecord], in interval: DateInterval, now: Date, calendar: Calendar) -> [DoseOccurrence] {
        let scheduled = scheduledDates(for: schedule, in: interval, calendar: calendar)
        var remaining = logs.filter { interval.contains($0.scheduledDate) }.sorted { $0.scheduledDate < $1.scheduledDate }
        var matched: [Date: DoseRecord] = [:]

        for date in scheduled {
            if let index = remaining.firstIndex(where: { abs($0.scheduledDate.timeIntervalSince(date)) < exactMatchToleranceSeconds }) {
                matched[date] = remaining.remove(at: index)
            }
        }
        var byDay: [Date: [Date]] = [:]
        for date in scheduled where matched[date] == nil {
            byDay[calendar.startOfDay(for: date), default: []].append(date)
        }
        for day in byDay.keys.sorted() {
            for date in (byDay[day] ?? []).sorted() {
                if let index = remaining.firstIndex(where: { calendar.isDate($0.scheduledDate, inSameDayAs: day) }) {
                    matched[date] = remaining.remove(at: index)
                }
            }
        }

        var result: [DoseOccurrence] = scheduled.compactMap { date in
            if let log = matched[date] {
                return occurrence(scheduleID: schedule.id, scheduledDate: date, log: log, isUnscheduled: false, calendar: calendar)
            }
            guard schedule.isActive else { return nil }
            return unresolvedOccurrence(schedule: schedule, scheduledDate: date, now: now, calendar: calendar)
        }
        for log in remaining {
            result.append(occurrence(scheduleID: schedule.id, scheduledDate: log.scheduledDate, log: log, isUnscheduled: true, calendar: calendar))
        }
        return result.sorted { $0.scheduledDate < $1.scheduledDate }
    }

    public static func occurrences(course: TreatmentCourse, in interval: DateInterval, now: Date, calendar: Calendar) -> [DoseOccurrence] {
        occurrences(schedule: course.schedule, logs: course.logs, in: interval, now: now, calendar: calendar)
    }

    static func occurrence(scheduleID: UUID, scheduledDate: Date, log: DoseRecord, isUnscheduled: Bool, calendar: Calendar) -> DoseOccurrence {
        switch log.status {
        case .skipped:
            return DoseOccurrence(scheduleID: scheduleID, scheduledDate: scheduledDate, state: .skipped, skipReason: log.skipReason, isUnscheduled: isUnscheduled)
        case .given:
            let givenAt = log.givenAt ?? scheduledDate
            let daysLate = max(0, calendar.dayCount(from: scheduledDate, to: givenAt))
            let minutesLate = max(0, Int(givenAt.timeIntervalSince(scheduledDate) / 60))
            return DoseOccurrence(
                scheduleID: scheduleID,
                scheduledDate: scheduledDate,
                state: daysLate > 0 ? .givenLate(daysLate: daysLate) : .given,
                givenAt: givenAt,
                minutesLate: minutesLate,
                isUnscheduled: isUnscheduled
            )
        }
    }

    static func unresolvedOccurrence(schedule: TreatmentSchedule, scheduledDate: Date, now: Date, calendar: Calendar) -> DoseOccurrence {
        if scheduledDate > now {
            return DoseOccurrence(scheduleID: schedule.id, scheduledDate: scheduledDate, state: .upcoming)
        }
        var closes = nextScheduledDate(for: schedule, after: scheduledDate, calendar: calendar)
        if let endDate = schedule.endDate {
            let courseEnd = calendar.adding(days: 1, to: calendar.startOfDay(for: endDate))
            closes = min(closes ?? courseEnd, courseEnd)
        }
        if let closes, now >= closes {
            return DoseOccurrence(scheduleID: schedule.id, scheduledDate: scheduledDate, state: .missed)
        }
        return DoseOccurrence(scheduleID: schedule.id, scheduledDate: scheduledDate, state: .due, daysOverdue: max(0, calendar.dayCount(from: scheduledDate, to: now)))
    }

    static func lookbackStart(schedule: TreatmentSchedule, count: Int, now: Date, calendar: Calendar) -> Date {
        let period = max(1, Recurrence.periodDays(schedule.frequency))
        let days = (count + 2) * period
        return calendar.adding(days: -days, to: calendar.startOfDay(for: now))
    }

    public static func lastOccurrences(schedule: TreatmentSchedule, logs: [DoseRecord], count: Int = 6, now: Date, calendar: Calendar) -> [DoseOccurrence] {
        guard count > 0 else { return [] }
        let earliestLog = logs.map(\.scheduledDate).min() ?? schedule.startDate
        let firstRelevant = min(schedule.startDate, earliestLog)
        let start = schedule.frequency.unit == .once ? firstRelevant : max(firstRelevant, lookbackStart(schedule: schedule, count: count, now: now, calendar: calendar))
        let endOfToday = calendar.startOfDay(for: calendar.adding(days: 1, to: now)).addingTimeInterval(-1)
        let latestLog = logs.map(\.scheduledDate).max() ?? now
        let end = max(now, endOfToday, latestLog)
        guard start <= end else { return [] }
        let all = occurrences(schedule: schedule, logs: logs, in: DateInterval(start: start, end: end), now: now, calendar: calendar)
            .filter { $0.scheduledDate <= now || $0.state.isResolved || calendar.isDate($0.scheduledDate, inSameDayAs: now) }
        return Array(all.suffix(count))
    }

    public static func nextDue(schedule: TreatmentSchedule, logs: [DoseRecord], now: Date, calendar: Calendar) -> DoseOccurrence? {
        guard schedule.isActive else { return nil }
        let period = max(1, Recurrence.periodDays(schedule.frequency))
        let start = schedule.frequency.unit == .once ? schedule.startDate : max(schedule.startDate, calendar.adding(days: -(period + 1), to: now))
        let end = calendar.adding(days: period + 2, to: now)
        guard start <= end else {
            return scheduledDates(for: schedule, in: DateInterval(start: now, end: max(now, calendar.adding(days: 1, to: schedule.startDate))), calendar: calendar)
                .first
                .map { DoseOccurrence(scheduleID: schedule.id, scheduledDate: $0, state: .upcoming) }
        }
        let all = occurrences(schedule: schedule, logs: logs, in: DateInterval(start: start, end: end), now: now, calendar: calendar)
            .filter { !$0.isUnscheduled }
        if let due = all.last(where: { $0.state == .due }) { return due }
        return all.first { $0.state == .upcoming }
    }

    public static func adherence(schedule: TreatmentSchedule, logs: [DoseRecord], from: Date, to: Date, now: Date, calendar: Calendar) -> AdherenceSummary {
        let end = min(to, now)
        guard from <= end else {
            return AdherenceSummary(from: from, to: to, givenOnTime: 0, givenLate: 0, skipped: 0, skippedOnVetAdvice: 0, missed: 0, pending: 0)
        }
        let all = occurrences(schedule: schedule, logs: logs, in: DateInterval(start: from, end: end), now: now, calendar: calendar)
        var onTime = 0
        var late = 0
        var skipped = 0
        var excused = 0
        var missed = 0
        var pending = 0
        for item in all {
            switch item.state {
            case .given: onTime += 1
            case .givenLate: late += 1
            case .skipped:
                if item.skipReason == .vetAdvised { excused += 1 } else { skipped += 1 }
            case .missed: missed += 1
            case .due, .upcoming: pending += 1
            }
        }
        return AdherenceSummary(from: from, to: to, givenOnTime: onTime, givenLate: late, skipped: skipped, skippedOnVetAdvice: excused, missed: missed, pending: pending)
    }

    public static func adherence(course: TreatmentCourse, lastDays: Int, now: Date, calendar: Calendar) -> AdherenceSummary {
        let from = calendar.adding(days: -max(1, lastDays), to: calendar.startOfDay(for: now))
        return adherence(schedule: course.schedule, logs: course.logs, from: from, to: now, now: now, calendar: calendar)
    }

    public static func lastGivenDate(logs: [DoseRecord]) -> Date? {
        logs.filter { $0.status == .given }.map { $0.givenAt ?? $0.scheduledDate }.max()
    }

    public static func daysSinceLastGiven(logs: [DoseRecord], now: Date, calendar: Calendar) -> Int? {
        lastGivenDate(logs: logs).map { max(0, calendar.dayCount(from: $0, to: now)) }
    }
}
