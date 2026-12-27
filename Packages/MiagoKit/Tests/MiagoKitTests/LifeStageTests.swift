import Foundation
import Testing
@testable import MiagoKit

@Suite struct LifeStageTests {
    let calendar = Fixture.utc

    func cat(at date: Date) -> LifeStageResult? {
        LifeStages.stage(for: PetProfile(species: .cat, birthDate: Fixture.date(2016, 3, 10)), at: date, calendar: calendar)
    }

    @Test func catBoundaries() throws {
        #expect(cat(at: Fixture.date(2017, 3, 9))?.stage == .juvenile)
        #expect(cat(at: Fixture.date(2017, 3, 9))?.subStage == .kitten)
        #expect(cat(at: Fixture.date(2017, 3, 10))?.stage == .youngAdult)
        #expect(cat(at: Fixture.date(2023, 3, 9))?.stage == .youngAdult)
        #expect(cat(at: Fixture.date(2023, 3, 10))?.stage == .matureAdult)
        #expect(cat(at: Fixture.date(2026, 3, 10))?.stage == .matureAdult)
        #expect(cat(at: Fixture.date(2026, 3, 11))?.stage == .senior)
        let mature = try #require(cat(at: Fixture.date(2025, 1, 1)))
        #expect(mature.nextStage == .senior)
        #expect(mature.nextStageDate == Fixture.date(2026, 3, 11))
        #expect(mature.seniorStartsAtYears == 10)
        #expect(!mature.seniorThresholdUnknown)
        #expect(!mature.breedDataUsed)
        #expect(mature.references == [.aahaAafp2021FelineLifeStage])
        #expect(cat(at: Fixture.date(2016, 3, 9)) == nil)
    }

    @Test func dogJuvenileAndAdultBoundaries() throws {
        let profile = PetProfile(species: .dog, birthDate: Fixture.date(2022, 1, 15))
        func stage(_ date: Date) -> LifeStageResult? { LifeStages.stage(for: profile, at: date, calendar: calendar) }
        #expect(stage(Fixture.date(2022, 6, 1))?.stage == .juvenile)
        #expect(stage(Fixture.date(2022, 6, 1))?.isInTransitionWindow == false)
        #expect(stage(Fixture.date(2022, 8, 1))?.stage == .juvenile)
        #expect(stage(Fixture.date(2022, 8, 1))?.isInTransitionWindow == true)
        #expect(stage(Fixture.date(2022, 10, 14))?.stage == .juvenile)
        #expect(stage(Fixture.date(2022, 10, 15))?.stage == .youngAdult)
        #expect(stage(Fixture.date(2025, 6, 1))?.stage == .youngAdult)
        #expect(stage(Fixture.date(2025, 6, 1))?.isInTransitionWindow == true)
        #expect(stage(Fixture.date(2026, 1, 14))?.stage == .youngAdult)
        #expect(stage(Fixture.date(2026, 1, 15))?.stage == .matureAdult)
    }

    @Test func smallAndGiantDogsBecomeSeniorAtDifferentAges() throws {
        let small = PetProfile(species: .dog, birthDate: Fixture.date(2016, 1, 1), sizeClass: .small, expectedLifespanYears: 14, breedIsVerified: true)
        let giant = PetProfile(species: .dog, birthDate: Fixture.date(2016, 1, 1), sizeClass: .giant, expectedLifespanYears: 8, breedIsVerified: true)
        #expect(LifeStages.seniorStartsAtYears(for: small) == 10.5)
        #expect(LifeStages.seniorStartsAtYears(for: giant) == 6)
        let smallAtSeven = try #require(LifeStages.stage(for: small, at: Fixture.date(2023, 1, 1), calendar: calendar))
        let giantAtSeven = try #require(LifeStages.stage(for: giant, at: Fixture.date(2023, 1, 1), calendar: calendar))
        #expect(smallAtSeven.stage == .matureAdult)
        #expect(giantAtSeven.stage == .senior)
        #expect(giantAtSeven.breedDataUsed)
        #expect(giantAtSeven.seniorBasis == .shareOfExpectedLifespan(expectedYears: 8, seniorShare: 0.75))
        #expect(LifeStages.stage(for: giant, at: Fixture.date(2021, 12, 25), calendar: calendar)?.stage == .matureAdult)
        #expect(LifeStages.stage(for: giant, at: Fixture.date(2022, 1, 3), calendar: calendar)?.stage == .senior)
        #expect(LifeStages.stage(for: small, at: Fixture.date(2026, 6, 25), calendar: calendar)?.stage == .matureAdult)
        #expect(LifeStages.stage(for: small, at: Fixture.date(2026, 7, 5), calendar: calendar)?.stage == .senior)
        #expect(smallAtSeven.nextStage == .senior)
        #expect(smallAtSeven.references.contains(.mcmillan2024))
    }

    @Test func dogWithoutTrustedLifespanStaysAdultWithUnknownThreshold() throws {
        let noBreed = PetProfile(species: .dog, birthDate: Fixture.date(2012, 5, 1), sizeClass: .large)
        let photoBreed = PetProfile(species: .dog, birthDate: Fixture.date(2012, 5, 1), sizeClass: .giant, expectedLifespanYears: 8, breedIsVerified: false)
        for profile in [noBreed, photoBreed] {
            let result = try #require(LifeStages.stage(for: profile, at: Fixture.now, calendar: calendar))
            #expect(result.stage == .matureAdult)
            #expect(result.seniorThresholdUnknown)
            #expect(result.seniorBasis == .unknown)
            #expect(result.seniorStartsAtYears == nil)
            #expect(!result.breedDataUsed)
            #expect(result.nextStage == nil)
        }
        #expect(LifeStages.seniorStartsAtYears(for: photoBreed) == nil)
    }

