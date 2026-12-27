import Foundation

public enum PetStatus: String, Codable, CaseIterable, Sendable {
    case preparing
    case active
    case comfortCare
    case remembered
}

public enum BreedSource: String, Codable, CaseIterable, Sendable {
    case photoSuggestion
    case owner
    case unknown
}

public enum TreatmentKind: String, Codable, CaseIterable, Sendable {
    case medicine
    case parasite
    case vaccine
    case vetVisit
}

public enum VaccineType: String, Codable, CaseIterable, Sendable {
    case coreCombination
    case rabies
    case other
}

public enum DoseStatus: String, Codable, CaseIterable, Sendable {
    case given
    case skipped
}

public enum SkipReason: String, Codable, CaseIterable, Sendable {
    case ranOut
    case refused
    case vetAdvised
    case other
}

public enum FrequencyUnit: String, Codable, CaseIterable, Sendable {
    case once
    case day
    case week
    case month
    case year
}

public struct Frequency: Codable, Hashable, Sendable {
    public var unit: FrequencyUnit
    public var interval: Int
    public var timesPerDay: Int

    public init(unit: FrequencyUnit, interval: Int = 1, timesPerDay: Int = 1) {
        self.unit = unit
        self.interval = max(1, interval)
        self.timesPerDay = max(1, timesPerDay)
    }

    public static let once = Frequency(unit: .once)
    public static let daily = Frequency(unit: .day)
    public static let weekly = Frequency(unit: .week)
    public static let monthly = Frequency(unit: .month)
    public static let yearly = Frequency(unit: .year)
}

public enum RoutineKind: String, Codable, CaseIterable, Sendable {
    case brushing
    case play
    case walk
    case nailTrim
    case toothBrushing
    case litterBox
    case bathing
    case weighIn
    case seniorCheckIn
    case healthCheck
    case custom
}

public enum DayRating: String, Codable, CaseIterable, Sendable {
    case good
    case mixed
    case hard
}

public enum IntakeLevel: String, Codable, CaseIterable, Sendable {
    case less
    case normal
    case more
}

public enum RibFeel: String, Codable, CaseIterable, Sendable {
    case easyToFeel
    case needPressure
    case cannotFeel
}

public enum WaistView: String, Codable, CaseIterable, Sendable {
    case clear
    case slight
    case none
}

public enum TummyView: String, Codable, CaseIterable, Sendable {
    case tucked
    case slightTuck
    case levelOrHanging
}

public enum SymptomDuration: String, Codable, CaseIterable, Sendable {
    case today
    case twoToThreeDays
    case longer
}

public enum Urgency: String, Codable, CaseIterable, Sendable, Comparable {
    case monitor
    case sameDay
    case emergency

    private var rank: Int {
        switch self {
        case .monitor: 0
        case .sameDay: 1
        case .emergency: 2
        }
    }

    public static func < (lhs: Urgency, rhs: Urgency) -> Bool {
        lhs.rank < rhs.rank
    }
}

public enum ReminderCategory: String, Codable, CaseIterable, Sendable {
    case medical
    case snack
    case routine
    case checkIn
}
