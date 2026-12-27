import Foundation
import MiagoKit
import Testing
@testable import Miago

@MainActor
struct JourneyTextTests {
    private let locale = Locale(identifier: "en_GB")

    private var calendar: Calendar {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(identifier: "UTC") ?? .gmt
        return calendar
    }

    private func date(_ year: Int, _ month: Int, _ day: Int) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: 12)) ?? .distantPast
    }

    private func summary(good: Int, mixed: Int, hard: Int, hardInLastSeven: Int, window: Int = 14) -> DayDiarySummary {
        DayDiarySummary(
            windowDays: window,
            loggedDays: good + mixed + hard,
            goodDays: good,
            mixedDays: mixed,
            hardDays: hard,
            hardDaysInLastSeven: hardInLastSeven,
            loggedDaysInLastSeven: min(7, good + mixed + hard),
            lastEntryDate: nil,
            goodTagCounts: [],
            hardTagCounts: []
        )
    }

    @Test func pronounsFollowTheSexWhenKnown() {
        let female = PetPronouns(sex: .female)
        #expect(female.subject == "she")
        #expect(female.object == "her")
        #expect(female.possessive == "her")
        #expect(female.reflexive == "herself")
        #expect(female.possessiveCapitalized == "Her")

        let male = PetPronouns(sex: .male)
        #expect(male.subject == "he")
        #expect(male.object == "him")
        #expect(male.possessive == "his")
        #expect(male.reflexive == "himself")
        #expect(male.subjectCapitalized == "He")

        let unknown = PetPronouns(sex: .unknown)
        #expect(unknown.subject == "they")
        #expect(unknown.object == "them")
        #expect(unknown.possessive == "their")
        #expect(unknown.reflexive == "themselves")
        #expect(unknown.possessiveCapitalized == "Their")
    }

    @Test func pronounSentencesUseTheHelper() {
        #expect(JourneyText.storySection(PetPronouns(sex: .female)) == "Her story")
        #expect(JourneyText.storyKept(PetPronouns(sex: .male)) == "His story, kept")
        #expect(JourneyText.mostlySelf(PetPronouns(sex: .unknown)) == "Mostly themselves")
        #expect(JourneyText.passedAwayMessage(PetPronouns(sex: .female)) == "Her reminders will stop. Her records and photos stay, and you can undo this in her profile.")
        #expect(JourneyText.passedAwayMessage(PetPronouns(sex: .unknown)) == "Their reminders will stop. Their records and photos stay, and you can undo this in their profile.")
        #expect(DiaryText.dayTag("groomedSelf", pronouns: PetPronouns(sex: .male)) == "Groomed himself")
    }

    @Test func yearsTogetherSpellsOutWholeYears() {
        #expect(JourneyText.yearsTogether(from: date(2023, 12, 27), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "Three years together")
        #expect(JourneyText.yearsTogether(from: date(2023, 12, 28), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "Two years together")
        #expect(JourneyText.yearsTogether(from: date(2025, 12, 27), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "One year together")
        #expect(JourneyText.yearsTogether(from: date(2013, 11, 2), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "Thirteen years together")
    }

    @Test func timeTogetherFallsBackToMonthsAndDays() {
        #expect(JourneyText.yearsTogether(from: date(2026, 7, 20), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "Five months together")
        #expect(JourneyText.yearsTogether(from: date(2026, 11, 25), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "One month together")
        #expect(JourneyText.yearsTogether(from: date(2026, 12, 15), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "Twelve days together")
        #expect(JourneyText.yearsTogether(from: date(2026, 12, 26), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "One day together")
        #expect(JourneyText.yearsTogether(from: date(2026, 12, 27), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "The first day together")
        #expect(JourneyText.yearsTogether(from: date(2027, 1, 5), to: date(2026, 12, 27), calendar: calendar, locale: locale) == "The first day together")
    }

    @Test func remembranceLineShowsYearsAndTimeTogether() {
        let line = JourneyText.remembranceLine(birthDate: date(2013, 11, 27), homeDate: date(2013, 12, 27), passedDate: date(2026, 12, 27), calendar: calendar, locale: locale)
        #expect(line == "2013 – 2026 · thirteen years together")
    }

    @Test func remembranceLineHandlesMissingDates() {
        #expect(JourneyText.remembranceLine(birthDate: nil, homeDate: date(2020, 3, 1), passedDate: date(2026, 12, 27), calendar: calendar, locale: locale) == "2020 – 2026 · six years together")
        #expect(JourneyText.remembranceLine(birthDate: date(2026, 2, 1), homeDate: date(2026, 4, 1), passedDate: date(2026, 12, 27), calendar: calendar, locale: locale) == "2026 · eight months together")
        #expect(JourneyText.remembranceLine(birthDate: nil, homeDate: nil, passedDate: date(2026, 12, 27), calendar: calendar, locale: locale) == "2026")
        #expect(JourneyText.yearRange(birthDate: date(2013, 1, 1), homeDate: nil, passedDate: date(2026, 1, 1), calendar: calendar) == "2013 – 2026")
    }

    @Test func diarySentenceWithNoEntriesStatesOnlyThat() {
        let empty = summary(good: 0, mixed: 0, hard: 0, hardInLastSeven: 0)
        #expect(DiaryText.sentence(empty) == "No days are logged in the last 14 days.")
        #expect(DiaryText.hardDaysLine(empty) == nil)
    }

    @Test func diarySentenceMatchesTheDesignedExample() {
        let designed = summary(good: 9, mixed: 3, hard: 2, hardInLastSeven: 2)
        #expect(DiaryText.sentence(designed) == "In the last 14 days: 9 good, 3 mixed and 2 hard. The hard days were both this week.")
    }

    @Test func diarySentenceCoversOtherSummaries() {
        #expect(DiaryText.sentence(summary(good: 5, mixed: 0, hard: 0, hardInLastSeven: 0)) == "In the last 14 days: 5 good.")
        #expect(DiaryText.sentence(summary(good: 4, mixed: 2, hard: 0, hardInLastSeven: 0)) == "In the last 14 days: 4 good and 2 mixed.")
        #expect(DiaryText.sentence(summary(good: 6, mixed: 1, hard: 1, hardInLastSeven: 1)) == "In the last 14 days: 6 good, 1 mixed and 1 hard. The hard day was this week.")
        #expect(DiaryText.sentence(summary(good: 2, mixed: 2, hard: 4, hardInLastSeven: 4)) == "In the last 14 days: 2 good, 2 mixed and 4 hard. The hard days were all this week.")
        #expect(DiaryText.sentence(summary(good: 2, mixed: 2, hard: 4, hardInLastSeven: 3)) == "In the last 14 days: 2 good, 2 mixed and 4 hard. 3 of the 4 hard days were this week.")
        #expect(DiaryText.sentence(summary(good: 2, mixed: 2, hard: 4, hardInLastSeven: 2)) == "In the last 14 days: 2 good, 2 mixed and 4 hard.")
        #expect(DiaryText.sentence(summary(good: 2, mixed: 2, hard: 4, hardInLastSeven: 0)) == "In the last 14 days: 2 good, 2 mixed and 4 hard.")
        #expect(DiaryText.sentence(summary(good: 0, mixed: 0, hard: 3, hardInLastSeven: 3)) == "In the last 14 days: 3 hard. The hard days were all this week.")
    }

    @Test func diarySentenceNeverAdvisesADecision() {
        let heavy = DiaryText.sentence(summary(good: 0, mixed: 1, hard: 13, hardInLastSeven: 7)).lowercased()
        for word in ["should", "time to", "consider", "recommend", "euthan", "vet"] {
            #expect(!heavy.contains(word))
        }
    }

    @Test func diarySentenceFromTheEngineSummaryOfEntries() {
        let now = date(2026, 12, 27)
        let ratings: [DayRating] = [.hard, .good, .hard, .mixed, .good, .good, .mixed, .good, .good, .good, .mixed, .good, .good, .good]
        let samples = ratings.enumerated().map { index, rating in
            DayRatingSample(date: calendar.date(byAdding: .day, value: -(index + 1), to: now) ?? now, rating: rating)
        }
        let engine = ComfortCare.diarySummary(entries: samples, windowDays: 14, now: now, calendar: calendar)
        #expect(DiaryText.sentence(engine) == "In the last 14 days: 8 good, 3 mixed and 2 hard. The hard days were both this week.")
    }

    @Test func everyDiaryTagHasWording() {
        let pronouns = PetPronouns(sex: .female)
        for tag in ComfortCare.goodDayTags + ComfortCare.hardDayTags {
            let text = DiaryText.dayTag(tag, pronouns: pronouns)
            #expect(text != tag)
            #expect(!text.isEmpty)
        }
        #expect(DiaryText.ratingDetail(.good, pronouns: pronouns) == "Mostly herself")
        #expect(DiaryText.ratingDetail(.mixed, pronouns: pronouns) == "Some of each")
        #expect(DiaryText.ratingDetail(.hard, pronouns: pronouns) == "Struggled")
    }

    @Test func everySeniorCheckInItemHasWordingForBothSpecies() {
        for species in Species.allCases {
            let groups = ComfortCare.seniorCheckInGroups(for: species)
            #expect(groups.map(\.group) == [.moving, .sleepAndAwareness, .eatingAndDrinking])
            for item in groups.flatMap(\.items) {
                let text = SeniorCheckInText.title(item.id, species: species)
                #expect(!text.isEmpty)
                #expect(text != item.id.rawValue)
            }
        }
        #expect(SeniorCheckInText.title(.accidentsIndoors, species: .cat) == "Accidents outside the litter box")
        #expect(SeniorCheckInText.title(.accidentsIndoors, species: .dog) == "Accidents indoors")
        #expect(SeniorCheckInText.count(0) == "Nothing ticked")
        #expect(SeniorCheckInText.count(1) == "1 thing noticed")
        #expect(SeniorCheckInText.count(3) == "3 things noticed")
    }

    @Test func welcomeDayNumberContinuesPastTheEngineWindow() {
        let home = date(2026, 11, 25)
        #expect(WelcomeHomeText.dayNumber(homeDate: home, welcomeDayNumber: 12, now: date(2026, 12, 27), calendar: calendar) == 12)
        #expect(WelcomeHomeText.dayNumber(homeDate: home, welcomeDayNumber: nil, now: date(2026, 12, 27), calendar: calendar) == 33)
        #expect(WelcomeHomeText.dayNumber(homeDate: home, welcomeDayNumber: nil, now: home, calendar: calendar) == 1)
    }
}
