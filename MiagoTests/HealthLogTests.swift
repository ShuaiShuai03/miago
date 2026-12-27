import Foundation
import MiagoKit
import SwiftData
import Testing
@testable import Miago

@MainActor
@Suite struct HealthLogTests {
    private struct Fixture {
        let container: ModelContainer
        let pet: Pet
        let weight: WeightEntry
        let check: SymptomCheckRecord
        let treatment: Treatment
        let record: AssessmentRecord
    }

    private func fixture() throws -> Fixture {
        let (container, _) = try HealthTestSupport.makeStore()
        let context = container.mainContext
        let pet = Pet(name: "Mochi", species: .cat)
        context.insert(pet)

        let weight = WeightEntry(date: HealthTestSupport.at(-1, 19, 40), kilograms: 4.6, note: "After dinner")
        weight.pet = pet
        context.insert(weight)

        let condition = BodyConditionEntry(date: HealthTestSupport.at(-6, 10, 15), ribs: .needPressure, waist: .slight, tummy: .slightTuck, score: 6)
        condition.pet = pet
        context.insert(condition)

        let note = HealthEvent(date: HealthTestSupport.at(0, 9), kind: .note, title: "Sneezed a few times", detail: "After dusting")
        note.pet = pet
        context.insert(note)

        let appetite = HealthEvent(date: HealthTestSupport.at(0, 8, 30), kind: .appetite)
        appetite.level = .less
        appetite.pet = pet
        context.insert(appetite)

        let check = SymptomCheckRecord(date: HealthTestSupport.at(0, 14, 10), symptomIDs: ["vomiting"], duration: .today, urgency: .monitor)
        check.pet = pet
        context.insert(check)
        let checkEvent = HealthEvent(date: check.date, kind: .symptom, title: "Vomiting", detail: "Since today")
        checkEvent.symptomIDs = ["vomiting"]
        checkEvent.pet = pet
        context.insert(checkEvent)

        let loose = HealthEvent(date: HealthTestSupport.at(-1, 7), kind: .symptom, title: "Limping a little", detail: "Front left paw")
        loose.symptomIDs = ["limping"]
        loose.pet = pet
        context.insert(loose)

        let snack = SnackLog(date: HealthTestSupport.at(0, 8, 10), name: "Freeze-dried chicken", pieces: 2, kcal: 12)
        snack.pet = pet
        context.insert(snack)

        let activity = ActivityLog(date: HealthTestSupport.at(-1, 19, 5), kind: .brushing, durationMinutes: 5)
        activity.pet = pet
        context.insert(activity)

        let treatment = Treatment(kind: .parasite, name: "Flea and tick treatment", frequency: .monthly, startDate: HealthTestSupport.at(-36, 9))
        treatment.pet = pet
        context.insert(treatment)
        let dose = DoseLog(scheduledDate: HealthTestSupport.at(-6, 9), status: .given, givenAt: HealthTestSupport.at(-6, 9))
        dose.wasEdited = true
        dose.treatment = treatment
        context.insert(dose)

        let record = AssessmentRecord(date: HealthTestSupport.at(-6, 10, 20), payload: Data(), watchCount: 2, onTrackCount: 5, missingCount: 1)
        record.pet = pet
        context.insert(record)

        try context.save()
        return Fixture(container: container, pet: pet, weight: weight, check: check, treatment: treatment, record: record)
    }

