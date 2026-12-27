import Foundation
import Testing
@testable import MiagoKit

@Suite struct VaccineTests {
    let calendar = Fixture.utc
    let now = Fixture.now

    func step(_ plan: VaccinePlan, _ id: String) -> VaccineStep? {
        plan.steps.first { $0.id == id }
    }

    @Test func fiveMonthPuppyWithTwoLoggedDoses() throws {
        let birth = Fixture.date(2026, 7, 27)
        let profile = PetProfile(species: .dog, birthDate: birth, region: .other)
        let records = [
            VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 9, 21)),
            VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 10, 19))
        ]
        let plan = Vaccines.plan(profile: profile, records: records, now: now, calendar: calendar)
        #expect(step(plan, "core.series.1")?.state == .done)
        #expect(step(plan, "core.series.2")?.state == .done)
        let third = try #require(step(plan, "core.series.3"))
        #expect(third.state == .overdue)
        #expect(third.doseNumber == 3)
        #expect(third.dueWindow?.earliest == Fixture.date(2026, 11, 16))
        #expect(third.dueWindow?.latest == Fixture.date(2026, 11, 16))
        #expect(third.basis == .coreSeries(notBeforeWeeks: 6, intervalWeeksLow: 3, intervalWeeksHigh: 4, finalDoseAtOrAfterWeeks: 16))
        #expect(third.references == [.wsava2024Vaccination])
        #expect(step(plan, "core.series.4") == nil)
        let booster = try #require(step(plan, "core.firstBooster"))
        #expect(booster.state == .upcoming)
        #expect(booster.discussFrom == Fixture.date(2027, 1, 25))
        #expect(booster.dueWindow == nil)
        let adult = try #require(step(plan, "core.adultBooster.1"))
        #expect(adult.state == .upcoming)
        #expect(adult.dueWindow?.earliest == Fixture.date(2029, 7, 27))
        #expect(step(plan, "rabies.localRule")?.state == .askVet)
        #expect(step(plan, "leptospirosis")?.state == .askVet)
        #expect(plan.nextStep?.id == "core.series.3")
        #expect(plan.count(of: .done) == 2)
        #expect(plan.caveats.contains(.vetPlanComesFirst))
        let dated = plan.steps.compactMap(\.sortDate)
        #expect(dated == dated.sorted())
    }

    @Test func puppyInMainlandChinaGetsTheDatedRabiesStep() throws {
        let profile = PetProfile(species: .dog, birthDate: Fixture.date(2026, 7, 27), region: .mainlandChina)
        let plan = Vaccines.plan(profile: profile, records: [], now: now, calendar: calendar)
        let rabies = try #require(step(plan, "rabies.first"))
        #expect(rabies.state == .dueNow)
        #expect(rabies.dueWindow?.earliest == Fixture.date(2026, 10, 27))
        #expect(rabies.basis == .rabiesMainlandChinaDogs(firstDoseAtMonths: 3, boosterEveryYears: 1))
        #expect(rabies.references.first == .chinaAnimalEpidemicPreventionLaw)
        #expect(rabies.caveats.contains(.cityRulesVary))
        #expect(plan.references.contains(.chinaAnimalEpidemicPreventionLaw))
        let younger = PetProfile(species: .dog, birthDate: Fixture.date(2026, 11, 1), region: .mainlandChina)
        #expect(step(Vaccines.plan(profile: younger, records: [], now: now, calendar: calendar), "rabies.first")?.state == .upcoming)
        let cat = PetProfile(species: .cat, birthDate: Fixture.date(2026, 7, 27), region: .mainlandChina)
        let catPlan = Vaccines.plan(profile: cat, records: [], now: now, calendar: calendar)
        #expect(step(catPlan, "rabies.first") == nil)
        #expect(step(catPlan, "rabies.localRule")?.state == .askVet)
    }

    @Test func rabiesBoosterInMainlandChinaIsAnnual() throws {
        let profile = PetProfile(species: .dog, birthDate: Fixture.date(2022, 3, 1), region: .mainlandChina)
        let lapsed = Vaccines.plan(profile: profile, records: [VaccineRecord(type: .rabies, date: Fixture.date(2025, 12, 20))], now: now, calendar: calendar)
        #expect(step(lapsed, "rabies.first")?.state == .done)
        let overdue = try #require(step(lapsed, "rabies.booster.1"))
        #expect(overdue.state == .overdue)
        #expect(overdue.dueWindow?.earliest == Fixture.date(2026, 12, 20))
        let current = Vaccines.plan(profile: profile, records: [VaccineRecord(type: .rabies, date: Fixture.date(2026, 2, 1))], now: now, calendar: calendar)
        #expect(step(current, "rabies.booster.1")?.state == .upcoming)
        let dueToday = Vaccines.plan(profile: profile, records: [VaccineRecord(type: .rabies, date: Fixture.date(2025, 12, 27))], now: now, calendar: calendar)
        #expect(step(dueToday, "rabies.booster.1")?.state == .dueNow)
    }

    @Test func adultCatBoostedThisYear() throws {
        let birth = Fixture.date(2021, 4, 5)
        let profile = PetProfile(species: .cat, birthDate: birth, region: .europe, lifestyle: .indoors)
        let records = [
            VaccineRecord(type: .coreCombination, date: Fixture.date(2021, 5, 31)),
            VaccineRecord(type: .coreCombination, date: Fixture.date(2021, 6, 28)),
            VaccineRecord(type: .coreCombination, date: Fixture.date(2021, 7, 26)),
            VaccineRecord(type: .coreCombination, date: Fixture.date(2021, 10, 11)),
            VaccineRecord(type: .coreCombination, date: Fixture.date(2024, 4, 8)),
            VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 3, 16)),
            VaccineRecord(type: .rabies, date: Fixture.date(2021, 7, 26))
        ]
        let plan = Vaccines.plan(profile: profile, records: records.shuffled(), now: now, calendar: calendar)
        #expect(plan.steps.filter { $0.kind == .coreSeriesDose }.map(\.state) == [.done, .done, .done])
        #expect(step(plan, "core.firstBooster")?.state == .done)
        #expect(step(plan, "core.adultBooster.1")?.state == .done)
        #expect(step(plan, "core.adultBooster.2")?.state == .done)
        let next = try #require(step(plan, "core.adultBooster.3"))
        #expect(next.state == .upcoming)
        #expect(next.dueWindow?.earliest == Fixture.date(2029, 3, 16))
        #expect(next.dueWindow?.latest == nil)
        #expect(next.caveats.contains(.higherRiskCatsMayNeedAnnual))
        #expect(plan.count(of: .overdue) == 0)
        #expect(plan.count(of: .dueNow) == 0)
        #expect(step(plan, "rabies.first")?.state == .done)
        #expect(step(plan, "rabies.localRule")?.state == .askVet)
        #expect(step(plan, "felineLeukaemia") == nil)
        #expect(plan.nextStep?.id == "core.adultBooster.3")
    }

    @Test func adultBoosterBecomesDueAfterThreeYears() {
        let profile = PetProfile(species: .dog, birthDate: Fixture.date(2018, 4, 5))
        let records = [VaccineRecord(type: .coreCombination, date: Fixture.date(2019, 6, 1)), VaccineRecord(type: .coreCombination, date: Fixture.date(2023, 5, 1))]
        let plan = Vaccines.plan(profile: profile, records: records, now: now, calendar: calendar)
        #expect(step(plan, "core.initial")?.state == .done)
        #expect(step(plan, "core.adultBooster.1")?.state == .done)
        #expect(step(plan, "core.adultBooster.2")?.state == .dueNow)
        #expect(step(plan, "core.adultBooster.2")?.dueWindow?.earliest == Fixture.date(2026, 5, 1))
        #expect(step(plan, "core.firstBooster") == nil)

        let juvenileSeriesOnly = [VaccineRecord(type: .coreCombination, date: Fixture.date(2018, 8, 1)), VaccineRecord(type: .coreCombination, date: Fixture.date(2023, 5, 1))]
        let later = Vaccines.plan(profile: profile, records: juvenileSeriesOnly, now: now, calendar: calendar)
        #expect(step(later, "core.firstBooster")?.state == .done)
        #expect(step(later, "core.adultBooster.1")?.state == .dueNow)
        #expect(step(later, "core.adultBooster.1")?.dueWindow?.earliest == Fixture.date(2026, 5, 1))
    }

    @Test func petWithNoRecords() throws {
        let adultDog = PetProfile(species: .dog, birthDate: Fixture.date(2022, 1, 1))
        let dogPlan = Vaccines.plan(profile: adultDog, records: [], now: now, calendar: calendar)
        let initial = try #require(step(dogPlan, "core.initial"))
        #expect(initial.state == .dueNow)
        #expect(initial.kind == .coreInitialDose)
        #expect(step(dogPlan, "core.second") == nil)
        #expect(step(dogPlan, "core.adultBooster.1") == nil)
        #expect(!dogPlan.hasLoggedDoses)
        #expect(dogPlan.nextStep?.id == "core.initial")

        let adultCat = PetProfile(species: .cat, birthDate: Fixture.date(2022, 1, 1), lifestyle: .both)
        let catPlan = Vaccines.plan(profile: adultCat, records: [], now: now, calendar: calendar)
        #expect(step(catPlan, "core.initial")?.state == .dueNow)
        #expect(step(catPlan, "core.second")?.state == .upcoming)
        #expect(step(catPlan, "felineLeukaemia")?.basis == .felineLeukaemiaWhereEndemic(underOneYear: false, outdoorAccess: true))

        let unknownAge = Vaccines.plan(profile: PetProfile(species: .dog), records: [], now: now, calendar: calendar)
        #expect(unknownAge.needsBirthDate)
        #expect(step(unknownAge, "core.initial")?.state == .askVet)
        #expect(unknownAge.caveats.contains(.birthDateMissing))
        #expect(unknownAge.count(of: .dueNow) == 0)
    }

    @Test func youngKittenGetsAProjectedSeries() throws {
        let profile = PetProfile(species: .cat, birthDate: Fixture.date(2026, 11, 8))
        let plan = Vaccines.plan(profile: profile, records: [], now: now, calendar: calendar)
        let first = try #require(step(plan, "core.series.1"))
        #expect(first.state == .dueNow)
        #expect(first.dueWindow == DateWindow(earliest: Fixture.date(2026, 12, 20), latest: Fixture.date(2027, 1, 3)))
        let second = try #require(step(plan, "core.series.2"))
        #expect(second.state == .upcoming)
        #expect(second.dueWindow == DateWindow(earliest: Fixture.date(2027, 1, 24), latest: Fixture.date(2027, 1, 31)))
        let third = try #require(step(plan, "core.series.3"))
        #expect(third.dueWindow == DateWindow(earliest: Fixture.date(2027, 2, 28), latest: Fixture.date(2027, 2, 28)))
        #expect(third.caveats.contains(.seriesMayContinueLongerAtHigherRisk))
        #expect(step(plan, "core.series.4") == nil)
        #expect(step(plan, "core.firstBooster")?.state == .upcoming)
        #expect(step(plan, "core.adultBooster.1")?.dueWindow?.earliest == Fixture.date(2029, 11, 8))
        #expect(step(plan, "felineLeukaemia")?.basis == .felineLeukaemiaWhereEndemic(underOneYear: true, outdoorAccess: false))
        let tooYoung = Vaccines.plan(profile: PetProfile(species: .cat, birthDate: Fixture.date(2026, 12, 1)), records: [], now: now, calendar: calendar)
        #expect(step(tooYoung, "core.series.1")?.state == .upcoming)
    }

    @Test func firstBoosterBecomesAskVetOnceTheSeriesIsComplete() {
        let profile = PetProfile(species: .dog, birthDate: Fixture.date(2026, 3, 2))
        let records = [
            VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 4, 27)),
            VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 5, 25)),
            VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 6, 22))
        ]
        let plan = Vaccines.plan(profile: profile, records: records, now: now, calendar: calendar)
        #expect(plan.steps.filter { $0.kind == .coreSeriesDose && $0.state == .done }.count == 3)
        #expect(step(plan, "core.series.4") == nil)
        #expect(step(plan, "core.firstBooster")?.state == .askVet)
        #expect(step(plan, "core.firstBooster")?.caveats == [.guidelinesDifferOnTiming])
        #expect(step(plan, "core.adultBooster.1")?.state == .upcoming)
        #expect(plan.count(of: .overdue) == 0)
        #expect(plan.count(of: .dueNow) == 0)
    }

    @Test func recordsWithoutBirthDateAreKeptAndTheNextBoosterIsDated() {
        let plan = Vaccines.plan(profile: PetProfile(species: .cat), records: [VaccineRecord(type: .coreCombination, date: Fixture.date(2025, 6, 1))], now: now, calendar: calendar)
        #expect(step(plan, "core.logged.1")?.state == .done)
        #expect(step(plan, "core.adultBooster.1")?.state == .upcoming)
        #expect(step(plan, "core.adultBooster.1")?.dueWindow?.earliest == Fixture.date(2028, 6, 1))
    }
}
