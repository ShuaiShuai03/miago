import Foundation
import Testing
@testable import MiagoKit

@Suite struct BodyConditionTests {
    let calendar = Fixture.utc

    @Test func ownerChecksMapToScore() {
        #expect(BodyCondition.estimatedScore(ribs: .easyToFeel, waist: .clear, tummy: .tucked) == 5)
        #expect(BodyCondition.estimatedScore(ribs: .easyToFeel, waist: .slight, tummy: .tucked) == 5)
        #expect(BodyCondition.estimatedScore(ribs: .needPressure, waist: .slight, tummy: .slightTuck) == 6)
        #expect(BodyCondition.estimatedScore(ribs: .needPressure, waist: .none, tummy: .slightTuck) == 7)
        #expect(BodyCondition.estimatedScore(ribs: .needPressure, waist: .none, tummy: .levelOrHanging) == 8)
        #expect(BodyCondition.estimatedScore(ribs: .cannotFeel, waist: .none, tummy: .levelOrHanging) == 9)
    }

    @Test func mappingIsMonotonicAndBounded() {
        for ribs in RibFeel.allCases {
            for waist in WaistView.allCases {
                for tummy in TummyView.allCases {
                    let score = BodyCondition.estimatedScore(ribs: ribs, waist: waist, tummy: tummy)
                    #expect((5...9).contains(score))
                    if ribs != .cannotFeel {
                        let heavier: RibFeel = ribs == .easyToFeel ? .needPressure : .cannotFeel
                        #expect(BodyCondition.estimatedScore(ribs: heavier, waist: waist, tummy: tummy) >= score)
                    }
                    if waist != WaistView.none {
                        let heavier: WaistView = waist == .clear ? .slight : WaistView.none
                        #expect(BodyCondition.estimatedScore(ribs: ribs, waist: heavier, tummy: tummy) >= score)
                    }
                    if tummy != .levelOrHanging {
                        let heavier: TummyView = tummy == .tucked ? .slightTuck : .levelOrHanging
                        #expect(BodyCondition.estimatedScore(ribs: ribs, waist: waist, tummy: heavier) >= score)
                    }
                }
            }
        }
    }

    @Test func dogCategories() {
        #expect(BodyCondition.category(score: 3, species: .dog) == .underIdeal)
        #expect(BodyCondition.category(score: 4, species: .dog) == .ideal)
        #expect(BodyCondition.category(score: 5, species: .dog) == .ideal)
        #expect(BodyCondition.category(score: 6, species: .dog) == .overIdeal)
        #expect(BodyCondition.category(score: 9, species: .dog) == .overIdeal)
        #expect(BodyCondition.category(score: 14, species: .dog) == .overIdeal)
        #expect(BodyCondition.category(score: 0, species: .dog) == .underIdeal)
    }

    @Test func catAtFourIsLeanAndNeverAConcern() {
        let four = BodyCondition.assess(score: 4, species: .cat, weightKg: 3.8)
        #expect(four.category == .lean)
        #expect(!four.isConcern)
        #expect(four.idealLow == 5)
        #expect(four.idealHigh == 5)
        #expect(four.acceptableLow == 4)
        #expect(four.caveats.contains(.fourIsUnderIdealOnWsavaCatChart))
        #expect(four.sourceReadings.first { $0.reference == .wsavaBodyConditionCat }?.category == .underIdeal)
        #expect(four.sourceReadings.first { $0.reference == .aaha2021Nutrition }?.category == .ideal)
        #expect(four.percentOverIdeal == 0)
        #expect(BodyCondition.category(score: 5, species: .cat) == .ideal)
        #expect(BodyCondition.category(score: 3, species: .cat) == .underIdeal)
    }

    @Test func overIdealStartsAtSixForBothSpecies() {
        for species in Species.allCases {
            #expect(BodyCondition.category(score: 5, species: species) == .ideal)
            let six = BodyCondition.assess(score: 6, species: species)
            #expect(six.category == .overIdeal)
            #expect(six.isConcern)
        }
        #expect(BodyCondition.assess(score: 6, species: .cat).caveats.contains(.sixMayBeAcceptableInSomeCats))
        #expect(!BodyCondition.assess(score: 6, species: .dog).caveats.contains(.sixMayBeAcceptableInSomeCats))
    }

