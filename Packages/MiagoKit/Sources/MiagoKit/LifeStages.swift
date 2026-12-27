import Foundation

public enum LifeSubStage: String, Codable, CaseIterable, Sendable {
    case kitten
    case puppy
    case youngAdult
    case matureAdult
    case senior
}

public enum SeniorThresholdBasis: Codable, Hashable, Sendable {
    case catOlderThanYears(Int)
    case shareOfExpectedLifespan(expectedYears: Double, seniorShare: Double)
    case unknown
}

public struct LifeStageBand: Codable, Hashable, Sendable, Identifiable {
    public var species: Species
    public var stage: LifeStage
    public var subStage: LifeSubStage
    public var startsAtMonthsLow: Int?
    public var startsAtMonthsHigh: Int?
    public var startsAtShareOfLifespan: Double?
    public var isBoundaryInterpreted: Bool
    public var reference: ReferenceID

    public var id: String { "\(species.rawValue).\(subStage.rawValue)" }

    public init(species: Species, stage: LifeStage, subStage: LifeSubStage, startsAtMonthsLow: Int?, startsAtMonthsHigh: Int?, startsAtShareOfLifespan: Double? = nil, isBoundaryInterpreted: Bool, reference: ReferenceID) {
        self.species = species
        self.stage = stage
        self.subStage = subStage
        self.startsAtMonthsLow = startsAtMonthsLow
        self.startsAtMonthsHigh = startsAtMonthsHigh
        self.startsAtShareOfLifespan = startsAtShareOfLifespan
        self.isBoundaryInterpreted = isBoundaryInterpreted
        self.reference = reference
    }
}

public struct LifeStageResult: Codable, Hashable, Sendable {
    public var species: Species
    public var stage: LifeStage
    public var subStage: LifeSubStage
    public var ageDays: Int
    public var ageMonths: Int
    public var ageYears: Double
    public var isInTransitionWindow: Bool
    public var seniorThresholdUnknown: Bool
    public var seniorBasis: SeniorThresholdBasis
    public var seniorStartsAtYears: Double?
    public var seniorStartDate: Date?
    public var nextStage: LifeStage?
    public var nextStageDate: Date?
    public var breedDataUsed: Bool
    public var references: [ReferenceID]

    public init(
        species: Species,
        stage: LifeStage,
        subStage: LifeSubStage,
        ageDays: Int,
        ageMonths: Int,
        ageYears: Double,
        isInTransitionWindow: Bool,
        seniorThresholdUnknown: Bool,
        seniorBasis: SeniorThresholdBasis,
        seniorStartsAtYears: Double?,
        seniorStartDate: Date?,
        nextStage: LifeStage?,
        nextStageDate: Date?,
        breedDataUsed: Bool,
        references: [ReferenceID]
    ) {
        self.species = species
        self.stage = stage
        self.subStage = subStage
        self.ageDays = ageDays
        self.ageMonths = ageMonths
        self.ageYears = ageYears
        self.isInTransitionWindow = isInTransitionWindow
        self.seniorThresholdUnknown = seniorThresholdUnknown
        self.seniorBasis = seniorBasis
        self.seniorStartsAtYears = seniorStartsAtYears
        self.seniorStartDate = seniorStartDate
        self.nextStage = nextStage
        self.nextStageDate = nextStageDate
        self.breedDataUsed = breedDataUsed
        self.references = references
    }
}

public struct WellnessExamGuidance: Codable, Hashable, Sendable {
    public var species: Species
    public var stage: LifeStage
    public var everyMonthsLow: Int?
    public var everyMonthsHigh: Int?
    public var followsVaccineSeries: Bool
    public var reference: ReferenceID

    public init(species: Species, stage: LifeStage, everyMonthsLow: Int?, everyMonthsHigh: Int?, followsVaccineSeries: Bool, reference: ReferenceID) {
        self.species = species
        self.stage = stage
        self.everyMonthsLow = everyMonthsLow
        self.everyMonthsHigh = everyMonthsHigh
        self.followsVaccineSeries = followsVaccineSeries
        self.reference = reference
    }
}

public enum JourneyStep: String, Codable, CaseIterable, Sendable {
    case preparing
    case welcomeHome
    case juvenile
    case adult
    case senior
    case comfortCare
    case remembrance
}

public enum JourneyStepState: String, Codable, CaseIterable, Sendable {
    case done
    case now
    case upcoming
}

public struct JourneyStepStatus: Codable, Hashable, Sendable, Identifiable {
    public var step: JourneyStep
    public var state: JourneyStepState
    public var startDate: Date?

    public var id: JourneyStep { step }

    public init(step: JourneyStep, state: JourneyStepState, startDate: Date? = nil) {
        self.step = step
        self.state = state
        self.startDate = startDate
    }
}

