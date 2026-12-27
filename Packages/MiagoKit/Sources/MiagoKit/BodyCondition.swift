import Foundation

public enum BodyConditionCategory: String, Codable, CaseIterable, Sendable {
    case underIdeal
    case lean
    case ideal
    case overIdeal
}

public enum BodyConditionCaveat: String, Codable, CaseIterable, Sendable {
    case ownerEstimate
    case ownerCheckCannotShowUnderIdeal
    case fourIsUnderIdealOnWsavaCatChart
    case sixMayBeAcceptableInSomeCats
}

public struct BodyConditionSourceReading: Codable, Hashable, Sendable {
    public var reference: ReferenceID
    public var category: BodyConditionCategory
    public var idealLow: Int
    public var idealHigh: Int

    public init(reference: ReferenceID, category: BodyConditionCategory, idealLow: Int, idealHigh: Int) {
        self.reference = reference
        self.category = category
        self.idealLow = idealLow
        self.idealHigh = idealHigh
    }
}

public struct BodyConditionAssessment: Codable, Hashable, Sendable {
    public var species: Species
    public var score: Int
    public var isOwnerEstimate: Bool
    public var category: BodyConditionCategory
    public var isConcern: Bool
    public var idealLow: Int
    public var idealHigh: Int
    public var acceptableLow: Int
    public var acceptableHigh: Int
    public var sourceReadings: [BodyConditionSourceReading]
    public var pointsAboveIdeal: Int
    public var percentOverIdeal: Double
    public var weightKg: Double?
    public var estimatedIdealWeightKg: Double?
    public var caveats: [BodyConditionCaveat]
    public var references: [ReferenceID]

    public init(
        species: Species,
        score: Int,
        isOwnerEstimate: Bool,
        category: BodyConditionCategory,
        isConcern: Bool,
        idealLow: Int,
        idealHigh: Int,
        acceptableLow: Int,
        acceptableHigh: Int,
        sourceReadings: [BodyConditionSourceReading],
        pointsAboveIdeal: Int,
        percentOverIdeal: Double,
        weightKg: Double?,
        estimatedIdealWeightKg: Double?,
        caveats: [BodyConditionCaveat],
        references: [ReferenceID]
    ) {
        self.species = species
        self.score = score
        self.isOwnerEstimate = isOwnerEstimate
        self.category = category
        self.isConcern = isConcern
        self.idealLow = idealLow
        self.idealHigh = idealHigh
        self.acceptableLow = acceptableLow
        self.acceptableHigh = acceptableHigh
        self.sourceReadings = sourceReadings
        self.pointsAboveIdeal = pointsAboveIdeal
        self.percentOverIdeal = percentOverIdeal
        self.weightKg = weightKg
        self.estimatedIdealWeightKg = estimatedIdealWeightKg
        self.caveats = caveats
        self.references = references
    }
}

public struct WeightSample: Codable, Hashable, Sendable {
    public var date: Date
    public var kilograms: Double

    public init(date: Date, kilograms: Double) {
        self.date = date
        self.kilograms = kilograms
    }
}

public struct WeightTrend: Codable, Hashable, Sendable {
    public var startDate: Date
    public var endDate: Date
    public var startKg: Double
    public var endKg: Double
    public var deltaKg: Double
    public var percentChange: Double
    public var days: Int
    public var percentPerWeek: Double?
    public var sampleCount: Int

    public init(startDate: Date, endDate: Date, startKg: Double, endKg: Double, days: Int, sampleCount: Int) {
        self.startDate = startDate
        self.endDate = endDate
        self.startKg = startKg
        self.endKg = endKg
        self.deltaKg = endKg - startKg
        self.percentChange = startKg > 0 ? (endKg - startKg) / startKg * 100 : 0
        self.days = days
        self.percentPerWeek = days > 0 ? self.percentChange / (Double(days) / 7) : nil
        self.sampleCount = sampleCount
    }
}

public struct WeightLossRateGuideline: Codable, Hashable, Sendable {
    public var species: Species
    public var lowPercentPerWeek: Double
    public var highPercentPerWeek: Double
    public var minimumSpanDays: Int
    public var reference: ReferenceID
    public var isConfirmedInFullDocument: Bool

    public init(species: Species, lowPercentPerWeek: Double, highPercentPerWeek: Double, minimumSpanDays: Int, reference: ReferenceID, isConfirmedInFullDocument: Bool) {
        self.species = species
        self.lowPercentPerWeek = lowPercentPerWeek
        self.highPercentPerWeek = highPercentPerWeek
        self.minimumSpanDays = minimumSpanDays
        self.reference = reference
        self.isConfirmedInFullDocument = isConfirmedInFullDocument
    }
}

