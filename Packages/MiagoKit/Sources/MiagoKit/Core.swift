import Foundation

public enum Species: String, Codable, CaseIterable, Sendable {
    case cat
    case dog
}

public enum Sex: String, Codable, CaseIterable, Sendable {
    case male
    case female
    case unknown
}

public enum Region: String, Codable, CaseIterable, Sendable {
    case mainlandChina
    case unitedStates
    case europe
    case other
}

public enum Lifestyle: String, Codable, CaseIterable, Sendable {
    case indoors
    case outdoors
    case both
}

public enum SizeClass: String, Codable, CaseIterable, Sendable {
    case toy
    case small
    case medium
    case large
    case giant
}

public enum CoatLength: String, Codable, CaseIterable, Sendable {
    case short
    case long
}

public enum LifeStage: String, Codable, CaseIterable, Sendable {
    case juvenile
    case youngAdult
    case matureAdult
    case senior
}

public struct PetProfile: Codable, Hashable, Sendable {
    public var species: Species
    public var sex: Sex
    public var isNeutered: Bool
    public var birthDate: Date?
    public var weightKg: Double?
    public var region: Region
    public var lifestyle: Lifestyle
    public var sizeClass: SizeClass?
    public var expectedLifespanYears: Double?
    public var breedIsVerified: Bool
    public var coatLength: CoatLength?

    public init(
        species: Species,
        sex: Sex = .unknown,
        isNeutered: Bool = false,
        birthDate: Date? = nil,
        weightKg: Double? = nil,
        region: Region = .other,
        lifestyle: Lifestyle = .indoors,
        sizeClass: SizeClass? = nil,
        expectedLifespanYears: Double? = nil,
        breedIsVerified: Bool = false,
        coatLength: CoatLength? = nil
    ) {
        self.species = species
        self.sex = sex
        self.isNeutered = isNeutered
        self.birthDate = birthDate
        self.weightKg = weightKg
        self.region = region
        self.lifestyle = lifestyle
        self.sizeClass = sizeClass
        self.expectedLifespanYears = expectedLifespanYears
        self.breedIsVerified = breedIsVerified
        self.coatLength = coatLength
    }

    public func ageInDays(at date: Date, calendar: Calendar = .current) -> Int? {
        guard let birthDate else { return nil }
        return calendar.dateComponents([.day], from: calendar.startOfDay(for: birthDate), to: calendar.startOfDay(for: date)).day
    }

    public func ageInYears(at date: Date, calendar: Calendar = .current) -> Double? {
        guard let days = ageInDays(at: date, calendar: calendar) else { return nil }
        return Double(days) / 365.25
    }
}
