import Foundation
@testable import MiagoKit

enum Fixture {
    static let utc: Calendar = calendar("UTC")
    static let newYork: Calendar = calendar("America/New_York")
    static let shanghai: Calendar = calendar("Asia/Shanghai")

    static func calendar(_ zone: String) -> Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: zone)!
        calendar.locale = Locale(identifier: "en_US_POSIX")
        return calendar
    }

    static func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0, in calendar: Calendar = utc) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute))!
    }

    static let now = date(2026, 12, 27, 12, 0)

    static func daysAgo(_ days: Int, hour: Int = 9, minute: Int = 0, from now: Date = now, in calendar: Calendar = utc) -> Date {
        let day = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: now))!
        return calendar.date(byAdding: .minute, value: hour * 60 + minute, to: day)!
    }

    static func hour(_ date: Date, in calendar: Calendar) -> Int {
        calendar.component(.hour, from: date)
    }

    static func ymd(_ date: Date, in calendar: Calendar = utc) -> [Int] {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return [parts.year!, parts.month!, parts.day!]
    }

    static func near(_ value: Double?, _ expected: Double, tolerance: Double = 0.05) -> Bool {
        guard let value else { return false }
        return abs(value - expected) <= tolerance
    }
}
