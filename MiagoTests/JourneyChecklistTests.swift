import Foundation
import MiagoKit
import Testing
@testable import Miago

@MainActor
struct JourneyChecklistTests {
    private func ids(_ groups: [ChecklistGroup]) -> [String] {
        groups.flatMap(\.items).map(\.id)
    }

    @Test func preparingHasTheThreeDesignedGroupsForBothSpecies() {
        for species in Species.allCases {
            let groups = PreparingChecklist.groups(for: species)
            #expect(groups.map(\.title) == ["Before you choose", "Choosing well", "Getting home ready"])
            #expect(groups.map(\.items.count) == [4, 2, 3])
            #expect(ids(groups) == ["agreeRoles", "budget", "findVet", "checkRules", "healthRecords", "bookVetCheck", "homeSetup", "removeToxic", "planFirstWeek"])
        }
    }

    @Test func preparingItemIDsAreUnique() {
        for species in Species.allCases {
            let all = ids(PreparingChecklist.groups(for: species))
            #expect(Set(all).count == all.count)
        }
    }

    @Test func litterBoxLineIsForCatsOnly() {
        let cat = PreparingChecklist.groups(for: .cat).flatMap(\.items)
        let dog = PreparingChecklist.groups(for: .dog).flatMap(\.items)
        #expect(cat.first { $0.id == "homeSetup" }?.detail == "For one cat, two boxes in separate places.")
        #expect(cat.first { $0.id == "homeSetup" }?.title.contains("litter boxes") == true)
        #expect(dog.contains { ($0.detail ?? "").contains("boxes") || $0.title.contains("litter") } == false)
        #expect(dog.first { $0.id == "homeSetup" }?.detail?.isEmpty == false)
        #expect(cat.first { $0.id == "budget" }?.detail == "Vet bills are the top worry owners report. Plan a buffer.")
        #expect(cat.first { $0.id == "removeToxic" }?.action == .foodsToAvoid)
    }

    @Test func preparingProgressCountsOnlyKnownItems() {
        let done = ["agreeRoles", "budget", "findVet", "checkRules", "goodbye.aftercare", "somethingOld"]
        let progress = PreparingChecklist.progress(done: done, species: .cat)
        #expect(progress == ChecklistProgress(done: 4, total: 9))
        #expect(abs(progress.fraction - 4.0 / 9.0) < 0.0001)
        #expect(!progress.isComplete)
        #expect(PreparingChecklist.message(progress) == "No rush. Tick these off before they arrive.")
        #expect(PreparingChecklist.progress(done: [], species: .dog) == ChecklistProgress(done: 0, total: 9))
        let all = ids(PreparingChecklist.groups(for: .dog))
        #expect(PreparingChecklist.progress(done: all, species: .dog).isComplete)
    }

    @Test func emptyChecklistHasZeroFraction() {
        let progress = ChecklistProgress(done: 0, total: 0)
        #expect(progress.fraction == 0)
        #expect(!progress.isComplete)
    }

    @Test func togglingAddsAndRemoves() {
        #expect(Checklist.toggled("b", in: ["a"]) == ["a", "b"])
        #expect(Checklist.toggled("a", in: ["a", "b"]) == ["b"])
        #expect(Checklist.toggled("a", in: []) == ["a"])
    }

    @Test func welcomeHasTheDesignedGroupsAndTheSampleDataIDs() {
        let groups = WelcomeChecklist.groups(species: .dog, isJuvenile: true, petName: "Biscuit")
        #expect(groups.map(\.title) == ["First three days", "First two weeks", "By day 30"])
        #expect(ids(groups) == ["quietSpace", "vetCheck", "keepFood", "startVaccines", "firstDeworming", "register", "firstWeighIn", "finalVaccine", "dailyRoutine"])
        let sample = ["quietSpace", "vetCheck", "keepFood", "startVaccines", "firstDeworming", "register", "firstWeighIn"]
        #expect(Set(sample).isSubset(of: Set(ids(groups))))
        #expect(WelcomeChecklist.progress(done: sample, species: .dog, isJuvenile: true) == ChecklistProgress(done: 7, total: 9))
    }

    @Test func welcomeVaccineItemDependsOnTheStage() {
        let puppy = WelcomeChecklist.groups(species: .dog, isJuvenile: true, petName: "Biscuit").flatMap(\.items)
        let kitten = WelcomeChecklist.groups(species: .cat, isJuvenile: true, petName: "Pip").flatMap(\.items)
        let adult = WelcomeChecklist.groups(species: .cat, isJuvenile: false, petName: "Mochi").flatMap(\.items)
        #expect(puppy.first { $0.id == "finalVaccine" }?.title == "Final puppy vaccine")
        #expect(kitten.first { $0.id == "finalVaccine" }?.title == "Final kitten vaccine")
        #expect(adult.contains { $0.id == "finalVaccine" } == false)
        #expect(adult.first { $0.id == "seriesVaccine" }?.detail == "Ask your vet what Mochi still needs.")
        #expect(puppy.count == 9)
        #expect(adult.count == 9)
        #expect(WelcomeChecklist.vaccineItemID(isJuvenile: true) == "finalVaccine")
        #expect(WelcomeChecklist.vaccineItemID(isJuvenile: false) == "seriesVaccine")
    }