    @Test func entriesFromEverySourceAreMergedNewestFirst() throws {
        let fixture = try fixture()
        let entries = HealthLog.entries(for: fixture.pet, unit: .kilograms)
        #expect(entries.count == 10)
        #expect(entries.map(\.date) == entries.map(\.date).sorted(by: >))
        #expect(entries.map(\.title) == [
            "Vomiting", "Sneezed a few times", "Appetite: Less", "Freeze-dried chicken",
            "4.6 kg", "Brushing", "Limping a little",
            "Health check run", "Body condition 6 of 9", "Flea and tick treatment"
        ])
        let byTitle = Dictionary(uniqueKeysWithValues: entries.map { ($0.title, $0) })
        #expect(byTitle["Vomiting"]?.detail == "Symptom check · Watch closely")
        #expect(byTitle["Vomiting"]?.source == .symptomCheck(fixture.check.id))
        #expect(byTitle["Sneezed a few times"]?.detail == "Note · After dusting")
        #expect(byTitle["Freeze-dried chicken"]?.detail == "Snack · 12 kcal")
        #expect(byTitle["Freeze-dried chicken"]?.tone == .caution)
        #expect(byTitle["4.6 kg"]?.detail == "Weight · After dinner")
        #expect(byTitle["Brushing"]?.detail == "Routine · 5 min")
        #expect(byTitle["Limping a little"]?.detail == "Symptom · front left paw")
        #expect(byTitle["Health check run"]?.detail == "2 to watch, 5 on track")
        #expect(byTitle["Health check run"]?.source == .assessment(fixture.record.id))
        #expect(byTitle["Body condition 6 of 9"]?.detail == "Owner check")
        #expect(byTitle["Flea and tick treatment"]?.detail == "Dose given · entry edited")
        #expect(byTitle["Flea and tick treatment"]?.tone == .medical)
        #expect(entries.filter(\.canDelete).map(\.title) == ["Sneezed a few times", "Freeze-dried chicken", "4.6 kg", "Brushing"])
    }

    @Test func entriesAreGroupedByDayWithRelativeTitles() throws {
        let fixture = try fixture()
        let now = HealthTestSupport.evening()
        let entries = HealthLog.entries(for: fixture.pet, unit: .kilograms)
        let days = HealthLog.grouped(entries, now: now, calendar: HealthTestSupport.calendar)
        #expect(days.map(\.title) == ["Today", "Yesterday", Fmt.day(HealthTestSupport.at(-6, 0))])
        #expect(days.map(\.entries.count) == [4, 3, 3])
        #expect(days.map(\.day) == [0, -1, -6].map { HealthTestSupport.at($0, 0) })
        #expect(days[0].entries.map(\.title) == ["Vomiting", "Sneezed a few times", "Appetite: Less", "Freeze-dried chicken"])
        #expect(days[2].entries.map(\.title) == ["Health check run", "Body condition 6 of 9", "Flea and tick treatment"])
    }

    @Test func filtersKeepOnlyTheirCategory() throws {
        let fixture = try fixture()
        let now = HealthTestSupport.evening()
        let entries = HealthLog.entries(for: fixture.pet, unit: .pounds)
        func titles(_ filter: HealthLogFilter) -> [String] {
            HealthLog.grouped(entries, filter: filter, now: now, calendar: HealthTestSupport.calendar).flatMap(\.entries).map(\.title)
        }
        #expect(titles(.all).count == 10)
        #expect(titles(.weight) == ["10.1 lb", "Body condition 6 of 9"])
        #expect(titles(.symptoms) == ["Vomiting", "Limping a little"])
        #expect(titles(.food) == ["Appetite: Less", "Freeze-dried chicken"])
        #expect(titles(.medical) == ["Flea and tick treatment"])
        #expect(HealthLog.grouped([], filter: .all, now: now, calendar: HealthTestSupport.calendar).isEmpty)
        #expect(HealthLog.grouped(entries.filter { $0.category == .weight }, filter: .medical, now: now, calendar: HealthTestSupport.calendar).isEmpty)
    }

    @Test func onlySafeEntriesCanBeDeleted() throws {
        let fixture = try fixture()
        let context = fixture.container.mainContext
        var entries = HealthLog.entries(for: fixture.pet, unit: .kilograms)
        let check = try #require(entries.first { $0.source == .symptomCheck(fixture.check.id) })
        HealthLog.delete(check, from: fixture.pet, in: context)
        #expect(HealthLog.entries(for: fixture.pet, unit: .kilograms).count == 10)

        let weight = try #require(entries.first { $0.source == .weight(fixture.weight.id) })
        HealthLog.delete(weight, from: fixture.pet, in: context)
        entries = HealthLog.entries(for: fixture.pet, unit: .kilograms)
        #expect(entries.count == 9)
        #expect(!entries.contains { $0.category == .weight && $0.title == "4.6 kg" })
        #expect((fixture.pet.weights ?? []).isEmpty)
    }
}