    @Test func percentOverIdealIsTenPerPointAboveFive() {
        #expect((1...9).map { BodyCondition.percentOverIdeal(score: $0) } == [0, 0, 0, 0, 0, 10, 20, 30, 40])
    }

    @Test func idealWeightEstimate() {
        #expect(Fixture.near(BodyCondition.idealWeight(currentKg: 4.6, score: 6), 4.18, tolerance: 0.01))
        #expect(Fixture.near(BodyCondition.idealWeight(currentKg: 45, score: 8), 34.6, tolerance: 0.05))
        #expect(BodyCondition.idealWeight(currentKg: 12, score: 5) == 12)
        #expect(BodyCondition.idealWeight(currentKg: 12, score: 3) == nil)
        #expect(BodyCondition.idealWeight(currentKg: 0, score: 7) == nil)
        let assessment = BodyCondition.assess(ribs: .needPressure, waist: .slight, tummy: .slightTuck, species: .cat, weightKg: 4.6)
        #expect(assessment.score == 6)
        #expect(assessment.isOwnerEstimate)
        #expect(assessment.percentOverIdeal == 10)
        #expect(Fixture.near(assessment.estimatedIdealWeightKg, 4.2, tolerance: 0.03))
        #expect(assessment.references.contains(.aaha2021Nutrition))
    }

    @Test func weightTrendOverWindow() throws {
        let weights = [
            WeightSample(date: Fixture.date(2026, 6, 1), kilograms: 9.9),
            WeightSample(date: Fixture.date(2026, 10, 28), kilograms: 4.4),
            WeightSample(date: Fixture.date(2026, 11, 27), kilograms: 4.5),
            WeightSample(date: Fixture.date(2026, 12, 23), kilograms: 4.62)
        ]
        let trend = try #require(BodyCondition.trend(weights: weights, windowDays: 90, now: Fixture.now, calendar: calendar))
        #expect(trend.sampleCount == 3)
        #expect(trend.days == 56)
        #expect(Fixture.near(trend.deltaKg, 0.22, tolerance: 0.001))
        #expect(Fixture.near(trend.percentChange, 5.0, tolerance: 0.01))
        #expect(Fixture.near(trend.percentPerWeek, 0.625, tolerance: 0.001))
        #expect(BodyCondition.trend(weights: [weights[3]], windowDays: 90, now: Fixture.now, calendar: calendar) == nil)
        #expect(BodyCondition.lossRateCheck(trend: trend, species: .cat) == .notLosing)
    }

    @Test func lossRateCheckUsesTheUnconfirmedGuidelineBand() throws {
        func trend(_ start: Double, _ end: Double, days: Int) -> WeightTrend {
            WeightTrend(startDate: Fixture.daysAgo(days), endDate: Fixture.daysAgo(0), startKg: start, endKg: end, days: days, sampleCount: 2)
        }
        let fastCat = BodyCondition.lossRateCheck(trend: trend(5.0, 4.4, days: 28), species: .cat)
        guard case let .fasterThanGuideline(rate, low, high) = fastCat else {
            Issue.record("expected a faster-than-guideline result")
            return
        }
        #expect(Fixture.near(rate, 3.0, tolerance: 0.001))
        #expect(low == 0.5)
        #expect(high == 2.0)
        guard case .withinGuideline = BodyCondition.lossRateCheck(trend: trend(20, 18.8, days: 28), species: .dog) else {
            Issue.record("expected within guideline")
            return
        }
        guard case .slowerThanGuideline = BodyCondition.lossRateCheck(trend: trend(20, 19.8, days: 28), species: .dog) else {
            Issue.record("expected slower than guideline")
            return
        }
        guard case .withinGuideline = BodyCondition.lossRateCheck(trend: trend(5, 4.85, days: 28), species: .cat) else {
            Issue.record("expected within guideline for the cat band")
            return
        }
        #expect(BodyCondition.lossRateCheck(trend: trend(5.0, 4.7, days: 7), species: .cat) == .spanTooShort(days: 7, minimumDays: 14))
        #expect(BodyCondition.lossRateCheck(trend: nil, species: .cat) == .notEnoughData)
        let guideline = try #require(BodyCondition.weeklyLossGuideline(for: .dog))
        #expect(!guideline.isConfirmedInFullDocument)
        #expect(guideline.lowPercentPerWeek == 1.0)
        #expect(RuleCatalog.entry(.weeklyWeightLossRate)?.status == .needsConfirmation)
    }
}
