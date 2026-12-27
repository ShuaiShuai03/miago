import Foundation
import Testing
@testable import MiagoKit

@Suite struct NutritionTests {
    let calendar = Fixture.utc
    let now = Fixture.now

    @Test(arguments: [(4.5, 216.3), (4.6, 219.9), (10.0, 393.6), (30.0, 897.3), (2.0, 117.7)])
    func restingEnergyMatchesFormula(weight: Double, expected: Double) {
        #expect(Fixture.near(Nutrition.restingEnergy(weightKg: weight), expected, tolerance: 0.1))
    }

    @Test func restingEnergyRejectsInvalidWeights() {
        #expect(Nutrition.restingEnergy(weightKg: 0) == nil)
        #expect(Nutrition.restingEnergy(weightKg: -3) == nil)
        #expect(Nutrition.restingEnergy(weightKg: .nan) == nil)
    }

    @Test func neuteredAdultDogMatchesGuidelineWorkedExample() throws {
        let profile = PetProfile(species: .dog, isNeutered: true, birthDate: Fixture.date(2022, 1, 10), weightKg: 4.5)
        let estimate = try #require(Nutrition.energyEstimate(profile: profile, now: now, calendar: calendar))
        #expect(estimate.factor == EnergyFactor(rule: .neuteredAdult, low: 1.4, high: 1.6))
        #expect(Fixture.near(estimate.restingKcal, 216.3, tolerance: 0.1))
        #expect(Fixture.near(estimate.dailyKcalLow, 302.8, tolerance: 0.5))
        #expect(Fixture.near(estimate.dailyKcalHigh, 346.1, tolerance: 0.5))
        #expect(estimate.isApproximate)
        #expect(estimate.individualVariationPercent == 50)
        #expect(estimate.ageWasKnown)
        let allowance = Nutrition.treatAllowance(for: estimate)
        #expect(Fixture.near(allowance.kcal, 30.3, tolerance: 0.1))
        #expect(Fixture.near(allowance.upperKcal, 34.6, tolerance: 0.1))
        #expect(allowance.fractionOfDailyEnergy == 0.10)
        #expect(allowance.references.contains(.aaha2021Nutrition))
    }

    @Test func neuteredAdultCat() throws {
        let profile = PetProfile(species: .cat, isNeutered: true, birthDate: Fixture.date(2023, 10, 3), weightKg: 4.6)
        let estimate = try #require(Nutrition.energyEstimate(profile: profile, now: now, calendar: calendar))
        #expect(estimate.factor.rule == .neuteredAdult)
        #expect(estimate.factor.low == 1.2)
        #expect(estimate.factor.high == 1.4)
        #expect(Fixture.near(estimate.dailyKcalLow, 263.9, tolerance: 0.2))
        #expect(Fixture.near(estimate.dailyKcalHigh, 307.9, tolerance: 0.2))
        #expect(Fixture.near(Nutrition.treatAllowance(for: estimate).kcal, 26.4, tolerance: 0.1))
    }

    @Test func intactAdults() throws {
        let dog = PetProfile(species: .dog, isNeutered: false, birthDate: Fixture.date(2021, 5, 1), weightKg: 30)
        let dogEstimate = try #require(Nutrition.energyEstimate(profile: dog, now: now, calendar: calendar))
        #expect(dogEstimate.factor == EnergyFactor(rule: .intactAdult, low: 1.6, high: 1.8))
        #expect(Fixture.near(dogEstimate.dailyKcalLow, 1435.7, tolerance: 1))
        let cat = PetProfile(species: .cat, isNeutered: false, birthDate: Fixture.date(2021, 5, 1), weightKg: 4)
        let catEstimate = try #require(Nutrition.energyEstimate(profile: cat, now: now, calendar: calendar))
        #expect(catEstimate.factor == EnergyFactor(rule: .intactAdult, low: 1.4, high: 1.6))
    }