public struct Journey: Codable, Hashable, Sendable {
    public var steps: [JourneyStepStatus]
    public var current: JourneyStep?
    public var lifeStage: LifeStageResult?
    public var needsBirthDate: Bool
    public var seniorThresholdUnknown: Bool
    public var welcomeDayNumber: Int?
    public var welcomeDaysTotal: Int

    public init(steps: [JourneyStepStatus], current: JourneyStep?, lifeStage: LifeStageResult?, needsBirthDate: Bool, seniorThresholdUnknown: Bool, welcomeDayNumber: Int?, welcomeDaysTotal: Int) {
        self.steps = steps
        self.current = current
        self.lifeStage = lifeStage
        self.needsBirthDate = needsBirthDate
        self.seniorThresholdUnknown = seniorThresholdUnknown
        self.welcomeDayNumber = welcomeDayNumber
        self.welcomeDaysTotal = welcomeDaysTotal
    }

    public func state(of step: JourneyStep) -> JourneyStepState? {
        steps.first { $0.step == step }?.state
    }
}

public enum LifeStages {
    public static let catKittenEndsMonths = 12
    public static let catMatureStartsMonths = 84
    public static let catSeniorAfterYears = 10
    public static let dogPuppyEndsMonthsLow = 6
    public static let dogPuppyEndsMonthsHigh = 9
    public static let dogMatureStartsMonthsLow = 36
    public static let dogMatureStartsMonthsHigh = 48
    public static let dogSeniorShareOfLifespan = 0.75
    public static let welcomeHomeDays = 30

    public static let bands: [LifeStageBand] = [
        LifeStageBand(species: .cat, stage: .juvenile, subStage: .kitten, startsAtMonthsLow: 0, startsAtMonthsHigh: 0, isBoundaryInterpreted: false, reference: .aahaAafp2021FelineLifeStage),
        LifeStageBand(species: .cat, stage: .youngAdult, subStage: .youngAdult, startsAtMonthsLow: catKittenEndsMonths, startsAtMonthsHigh: catKittenEndsMonths, isBoundaryInterpreted: false, reference: .aahaAafp2021FelineLifeStage),
        LifeStageBand(species: .cat, stage: .matureAdult, subStage: .matureAdult, startsAtMonthsLow: catMatureStartsMonths, startsAtMonthsHigh: catMatureStartsMonths, isBoundaryInterpreted: true, reference: .aahaAafp2021FelineLifeStage),
        LifeStageBand(species: .cat, stage: .senior, subStage: .senior, startsAtMonthsLow: catSeniorAfterYears * 12, startsAtMonthsHigh: catSeniorAfterYears * 12, isBoundaryInterpreted: true, reference: .aahaAafp2021FelineLifeStage),
        LifeStageBand(species: .dog, stage: .juvenile, subStage: .puppy, startsAtMonthsLow: 0, startsAtMonthsHigh: 0, isBoundaryInterpreted: false, reference: .aaha2019CanineLifeStage),
        LifeStageBand(species: .dog, stage: .youngAdult, subStage: .youngAdult, startsAtMonthsLow: dogPuppyEndsMonthsLow, startsAtMonthsHigh: dogPuppyEndsMonthsHigh, isBoundaryInterpreted: true, reference: .aaha2019CanineLifeStage),
        LifeStageBand(species: .dog, stage: .matureAdult, subStage: .matureAdult, startsAtMonthsLow: dogMatureStartsMonthsLow, startsAtMonthsHigh: dogMatureStartsMonthsHigh, isBoundaryInterpreted: true, reference: .aaha2019CanineLifeStage),
        LifeStageBand(species: .dog, stage: .senior, subStage: .senior, startsAtMonthsLow: nil, startsAtMonthsHigh: nil, startsAtShareOfLifespan: dogSeniorShareOfLifespan, isBoundaryInterpreted: false, reference: .aaha2019CanineLifeStage)
    ]

    public static func trustedLifespanYears(for profile: PetProfile) -> Double? {
        guard profile.breedIsVerified, let years = profile.expectedLifespanYears, years.isFinite, years > 0 else { return nil }
        return years
    }

    public static func seniorStartsAtYears(for profile: PetProfile) -> Double? {
        switch profile.species {
        case .cat:
            Double(catSeniorAfterYears)
        case .dog:
            trustedLifespanYears(for: profile).map { $0 * dogSeniorShareOfLifespan }
        }
    }

