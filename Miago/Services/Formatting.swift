import Foundation
import MiagoKit
import SwiftUI

nonisolated enum Fmt {
    static func weight(_ kilograms: Double, unit: WeightUnit) -> String {
        switch unit {
        case .kilograms:
            Measurement(value: kilograms, unit: UnitMass.kilograms)
                .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0...1))))
        case .pounds:
            Measurement(value: kilograms, unit: UnitMass.kilograms).converted(to: .pounds)
                .formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0...1))))
        }
    }

    static func weightValue(_ kilograms: Double, unit: WeightUnit) -> Double {
        unit == .kilograms ? kilograms : kilograms * 2.2046226218
    }

    static func kilograms(fromDisplay value: Double, unit: WeightUnit) -> Double {
        unit == .kilograms ? value : value / 2.2046226218
    }

    static func unitSymbol(_ unit: WeightUnit) -> String {
        unit == .kilograms ? UnitMass.kilograms.symbol : UnitMass.pounds.symbol
    }

    static func kcal(_ value: Double) -> String {
        String(localized: "\(Int(value.rounded())) kcal")
    }

    static func number(_ value: Double, maxFraction: Int = 1) -> String {
        value.formatted(.number.precision(.fractionLength(0...maxFraction)))
    }

    static func percent(_ fraction: Double) -> String {
        fraction.formatted(.percent.precision(.fractionLength(0)))
    }

    static func age(from birthDate: Date, to now: Date = .now, calendar: Calendar = .current) -> String {
        let components = calendar.dateComponents([.year, .month, .weekOfYear, .day], from: birthDate, to: now)
        let formatter = DateComponentsFormatter()
        formatter.unitsStyle = .full
        formatter.maximumUnitCount = 1
        formatter.calendar = calendar
        if let years = components.year, years >= 1 {
            formatter.allowedUnits = [.year]
        } else if let months = components.month, months >= 1 {
            formatter.allowedUnits = [.month]
        } else if let weeks = components.weekOfYear, weeks >= 1 {
            formatter.allowedUnits = [.weekOfMonth]
        } else {
            formatter.allowedUnits = [.day]
        }
        return formatter.string(from: birthDate, to: max(now, birthDate)) ?? ""
    }

    static func day(_ date: Date) -> String {
        let calendar = Calendar.current
        if calendar.isDate(date, equalTo: .now, toGranularity: .year) {
            return date.formatted(.dateTime.day().month(.abbreviated))
        }
        return date.formatted(.dateTime.day().month(.abbreviated).year())
    }

    static func fullDay(_ date: Date) -> String {
        date.formatted(.dateTime.day().month(.abbreviated).year())
    }

    static func time(_ date: Date) -> String {
        date.formatted(.dateTime.hour().minute())
    }

    static func relativeDay(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> String {
        if calendar.isDate(date, inSameDayAs: now) { return String(localized: "Today") }
        if let yesterday = calendar.date(byAdding: .day, value: -1, to: now), calendar.isDate(date, inSameDayAs: yesterday) {
            return String(localized: "Yesterday")
        }
        if let tomorrow = calendar.date(byAdding: .day, value: 1, to: now), calendar.isDate(date, inSameDayAs: tomorrow) {
            return String(localized: "Tomorrow")
        }
        return day(date)
    }

    static func dayAndTime(_ date: Date, now: Date = .now) -> String {
        "\(relativeDay(date, now: now)), \(time(date))"
    }

    static func time(minuteOfDay: Int, calendar: Calendar = .current) -> String {
        let start = calendar.startOfDay(for: .now)
        let date = calendar.date(byAdding: .minute, value: minuteOfDay, to: start) ?? start
        return time(date)
    }

    static func date(on day: Date, minuteOfDay: Int, calendar: Calendar = .current) -> Date {
        calendar.date(byAdding: .minute, value: minuteOfDay, to: calendar.startOfDay(for: day)) ?? day
    }

    static func minuteOfDay(_ date: Date, calendar: Calendar = .current) -> Int {
        let parts = calendar.dateComponents([.hour, .minute], from: date)
        return (parts.hour ?? 0) * 60 + (parts.minute ?? 0)
    }

    static func daysAgo(_ date: Date, now: Date = .now, calendar: Calendar = .current) -> Int {
        calendar.dateComponents([.day], from: calendar.startOfDay(for: date), to: calendar.startOfDay(for: now)).day ?? 0
    }

    static func list(_ items: [String]) -> String {
        items.formatted(.list(type: .and, width: .narrow))
    }
}

