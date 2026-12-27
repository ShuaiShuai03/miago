import Foundation

public enum ParasiteSource: String, Codable, CaseIterable, Sendable {
    case esccap
    case capc
    case troccap
}

public enum ParasiteTarget: String, Codable, CaseIterable, Sendable {
    case intestinalWorms
    case tapeworms
    case heartworm
    case fleas
    case ticks
    case broadSpectrum
}

public enum ParasiteAgeGroup: String, Codable, CaseIterable, Sendable {
    case juvenile
    case adult
}

public enum ParasiteSchedule: Codable, Hashable, Sendable {
    case everyWeeks(Int)
    case monthly
    case timesPerYear(low: Int, high: Int)
    case atLeastTimesPerYear(Int)
    case regularlyWithoutStatedInterval
    case accordingToProductLabel
    case yearRound
    case yearRoundMayBeNeeded
    case monthlyThroughMosquitoSeason(plusDaysAfter: Int)
    case throughTickActivePeriod
}

public enum ParasiteCondition: String, Codable, CaseIterable, Sendable {
    case always
    case indoorOnly
    case outdoorAccess
    case outdoorAccessEatsSlugsSnailsOrGrass
    case outdoorAccessHuntsOrEatsRawMeat
    case freeRoaming
    case riskContinues
    case riskUnknown
    case whereHeartwormIsEndemic
    case whenYearRoundControlIsNotKept
    case outdoorOrContaminatedSetting
}

public enum ParasiteEndPoint: Codable, Hashable, Sendable {
    case ageInWeeks(Int)
    case ageInMonths(Int)
    case twoWeeksAfterWeaning
    case regularControlBegins
}

public struct ParasiteFact: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var source: ParasiteSource
    public var species: Species
    public var ageGroup: ParasiteAgeGroup
    public var target: ParasiteTarget
    public var schedule: ParasiteSchedule
    public var startsAtWeeks: Int?
    public var endsAt: ParasiteEndPoint?
    public var condition: ParasiteCondition
    public var needsReviewBeforeUse: Bool
    public var followsProductLabel: Bool
    public var reference: ReferenceID

    public init(
        id: String,
        source: ParasiteSource,
        species: Species,
        ageGroup: ParasiteAgeGroup,
        target: ParasiteTarget,
        schedule: ParasiteSchedule,
        startsAtWeeks: Int? = nil,
        endsAt: ParasiteEndPoint? = nil,
        condition: ParasiteCondition = .always,
        needsReviewBeforeUse: Bool = false,
        reference: ReferenceID
    ) {
        self.id = id
        self.source = source
        self.species = species
        self.ageGroup = ageGroup
        self.target = target
        self.schedule = schedule
        self.startsAtWeeks = startsAtWeeks
        self.endsAt = endsAt
        self.condition = condition
        self.needsReviewBeforeUse = needsReviewBeforeUse
        self.followsProductLabel = true
        self.reference = reference
    }
}

public enum ParasiteRecommendation: String, Codable, CaseIterable, Sendable {
    case discussRegionalGuidanceWithVet
    case askVet
}

public struct ParasiteGuidanceResult: Codable, Hashable, Sendable {
    public var regionalSource: ParasiteSource?
    public var regionalSourceIsApproximateFit: Bool
    public var ageGroup: ParasiteAgeGroup
    public var ageWasKnown: Bool
    public var facts: [ParasiteFact]
    public var otherSourceFacts: [ParasiteFact]
    public var recommendation: ParasiteRecommendation
    public var sourcesDisagree: Bool
    public var references: [ReferenceID]

    public init(regionalSource: ParasiteSource?, regionalSourceIsApproximateFit: Bool, ageGroup: ParasiteAgeGroup, ageWasKnown: Bool, facts: [ParasiteFact], otherSourceFacts: [ParasiteFact], recommendation: ParasiteRecommendation, sourcesDisagree: Bool, references: [ReferenceID]) {
        self.regionalSource = regionalSource
        self.regionalSourceIsApproximateFit = regionalSourceIsApproximateFit
        self.ageGroup = ageGroup
        self.ageWasKnown = ageWasKnown
        self.facts = facts
        self.otherSourceFacts = otherSourceFacts
        self.recommendation = recommendation
        self.sourcesDisagree = sourcesDisagree
        self.references = references
    }
}

