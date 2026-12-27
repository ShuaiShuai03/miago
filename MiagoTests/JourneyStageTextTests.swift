import Foundation
import MiagoKit
import Testing
@testable import Miago

@MainActor
struct JourneyStageTextTests {
    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    private let now = Date(timeIntervalSince1970: 1_798_000_000)

    private func result(_ species: Species, years: Int, months: Int = 0, lifespan: Double? = nil) -> LifeStageResult? {
        let birth = calendar.date(byAdding: DateComponents(year: -years, month: -months), to: now)
        let profile = PetProfile(species: species, birthDate: birth, expectedLifespanYears: lifespan, breedIsVerified: lifespan != nil)
        return LifeStages.stage(for: profile, at: now, calendar: calendar)
    }

    private func subtitle(_ step: JourneyStepKind, species: Species, result: LifeStageResult?, state: JourneyStepState = .upcoming, sex: Sex = .female) -> String {
        StageText.timelineSubtitle(
            step: step,
            state: state,
            species: species,
            petName: "Pip",
            pronouns: PetPronouns(sex: sex),
            result: result,
            seniorThresholdUnknown: result?.seniorThresholdUnknown ?? (species == .dog),
            homeDate: nil,
            welcomeDaysTotal: LifeStages.welcomeHomeDays
        )
    }

    @Test func catTimelineUsesTheEngineBands() {
        let adult = result(.cat, years: 3)
        #expect(subtitle(.juvenile, species: .cat, result: adult) == "Birth to 1 year")
        #expect(subtitle(.adult, species: .cat, result: adult) == "1 to 10 years · young, then mature")
        #expect(subtitle(.senior, species: .cat, result: adult) == "Over 10 years")
        #expect(subtitle(.preparing, species: .cat, result: adult) == "Getting home and family ready")
        #expect(subtitle(.welcomeHome, species: .cat, result: adult) == "The first 30 days")
        #expect(subtitle(.comfortCare, species: .cat, result: adult) == "When the time comes")
        #expect(subtitle(.comfortCare, species: .cat, result: adult, state: .now) == "Taking each day as it comes")
        #expect(subtitle(.remembrance, species: .cat, result: adult) == "Her story, kept")
        #expect(subtitle(.remembrance, species: .cat, result: adult, sex: .unknown) == "Their story, kept")
    }

    @Test func dogSeniorTimingIsNeverInventedWithoutAVerifiedBreed() {
        let unknown = result(.dog, years: 13)
        #expect(unknown?.seniorThresholdUnknown == true)
        let text = subtitle(.senior, species: .dog, result: unknown)
        #expect(text == "Senior timing depends on breed and size. Confirm Pip’s breed in the profile, or ask your vet.")
        #expect(text.rangeOfCharacter(from: .decimalDigits) == nil)
        #expect(subtitle(.senior, species: .dog, result: nil).rangeOfCharacter(from: .decimalDigits) == nil)

        let why = StageGuideText.why(step: .senior, species: .dog, petName: "Pip", breedName: nil, result: unknown, seniorThresholdUnknown: true)
        #expect(why.first == "Dogs are counted as senior in the last quarter of their expected lifespan, which depends on breed and size.")
        #expect(why.joined(separator: " ").rangeOfCharacter(from: .decimalDigits) == nil)
        #expect(why.joined(separator: " ").contains("ask your vet"))
    }

    @Test func dogSeniorTimingComesFromTheEngineWhenTheBreedIsVerified() {
        let known = result(.dog, years: 13, lifespan: 13.2)
        #expect(known?.stage == .senior)
        #expect(subtitle(.senior, species: .dog, result: known) == "From about 10 years · the last quarter of their expected lifespan")
        let why = StageGuideText.why(step: .senior, species: .dog, petName: "Sunny", breedName: "Golden Retriever", result: known, seniorThresholdUnknown: false)
        #expect(why.count == 2)
        #expect(why.last == "For Golden Retriever, with a typical lifespan of about 13 years, that is from about 10 years.")
    }

    @Test func dogTimelineUsesTheEngineBands() {
        let puppy = result(.dog, years: 0, months: 5)
        #expect(subtitle(.juvenile, species: .dog, result: puppy) == "Birth to 6–9 months")
        #expect(subtitle(.adult, species: .dog, result: puppy) == "From 6–9 months · mature from 3–4 years")
    }

    @Test func welcomeSubtitleShowsTheMonthTheyCameHome() {
        let home = calendar.date(from: DateComponents(year: 2023, month: 10, day: 3, hour: 12)) ?? now
        let text = StageText.timelineSubtitle(
            step: .welcomeHome, state: .done, species: .cat, petName: "Mochi", pronouns: PetPronouns(sex: .female),
            result: nil, seniorThresholdUnknown: false, homeDate: home, welcomeDaysTotal: 30
        )
        #expect(text.hasSuffix(" · the first 30 days"))
        #expect(text.contains("2023"))
    }