    @Test func welcomeWordingFollowsSpeciesAndActions() {
        let dog = WelcomeChecklist.groups(species: .dog, isJuvenile: true, petName: "Biscuit", clinic: "City Paws", vaccineDetail: "Next dose is due now.").flatMap(\.items)
        let cat = WelcomeChecklist.groups(species: .cat, isJuvenile: true, petName: "Pip").flatMap(\.items)
        #expect(dog.first { $0.id == "dailyRoutine" }?.detail == "Walks, teeth, grooming. Miago will suggest reminders.")
        #expect(cat.first { $0.id == "dailyRoutine" }?.detail == "Play, teeth, litter box. Miago will suggest reminders.")
        #expect(dog.first { $0.id == "vetCheck" }?.detail == "At City Paws.")
        #expect(cat.first { $0.id == "vetCheck" }?.detail == "A first look-over, and a chance to ask questions.")
        #expect(dog.first { $0.id == "finalVaccine" }?.detail == "Next dose is due now.")
        #expect(dog.first { $0.id == "startVaccines" }?.action == .vaccinePlan)
        #expect(dog.first { $0.id == "firstWeighIn" }?.action == .logWeight)
        #expect(dog.first { $0.id == "dailyRoutine" }?.action == .suggestRoutines)
    }

    @Test func welcomeProgressIgnoresGoodbyeAndGuideEntries() {
        let done = ["quietSpace", "goodbye.homeVisit", "guide.senior.checkUp"]
        #expect(WelcomeChecklist.progress(done: done, species: .cat, isJuvenile: false) == ChecklistProgress(done: 1, total: 9))
    }

    @Test func welcomeMessagesFollowProgress() {
        #expect(WelcomeChecklist.message(ChecklistProgress(done: 0, total: 9)) == "One step at a time.")
        #expect(WelcomeChecklist.message(ChecklistProgress(done: 3, total: 9)) == "Settling in.")
        #expect(WelcomeChecklist.message(ChecklistProgress(done: 7, total: 9)) == "Nearly settled in.")
        #expect(WelcomeChecklist.message(ChecklistProgress(done: 9, total: 9)) == "All settled in.")
    }

    @Test func goodbyeItemsCarryThePrefixAndStayApartFromWelcomeItems() {
        let goodbye = GoodbyeChecklist.items.map(\.id)
        #expect(goodbye == ["goodbye.homeVisit", "goodbye.whoWillBeThere", "goodbye.aftercare"])
        let welcome = Set(ids(WelcomeChecklist.groups(species: .dog, isJuvenile: true, petName: "")) + ids(WelcomeChecklist.groups(species: .cat, isJuvenile: false, petName: "")))
        #expect(welcome.isDisjoint(with: goodbye))
    }

    @Test func stageGuidesExistForThreeStagesAndBothSpecies() {
        for species in Species.allCases {
            for step in [JourneyStepKind.juvenile, .adult, .senior] {
                let guide = StageGuide.make(step: step, species: species, currentStage: nil, petName: "Pip")
                #expect(guide != nil)
                #expect(guide?.easyToMiss.count == 3)
                #expect((guide?.actions.count ?? 0) >= 4)
                let actionIDs = guide?.actions.map(\.id) ?? []
                #expect(Set(actionIDs).count == actionIDs.count)
            }
            for step in [JourneyStepKind.preparing, .welcomeHome, .comfortCare, .remembrance] {
                #expect(StageGuide.make(step: step, species: species, currentStage: nil, petName: "Pip") == nil)
                #expect(!StageGuide.isAvailable(for: step))
            }
        }
    }

    @Test func stageGuideActionsLinkToRealFeatures() {
        let senior = StageGuide.make(step: .senior, species: .dog, currentStage: .senior, petName: "Sunny")
        #expect(senior?.actions.first?.kind == .seniorCheckIn)
        #expect(senior?.actions.first?.detail == "16 things to look for in movement, sleep and appetite.")
        #expect(senior?.actions.contains { $0.kind == .logWeight && $0.title == "Weigh every 2 weeks" } == true)
        #expect(senior?.actions.contains { $0.title == "A check-up at least every 6 months" } == true)
        #expect(senior?.easyToMissSource == .aahaSeniorPetHandout)
        if let senior, let checkUp = senior.actions.first(where: { $0.id == "checkUp" }) {
            #expect(senior.storageID(checkUp) == "guide.senior.checkUp")
        }

        let puppy = StageGuide.make(step: .juvenile, species: .dog, currentStage: .juvenile, petName: "Biscuit")
        #expect(puppy?.actions.contains { $0.kind == .vaccinePlan } == true)
        #expect(puppy?.actions.contains { $0.id == "socialisation" } == true)
        #expect(puppy?.actions.contains { $0.title == "Vet visits follow the vaccine series" } == true)

        let adultCat = StageGuide.make(step: .adult, species: .cat, currentStage: .youngAdult, petName: "Mochi")
        #expect(adultCat?.actions.contains { $0.title == "A check-up at least once a year" } == true)
        let adultDog = StageGuide.make(step: .adult, species: .dog, currentStage: .matureAdult, petName: "Rex")
        #expect(adultDog?.actions.contains { $0.title == "A check-up every 6 to 12 months" } == true)
        #expect(adultDog?.actions.contains { $0.kind == .suggestRoutines } == true)
    }
}
