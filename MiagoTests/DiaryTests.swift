import Foundation
import MiagoKit
import SwiftData
import Testing
@testable import Miago

@MainActor
struct DiaryTests {
    private static var kept: [ModelContainer] = []

    private func seeded() throws -> (ModelContainer, Pet) {
        let schema = Schema(MiagoSchema.models)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration("Diary-\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)])
        Self.kept.append(container)
        SampleData.seed("cat", into: container.mainContext)
        let pet = try #require(try container.mainContext.fetch(FetchDescriptor<Pet>()).first)
        return (container, pet)
    }

    @discardableResult
    private func write(_ text: String, _ pet: Pet, _ context: ModelContext, date: Date = .now, existing: Memory? = nil) -> Memory {
        JourneyActions.saveMemory(existing, for: pet, caption: text, date: date, photo: nil, isMilestone: false, isLetter: false, promptID: "madeYouSmile", in: context)
    }

    @Test func writeReadEditDelete() throws {
        let (container, pet) = try seeded()
        let context = container.mainContext
        let before = pet.diaryPages.count
        let page = write("  She chased the ball and was so happy \n", pet, context)
        #expect(page.caption == "She chased the ball and was so happy")
        #expect(page.mood == .joyful)
        #expect(page.promptID == "madeYouSmile")
        #expect(pet.diaryPages.count == before + 1)
        #expect(pet.diaryPages.first?.id == page.id)

        write("She was sick, I am worried", pet, context, existing: page)
        #expect(pet.diaryPages.count == before + 1)
        #expect(page.mood == .worried)
        #expect(page.promptID == "madeYouSmile")

        JourneyActions.deleteMemory(page, in: context)
        #expect(try context.fetch(FetchDescriptor<Memory>()).allSatisfy { $0.caption != "She was sick, I am worried" })
        #expect(pet.diaryPages.count == before)
    }

    @Test func notesToAPetAreNotDiaryPagesAndGetNoMood() throws {
        let (container, pet) = try seeded()
        let before = pet.diaryPages.count
        let letter = JourneyActions.saveMemory(nil, for: pet, caption: "I miss you", date: .now, photo: nil, isMilestone: false, isLetter: true, in: container.mainContext)
        #expect(letter.mood == nil)
        #expect(pet.diaryPages.count == before)
    }

    @Test func everyMoodHasItsOwnReactionLine() throws {
        let (_, pet) = try seeded()
        #expect(StageCue(DiaryMood.joyful).reaction == .joyful)
        #expect(StageCue(DiaryMood.worried).reaction == .comforting)
        #expect(StageCue(DiaryMood.curious).reaction == .curious)
        #expect(StageCue(DiaryMood.calm).reaction == .calm)
        #expect(Set(DiaryMood.allCases.map { FigureText.reaction($0, pet: pet) }).count == DiaryMood.allCases.count)
    }

    @Test func invitationsUseTheNameAndOfferOpenings() throws {
        let (_, pet) = try seeded()
        let prompts: [DiaryPrompt] = [
            .birthday(years: 3), .homeAnniversary(years: 2), .firstDaysHome(day: 2), .afterVet, .feelingBetter, .afterActivity(.walk),
            .afterActivity(.play), .afterActivity(.bathing), .afterActivity(.brushing), .afterSnack, .afterWeighing, .firstEntry,
            .welcomeBack(days: 12), .madeYouSmile, .favouriteSpot, .soundOfTheDay, .greetingYou, .somethingNew, .softestMoment, .mischief,
            .windowOrWalk, .funnyPose, .smallHabit, .sleepingPlace, .thankYou, .comfortMoment, .comfortTouch, .comfortFavourite,
            .rememberSound, .rememberPlace, .rememberThanks
        ]
        let invitations = prompts.map { DiaryPromptText.invitation($0, pet: pet) }
        #expect(invitations.allSatisfy { $0.question.contains("Mochi") })
        #expect(invitations.allSatisfy { $0.openings.count == 2 })
        #expect(Set(invitations.map(\.question)).count == prompts.count)
    }

    @Test func promptFollowsWhatWasLogged() throws {
        let (container, pet) = try seeded()
        pet.birthDate = nil
        pet.homeDate = nil
        for activity in pet.activities ?? [] { container.mainContext.delete(activity) }
        try container.mainContext.save()
        CareActions.logActivity(.play, date: .now, for: pet, in: container.mainContext)
        #expect(pet.diaryPrompt() == .afterActivity(.play))
    }

    @Test func looksBackAtTheSameTimeLastYear() throws {
        let (container, pet) = try seeded()
        let context = container.mainContext
        for memory in pet.memories ?? [] { context.delete(memory) }
        let calendar = Calendar.current
        let lastYear = try #require(calendar.date(byAdding: .year, value: -1, to: .now))
        write("Last year", pet, context, date: lastYear)
        write("Today", pet, context)
        let earlier = try #require(calendar.date(byAdding: .day, value: -200, to: .now))
        write("Half a year and a bit", pet, context, date: earlier)
        let found = pet.lookbacks()
        #expect(found.map(\.memory.caption) == ["Last year"])
        #expect(found.first?.kind == .years(1))
        #expect(DiaryLookbackText.label(.years(1)) == "1 year ago")
        #expect(DiaryLookbackText.label(.years(2)) == "2 years ago")
        #expect(DiaryLookbackText.label(.months(1)) == "1 month ago")
    }
}
