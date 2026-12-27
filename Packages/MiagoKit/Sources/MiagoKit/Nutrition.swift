import Foundation

public enum EnergyFactorRule: String, Codable, CaseIterable, Sendable {
    case neuteredAdult
    case intactAdult
    case growthDogUnderFourMonths
    case growthDogFourMonthsAndOver
    case growthCat
}

public struct EnergyFactor: Codable, Hashable, Sendable {
    public var rule: EnergyFactorRule
    public var low: Double
    public var high: Double

    public init(rule: EnergyFactorRule, low: Double, high: Double) {
        self.rule = rule
        self.low = low
        self.high = high
    }
}

public struct EnergyEstimate: Codable, Hashable, Sendable {
    public var weightKg: Double
    public var restingKcal: Double
    public var factor: EnergyFactor
    public var dailyKcalLow: Double
    public var dailyKcalHigh: Double
    public var ageWasKnown: Bool
    public var isApproximate: Bool
    public var individualVariationPercent: Double
    public var references: [ReferenceID]

    public init(weightKg: Double, restingKcal: Double, factor: EnergyFactor, ageWasKnown: Bool) {
        self.weightKg = weightKg
        self.restingKcal = restingKcal
        self.factor = factor
        self.dailyKcalLow = restingKcal * factor.low
        self.dailyKcalHigh = restingKcal * factor.high
        self.ageWasKnown = ageWasKnown
        self.isApproximate = true
        self.individualVariationPercent = Nutrition.individualVariationPercent
        self.references = [.aaha2021Nutrition, .petNutritionAlliance]
    }
}

public struct TreatAllowance: Codable, Hashable, Sendable {
    public var kcal: Double
    public var upperKcal: Double
    public var fractionOfDailyEnergy: Double
    public var references: [ReferenceID]

    public init(kcal: Double, upperKcal: Double, fractionOfDailyEnergy: Double, references: [ReferenceID]) {
        self.kcal = kcal
        self.upperKcal = upperKcal
        self.fractionOfDailyEnergy = fractionOfDailyEnergy
        self.references = references
    }
}

public struct SnackDay: Codable, Hashable, Sendable {
    public var day: Date?
    public var usedKcal: Double
    public var allowanceKcal: Double
    public var remainingKcal: Double
    public var overByKcal: Double
    public var isOver: Bool
    public var fractionUsed: Double

    public init(day: Date? = nil, usedKcal: Double, allowanceKcal: Double) {
        self.day = day
        self.usedKcal = max(0, usedKcal)
        self.allowanceKcal = max(0, allowanceKcal)
        self.remainingKcal = max(0, self.allowanceKcal - self.usedKcal)
        self.overByKcal = max(0, self.usedKcal - self.allowanceKcal)
        self.isOver = self.usedKcal > self.allowanceKcal
        self.fractionUsed = self.allowanceKcal > 0 ? self.usedKcal / self.allowanceKcal : 0
    }
}

public struct SnackDayTotal: Codable, Hashable, Sendable {
    public var day: Date
    public var kcal: Double

    public init(day: Date, kcal: Double) {
        self.day = day
        self.kcal = kcal
    }
}

public struct SnackWindowSummary: Codable, Hashable, Sendable {
    public var windowDays: Int
    public var daysLogged: Int
    public var daysOver: Int
    public var overDays: [Date]
    public var allowanceKcal: Double
    public var totalKcal: Double
    public var highestDayKcal: Double

    public init(windowDays: Int, daysLogged: Int, daysOver: Int, overDays: [Date], allowanceKcal: Double, totalKcal: Double, highestDayKcal: Double) {
        self.windowDays = windowDays
        self.daysLogged = daysLogged
        self.daysOver = daysOver
        self.overDays = overDays
        self.allowanceKcal = allowanceKcal
        self.totalKcal = totalKcal
        self.highestDayKcal = highestDayKcal
    }
}

public enum Nutrition {
    public static let restingEnergyCoefficient = 70.0
    public static let restingEnergyExponent = 0.75
    public static let treatFractionOfDailyEnergy = 0.10
    public static let individualVariationPercent = 50.0
    public static let dogGrowthFactorChangeMonths = 4

    public static let factors: [Species: [EnergyFactor]] = [
        .dog: [
            EnergyFactor(rule: .neuteredAdult, low: 1.4, high: 1.6),
            EnergyFactor(rule: .intactAdult, low: 1.6, high: 1.8),
            EnergyFactor(rule: .growthDogUnderFourMonths, low: 3.0, high: 3.0),
            EnergyFactor(rule: .growthDogFourMonthsAndOver, low: 2.0, high: 2.0)
        ],
        .cat: [
            EnergyFactor(rule: .neuteredAdult, low: 1.2, high: 1.4),
            EnergyFactor(rule: .intactAdult, low: 1.4, high: 1.6),
            EnergyFactor(rule: .growthCat, low: 2.5, high: 2.5)
        ]
    ]