    @Test func currentStageDescriptionIsTwoSentences() {
        let cat = result(.cat, years: 3)
        let description = cat.map { StageText.currentDescription(species: .cat, result: $0) }
        #expect(description == "Young adult, 1 to 6 years. Steady routines, a healthy weight and a check-up at least once a year matter most.")
        let mature = result(.cat, years: 8)
        #expect(mature.map { StageText.bandSentence(species: .cat, result: $0) } == "Mature adult, 7 to 10 years.")
        let seniorCat = result(.cat, years: 12)
        #expect(seniorCat.map { StageText.currentDescription(species: .cat, result: $0) } == "Senior, over 10 years. Comfort, regular weigh-ins and a check-up at least every 6 months matter most.")
        let puppy = result(.dog, years: 0, months: 5)
        #expect(puppy.map { StageText.currentDescription(species: .dog, result: $0) } == "Puppy, birth to 6–9 months. The vaccine series, gentle new experiences and steady growth matter most.")
        let adultDog = result(.dog, years: 2)
        #expect(adultDog.map { StageText.mattersSentence(species: .dog, stage: $0.stage) } == "Steady routines, a healthy weight and a check-up every 6 to 12 months matter most.")
    }

    @Test func everyStageAndSpeciesHasADescription() {
        let cases: [(Species, Int, Int, Double?)] = [
            (.cat, 0, 4, nil), (.cat, 3, 0, nil), (.cat, 8, 0, nil), (.cat, 12, 0, nil),
            (.dog, 0, 4, nil), (.dog, 2, 0, nil), (.dog, 6, 0, nil), (.dog, 12, 0, 12)
        ]
        for (species, years, months, lifespan) in cases {
            let stage = result(species, years: years, months: months, lifespan: lifespan)
            #expect(stage != nil)
            if let stage {
                let text = StageText.currentDescription(species: species, result: stage)
                #expect(text.split(separator: ".").count >= 2)
                #expect(!text.contains("  "))
            }
        }
    }

    @Test func sourceLineNamesTheRightGuideline() {
        #expect(StageText.sourceLine(for: .cat) == "Cat life stages follow the 2021 AAHA/AAFP Feline Life Stage Guidelines.")
        #expect(StageText.sourceLine(for: .dog) == "Dog life stages follow the 2019 AAHA Canine Life Stage Guidelines.")
        #expect(StageText.citation([.aaha2019CanineLifeStage]) == "2019 AAHA Canine Life Stage Guidelines")
        #expect(StageText.citation([.aaha2019CanineLifeStage, .mcmillan2024]) == "2019 AAHA Canine Life Stage Guidelines; breed lifespan from Scientific Reports, 2024")
    }

    @Test func whyTextExplainsEachStageFromTheBands() {
        #expect(StageGuideText.why(step: .juvenile, species: .cat, petName: "Pip", breedName: nil, result: result(.cat, years: 0, months: 4), seniorThresholdUnknown: false) == ["Cats are counted as kittens from birth to 1 year."])
        #expect(StageGuideText.why(step: .adult, species: .cat, petName: "Pip", breedName: nil, result: result(.cat, years: 3), seniorThresholdUnknown: false) == ["Cats are counted as adults from 1 year: young adults first, then mature adults from 7 years until their 10th birthday."])
        let upcoming = StageGuideText.why(step: .senior, species: .cat, petName: "Pip", breedName: nil, result: result(.cat, years: 3), seniorThresholdUnknown: false)
        #expect(upcoming.first == "Cats are counted as senior after their 10th birthday.")
        #expect(upcoming.count == 2)
        let current = StageGuideText.why(step: .senior, species: .cat, petName: "Pip", breedName: nil, result: result(.cat, years: 12), seniorThresholdUnknown: false)
        #expect(current == ["Cats are counted as senior after their 10th birthday."])
        let puppy = StageGuideText.why(step: .juvenile, species: .dog, petName: "Pip", breedName: nil, result: result(.dog, years: 0, months: 4), seniorThresholdUnknown: true)
        #expect(puppy == ["Dogs are counted as puppies until fast growth ends, at about 6–9 months. Miago uses 9 months."])
        #expect(StageGuideText.whyTitle(step: .senior, species: .dog, isCurrent: true) == "Why senior now")
        #expect(StageGuideText.whyTitle(step: .juvenile, species: .cat, isCurrent: true) == "Why kitten now")
        #expect(StageGuideText.whyTitle(step: .adult, species: .cat, isCurrent: false) == "About this stage")
        #expect(StageGuideText.heroTitle(step: .senior, species: .dog, petName: "Sunny") == "Sunny’s senior years")
    }

    @Test func journeyStepKindsMatchTheEngineSteps() {
        for step in JourneyStep.allCases {
            #expect(JourneyStepKind(step).rawValue == step.rawValue)
        }
        #expect(JourneyStepKind.juvenile.title(for: .cat) == "Kitten")
        #expect(JourneyStepKind.juvenile.title(for: .dog) == "Puppy")
        #expect(LifeStage.matureAdult.journeyStep == .adult)
    }
}