    public static func stage(for profile: PetProfile, at date: Date, calendar: Calendar) -> LifeStageResult? {
        guard let birthDate = profile.birthDate else { return nil }
        let birth = calendar.startOfDay(for: birthDate)
        let day = calendar.startOfDay(for: date)
        guard day >= birth else { return nil }
        let ageDays = calendar.dayCount(from: birth, to: day)
        let ageMonths = calendar.monthCount(from: birth, to: day)
        let ageYears = Double(ageDays) / 365.25
        switch profile.species {
        case .cat:
            return catStage(birth: birth, day: day, ageDays: ageDays, ageMonths: ageMonths, ageYears: ageYears, calendar: calendar)
        case .dog:
            return dogStage(profile: profile, birth: birth, day: day, ageDays: ageDays, ageMonths: ageMonths, ageYears: ageYears, calendar: calendar)
        }
    }

    private static func catStage(birth: Date, day: Date, ageDays: Int, ageMonths: Int, ageYears: Double, calendar: Calendar) -> LifeStageResult {
        let kittenEnd = calendar.adding(.month, catKittenEndsMonths, to: birth)
        let matureStart = calendar.adding(.month, catMatureStartsMonths, to: birth)
        let tenthBirthday = calendar.adding(.year, catSeniorAfterYears, to: birth)
        let seniorStart = calendar.adding(days: 1, to: tenthBirthday)
        let stage: LifeStage
        let subStage: LifeSubStage
        let next: (LifeStage, Date)?
        if day < kittenEnd {
            stage = .juvenile
            subStage = .kitten
            next = (.youngAdult, kittenEnd)
        } else if day < matureStart {
            stage = .youngAdult
            subStage = .youngAdult
            next = (.matureAdult, matureStart)
        } else if day < seniorStart {
            stage = .matureAdult
            subStage = .matureAdult
            next = (.senior, seniorStart)
        } else {
            stage = .senior
            subStage = .senior
            next = nil
        }
        return LifeStageResult(
            species: .cat,
            stage: stage,
            subStage: subStage,
            ageDays: ageDays,
            ageMonths: ageMonths,
            ageYears: ageYears,
            isInTransitionWindow: false,
            seniorThresholdUnknown: false,
            seniorBasis: .catOlderThanYears(catSeniorAfterYears),
            seniorStartsAtYears: Double(catSeniorAfterYears),
            seniorStartDate: seniorStart,
            nextStage: next?.0,
            nextStageDate: next?.1,
            breedDataUsed: false,
            references: [.aahaAafp2021FelineLifeStage]
        )
    }

    private static func dogStage(profile: PetProfile, birth: Date, day: Date, ageDays: Int, ageMonths: Int, ageYears: Double, calendar: Calendar) -> LifeStageResult {
        let puppyEnd = calendar.adding(.month, dogPuppyEndsMonthsHigh, to: birth)
        let matureStart = calendar.adding(.month, dogMatureStartsMonthsHigh, to: birth)
        let lifespan = trustedLifespanYears(for: profile)
        let seniorYears = lifespan.map { $0 * dogSeniorShareOfLifespan }
        let seniorStart = seniorYears.map { calendar.adding(days: Int(($0 * 365.25).rounded()), to: birth) }
        let stage: LifeStage
        let subStage: LifeSubStage
        var next: (LifeStage, Date)?
        if day < puppyEnd {
            stage = .juvenile
            subStage = .puppy
            next = (.youngAdult, puppyEnd)
        } else if let seniorStart, day >= seniorStart {
            stage = .senior
            subStage = .senior
            next = nil
        } else if day < matureStart {
            stage = .youngAdult
            subStage = .youngAdult
            next = (.matureAdult, matureStart)
            if let seniorStart, seniorStart < matureStart { next = (.senior, seniorStart) }
        } else {
            stage = .matureAdult
            subStage = .matureAdult
            next = seniorStart.map { (.senior, $0) }
        }
        let inPuppyWindow = ageMonths >= dogPuppyEndsMonthsLow && ageMonths < dogPuppyEndsMonthsHigh
        let inMatureWindow = ageMonths >= dogMatureStartsMonthsLow && ageMonths < dogMatureStartsMonthsHigh
        var references: [ReferenceID] = [.aaha2019CanineLifeStage]
        if lifespan != nil { references.append(.mcmillan2024) }
        return LifeStageResult(
            species: .dog,
            stage: stage,
            subStage: subStage,
            ageDays: ageDays,
            ageMonths: ageMonths,
            ageYears: ageYears,
            isInTransitionWindow: stage != .senior && (inPuppyWindow || inMatureWindow),
            seniorThresholdUnknown: seniorYears == nil,
            seniorBasis: lifespan.map { .shareOfExpectedLifespan(expectedYears: $0, seniorShare: dogSeniorShareOfLifespan) } ?? .unknown,
            seniorStartsAtYears: seniorYears,
            seniorStartDate: seniorStart,
            nextStage: next?.0,
            nextStageDate: next?.1,
            breedDataUsed: lifespan != nil,
            references: references
        )
    }