    public static func restingEnergy(weightKg: Double) -> Double? {
        guard weightKg.isFinite, weightKg > 0 else { return nil }
        return restingEnergyCoefficient * pow(weightKg, restingEnergyExponent)
    }

    public static func factor(species: Species, isNeutered: Bool, isGrowing: Bool, ageInMonths: Int?) -> EnergyFactor {
        let rule: EnergyFactorRule
        if isGrowing {
            switch species {
            case .cat:
                rule = .growthCat
            case .dog:
                rule = (ageInMonths ?? dogGrowthFactorChangeMonths) < dogGrowthFactorChangeMonths ? .growthDogUnderFourMonths : .growthDogFourMonthsAndOver
            }
        } else {
            rule = isNeutered ? .neuteredAdult : .intactAdult
        }
        return factors[species]?.first { $0.rule == rule } ?? EnergyFactor(rule: rule, low: 1, high: 1)
    }

    public static func energyEstimate(profile: PetProfile, weightKg: Double? = nil, now: Date, calendar: Calendar) -> EnergyEstimate? {
        guard let weight = weightKg ?? profile.weightKg, let resting = restingEnergy(weightKg: weight) else { return nil }
        let stage = LifeStages.stage(for: profile, at: now, calendar: calendar)
        let factor = factor(
            species: profile.species,
            isNeutered: profile.isNeutered,
            isGrowing: stage?.stage == .juvenile,
            ageInMonths: stage?.ageMonths
        )
        return EnergyEstimate(weightKg: weight, restingKcal: resting, factor: factor, ageWasKnown: stage != nil)
    }

    public static func treatAllowance(for estimate: EnergyEstimate) -> TreatAllowance {
        TreatAllowance(
            kcal: estimate.dailyKcalLow * treatFractionOfDailyEnergy,
            upperKcal: estimate.dailyKcalHigh * treatFractionOfDailyEnergy,
            fractionOfDailyEnergy: treatFractionOfDailyEnergy,
            references: [.aaha2021Nutrition, .wsavaNutrition]
        )
    }

    public static func treatAllowance(profile: PetProfile, weightKg: Double? = nil, now: Date, calendar: Calendar) -> TreatAllowance? {
        energyEstimate(profile: profile, weightKg: weightKg, now: now, calendar: calendar).map(treatAllowance(for:))
    }

    public static func snackDay(usedKcal: Double, allowanceKcal: Double, day: Date? = nil) -> SnackDay {
        SnackDay(day: day, usedKcal: usedKcal, allowanceKcal: allowanceKcal)
    }

    public static func dailyTotals(_ entries: [SnackDayTotal], calendar: Calendar) -> [SnackDayTotal] {
        var totals: [Date: Double] = [:]
        for entry in entries where entry.kcal.isFinite {
            totals[calendar.startOfDay(for: entry.day), default: 0] += max(0, entry.kcal)
        }
        return totals.map { SnackDayTotal(day: $0.key, kcal: $0.value) }.sorted { $0.day < $1.day }
    }

    public static func snackWindow(entries: [SnackDayTotal], allowanceKcal: Double, lastDays: Int, now: Date, calendar: Calendar) -> SnackWindowSummary {
        let window = max(1, lastDays)
        let today = calendar.startOfDay(for: now)
        let first = calendar.adding(days: -(window - 1), to: today)
        let totals = dailyTotals(entries, calendar: calendar).filter { $0.day >= first && $0.day <= today }
        let over = totals.filter { $0.kcal > allowanceKcal }
        return SnackWindowSummary(
            windowDays: window,
            daysLogged: totals.count,
            daysOver: over.count,
            overDays: over.map(\.day),
            allowanceKcal: allowanceKcal,
            totalKcal: totals.reduce(0) { $0 + $1.kcal },
            highestDayKcal: totals.map(\.kcal).max() ?? 0
        )
    }

    public static func daysOverAllowance(entries: [SnackDayTotal], allowanceKcal: Double, lastDays: Int, now: Date, calendar: Calendar) -> Int {
        snackWindow(entries: entries, allowanceKcal: allowanceKcal, lastDays: lastDays, now: now, calendar: calendar).daysOver
    }
}