    @Test func missingBirthDateGivesNoStage() {
        #expect(LifeStages.stage(for: PetProfile(species: .dog), at: Fixture.now, calendar: calendar) == nil)
    }

    @Test func wellnessExamFrequencies() {
        #expect(LifeStages.wellnessExam(species: .dog, stage: .youngAdult).everyMonthsLow == 6)
        #expect(LifeStages.wellnessExam(species: .dog, stage: .matureAdult).everyMonthsHigh == 12)
        #expect(LifeStages.wellnessExam(species: .dog, stage: .senior).everyMonthsHigh == 6)
        #expect(LifeStages.wellnessExam(species: .dog, stage: .juvenile).followsVaccineSeries)
        #expect(LifeStages.wellnessExam(species: .cat, stage: .youngAdult).everyMonthsHigh == 12)
        #expect(LifeStages.wellnessExam(species: .cat, stage: .senior).everyMonthsHigh == 6)
        #expect(LifeStages.wellnessExam(species: .cat, stage: .senior).reference == .aahaAafp2021FelineLifeStage)
    }

    @Test func bandsCoverBothSpecies() {
        #expect(LifeStages.bands.filter { $0.species == .cat }.map(\.stage) == [.juvenile, .youngAdult, .matureAdult, .senior])
        #expect(LifeStages.bands.filter { $0.species == .dog }.map(\.stage) == [.juvenile, .youngAdult, .matureAdult, .senior])
        #expect(LifeStages.bands.first { $0.species == .dog && $0.stage == .senior }?.startsAtShareOfLifespan == 0.75)
        #expect(Set(LifeStages.bands.map(\.id)).count == LifeStages.bands.count)
    }

    @Test func journeyForPreparingPet() {
        let journey = LifeStages.journey(profile: PetProfile(species: .cat), status: .preparing, homeDate: nil, welcomeFinished: false, now: Fixture.now, calendar: calendar)
        #expect(journey.current == .preparing)
        #expect(journey.steps.map(\.step) == JourneyStep.allCases)
        #expect(journey.steps.map(\.state) == [.now, .upcoming, .upcoming, .upcoming, .upcoming, .upcoming, .upcoming])
    }

    @Test func journeyDuringWelcomeWindow() {
        let kitten = PetProfile(species: .cat, birthDate: Fixture.date(2026, 9, 20))
        let journey = LifeStages.journey(profile: kitten, status: .active, homeDate: Fixture.date(2026, 12, 20), welcomeFinished: false, now: Fixture.now, calendar: calendar)
        #expect(journey.current == .welcomeHome)
        #expect(journey.welcomeDayNumber == 8)
        #expect(journey.welcomeDaysTotal == 30)
        #expect(journey.steps.map(\.state) == [.done, .now, .upcoming, .upcoming, .upcoming, .upcoming, .upcoming])
        let adult = PetProfile(species: .cat, birthDate: Fixture.date(2021, 9, 20))
        let adopted = LifeStages.journey(profile: adult, status: .active, homeDate: Fixture.date(2026, 12, 20), welcomeFinished: false, now: Fixture.now, calendar: calendar)
        #expect(adopted.steps.map(\.state) == [.done, .now, .done, .upcoming, .upcoming, .upcoming, .upcoming])
    }

    @Test func journeyByLifeStage() {
        let adult = PetProfile(species: .cat, birthDate: Fixture.date(2023, 10, 3))
        let journey = LifeStages.journey(profile: adult, status: .active, homeDate: Fixture.date(2024, 1, 5), welcomeFinished: true, now: Fixture.now, calendar: calendar)
        #expect(journey.current == .adult)
        #expect(journey.steps.map(\.state) == [.done, .done, .done, .now, .upcoming, .upcoming, .upcoming])
        #expect(journey.state(of: .senior) == .upcoming)
        #expect(journey.steps.first { $0.step == .adult }?.startDate == Fixture.date(2024, 10, 3))
        let lateWelcome = LifeStages.journey(profile: adult, status: .active, homeDate: Fixture.date(2026, 10, 1), welcomeFinished: false, now: Fixture.now, calendar: calendar)
        #expect(lateWelcome.current == .adult)
        let senior = PetProfile(species: .cat, birthDate: Fixture.date(2013, 2, 1))
        #expect(LifeStages.journey(profile: senior, status: .active, homeDate: nil, welcomeFinished: true, now: Fixture.now, calendar: calendar).current == .senior)
    }

    @Test func journeyForComfortCareAndRemembrance() {
        let senior = PetProfile(species: .dog, birthDate: Fixture.date(2013, 2, 1))
        let comfort = LifeStages.journey(profile: senior, status: .comfortCare, homeDate: nil, welcomeFinished: true, now: Fixture.now, calendar: calendar)
        #expect(comfort.current == .comfortCare)
        #expect(comfort.steps.map(\.state) == [.done, .done, .done, .done, .done, .now, .upcoming])
        let remembered = LifeStages.journey(profile: senior, status: .remembered, homeDate: nil, welcomeFinished: true, now: Fixture.now, calendar: calendar)
        #expect(remembered.current == .remembrance)
        #expect(remembered.steps.map(\.state) == [.done, .done, .done, .done, .done, .done, .now])
    }

    @Test func journeyWithoutBirthDateHasNoCurrentLifeStep() {
        let journey = LifeStages.journey(profile: PetProfile(species: .dog), status: .active, homeDate: nil, welcomeFinished: true, now: Fixture.now, calendar: calendar)
        #expect(journey.current == nil)
        #expect(journey.needsBirthDate)
        #expect(journey.seniorThresholdUnknown)
        #expect(journey.steps.map(\.state) == [.done, .done, .upcoming, .upcoming, .upcoming, .upcoming, .upcoming])
    }
}
