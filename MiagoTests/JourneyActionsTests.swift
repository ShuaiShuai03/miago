import Foundation
import MiagoKit
import PDFKit
import SwiftData
import Testing
@testable import Miago

@MainActor
struct JourneyActionsTests {
    private func makeContainer() throws -> ModelContainer {
        let schema = Schema(MiagoSchema.models)
        let configuration = ModelConfiguration("JourneyTests-\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    private func seeded(_ name: String) throws -> (ModelContainer, Pet) {
        let container = try makeContainer()
        SampleData.seed("sample", into: container.mainContext)
        let pets = try container.mainContext.fetch(FetchDescriptor<Pet>())
        let pet = try #require(pets.first { $0.name == name })
        return (container, pet)
    }

    @Test func markingPassedAwayStopsRemindersAndCanBeUndone() throws {
        let (container, sunny) = try seeded("Sunny")
        let context = container.mainContext
        #expect(sunny.status == .comfortCare)
        #expect(!(sunny.todayPlan().needsAttention + sunny.todayPlan().todaysCare + sunny.todayPlan().completed).isEmpty)

        let day = Date(timeIntervalSince1970: 1_798_000_000)
        JourneyActions.markPassedAway(sunny, on: day, in: context)
        #expect(sunny.status == .remembered)
        #expect(sunny.statusBeforeRemembranceRaw == PetStatus.comfortCare.rawValue)
        #expect(sunny.passedDate == day)
        let plan = sunny.todayPlan()
        #expect(plan.needsAttention.isEmpty)
        #expect(plan.todaysCare.isEmpty)
        #expect(plan.completed.isEmpty)
        #expect(sunny.journey().current == .remembrance)
        #expect(!(sunny.memories ?? []).isEmpty)
        #expect(!(sunny.dayEntries ?? []).isEmpty)

        JourneyActions.markPassedAway(sunny, on: day.addingTimeInterval(86_400), in: context)
        #expect(sunny.statusBeforeRemembranceRaw == PetStatus.comfortCare.rawValue)
        #expect(sunny.passedDate == day)
    }

    @Test func comfortCareStartsAndEnds() throws {
        let (container, mochi) = try seeded("Mochi")
        let context = container.mainContext
        JourneyActions.startComfortCare(for: mochi, in: context)
        #expect(mochi.status == .comfortCare)
        #expect(mochi.journey().current == .comfortCare)
        JourneyActions.endComfortCare(for: mochi, in: context)
        #expect(mochi.status == .active)
    }

    @Test func oneDiaryEntryPerDay() throws {
        let (container, sunny) = try seeded("Sunny")
        let context = container.mainContext
        let before = (sunny.dayEntries ?? []).count
        let summaryBefore = sunny.diarySummary(windowDays: JourneyDiary.windowDays)
        #expect(summaryBefore.hardDays == 2)
        #expect(sunny.dayEntry(on: .now) == nil)

        JourneyActions.saveDayEntry(for: sunny, rating: .hard, goodTags: [], hardTags: ["restless"], note: "  A long night  ", in: context)
        #expect((sunny.dayEntries ?? []).count == before + 1)
        #expect(sunny.diarySummary(windowDays: JourneyDiary.windowDays).hardDays == 3)
        #expect(sunny.dayEntry(on: .now)?.note == "A long night")

        JourneyActions.saveDayEntry(for: sunny, rating: .mixed, goodTags: ["ateWell"], hardTags: [], note: "", in: context)
        #expect((sunny.dayEntries ?? []).count == before + 1)
        let after = sunny.diarySummary(windowDays: JourneyDiary.windowDays)
        #expect(after.hardDays == 2)
        #expect(after.mixedDays == summaryBefore.mixedDays + 1)
        #expect(sunny.dayEntry(on: .now)?.goodTags == ["ateWell"])
        #expect(sunny.diaryDays(windowDays: JourneyDiary.windowDays).count == JourneyDiary.windowDays)
        #expect(sunny.diaryDays(windowDays: JourneyDiary.windowDays).last?.entry?.rating == .mixed)
    }

    @Test func seniorCheckInIsComparedWithTheLastOne() throws {
        let (container, sunny) = try seeded("Sunny")
        let context = container.mainContext
        JourneyActions.saveSeniorCheckIn(for: sunny, itemIDs: ["drinkingMore", "slowerOnStairs", "restlessAtNight"], in: context)
        #expect((sunny.seniorCheckIns ?? []).count == 2)
        let comparison = try #require(ComfortCare.compareLatest(checkIns: sunny.seniorCheckInSamples, calendar: .current))
        #expect(!comparison.isFirstCheckIn)
        #expect(comparison.newItems == ["restlessAtNight", "drinkingMore"])
        #expect(comparison.continuingItems == ["slowerOnStairs"])
        #expect(comparison.resolvedItems.isEmpty)

        JourneyActions.saveSeniorCheckIn(for: sunny, itemIDs: [], in: context)
        #expect((sunny.seniorCheckIns ?? []).count == 2)
        let second = try #require(ComfortCare.compareLatest(checkIns: sunny.seniorCheckInSamples, calendar: .current))
        #expect(second.newItems.isEmpty)
        #expect(second.resolvedItems == ["slowerOnStairs"])
    }

    @Test func preparingPetBecomesAnActivePetWithRoutines() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let pet = Pet(name: "", species: .cat, status: .preparing)
        context.insert(pet)
        JourneyActions.togglePreparing("budget", for: pet, in: context)
        JourneyActions.togglePreparing("findVet", for: pet, in: context)
        JourneyActions.togglePreparing("budget", for: pet, in: context)
        #expect(pet.preparingDone == ["findVet"])
        #expect(pet.journey().current == .preparing)
        #expect(pet.todayPlan().todaysCare.isEmpty)

        let arrival = Date.now.addingTimeInterval(-2 * 86_400)
        JourneyActions.convertToHome(pet, arrival: arrival, in: context)
        #expect(pet.status == .active)
        #expect(pet.homeDate == arrival)
        #expect(!pet.welcomeFinished)
        #expect(!(pet.routines ?? []).isEmpty)
        #expect(pet.journey().current == .welcomeHome)
        #expect(pet.journey().welcomeDayNumber == 3)
        #expect(pet.preparingDone == ["findVet"])

        JourneyActions.finishWelcome(for: pet, in: context)
        #expect(pet.welcomeFinished)
        #expect(pet.journey().current != .welcomeHome)
    }