extension Species {
    var label: String {
        switch self {
        case .cat: String(localized: "Cat")
        case .dog: String(localized: "Dog")
        }
    }

    var symbol: String {
        switch self {
        case .cat: "cat.fill"
        case .dog: "dog.fill"
        }
    }

    var juvenileLabel: String {
        switch self {
        case .cat: String(localized: "Kitten")
        case .dog: String(localized: "Puppy")
        }
    }
}

extension LifeStage {
    func label(for species: Species) -> String {
        switch self {
        case .juvenile: species.juvenileLabel
        case .youngAdult, .matureAdult: String(localized: "Adult")
        case .senior: String(localized: "Senior")
        }
    }
}

extension Sex {
    var label: String {
        switch self {
        case .male: String(localized: "Male")
        case .female: String(localized: "Female")
        case .unknown: String(localized: "Not sure")
        }
    }
}

extension Region {
    var label: String {
        switch self {
        case .mainlandChina: String(localized: "Mainland China")
        case .unitedStates: String(localized: "United States")
        case .europe: String(localized: "Europe")
        case .other: String(localized: "Other region")
        }
    }

    static var suggested: Region {
        switch Locale.current.region?.identifier {
        case "CN": .mainlandChina
        case "US": .unitedStates
        case "GB", "IE", "FR", "DE", "ES", "IT", "NL", "BE", "PT", "SE", "DK", "FI", "NO", "AT", "CH", "PL", "CZ", "GR": .europe
        default: .other
        }
    }
}

extension Lifestyle {
    var label: String {
        switch self {
        case .indoors: String(localized: "Indoors")
        case .outdoors: String(localized: "Outdoors")
        case .both: String(localized: "Indoors and outdoors")
        }
    }
}

extension RoutineKind {
    var label: String {
        switch self {
        case .brushing: String(localized: "Brushing")
        case .play: String(localized: "Play session")
        case .walk: String(localized: "Walk")
        case .nailTrim: String(localized: "Nail trim")
        case .toothBrushing: String(localized: "Tooth brushing")
        case .litterBox: String(localized: "Litter box")
        case .bathing: String(localized: "Bath")
        case .weighIn: String(localized: "Weigh-in")
        case .seniorCheckIn: String(localized: "Senior check-in")
        case .healthCheck: String(localized: "Health check")
        case .custom: String(localized: "Reminder")
        }
    }

    var symbol: String {
        switch self {
        case .brushing: "comb.fill"
        case .play: "figure.play"
        case .walk: "figure.walk"
        case .nailTrim: "scissors"
        case .toothBrushing: "mouth.fill"
        case .litterBox: "sparkles"
        case .bathing: "shower.fill"
        case .weighIn: "scalemass.fill"
        case .seniorCheckIn: "list.clipboard.fill"
        case .healthCheck: "heart.text.square.fill"
        case .custom: "bell.fill"
        }
    }
}

extension TreatmentKind {
    var label: String {
        switch self {
        case .medicine: String(localized: "Medicine")
        case .parasite: String(localized: "Parasite")
        case .vaccine: String(localized: "Vaccine")
        case .vetVisit: String(localized: "Vet visit")
        }
    }

    var symbol: String {
        switch self {
        case .medicine: "pills.fill"
        case .parasite: "ladybug.fill"
        case .vaccine: "syringe.fill"
        case .vetVisit: "stethoscope"
        }
    }
}

extension Frequency {
    var label: String {
        switch unit {
        case .once:
            return String(localized: "Once")
        case .day:
            if interval == 1 {
                return timesPerDay > 1 ? String(localized: "\(timesPerDay) times a day") : String(localized: "Daily")
            }
            return String(localized: "Every \(interval) days")
        case .week:
            return interval == 1 ? String(localized: "Weekly") : String(localized: "Every \(interval) weeks")
        case .month:
            return interval == 1 ? String(localized: "Monthly") : String(localized: "Every \(interval) months")
        case .year:
            return interval == 1 ? String(localized: "Yearly") : String(localized: "Every \(interval) years")
        }
    }
}

extension DayRating {
    var label: String {
        switch self {
        case .good: String(localized: "Good")
        case .mixed: String(localized: "Mixed")
        case .hard: String(localized: "Hard")
        }
    }

    var color: Color {
        switch self {
        case .good: Tone.ok.foreground
        case .mixed: Tone.caution.foreground
        case .hard: Tone.memorial.foreground
        }
    }
}

extension ReminderCategory {
    var tone: Tone {
        switch self {
        case .medical: .medical
        case .snack: .caution
        case .routine: .accent
        case .checkIn: .accent
        }
    }
}