public enum WeightLossRateCheck: Codable, Hashable, Sendable {
    case notEnoughData
    case spanTooShort(days: Int, minimumDays: Int)
    case notLosing
    case slowerThanGuideline(percentPerWeek: Double, low: Double, high: Double)
    case withinGuideline(percentPerWeek: Double, low: Double, high: Double)
    case fasterThanGuideline(percentPerWeek: Double, low: Double, high: Double)
    case noGuidelineAvailable
}

public enum BodyCondition {
    public static let lowestScore = 1
    public static let highestScore = 9
    public static let overIdealFromScore = 6
    public static let percentOverIdealPerPoint = 10.0
    public static let scoreUsedAsIdealForPercent = 5
    public static let ownerCheckScoreTable = [5, 5, 6, 6, 7, 8, 9]
    public static let weeklyLossRateNeedingConfirmation: [Species: ClosedRange<Double>] = [.dog: 1.0...2.0, .cat: 0.5...2.0]
    public static let weeklyLossMonitoringIntervalDays = 14

    public static func points(_ ribs: RibFeel) -> Int {
        switch ribs {
        case .easyToFeel: 0
        case .needPressure: 1
        case .cannotFeel: 2
        }
    }

    public static func points(_ waist: WaistView) -> Int {
        switch waist {
        case .clear: 0
        case .slight: 1
        case .none: 2
        }
    }

    public static func points(_ tummy: TummyView) -> Int {
        switch tummy {
        case .tucked: 0
        case .slightTuck: 1
        case .levelOrHanging: 2
        }
    }

    public static func estimatedScore(ribs: RibFeel, waist: WaistView, tummy: TummyView) -> Int {
        let total = points(ribs) + points(waist) + points(tummy)
        return ownerCheckScoreTable[min(max(total, 0), ownerCheckScoreTable.count - 1)]
    }

    public static func idealRange(for species: Species) -> ClosedRange<Int> {
        switch species {
        case .dog: 4...5
        case .cat: 5...5
        }
    }

    public static func acceptableRange(for species: Species) -> ClosedRange<Int> {
        4...5
    }

    public static func category(score: Int, species: Species) -> BodyConditionCategory {
        let clamped = min(max(score, lowestScore), highestScore)
        if clamped >= overIdealFromScore { return .overIdeal }
        if idealRange(for: species).contains(clamped) { return .ideal }
        if acceptableRange(for: species).contains(clamped) { return .lean }
        return .underIdeal
    }

    public static func sourceReadings(score: Int, species: Species) -> [BodyConditionSourceReading] {
        let clamped = min(max(score, lowestScore), highestScore)
        func reading(_ reference: ReferenceID, _ ideal: ClosedRange<Int>) -> BodyConditionSourceReading {
            let category: BodyConditionCategory = clamped < ideal.lowerBound ? .underIdeal : (clamped > ideal.upperBound ? .overIdeal : .ideal)
            return BodyConditionSourceReading(reference: reference, category: category, idealLow: ideal.lowerBound, idealHigh: ideal.upperBound)
        }
        switch species {
        case .dog:
            return [reading(.wsavaBodyConditionDog, 4...5), reading(.aaha2021Nutrition, 4...5), reading(.wsavaNutrition, 4...5)]
        case .cat:
            return [reading(.wsavaBodyConditionCat, 5...5), reading(.aaha2021Nutrition, 4...5), reading(.wsavaNutrition, 4...5)]
        }
    }

    public static func percentOverIdeal(score: Int) -> Double {
        let clamped = min(max(score, lowestScore), highestScore)
        return Double(max(0, clamped - scoreUsedAsIdealForPercent)) * percentOverIdealPerPoint
    }

    public static func idealWeight(currentKg: Double, score: Int) -> Double? {
        guard currentKg.isFinite, currentKg > 0 else { return nil }
        let clamped = min(max(score, lowestScore), highestScore)
        guard clamped >= scoreUsedAsIdealForPercent - 1 else { return nil }
        return currentKg / (1 + percentOverIdeal(score: clamped) / 100)
    }

