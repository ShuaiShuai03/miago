import Foundation

public struct DateWindow: Codable, Hashable, Sendable {
    public var earliest: Date
    public var latest: Date?

    public init(earliest: Date, latest: Date? = nil) {
        self.earliest = earliest
        self.latest = latest
    }

    public func contains(_ date: Date) -> Bool {
        guard date >= earliest else { return false }
        guard let latest else { return true }
        return date <= latest
    }
}

extension Calendar {
    func dayStart(_ date: Date) -> Date {
        startOfDay(for: date)
    }

    func dayCount(from start: Date, to end: Date) -> Int {
        dateComponents([.day], from: startOfDay(for: start), to: startOfDay(for: end)).day ?? 0
    }

    func monthCount(from start: Date, to end: Date) -> Int {
        dateComponents([.month], from: startOfDay(for: start), to: startOfDay(for: end)).month ?? 0
    }

    func adding(days: Int, to date: Date) -> Date {
        self.date(byAdding: .day, value: days, to: date) ?? date.addingTimeInterval(Double(days) * 86_400)
    }

    func adding(_ component: Calendar.Component, _ value: Int, to date: Date) -> Date {
        self.date(byAdding: component, value: value, to: date) ?? date
    }

    func date(onDayOf day: Date, minuteOfDay: Int) -> Date {
        let clamped = min(max(minuteOfDay, 0), 1439)
        var parts = dateComponents([.year, .month, .day], from: day)
        parts.hour = clamped / 60
        parts.minute = clamped % 60
        parts.second = 0
        return date(from: parts) ?? startOfDay(for: day).addingTimeInterval(Double(clamped) * 60)
    }

    func minuteOfDay(_ date: Date) -> Int {
        let parts = dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    func endOfDay(_ date: Date) -> Date {
        adding(days: 1, to: startOfDay(for: date)).addingTimeInterval(-1)
    }
}

enum Recurrence {
    static let iterationLimit = 20_000

    static func periodDays(_ frequency: Frequency) -> Int {
        switch frequency.unit {
        case .once: 0
        case .day: frequency.interval
        case .week: frequency.interval * 7
        case .month: frequency.interval * 31
        case .year: frequency.interval * 366
        }
    }

    static func day(index: Int, frequency: Frequency, anchorDay: Date, calendar: Calendar) -> Date? {
        guard index >= 0 else { return nil }
        switch frequency.unit {
        case .once:
            return index == 0 ? anchorDay : nil
        case .day:
            return calendar.date(byAdding: .day, value: index * frequency.interval, to: anchorDay)
        case .week:
            return calendar.date(byAdding: .day, value: index * frequency.interval * 7, to: anchorDay)
        case .month:
            return calendar.date(byAdding: .month, value: index * frequency.interval, to: anchorDay)
        case .year:
            return calendar.date(byAdding: .year, value: index * frequency.interval, to: anchorDay)
        }
    }

    static func firstIndex(onOrAfter day: Date, frequency: Frequency, anchorDay: Date, calendar: Calendar) -> Int {
        guard day > anchorDay else { return 0 }
        var index: Int
        switch frequency.unit {
        case .once:
            return 0
        case .day:
            index = calendar.dayCount(from: anchorDay, to: day) / frequency.interval
        case .week:
            index = calendar.dayCount(from: anchorDay, to: day) / (frequency.interval * 7)
        case .month:
            index = calendar.monthCount(from: anchorDay, to: day) / frequency.interval
        case .year:
            index = (calendar.dateComponents([.year], from: anchorDay, to: day).year ?? 0) / frequency.interval
        }
        index = max(0, index - 1)
        var steps = 0
        while let candidate = self.day(index: index, frequency: frequency, anchorDay: anchorDay, calendar: calendar), candidate < day, steps < 8 {
            index += 1
            steps += 1
        }
        return index
    }

    static func days(frequency: Frequency, anchorDay: Date, from: Date, through: Date, calendar: Calendar) -> [Date] {
        let anchor = calendar.startOfDay(for: anchorDay)
        let lower = calendar.startOfDay(for: from)
        guard through >= anchor else { return [] }
        var result: [Date] = []
        var index = firstIndex(onOrAfter: lower, frequency: frequency, anchorDay: anchor, calendar: calendar)
        var guardCount = 0
        while guardCount < iterationLimit, let candidate = day(index: index, frequency: frequency, anchorDay: anchor, calendar: calendar) {
            if candidate > through { break }
            if candidate >= lower { result.append(candidate) }
            index += 1
            guardCount += 1
        }
        return result
    }
}