public enum ParasiteGuidance {
    public static let juvenileUntilMonths = 6

    public static let allFacts: [ParasiteFact] = [
        ParasiteFact(id: "esccap.dog.juvenile.worms.fortnightly", source: .esccap, species: .dog, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 2, endsAt: .twoWeeksAfterWeaning, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.juvenile.worms.monthly", source: .esccap, species: .dog, ageGroup: .juvenile, target: .intestinalWorms, schedule: .monthly, endsAt: .ageInMonths(6), condition: .riskContinues, reference: .esccapGL1),
        ParasiteFact(id: "esccap.cat.juvenile.worms.fortnightly", source: .esccap, species: .cat, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 3, endsAt: .twoWeeksAfterWeaning, reference: .esccapGL1),
        ParasiteFact(id: "esccap.cat.juvenile.worms.monthly", source: .esccap, species: .cat, ageGroup: .juvenile, target: .intestinalWorms, schedule: .monthly, endsAt: .ageInMonths(6), condition: .riskContinues, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.adult.worms.groupA", source: .esccap, species: .dog, ageGroup: .adult, target: .intestinalWorms, schedule: .timesPerYear(low: 1, high: 2), condition: .indoorOnly, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.adult.worms.groupB", source: .esccap, species: .dog, ageGroup: .adult, target: .intestinalWorms, schedule: .timesPerYear(low: 4, high: 4), condition: .outdoorAccess, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.adult.worms.groupC", source: .esccap, species: .dog, ageGroup: .adult, target: .intestinalWorms, schedule: .timesPerYear(low: 4, high: 12), condition: .outdoorAccessEatsSlugsSnailsOrGrass, needsReviewBeforeUse: true, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.adult.tapeworms.groupC", source: .esccap, species: .dog, ageGroup: .adult, target: .tapeworms, schedule: .timesPerYear(low: 4, high: 12), condition: .outdoorAccessEatsSlugsSnailsOrGrass, needsReviewBeforeUse: true, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.adult.worms.groupD", source: .esccap, species: .dog, ageGroup: .adult, target: .intestinalWorms, schedule: .timesPerYear(low: 4, high: 12), condition: .outdoorAccessHuntsOrEatsRawMeat, needsReviewBeforeUse: true, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.adult.tapeworms.groupD", source: .esccap, species: .dog, ageGroup: .adult, target: .tapeworms, schedule: .timesPerYear(low: 12, high: 12), condition: .outdoorAccessHuntsOrEatsRawMeat, needsReviewBeforeUse: true, reference: .esccapGL1),
        ParasiteFact(id: "esccap.cat.adult.worms.groupA", source: .esccap, species: .cat, ageGroup: .adult, target: .intestinalWorms, schedule: .timesPerYear(low: 1, high: 2), condition: .indoorOnly, reference: .esccapGL1),
        ParasiteFact(id: "esccap.cat.adult.worms.groupB", source: .esccap, species: .cat, ageGroup: .adult, target: .intestinalWorms, schedule: .timesPerYear(low: 4, high: 12), condition: .freeRoaming, reference: .esccapGL1),
        ParasiteFact(id: "esccap.cat.adult.tapeworms.groupB", source: .esccap, species: .cat, ageGroup: .adult, target: .tapeworms, schedule: .timesPerYear(low: 4, high: 12), condition: .freeRoaming, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.adult.worms.unknownRisk", source: .esccap, species: .dog, ageGroup: .adult, target: .intestinalWorms, schedule: .atLeastTimesPerYear(4), condition: .riskUnknown, reference: .esccapGL1),
        ParasiteFact(id: "esccap.cat.adult.worms.unknownRisk", source: .esccap, species: .cat, ageGroup: .adult, target: .intestinalWorms, schedule: .atLeastTimesPerYear(4), condition: .riskUnknown, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.heartworm", source: .esccap, species: .dog, ageGroup: .adult, target: .heartworm, schedule: .monthlyThroughMosquitoSeason(plusDaysAfter: 30), condition: .whereHeartwormIsEndemic, reference: .esccapGL1),
        ParasiteFact(id: "esccap.cat.heartworm", source: .esccap, species: .cat, ageGroup: .adult, target: .heartworm, schedule: .monthlyThroughMosquitoSeason(plusDaysAfter: 30), condition: .whereHeartwormIsEndemic, reference: .esccapGL1),
        ParasiteFact(id: "esccap.dog.fleas", source: .esccap, species: .dog, ageGroup: .adult, target: .fleas, schedule: .yearRoundMayBeNeeded, reference: .esccapGL3),
        ParasiteFact(id: "esccap.cat.fleas", source: .esccap, species: .cat, ageGroup: .adult, target: .fleas, schedule: .yearRoundMayBeNeeded, reference: .esccapGL3),
        ParasiteFact(id: "esccap.dog.ticks", source: .esccap, species: .dog, ageGroup: .adult, target: .ticks, schedule: .throughTickActivePeriod, reference: .esccapGL3),
        ParasiteFact(id: "esccap.cat.ticks", source: .esccap, species: .cat, ageGroup: .adult, target: .ticks, schedule: .throughTickActivePeriod, reference: .esccapGL3),

        ParasiteFact(id: "capc.dog.juvenile.worms.fortnightly", source: .capc, species: .dog, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 2, endsAt: .regularControlBegins, reference: .capc),
        ParasiteFact(id: "capc.cat.juvenile.worms.fortnightly", source: .capc, species: .cat, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 2, endsAt: .regularControlBegins, reference: .capc),
        ParasiteFact(id: "capc.dog.juvenile.worms.fallbackFortnightly", source: .capc, species: .dog, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 2, endsAt: .ageInMonths(2), condition: .whenYearRoundControlIsNotKept, reference: .capc),
        ParasiteFact(id: "capc.cat.juvenile.worms.fallbackFortnightly", source: .capc, species: .cat, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 2, endsAt: .ageInMonths(2), condition: .whenYearRoundControlIsNotKept, reference: .capc),
        ParasiteFact(id: "capc.dog.juvenile.worms.fallbackMonthly", source: .capc, species: .dog, ageGroup: .juvenile, target: .intestinalWorms, schedule: .monthly, endsAt: .ageInMonths(6), condition: .whenYearRoundControlIsNotKept, reference: .capc),
        ParasiteFact(id: "capc.cat.juvenile.worms.fallbackMonthly", source: .capc, species: .cat, ageGroup: .juvenile, target: .intestinalWorms, schedule: .monthly, endsAt: .ageInMonths(6), condition: .whenYearRoundControlIsNotKept, reference: .capc),
        ParasiteFact(id: "capc.dog.adult.broadSpectrum", source: .capc, species: .dog, ageGroup: .adult, target: .broadSpectrum, schedule: .yearRound, reference: .capc),
        ParasiteFact(id: "capc.cat.adult.broadSpectrum", source: .capc, species: .cat, ageGroup: .adult, target: .broadSpectrum, schedule: .yearRound, reference: .capc),
        ParasiteFact(id: "capc.dog.adult.worms.fallback", source: .capc, species: .dog, ageGroup: .adult, target: .intestinalWorms, schedule: .timesPerYear(low: 4, high: 4), condition: .whenYearRoundControlIsNotKept, reference: .capc),
        ParasiteFact(id: "capc.cat.adult.worms.fallback", source: .capc, species: .cat, ageGroup: .adult, target: .intestinalWorms, schedule: .timesPerYear(low: 4, high: 4), condition: .whenYearRoundControlIsNotKept, reference: .capc),

        ParasiteFact(id: "troccap.dog.juvenile.worms.fortnightly", source: .troccap, species: .dog, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 2, endsAt: .ageInWeeks(8), reference: .troccapCanine),
        ParasiteFact(id: "troccap.dog.juvenile.worms.monthly", source: .troccap, species: .dog, ageGroup: .juvenile, target: .intestinalWorms, schedule: .monthly, startsAtWeeks: 8, reference: .troccapCanine),
        ParasiteFact(id: "troccap.dog.adult.worms.monthly", source: .troccap, species: .dog, ageGroup: .adult, target: .intestinalWorms, schedule: .monthly, reference: .troccapCanine),
        ParasiteFact(id: "troccap.dog.heartworm", source: .troccap, species: .dog, ageGroup: .juvenile, target: .heartworm, schedule: .accordingToProductLabel, startsAtWeeks: 6, reference: .troccapCanine),
        ParasiteFact(id: "troccap.cat.juvenile.worms.fortnightly", source: .troccap, species: .cat, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 3, endsAt: .ageInWeeks(10), reference: .troccapFeline),
        ParasiteFact(id: "troccap.cat.juvenile.worms.fortnightlyOutdoor", source: .troccap, species: .cat, ageGroup: .juvenile, target: .intestinalWorms, schedule: .everyWeeks(2), startsAtWeeks: 2, endsAt: .ageInWeeks(10), condition: .outdoorOrContaminatedSetting, reference: .troccapFeline),
        ParasiteFact(id: "troccap.cat.adult.worms.regular", source: .troccap, species: .cat, ageGroup: .adult, target: .intestinalWorms, schedule: .regularlyWithoutStatedInterval, condition: .indoorOnly, reference: .troccapFeline),
        ParasiteFact(id: "troccap.cat.adult.worms.monthly", source: .troccap, species: .cat, ageGroup: .adult, target: .intestinalWorms, schedule: .monthly, condition: .outdoorAccess, reference: .troccapFeline),
        ParasiteFact(id: "troccap.cat.heartworm", source: .troccap, species: .cat, ageGroup: .adult, target: .heartworm, schedule: .monthly, condition: .whereHeartwormIsEndemic, reference: .troccapFeline)
    ]

    public static func regionalSource(for region: Region) -> ParasiteSource? {
        switch region {
        case .europe: .esccap
        case .unitedStates: .capc
        case .mainlandChina: .troccap
        case .other: nil
        }
    }

    public static func regionalSourceIsApproximateFit(for region: Region) -> Bool {
        region == .mainlandChina
    }

    static func applies(_ fact: ParasiteFact, to profile: PetProfile, ageGroup: ParasiteAgeGroup) -> Bool {
        guard fact.species == profile.species else { return false }
        let ageIndependent = fact.target == .heartworm || fact.target == .fleas || fact.target == .ticks
        guard ageIndependent || fact.ageGroup == ageGroup else { return false }
        switch fact.condition {
        case .indoorOnly:
            return profile.lifestyle == .indoors
        case .outdoorAccess, .outdoorAccessEatsSlugsSnailsOrGrass, .outdoorAccessHuntsOrEatsRawMeat, .freeRoaming, .outdoorOrContaminatedSetting:
            return profile.lifestyle != .indoors
        case .always, .riskContinues, .riskUnknown, .whereHeartwormIsEndemic, .whenYearRoundControlIsNotKept:
            return true
        }
    }

    public static func facts(source: ParasiteSource, profile: PetProfile, ageGroup: ParasiteAgeGroup) -> [ParasiteFact] {
        allFacts.filter { $0.source == source && applies($0, to: profile, ageGroup: ageGroup) }
    }

    public static func guidance(for profile: PetProfile, now: Date, calendar: Calendar) -> ParasiteGuidanceResult {
        let ageMonths = profile.birthDate.map { calendar.monthCount(from: $0, to: now) }
        let ageGroup: ParasiteAgeGroup = (ageMonths ?? juvenileUntilMonths) < juvenileUntilMonths ? .juvenile : .adult
        let regional = regionalSource(for: profile.region)
        let regionalFacts = regional.map { facts(source: $0, profile: profile, ageGroup: ageGroup) } ?? []
        let others = ParasiteSource.allCases
            .filter { $0 != regional }
            .flatMap { facts(source: $0, profile: profile, ageGroup: ageGroup) }
        var references: [ReferenceID] = []
        for fact in regionalFacts + others where !references.contains(fact.reference) {
            references.append(fact.reference)
        }
        return ParasiteGuidanceResult(
            regionalSource: regional,
            regionalSourceIsApproximateFit: regionalSourceIsApproximateFit(for: profile.region),
            ageGroup: ageGroup,
            ageWasKnown: ageMonths != nil,
            facts: regionalFacts,
            otherSourceFacts: others,
            recommendation: regionalFacts.isEmpty ? .askVet : .discussRegionalGuidanceWithVet,
            sourcesDisagree: true,
            references: references
        )
    }
}