@MainActor
@Suite struct HealthPresentationTests {
    @Test func weightEntryIsParsedAndRangeChecked() {
        #expect(WeightEntryCheck.parse("", unit: .kilograms) == .empty)
        #expect(WeightEntryCheck.parse("  ", unit: .kilograms) == .empty)
        #expect(WeightEntryCheck.parse("abc", unit: .kilograms) == .notANumber)
        #expect(WeightEntryCheck.parse("4.6", unit: .kilograms) == .valid(4.6))
        #expect(WeightEntryCheck.parse("4,6", unit: .kilograms) == .valid(4.6))
        #expect(WeightEntryCheck.parse("0", unit: .kilograms) == .outOfRange(0))
        #expect(WeightEntryCheck.parse("-3", unit: .kilograms) == .outOfRange(-3))
        #expect(WeightEntryCheck.parse("460", unit: .kilograms) == .outOfRange(460))
        if case .valid(let kilograms) = WeightEntryCheck.parse("10", unit: .pounds) {
            #expect(abs(kilograms - 4.536) < 0.001)
        } else {
            Issue.record("10 lb should be valid")
        }
        #expect(WeightEntryCheck.rangeText(unit: .kilograms) == "Enter a weight between 0.1 and 120 kg.")
        #expect(!WeightEntryCheck.isUnusual(4.8, comparedWith: 4.6))
        #expect(WeightEntryCheck.isUnusual(46, comparedWith: 4.6))
        #expect(WeightEntryCheck.isUnusual(2.0, comparedWith: 4.6))
        #expect(!WeightEntryCheck.isUnusual(4.6, comparedWith: nil))
    }

    @Test func weightTrendWordingFollowsTheTypedTrend() {
        let calendar = HealthTestSupport.calendar
        func trend(_ from: Double, _ to: Double, days: Int) -> WeightTrend {
            WeightTrend(startDate: HealthTestSupport.at(-days, 9), endDate: HealthTestSupport.at(0, 9), startKg: from, endKg: to, days: days, sampleCount: 2)
        }
        _ = calendar
        let overIdeal = BodyCondition.assess(score: 6, species: .cat, weightKg: 4.6)
        let gaining = trend(4.3, 4.6, days: 59)
        #expect(WeightTrendText.direction(gaining, unit: .kilograms) == .gaining)
        #expect(WeightTrendText.chip(gaining, unit: .kilograms) == "+7% in 59 days")
        #expect(WeightTrendText.shortChange(gaining, unit: .kilograms) == "+0.3 kg in 59 days")
        let gainingCopy = WeightTrendText.finding(trend: gaining, lossCheck: BodyCondition.lossRateCheck(trend: gaining, species: .cat), assessment: overIdeal, entryCount: 3, petName: "Mochi", sex: .female, unit: .kilograms)
        #expect(gainingCopy.title == "Gaining steadily")
        #expect(gainingCopy.message == "Up 0.3 kg in 59 days. With a body condition of 6 of 9, Mochi is about 10% above her estimated ideal weight.")
        #expect(gainingCopy.tone == .caution)
        #expect(gainingCopy.source == "2021 AAHA Nutrition and Weight Management Guidelines for Dogs and Cats")

        let steady = trend(4.6, 4.62, days: 30)
        #expect(WeightTrendText.direction(steady, unit: .kilograms) == .steady)
        let steadyCopy = WeightTrendText.finding(trend: steady, lossCheck: BodyCondition.lossRateCheck(trend: steady, species: .cat), assessment: BodyCondition.assess(score: 5, species: .cat, weightKg: 4.6), entryCount: 2, petName: "Mochi", sex: .female, unit: .kilograms)
        #expect(steadyCopy.title == "Holding steady")
        #expect(steadyCopy.tone == .ok)

        let fast = trend(5.0, 4.5, days: 21)
        let fastCheck = BodyCondition.lossRateCheck(trend: fast, species: .cat)
        guard case .fasterThanGuideline = fastCheck else {
            Issue.record("expected the engine to flag fast loss, got \(fastCheck)")
            return
        }
        let fastCopy = WeightTrendText.finding(trend: fast, lossCheck: fastCheck, assessment: nil, entryCount: 2, petName: "Mochi", sex: .female, unit: .kilograms)
        #expect(fastCopy.title == "Losing weight quickly")
        #expect(fastCopy.message.contains("talk to your vet"))
        #expect(fastCopy.source.contains("2014 AAHA Weight Management Guidelines"))
        #expect(fastCopy.tone == .caution)

        let none = WeightTrendText.finding(trend: nil, lossCheck: .notEnoughData, assessment: nil, entryCount: 1, petName: "Mochi", sex: .female, unit: .kilograms)
        #expect(none.title == "Not enough weights yet")
    }