    @Test func growthFactors() throws {
        let youngPuppy = PetProfile(species: .dog, birthDate: Fixture.date(2026, 9, 27), weightKg: 5)
        let olderPuppy = PetProfile(species: .dog, birthDate: Fixture.date(2026, 7, 27), weightKg: 9)
        let kitten = PetProfile(species: .cat, isNeutered: true, birthDate: Fixture.date(2026, 6, 27), weightKg: 2.5)
        let first = try #require(Nutrition.energyEstimate(profile: youngPuppy, now: now, calendar: calendar))
        let second = try #require(Nutrition.energyEstimate(profile: olderPuppy, now: now, calendar: calendar))
        let third = try #require(Nutrition.energyEstimate(profile: kitten, now: now, calendar: calendar))
        #expect(first.factor == EnergyFactor(rule: .growthDogUnderFourMonths, low: 3.0, high: 3.0))
        #expect(second.factor == EnergyFactor(rule: .growthDogFourMonthsAndOver, low: 2.0, high: 2.0))
        #expect(third.factor == EnergyFactor(rule: .growthCat, low: 2.5, high: 2.5))
        #expect(Fixture.near(third.dailyKcalLow, 70 * pow(2.5, 0.75) * 2.5, tolerance: 0.01))
    }

    @Test func unknownAgeUsesAdultFactorAndSaysSo() throws {
        let profile = PetProfile(species: .cat, isNeutered: true, weightKg: 4)
        let estimate = try #require(Nutrition.energyEstimate(profile: profile, now: now, calendar: calendar))
        #expect(estimate.factor.rule == .neuteredAdult)
        #expect(!estimate.ageWasKnown)
        #expect(Nutrition.energyEstimate(profile: PetProfile(species: .cat), now: now, calendar: calendar) == nil)
    }

    @Test func snackDayArithmetic() {
        let under = Nutrition.snackDay(usedKcal: 18, allowanceKcal: 26.4)
        #expect(!under.isOver)
        #expect(Fixture.near(under.remainingKcal, 8.4, tolerance: 0.001))
        #expect(under.overByKcal == 0)
        #expect(Fixture.near(under.fractionUsed, 18 / 26.4, tolerance: 0.001))
        let over = Nutrition.snackDay(usedKcal: 30, allowanceKcal: 26.4)
        #expect(over.isOver)
        #expect(over.remainingKcal == 0)
        #expect(Fixture.near(over.overByKcal, 3.6, tolerance: 0.001))
        let exact = Nutrition.snackDay(usedKcal: 26.4, allowanceKcal: 26.4)
        #expect(!exact.isOver)
    }

    @Test func daysOverAllowanceCountsOnlyTheWindowAndSumsPerDay() {
        let entries = [
            SnackDayTotal(day: Fixture.daysAgo(0, hour: 8), kcal: 12),
            SnackDayTotal(day: Fixture.daysAgo(0, hour: 11), kcal: 6),
            SnackDayTotal(day: Fixture.daysAgo(1, hour: 8), kcal: 24),
            SnackDayTotal(day: Fixture.daysAgo(1, hour: 19), kcal: 16),
            SnackDayTotal(day: Fixture.daysAgo(3, hour: 8), kcal: 27),
            SnackDayTotal(day: Fixture.daysAgo(6, hour: 8), kcal: 26.4),
            SnackDayTotal(day: Fixture.daysAgo(7, hour: 8), kcal: 90),
            SnackDayTotal(day: Fixture.daysAgo(20, hour: 8), kcal: 90)
        ]
        let summary = Nutrition.snackWindow(entries: entries, allowanceKcal: 26.4, lastDays: 7, now: now, calendar: calendar)
        #expect(summary.daysLogged == 4)
        #expect(summary.daysOver == 2)
        #expect(summary.highestDayKcal == 40)
        #expect(summary.overDays.map { Fixture.ymd($0) } == [[2026, 12, 24], [2026, 12, 26]])
        #expect(Nutrition.daysOverAllowance(entries: entries, allowanceKcal: 26.4, lastDays: 7, now: now, calendar: calendar) == 2)
        #expect(Nutrition.daysOverAllowance(entries: entries, allowanceKcal: 26.4, lastDays: 30, now: now, calendar: calendar) == 4)
    }
}