    public static func wellnessExam(species: Species, stage: LifeStage) -> WellnessExamGuidance {
        switch (species, stage) {
        case (.dog, .juvenile):
            WellnessExamGuidance(species: species, stage: stage, everyMonthsLow: nil, everyMonthsHigh: nil, followsVaccineSeries: true, reference: .aaha2019CanineLifeStage)
        case (.dog, .youngAdult), (.dog, .matureAdult):
            WellnessExamGuidance(species: species, stage: stage, everyMonthsLow: 6, everyMonthsHigh: 12, followsVaccineSeries: false, reference: .aaha2019CanineLifeStage)
        case (.dog, .senior):
            WellnessExamGuidance(species: species, stage: stage, everyMonthsLow: nil, everyMonthsHigh: 6, followsVaccineSeries: false, reference: .aaha2019CanineLifeStage)
        case (.cat, .juvenile):
            WellnessExamGuidance(species: species, stage: stage, everyMonthsLow: nil, everyMonthsHigh: 12, followsVaccineSeries: true, reference: .aahaAafp2021FelineLifeStage)
        case (.cat, .youngAdult), (.cat, .matureAdult):
            WellnessExamGuidance(species: species, stage: stage, everyMonthsLow: nil, everyMonthsHigh: 12, followsVaccineSeries: false, reference: .aahaAafp2021FelineLifeStage)
        case (.cat, .senior):
            WellnessExamGuidance(species: species, stage: stage, everyMonthsLow: nil, everyMonthsHigh: 6, followsVaccineSeries: false, reference: .aahaAafp2021FelineLifeStage)
        }
    }

    public static func journey(profile: PetProfile, status: PetStatus, homeDate: Date?, welcomeFinished: Bool, now: Date, calendar: Calendar) -> Journey {
        let stage = stage(for: profile, at: now, calendar: calendar)
        let lifeStep: JourneyStep? = stage.map { result in
            switch result.stage {
            case .juvenile: .juvenile
            case .youngAdult, .matureAdult: .adult
            case .senior: .senior
            }
        }
        var welcomeDay: Int?
        if status == .active, !welcomeFinished, let homeDate {
            let days = calendar.dayCount(from: homeDate, to: now)
            if days >= 0, days < welcomeHomeDays { welcomeDay = days + 1 }
        }
        let current: JourneyStep?
        switch status {
        case .preparing: current = .preparing
        case .comfortCare: current = .comfortCare
        case .remembered: current = .remembrance
        case .active: current = welcomeDay != nil ? .welcomeHome : lifeStep
        }
        let order = JourneyStep.allCases
        let lifeSteps: [JourneyStep] = [.juvenile, .adult, .senior]
        let steps = order.map { step -> JourneyStepStatus in
            let state: JourneyStepState
            if step == current {
                state = .now
            } else if let current, let currentIndex = order.firstIndex(of: current), let index = order.firstIndex(of: step) {
                if current == .welcomeHome, lifeSteps.contains(step), let lifeStep, let lifeIndex = order.firstIndex(of: lifeStep) {
                    state = index < lifeIndex ? .done : .upcoming
                } else {
                    state = index < currentIndex ? .done : .upcoming
                }
            } else {
                state = (step == .preparing || step == .welcomeHome) ? .done : .upcoming
            }
            return JourneyStepStatus(step: step, state: state, startDate: startDate(of: step, profile: profile, stage: stage, homeDate: homeDate, calendar: calendar))
        }
        return Journey(
            steps: steps,
            current: current,
            lifeStage: stage,
            needsBirthDate: profile.birthDate == nil,
            seniorThresholdUnknown: stage?.seniorThresholdUnknown ?? (profile.species == .dog),
            welcomeDayNumber: welcomeDay,
            welcomeDaysTotal: welcomeHomeDays
        )
    }

    private static func startDate(of step: JourneyStep, profile: PetProfile, stage: LifeStageResult?, homeDate: Date?, calendar: Calendar) -> Date? {
        guard let birthDate = profile.birthDate else { return step == .welcomeHome ? homeDate : nil }
        let birth = calendar.startOfDay(for: birthDate)
        switch step {
        case .welcomeHome:
            return homeDate
        case .juvenile:
            return birth
        case .adult:
            let months = profile.species == .cat ? catKittenEndsMonths : dogPuppyEndsMonthsHigh
            return calendar.adding(.month, months, to: birth)
        case .senior:
            return stage?.seniorStartDate
        case .preparing, .comfortCare, .remembrance:
            return nil
        }
    }
}