    @Test func arrivalDateIsNeverInTheFuture() throws {
        let container = try makeContainer()
        let context = container.mainContext
        let pet = Pet(name: "", species: .dog, status: .preparing)
        context.insert(pet)
        let now = Date.now
        JourneyActions.convertToHome(pet, arrival: now.addingTimeInterval(5 * 86_400), in: context, now: now)
        #expect(pet.homeDate == now)
    }

    @Test func welcomeTicksPersistBesideGoodbyeAndGuideEntries() throws {
        let (container, biscuit) = try seeded("Biscuit")
        let context = container.mainContext
        #expect(WelcomeChecklist.progress(done: biscuit.welcomeDone, species: .dog, isJuvenile: true).done == 7)
        JourneyActions.toggleWelcome("dailyRoutine", for: biscuit, in: context)
        JourneyActions.toggleWelcome("goodbye.aftercare", for: biscuit, in: context)
        JourneyActions.markWelcome("dailyRoutine", for: biscuit, in: context)
        #expect(WelcomeChecklist.progress(done: biscuit.welcomeDone, species: .dog, isJuvenile: true).done == 8)
        #expect(biscuit.welcomeDone.filter { $0 == "dailyRoutine" }.count == 1)
        #expect(biscuit.welcomeDone.contains("goodbye.aftercare"))
    }