    public static func assess(score: Int, species: Species, weightKg: Double? = nil, isOwnerEstimate: Bool = true) -> BodyConditionAssessment {
        let clamped = min(max(score, lowestScore), highestScore)
        let category = category(score: clamped, species: species)
        let ideal = idealRange(for: species)
        let acceptable = acceptableRange(for: species)
        var caveats: [BodyConditionCaveat] = []
        if isOwnerEstimate {
            caveats.append(.ownerEstimate)
            caveats.append(.ownerCheckCannotShowUnderIdeal)
        }
        if species == .cat, clamped == 4 { caveats.append(.fourIsUnderIdealOnWsavaCatChart) }
        if species == .cat, clamped == 6 { caveats.append(.sixMayBeAcceptableInSomeCats) }
        let chart: ReferenceID = species == .dog ? .wsavaBodyConditionDog : .wsavaBodyConditionCat
        return BodyConditionAssessment(
            species: species,
            score: clamped,
            isOwnerEstimate: isOwnerEstimate,
            category: category,
            isConcern: category == .underIdeal || category == .overIdeal,
            idealLow: ideal.lowerBound,
            idealHigh: ideal.upperBound,
            acceptableLow: acceptable.lowerBound,
            acceptableHigh: acceptable.upperBound,
            sourceReadings: sourceReadings(score: clamped, species: species),
            pointsAboveIdeal: max(0, clamped - scoreUsedAsIdealForPercent),
            percentOverIdeal: percentOverIdeal(score: clamped),
            weightKg: weightKg,
            estimatedIdealWeightKg: weightKg.flatMap { idealWeight(currentKg: $0, score: clamped) },
            caveats: caveats,
            references: [.aaha2021Nutrition, chart, .wsavaNutrition]
        )
    }

    public static func assess(ribs: RibFeel, waist: WaistView, tummy: TummyView, species: Species, weightKg: Double? = nil) -> BodyConditionAssessment {
        assess(score: estimatedScore(ribs: ribs, waist: waist, tummy: tummy), species: species, weightKg: weightKg, isOwnerEstimate: true)
    }

    public static func trend(weights: [WeightSample], from: Date, to: Date, calendar: Calendar) -> WeightTrend? {
        let usable = weights
            .filter { $0.kilograms.isFinite && $0.kilograms > 0 && $0.date >= from && $0.date <= to }
            .sorted { $0.date < $1.date }
        guard let first = usable.first, let last = usable.last, usable.count >= 2 else { return nil }
        return WeightTrend(
            startDate: first.date,
            endDate: last.date,
            startKg: first.kilograms,
            endKg: last.kilograms,
            days: calendar.dayCount(from: first.date, to: last.date),
            sampleCount: usable.count
        )
    }

    public static func trend(weights: [WeightSample], windowDays: Int, now: Date, calendar: Calendar) -> WeightTrend? {
        let from = calendar.adding(days: -max(1, windowDays), to: calendar.startOfDay(for: now))
        return trend(weights: weights, from: from, to: now, calendar: calendar)
    }

    public static func weeklyLossGuideline(for species: Species) -> WeightLossRateGuideline? {
        guard let range = weeklyLossRateNeedingConfirmation[species] else { return nil }
        return WeightLossRateGuideline(
            species: species,
            lowPercentPerWeek: range.lowerBound,
            highPercentPerWeek: range.upperBound,
            minimumSpanDays: weeklyLossMonitoringIntervalDays,
            reference: .aaha2014WeightManagement,
            isConfirmedInFullDocument: false
        )
    }

    public static func lossRateCheck(trend: WeightTrend?, species: Species) -> WeightLossRateCheck {
        guard let trend, let rate = trend.percentPerWeek else { return .notEnoughData }
        guard let guideline = weeklyLossGuideline(for: species) else { return .noGuidelineAvailable }
        guard trend.days >= guideline.minimumSpanDays else {
            return .spanTooShort(days: trend.days, minimumDays: guideline.minimumSpanDays)
        }
        guard rate < 0 else { return .notLosing }
        let loss = -rate
        if loss > guideline.highPercentPerWeek {
            return .fasterThanGuideline(percentPerWeek: loss, low: guideline.lowPercentPerWeek, high: guideline.highPercentPerWeek)
        }
        if loss < guideline.lowPercentPerWeek {
            return .slowerThanGuideline(percentPerWeek: loss, low: guideline.lowPercentPerWeek, high: guideline.highPercentPerWeek)
        }
        return .withinGuideline(percentPerWeek: loss, low: guideline.lowPercentPerWeek, high: guideline.highPercentPerWeek)
    }
}