    @Test func bodyConditionSentencesUseTheSpeciesIdeal() {
        let catSix = BodyCondition.assess(score: 6, species: .cat)
        #expect(BodyConditionText.resultSentence(catSix) == "Slightly above ideal. Ideal for a cat is 5; 4 is lean and not a concern.")
        let catFour = BodyCondition.assess(score: 4, species: .cat)
        #expect(BodyConditionText.category(catFour) == "Lean, not a concern")
        let catFive = BodyCondition.assess(score: 5, species: .cat)
        #expect(BodyConditionText.category(catFive) == "In the ideal range")
        let dogSeven = BodyCondition.assess(score: 7, species: .dog)
        #expect(BodyConditionText.resultSentence(dogSeven) == "Above ideal. Ideal is 4 to 5.")
        for caveat in BodyConditionCaveat.allCases {
            #expect(HealthTestSupport.problems(in: BodyConditionText.caveat(caveat, petName: "Pip"), allowing: ["Pip"]).isEmpty)
        }
    }

    @Test func intakeSummaryCountsDistinctDaysInTheWindow() {
        let now = HealthTestSupport.evening()
        func event(_ offset: Int, _ hour: Int, _ level: IntakeLevel, kind: HealthEventKind = .water) -> HealthEvent {
            let event = HealthEvent(date: HealthTestSupport.at(offset, hour), kind: kind)
            event.level = level
            return event
        }
        let events = [event(0, 8, .normal), event(0, 12, .more), event(-2, 9, .less), event(-9, 9, .normal), event(0, 9, .less, kind: .appetite)]
        let water = IntakeLogging.summary(kind: .water, events: events, now: now, calendar: HealthTestSupport.calendar)
        #expect(water.latest == .more)
        #expect(water.daysLogged == 2)
        #expect(water.windowDays == 7)
        let appetite = IntakeLogging.summary(kind: .appetite, events: events, now: now, calendar: HealthTestSupport.calendar)
        #expect(appetite.latest == .less)
        #expect(appetite.daysLogged == 1)
        #expect(IntakeLogging.summary(kind: .water, events: [], now: now, calendar: HealthTestSupport.calendar).latest == nil)
    }

    @Test func assessmentStagesBuildUpToTheFullInput() throws {
        let (container, _) = try HealthTestSupport.makeStore()
        let pets = try HealthTestSupport.samplePets(in: container.mainContext)
        let mochi = try #require(pets.first { $0.name == "Mochi" })
        let full = mochi.assessmentInput()
        #expect(AssessmentStage.symptoms.input(from: full) == full)
        let weightOnly = AssessmentStage.weight.input(from: full)
        #expect(weightOnly.weights == full.weights)
        #expect(weightOnly.snackDays.isEmpty)
        #expect(weightOnly.treatments.isEmpty)
        let food = AssessmentStage.food.input(from: full)
        #expect(food.snackDays == full.snackDays)
        #expect(food.treatments.isEmpty)
        #expect(AssessmentStage.treatments.input(from: full).vaccineRecords == full.vaccineRecords)

        let now = HealthTestSupport.evening()
        let calendar = HealthTestSupport.calendar
        let complete = HealthAssessment.run(input: full, now: now, calendar: calendar)
        let partial = HealthAssessment.run(input: weightOnly, now: now, calendar: calendar)
        #expect(partial.finding(.bodyCondition) == complete.finding(.bodyCondition))
        #expect(partial.finding(.weightTrend) == complete.finding(.weightTrend))
        #expect(HealthAssessment.run(input: food, now: now, calendar: calendar).finding(.treats) == complete.finding(.treats))

        let record = try AssessmentRunner.store(complete, for: mochi, in: container.mainContext)
        #expect(record.pet === mochi)
        #expect(record.onTrackCount == complete.counts.onTrack)
        #expect(record.watchCount == complete.counts.watch + complete.counts.urgent)
        #expect(record.missingCount == complete.counts.notEnoughData)
        #expect(try AssessmentReport.decoded(from: record.payload) == complete)
    }
}