    @Test func memoriesAreSavedEditedAndGroupedByYear() throws {
        let (container, mochi) = try seeded("Mochi")
        let context = container.mainContext
        let count = (mochi.memories ?? []).count
        let memory = JourneyActions.saveMemory(nil, for: mochi, caption: "  Sunbathing  ", date: .now, photo: nil, isMilestone: true, isLetter: false, in: context)
        #expect((mochi.memories ?? []).count == count + 1)
        #expect(memory.caption == "Sunbathing")
        #expect(memory.isMilestone)
        JourneyActions.saveMemory(memory, for: mochi, caption: "Sunbathing again", date: memory.date, photo: nil, isMilestone: false, isLetter: false, in: context)
        #expect((mochi.memories ?? []).count == count + 1)
        #expect(memory.caption == "Sunbathing again")
        #expect(!memory.isMilestone)

        let years = MemoryYear.grouped(mochi.memories ?? [])
        #expect(years.map(\.year) == years.map(\.year).sorted(by: >))
        #expect(years.first?.memories.first?.caption == "Sunbathing again")
        for year in years {
            #expect(year.memories.map(\.date) == year.memories.map(\.date).sorted(by: >))
        }

        JourneyActions.deleteMemory(memory, in: context)
        #expect((mochi.memories ?? []).count == count)
    }

    @Test func keepsakeBookHasACoverAndTwoMemoriesPerPage() throws {
        let (container, mochi) = try seeded("Mochi")
        JourneyActions.saveMemory(nil, for: mochi, caption: "Dear Mochi", date: .now, photo: nil, isMilestone: false, isLetter: true, in: container.mainContext)
        let content = KeepsakeBook.content(for: mochi)
        #expect(content.name == "Mochi")
        #expect(content.entries.count == 3)
        #expect(content.entries.map(\.date) == content.entries.map(\.date).sorted())
        #expect(content.togetherLine == "Three years together")
        #expect(content.yearsLine.hasPrefix("Since "))
        #expect(KeepsakeBook.pageCount(entryCount: 0) == 1)
        #expect(KeepsakeBook.pageCount(entryCount: 2) == 2)
        #expect(KeepsakeBook.pageCount(entryCount: 3) == 3)

        let data = KeepsakeBook.pdf(content)
        let document = try #require(PDFDocument(data: data))
        #expect(document.pageCount == 3)
        #expect(document.page(at: 0)?.string?.contains("Mochi") == true)
        #expect(document.page(at: 1)?.string?.contains("First day home") == true)
        #expect(document.page(at: 1)?.string?.contains("Milestone") == true)
        #expect(document.string?.contains("Dear Mochi") == false)
        #expect(KeepsakeBook.fileName(for: "Mo/chi") == "Mo chi keepsake book.pdf")

        let url = try KeepsakeBook.write(for: mochi)
        #expect(url.pathExtension == "pdf")
        #expect((try Data(contentsOf: url)).count > 1_000)
    }

    @Test func keepsakeBookForARememberedPetShowsTheYears() throws {
        let (container, sunny) = try seeded("Sunny")
        JourneyActions.markPassedAway(sunny, in: container.mainContext)
        let content = KeepsakeBook.content(for: sunny)
        let calendar = Calendar.current
        let birthYear = calendar.component(.year, from: try #require(sunny.birthDate))
        let passedYear = calendar.component(.year, from: try #require(sunny.passedDate))
        #expect(content.yearsLine == "\(birthYear) – \(passedYear)")
        #expect(content.togetherLine == "Thirteen years together")
    }

    @Test func comfortDosesComeFromTheTreatmentSchedule() throws {
        let (container, sunny) = try seeded("Sunny")
        let calendar = Calendar.current
        let noon = calendar.date(bySettingHour: 12, minute: 0, second: 0, of: .now) ?? .now
        let doses = ComfortDose.today(for: sunny, now: noon, calendar: calendar)
        #expect(doses.count == 2)
        #expect(doses.first?.occurrence.state.isGiven == true)
        #expect(doses.last?.occurrence.state.isGiven == false)
        #expect(doses.allSatisfy { $0.treatment.isComfortCare })
        let pets = try container.mainContext.fetch(FetchDescriptor<Pet>())
        let mochi = try #require(pets.first { $0.name == "Mochi" })
        #expect(ComfortDose.today(for: mochi, now: noon, calendar: calendar).isEmpty)
    }
}
