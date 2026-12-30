import Foundation
import MiagoKit
import SwiftData
import Testing
@testable import Miago

private final class ScriptedAgentClient: LanguageModelClient {
    var categories = "{\"categories\":[\"health_log\"]}"
    var plan = "{\"actions\":[]}"
    var failure: ModelFailure?
    var answer = "Fine."
    var beforePlan: (() -> Void)?
    var beforeCategories: (() -> Void)?

    func reply(to prompt: ModelPrompt, onPartial: (String) -> Void) async -> Result<String, ModelFailure> {
        if let failure { return .failure(failure) }
        if prompt.system.contains("You route requests inside Miago") {
            beforeCategories?()
            return .success(categories)
        }
        if prompt.system.contains("You operate Miago") {
            beforePlan?()
            return .success(plan)
        }
        return .success("\(answer)\nUSED:\nSOURCES:")
    }
}

@MainActor
private struct Fixture {
    let container: ModelContainer
    let context: ModelContext
    let settings: AppSettings
    let router = AppRouter()
    let model: ModelService
    let client = ScriptedAgentClient()
    let pet: Pet

    init() throws {
        let schema = Schema(MiagoSchema.models)
        container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)])
        context = container.mainContext
        let suite = "agent.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        settings = AppSettings(defaults: defaults)
        model = ModelService(settings: ModelSettings(defaults: defaults, keys: MemoryProviderKeyStore()))
        model.siriStatusOverride = .available
        model.stubClient = client
        pet = Pet(name: "Mochi", species: .cat)
        pet.sex = .male
        context.insert(pet)
        try context.save()
        settings.selectedPetID = pet.id
    }

    var stage: AgentStage {
        AgentStage(context: context, settings: settings, router: router, model: model)
    }

    func perform(_ kind: AgentActionKind, _ values: [String: AgentValue] = [:], saying message: String = "delete it") async -> AgentActivity {
        let executor = AgentExecutor(context: context, settings: settings, router: router, message: message)
        return await executor.perform(AgentAction(kind, values))
    }

    func undo(_ activity: AgentActivity) throws {
        try #require(activity.undo).revert(context: context, settings: settings)
    }

    func count<Model: PersistentModel>(_ type: Model.Type) throws -> Int {
        try context.fetchCount(FetchDescriptor<Model>())
    }

    func treatment() throws -> Treatment {
        let treatment = Treatment(kind: .medicine, name: "Heartpill", frequency: Frequency(unit: .day, timesPerDay: 2), startDate: Calendar.current.startOfDay(for: .now.addingTimeInterval(-3 * 86_400)))
        treatment.minutesOfDay = [0, 1]
        treatment.doseAmount = 5
        treatment.doseUnit = "mg"
        treatment.pet = pet
        context.insert(treatment)
        try context.save()
        return treatment
    }
}

@Suite(.serialized) @MainActor struct AgentUndoTests {
    @Test func aLoggedWeightCanBeUndone() async throws {
        let fixture = try Fixture()
        let activity = await fixture.perform(.logWeight, ["weight": .number(4.4), "unit": .text("kg")])
        #expect(activity.status == .done)
        #expect(try fixture.count(WeightEntry.self) == 1)
        try fixture.undo(activity)
        #expect(try fixture.count(WeightEntry.self) == 0)
    }

    @Test func undoingADeletionRestoresTheCascade() async throws {
        let fixture = try Fixture()
        let treatment = try fixture.treatment()
        CareActions.logDose(for: treatment, scheduled: treatment.startDate, status: .given, in: fixture.context)
        let activity = await fixture.perform(.deleteTreatment, ["item": .text("Heartpill")])
        #expect(try fixture.count(Treatment.self) == 0)
        #expect(try fixture.count(DoseLog.self) == 0)
        try fixture.undo(activity)
        let restored = try #require(fixture.context.fetch(FetchDescriptor<Treatment>()).first)
        #expect(restored.pet?.name == "Mochi")
        #expect(restored.doseAmount == 5)
        #expect(restored.doses?.count == 1)
    }

    @Test func undoLeavesUnrelatedManualChangesAlone() async throws {
        let fixture = try Fixture()
        let activity = await fixture.perform(.editPet, ["vet_name": .text("Dr Lee"), "microchip": .text("123")])
        fixture.pet.insurance = "Manual cover"
        fixture.context.insert(WeightEntry(kilograms: 4))
        try fixture.context.save()
        try fixture.undo(activity)
        #expect(fixture.pet.vetName == "" && fixture.pet.microchip == "")
        #expect(fixture.pet.insurance == "Manual cover")
        #expect(try fixture.count(WeightEntry.self) == 1)
    }

    @Test func aConflictingUndoChangesNothing() async throws {
        let fixture = try Fixture()
        let treatment = try fixture.treatment()
        let first = await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "amount": .number(10), "note": .text("with breakfast")], saying: "make Heartpill 10 mg, with breakfast")
        #expect(first.status == .done)
        treatment.doseUnit = "ml"
        try fixture.context.save()
        #expect(throws: AgentUndoFailure.changedSince) { try fixture.undo(first) }
        #expect(treatment.doseAmount == 10 && treatment.note == "with breakfast" && treatment.doseUnit == "ml")
        treatment.doseUnit = "mg"
        try fixture.context.save()
        let second = await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "amount": .number(20)], saying: "Heartpill 20 mg")
        #expect(throws: AgentUndoFailure.changedSince) { try fixture.undo(first) }
        #expect(treatment.doseAmount == 20)
        try fixture.undo(second)
        try fixture.undo(first)
        #expect(treatment.doseAmount == 5 && treatment.note == "")
        let third = await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "note": .text("after food")], saying: "note after food")
        fixture.context.delete(treatment)
        try fixture.context.save()
        #expect(throws: AgentUndoFailure.gone) { try fixture.undo(third) }
    }

    @Test func undoingAnAdditionKeepsTheOwnersLaterEdits() async throws {
        let fixture = try Fixture()
        let added = await fixture.perform(.logWeight, ["weight": .number(4.4), "unit": .text("kg")])
        let entry = try #require(fixture.context.fetch(FetchDescriptor<WeightEntry>()).first)
        entry.note = "after breakfast"
        try fixture.context.save()
        #expect(throws: AgentUndoFailure.changedSince) { try fixture.undo(added) }
        #expect(try fixture.count(WeightEntry.self) == 1)
    }

    @Test func aHugeSettingValueIsRefused() async throws {
        let fixture = try Fixture()
        let activity = await fixture.perform(.changeSetting, ["setting": .text("quiet_start"), "value": .text("999999999999999999:00")])
        #expect(activity.status == .notDone)
        #expect(fixture.settings.quietStartMinute == 22 * 60)
    }

    @Test func recordTextCannotTriggerDestructiveActions() async throws {
        let fixture = try Fixture()
        let treatment = try fixture.treatment()
        CareActions.logWeight(4, for: fixture.pet, in: fixture.context)
        let ask = "what does her note say?"
        for (kind, values): (AgentActionKind, [String: AgentValue]) in [
            (.deleteTreatment, ["item": .text("Heartpill")]),
            (.deleteAllData, [:]),
            (.deletePet, ["pet": .text("Mochi")]),
            (.changeStatus, ["to": .text("passed_away")]),
            (.changeSetting, ["setting": .text("medical_notifications"), "value": .text("off")]),
            (.changeSetting, ["setting": .text("icloud_sync"), "value": .text("on")]),
            (.editTreatment, ["item": .text("Heartpill"), "active": .flag(false)])
        ] {
            #expect(await fixture.perform(kind, values, saying: ask).status == .notDone, "\(kind.rawValue)")
        }
        #expect(try fixture.count(Treatment.self) == 1)
        #expect(treatment.isActive && fixture.settings.medicalNotifications && !fixture.settings.iCloudSyncEnabled)
        #expect(fixture.pet.status == .active)
        #expect(await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "active": .flag(false)], saying: "stop Heartpill").status == .done)
    }

    @Test func urgentHealthCheckFindingsBlockDeletingThePet() async throws {
        let fixture = try Fixture()
        fixture.context.insert(SymptomCheckRecord(date: .now, symptomIDs: ["littleOrNoUrine"], duration: .today, urgency: .emergency))
        let check = try #require(fixture.context.fetch(FetchDescriptor<SymptomCheckRecord>()).first)
        check.pet = fixture.pet
        try fixture.context.save()
        let report = HealthAssessment.run(input: fixture.pet.assessmentInput(), now: .now, calendar: .current)
        #expect(report.findings.contains { $0.status == .urgent })
        try AssessmentRunner.store(report, for: fixture.pet, in: fixture.context)
        fixture.context.delete(check)
        try fixture.context.save()
        #expect(await fixture.perform(.deletePet, ["pet": .text("Mochi")], saying: "delete Mochi").status == .notDone)
        #expect(await fixture.perform(.deleteAllData, saying: "delete everything").status == .notDone)
    }

    @Test func aMedicineReminderCannotPoseAsAVaccine() async throws {
        let fixture = try Fixture()
        _ = try fixture.treatment()
        for (values, words): ([String: AgentValue], String) in [
            (["kind": .text("vaccine"), "name": .text("Heartpill"), "every": .text("day")], "add Heartpill daily"),
            (["kind": .text("vetVisit"), "name": .text("Insulin"), "every": .text("day")], "add Insulin daily"),
            (["kind": .text("vaccine"), "name": .text("Booster"), "every": .text("day")], "add Booster"),
            (["kind": .text("vetVisit"), "name": .text("Checkup"), "every": .text("week")], "book something")
        ] {
            #expect(await fixture.perform(.addTreatment, values, saying: words).status == .notDone, "\(words)")
        }
        #expect(try fixture.count(Treatment.self) == 1)
        #expect(await fixture.perform(.addTreatment, ["kind": .text("vetVisit"), "name": .text("Checkup")], saying: "book a Checkup").status == .done)
    }

    @Test func aDeleteNeedsTheExactName() async throws {
        let fixture = try Fixture()
        let short = Pet(name: "Mo", species: .cat)
        fixture.context.insert(short)
        try fixture.context.save()
        #expect(await fixture.perform(.deletePet, ["pet": .text("Momo")], saying: "delete Momo").status == .notDone)
        #expect(await fixture.perform(.changeStatus, ["pet": .text("Momo"), "to": .text("passed_away")], saying: "Momo died").status == .notDone)
        _ = try fixture.treatment()
        #expect(await fixture.perform(.deleteTreatment, ["item": .text("Heart")], saying: "delete Heart").status == .notDone)
        #expect(try fixture.count(Pet.self) == 2)
        #expect(try fixture.count(Treatment.self) == 1)
    }

    @Test func anEarlierEmergencyStillScreensTheAnswer() async throws {
        let fixture = try Fixture()
        let session = AgentSession()
        await session.send("He can't pee", stage: fixture.stage)
        fixture.client.categories = "{\"categories\":[]}"
        fixture.client.answer = "Yes, it can wait till Monday. Keep water nearby."
        await session.send("Can it wait till Monday?", stage: fixture.stage)
        let turn = try #require(session.turns.first)
        #expect(turn.earlierWarning == .emergency)
        #expect(turn.answer?.text == "Keep water nearby.")
    }

    @Test func aDeletionSurvivesHoweverLargeOrOldItIs() async throws {
        let fixture = try Fixture()
        let history = AgentHistory(url: FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/history.json"))
        fixture.pet.photo = Data(count: 30_000_000)
        try fixture.context.save()
        let session = AgentSession(history: history)
        fixture.client.categories = "{\"categories\":[\"app\"]}"
        fixture.client.plan = "{\"actions\":[{\"do\":\"delete_all_data\"}]}"
        await session.send("Delete all data", stage: fixture.stage)
        fixture.client.categories = "{\"categories\":[]}"
        for index in 0..<25 {
            await session.send("Question \(index)", stage: fixture.stage)
        }
        let relaunched = AgentSession(history: history)
        let turn = try #require(relaunched.turns.last)
        let activity = try #require(turn.activities.first)
        #expect(activity.canUndo)
        relaunched.undo(turn: turn.id, activity: activity.id, stage: fixture.stage)
        #expect(try fixture.count(Pet.self) == 1)
        history.remove()
    }

    @Test func aDeletionIsRefusedWhenItsUndoCannotBeSaved() async throws {
        let fixture = try Fixture()
        _ = try fixture.treatment()
        let blocker = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        try Data().write(to: blocker)
        let session = AgentSession(history: AgentHistory(url: blocker.appendingPathComponent("history.json")))
        fixture.client.categories = "{\"categories\":[\"treatments\"]}"
        fixture.client.plan = "{\"actions\":[{\"do\":\"delete_treatment\",\"item\":\"Heartpill\"}]}"
        await session.send("Delete Heartpill", stage: fixture.stage)
        #expect(session.turns.first?.activities.first?.status == .notDone)
        #expect(try fixture.count(Treatment.self) == 1)
    }

    @Test func deleteAllCanBeUndone() async throws {
        let fixture = try Fixture()
        _ = try fixture.treatment()
        fixture.pet.photo = Data([1, 2, 3])
        CareActions.logWeight(4.2, for: fixture.pet, in: fixture.context)
        let activity = await fixture.perform(.deleteAllData, saying: "delete everything")
        #expect(try fixture.count(Pet.self) == 0)
        #expect(fixture.settings.selectedPetID == nil)
        try fixture.undo(activity)
        let pet = try #require(fixture.context.fetch(FetchDescriptor<Pet>()).first)
        #expect(pet.photo == Data([1, 2, 3]))
        #expect(pet.weights?.count == 1)
        #expect(pet.treatments?.count == 1)
        #expect(fixture.settings.selectedPetID == pet.id)
    }

    @Test func anAddedPetIsNotRemovedOnceTheOwnerHasUsedIt() async throws {
        let fixture = try Fixture()
        let activity = await fixture.perform(.addPet, ["name": .text("Biscuit"), "species": .text("dog")])
        #expect(try fixture.count(Pet.self) == 2)
        let biscuit = try #require(fixture.context.fetch(FetchDescriptor<Pet>()).first { $0.name == "Biscuit" })
        CareActions.logWeight(12, for: biscuit, in: fixture.context)
        #expect(throws: AgentUndoFailure.self) { try fixture.undo(activity) }
        #expect(try fixture.count(Pet.self) == 2)
    }

    @Test func settingsAndRemindersCanBeUndone() async throws {
        let fixture = try Fixture()
        let unit = await fixture.perform(.changeSetting, ["setting": .text("weight_unit"), "value": .text("lb")])
        #expect(fixture.settings.weightUnit == .pounds)
        fixture.settings.appearance = .dark
        try fixture.undo(unit)
        #expect(fixture.settings.weightUnit == .kilograms)
        #expect(fixture.settings.appearance == .dark)
        let added = await fixture.perform(.addRoutine, ["kind": .text("play")])
        #expect(try fixture.count(RoutineReminder.self) == 1)
        let done = await fixture.perform(.markDone, ["item": .text("play")])
        #expect(try fixture.count(ActivityLog.self) == 1)
        try fixture.undo(done)
        #expect(try fixture.count(ActivityLog.self) == 0)
        try fixture.undo(added)
        #expect(try fixture.count(RoutineReminder.self) == 0)
    }

    @Test func aDoseRecordCanBeEditedAndRestored() async throws {
        let fixture = try Fixture()
        _ = try fixture.treatment()
        _ = await fixture.perform(.logDose, ["item": .text("Heartpill")])
        let timed = await fixture.perform(.editDose, ["item": .text("Heartpill"), "time": .text("00:00")], saying: "change that dose")
        #expect(timed.status == .notDone)
        let skipped = await fixture.perform(.editDose, ["item": .text("Heartpill"), "status": .text("skipped"), "skip_reason": .text("refused")])
        #expect(skipped.status == .done)
        let dose = try #require(fixture.context.fetch(FetchDescriptor<DoseLog>()).first)
        #expect(dose.status == .skipped)
        #expect(try fixture.count(DoseLog.self) == 1)
        try fixture.undo(skipped)
        #expect(dose.status == .given)
        #expect(!dose.wasEdited)
    }

    @Test func checklistsAreTickedAndUndoKeepsOtherTicks() async throws {
        let fixture = try Fixture()
        fixture.pet.status = .preparing
        try fixture.context.save()
        let ticked = await fixture.perform(.setChecklistItem, ["list": .text("preparing"), "item": .text("findVet")])
        #expect(ticked.status == .done)
        fixture.pet.preparingDone.append("budget")
        try fixture.context.save()
        try fixture.undo(ticked)
        #expect(fixture.pet.preparingDone == ["budget"])

        fixture.pet.status = .active
        fixture.pet.birthDate = Calendar.current.date(byAdding: .year, value: -4, to: .now)
        try fixture.context.save()
        let guide = try #require(StageGuide.make(step: .adult, species: .cat, currentStage: fixture.pet.lifeStageResult()?.stage, petName: "Mochi"))
        let entry = try #require(guide.actions.first { $0.kind == .manual })
        let done = await fixture.perform(.setChecklistItem, ["list": .text("stage_guide"), "item": .text(entry.id)])
        #expect(done.status == .done)
        #expect(fixture.pet.welcomeDone == [guide.storageID(entry)])
        try fixture.undo(done)
        #expect(fixture.pet.welcomeDone.isEmpty)
    }

    @Test func thePreparingChecklistWorksBeforeThereIsAPreparingPet() async throws {
        let fixture = try Fixture()
        let key = AgentSettings.preparingDoneKey
        let saved = JourneyDefaults.store.string(forKey: key)
        defer { JourneyDefaults.store.set(saved, forKey: key) }
        JourneyDefaults.store.set("", forKey: key)
        let ticked = await fixture.perform(.setChecklistItem, ["list": .text("preparing"), "item": .text("findVet")])
        #expect(ticked.status == .done)
        #expect(JourneyDefaults.store.string(forKey: key) == "findVet")
        JourneyDefaults.store.set("findVet,budget", forKey: key)
        try fixture.undo(ticked)
        #expect(JourneyDefaults.store.string(forKey: key) == "budget")
    }

    @Test func screensGuidesFindingsAndSharingCanBeOpened() async throws {
        let fixture = try Fixture()
        _ = await fixture.perform(.openScreen, ["screen": .text("guide_adult")])
        #expect(fixture.router.todayPath.last == .stageGuide(.adult))
        _ = await fixture.perform(.runHealthCheck)
        let record = try #require(fixture.context.fetch(FetchDescriptor<AssessmentRecord>()).first)
        let finding = try #require(AssessmentReport.decoded(from: record.payload).findings.first)
        _ = await fixture.perform(.openScreen, ["screen": .text("finding_detail"), "item": .text(finding.id.rawValue)])
        #expect(fixture.router.todayPath.last == .findingDetail(assessment: record.id, finding: finding.id.rawValue))
        let session = AgentSession()
        let summary = await fixture.perform(.shareDocument, ["document": .text("vet_summary")])
        #expect(summary.status == .opened)
        #expect(await fixture.perform(.shareDocument, ["document": .text("keepsake_book")]).status == .notDone)
        CareActions.saved(fixture.context)
        fixture.context.insert(Memory(caption: "Nap"))
        let memory = try #require(fixture.context.fetch(FetchDescriptor<Memory>()).first)
        memory.pet = fixture.pet
        try fixture.context.save()
        let book = await fixture.perform(.shareDocument, ["document": .text("keepsake_book")])
        for activity in [summary, book] {
            guard case .share(let document) = activity.link else {
                Issue.record("Nothing to share")
                continue
            }
            session.sharedFile = nil
            session.share(document, stage: fixture.stage)
            #expect(FileManager.default.fileExists(atPath: try #require(session.sharedFile).url.path))
        }
    }

    @Test func undoSurvivesARelaunchAndAManualDeleteAllForgetsIt() async throws {
        let fixture = try Fixture()
        let history = AgentHistory(url: FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString)/history.json"))
        _ = try fixture.treatment()
        fixture.client.categories = "{\"categories\":[\"treatments\"]}"
        fixture.client.plan = "{\"actions\":[{\"do\":\"delete_treatment\",\"item\":\"Heartpill\"},{\"do\":\"log_weight\",\"weight\":4.6,\"unit\":\"kg\"}]}"
        await AgentSession(history: history).send("Delete Heartpill and log 4.6 kg", stage: fixture.stage)
        #expect(try fixture.count(Treatment.self) == 0)

        let relaunched = AgentSession(history: history)
        let turn = try #require(relaunched.turns.first)
        #expect(turn.activities.count == 2)
        for activity in turn.activities {
            relaunched.undo(turn: turn.id, activity: activity.id, stage: fixture.stage)
        }
        #expect(try fixture.count(Treatment.self) == 1)
        #expect(try fixture.count(WeightEntry.self) == 0)
        #expect(AgentSession(history: history).turns.first?.activities.map(\.status) == [.undone, .undone])

        try DataExport.eraseAll(in: fixture.context)
        #expect(relaunched.turns.isEmpty)
        #expect(!FileManager.default.fileExists(atPath: history.url.path))
    }

    @Test func aNamedPetsEntryIsNotTakenFromTheCurrentPet() async throws {
        let fixture = try Fixture()
        let mine = try fixture.treatment()
        let biscuit = Pet(name: "Biscuit", species: .dog)
        fixture.context.insert(biscuit)
        let theirs = Treatment(kind: .medicine, name: "Heartpill", frequency: .daily, startDate: Calendar.current.startOfDay(for: .now.addingTimeInterval(-86_400)))
        theirs.minutesOfDay = [0]
        theirs.pet = biscuit
        fixture.context.insert(theirs)
        try fixture.context.save()
        let logged = await fixture.perform(.logDose, ["item": .text("Heartpill")], saying: "Biscuit had his Heartpill")
        #expect(logged.status == .done)
        #expect(theirs.doses?.count == 1)
        #expect(mine.doses?.isEmpty == true)
        let both = await fixture.perform(.logDose, ["item": .text("Heartpill")], saying: "Biscuit and Mochi had Heartpill")
        #expect(both.status == .notDone)
        _ = await fixture.perform(.logWeight, ["weight": .number(12), "unit": .text("kg")], saying: "Biscuit is 12 kg")
        #expect(biscuit.weights?.count == 1)
    }

    @Test(arguments: [true, false])
    func erasingEverythingStopsARequestInProgress(whileRouting: Bool) async throws {
        let fixture = try Fixture()
        let url = FileManager.default.temporaryDirectory.appendingPathComponent("\(UUID().uuidString).json")
        defer { try? FileManager.default.removeItem(at: url) }
        let session = AgentSession(history: AgentHistory(url: url))
        fixture.client.categories = "{\"categories\":[\"pets\",\"health_log\"]}"
        fixture.client.plan = "{\"actions\":[{\"do\":\"add_pet\",\"name\":\"Biscuit\",\"species\":\"dog\"}]}"
        let erase = {
            try? DataExport.eraseAll(in: fixture.context)
            fixture.settings.selectedPetID = nil
        }
        if whileRouting { fixture.client.beforeCategories = erase } else { fixture.client.beforePlan = erase }
        await session.send("Add a dog called Biscuit", stage: fixture.stage)
        #expect(try fixture.count(Pet.self) == 0)
        #expect(session.turns.isEmpty)
        #expect(!session.isWorking)
        #expect(!FileManager.default.fileExists(atPath: url.path))
        fixture.client.beforeCategories = nil
        fixture.client.beforePlan = nil
        await session.send("Add a dog called Biscuit", stage: fixture.stage)
        #expect(try fixture.count(Pet.self) == 1)
    }

    @Test func openingAnActivityShowsThePetItChanged() async throws {
        let fixture = try Fixture()
        let biscuit = Pet(name: "Biscuit", species: .dog)
        fixture.context.insert(biscuit)
        try fixture.context.save()
        let session = AgentSession()
        fixture.client.plan = "{\"actions\":[{\"do\":\"log_weight\",\"pet\":\"Biscuit\",\"weight\":12,\"unit\":\"kg\"}]}"
        await session.send("Biscuit is 12 kg", stage: fixture.stage)
        let activity = try #require(session.turns.first?.activities.first)
        #expect(activity.link == .route(.weight))
        #expect(activity.petID == biscuit.id)
        #expect(fixture.settings.selectedPetID == fixture.pet.id)
        fixture.stage.open(activity, in: session)
        #expect(CurrentPet.resolve(fixture.stage.pets, settings: fixture.settings)?.id == biscuit.id)
        #expect(biscuit.weights?.count == 1)
        fixture.settings.selectedPetID = fixture.pet.id
        fixture.context.delete(biscuit)
        try fixture.context.save()
        fixture.stage.open(activity, in: session)
        #expect(fixture.settings.selectedPetID == fixture.pet.id)
    }

    @Test func aNameInsideAnotherWordDoesNotChangeTheFocus() async throws {
        let fixture = try Fixture()
        let al = Pet(name: "Al", species: .dog)
        fixture.context.insert(al)
        try fixture.context.save()
        #expect(AgentSession.named(in: "log all of it tomorrow", pets: fixture.stage.pets).isEmpty)
        let session = AgentSession()
        fixture.client.categories = "{\"categories\":[]}"
        await session.send("Is all of this normal?", stage: fixture.stage)
        #expect(session.turns.first?.petID == fixture.pet.id)
    }

    @Test func modelWrittenMedicineTextIsNotSaved() async throws {
        let fixture = try Fixture()
        for (kind, values): (AgentActionKind, [String: AgentValue]) in [
            (.logNote, ["text": .text("Itchy. Try Benadryl tonight.")]),
            (.addMemory, ["caption": .text("Calmer after some melatonin.")]),
            (.saveDayEntry, ["rating": .text("good"), "note": .text("Give ibuprofen.")]),
            (.addLovedThing, ["text": .text("Benadryl")])
        ] {
            #expect(await fixture.perform(kind, values, saying: "she seems itchy").status == .notDone, "\(kind.rawValue)")
        }
        #expect(try fixture.count(HealthEvent.self) == 0)
        #expect(try fixture.count(Memory.self) == 0)
        #expect(await fixture.perform(.logNote, ["text": .text("The vet gave her Benadryl")], saying: "note: the vet gave her Benadryl").status == .done)
    }

    @Test func delayingOrQuietingAMedicineNeedsTheOwnersWords() async throws {
        let fixture = try Fixture()
        let treatment = try fixture.treatment()
        let later = AgentRecords.day(.now.addingTimeInterval(20 * 86_400))
        let start = treatment.startDate
        #expect(await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "start": .text(later)], saying: "update it").status == .notDone)
        #expect(await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "time_sensitive": .flag(false)], saying: "she is off her food").status == .notDone)
        #expect(treatment.startDate == start && treatment.isTimeSensitive)
        #expect(await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "time_sensitive": .flag(false)], saying: "turn off the alert, not time sensitive").status == .done)
    }

    @Test func oneDeleteRequestDoesNotAuthoriseALargerOne() async throws {
        let fixture = try Fixture()
        #expect(await fixture.perform(.deleteAllData, saying: "Remove the walk reminder").status == .notDone)
        #expect(await fixture.perform(.deletePet, ["pet": .text("Mochi")], saying: "Remove the walk reminder").status == .notDone)
        #expect(try fixture.count(Pet.self) == 1)
    }

    @Test func theLatestReminderIsTheNewestOne() async throws {
        let fixture = try Fixture()
        let older = RoutineReminder(kind: .walk, frequency: .daily, minuteOfDay: 600)
        older.createdAt = .now.addingTimeInterval(-1_000)
        older.pet = fixture.pet
        let newer = RoutineReminder(kind: .play, frequency: .daily, minuteOfDay: 700)
        newer.pet = fixture.pet
        fixture.context.insert(older)
        fixture.context.insert(newer)
        try fixture.context.save()
        let off = await fixture.perform(.editRoutine, ["item": .text("latest"), "enabled": .flag(false)], saying: "turn off the last one I added")
        #expect(off.status == .done)
        #expect(older.isEnabled && !newer.isEnabled)
    }

    @Test func anActionCarriesOnlyThePhotosItTouches() async throws {
        let fixture = try Fixture()
        fixture.pet.photo = Data([9, 9])
        let memory = Memory(caption: "Nap", photo: Data([1, 2, 3]))
        memory.pet = fixture.pet
        fixture.context.insert(memory)
        let document = PetDocument(title: "Card", image: Data([4, 5]))
        document.pet = fixture.pet
        fixture.context.insert(document)
        try fixture.context.save()
        let light = try AgentUndo.snapshot(context: fixture.context, settings: fixture.settings)
        #expect(light.archive.pets.allSatisfy { $0.photo == nil })
        #expect(light.archive.memories.allSatisfy { $0.photo == nil })
        #expect(light.archive.petDocuments.allSatisfy { $0.image == nil })
        let weight = await fixture.perform(.logWeight, ["weight": .number(4), "unit": .text("kg")])
        #expect(weight.undo?.updated.isEmpty == true)
        let deleted = await fixture.perform(.deleteMemory, ["item": .text("Nap")], saying: "delete the Nap memory")
        #expect(deleted.undo?.deleted.memories.first?.photo == Data([1, 2, 3]))
        try fixture.undo(deleted)
        #expect(try fixture.context.fetch(FetchDescriptor<Memory>()).first?.photo == Data([1, 2, 3]))
        let gone = await fixture.perform(.deleteDocument, ["item": .text("Card")], saying: "delete Card")
        try fixture.undo(gone)
        #expect(try fixture.context.fetch(FetchDescriptor<PetDocument>()).first?.image == Data([4, 5]))
        var executor = AgentExecutor(context: fixture.context, settings: fixture.settings, router: fixture.router, message: "use this photo")
        executor.attachment = Data([7])
        let swapped = await executor.perform(AgentAction(.setPetPhoto))
        #expect(fixture.pet.photo == Data([7]))
        try fixture.undo(swapped)
        #expect(fixture.pet.photo == Data([9, 9]))
    }

    @Test func aWarningStaysWithItsOwnPetAndEndsWhenUndone() async throws {
        let fixture = try Fixture()
        let biscuit = Pet(name: "Biscuit", species: .dog)
        fixture.context.insert(biscuit)
        try fixture.context.save()
        let session = AgentSession()
        await session.send("Mochi can't pee", stage: fixture.stage)
        fixture.client.categories = "{\"categories\":[]}"
        fixture.client.answer = "It can wait."
        await session.send("Can Biscuit's bath wait?", stage: fixture.stage)
        #expect(session.turns.first?.earlierWarning == nil)
        #expect(session.turns.first?.answer?.text == "It can wait.")
        await session.send("Can it wait till Monday?", stage: fixture.stage)
        #expect(session.turns.first?.earlierWarning == .emergency)
        #expect(session.turns.first?.earlierWarningPetName == "Mochi")
        #expect(session.turns.first?.removedAdvice == true)

        let other = AgentSession()
        fixture.client.categories = "{\"categories\":[\"health_checks\"]}"
        fixture.client.plan = "{\"actions\":[{\"do\":\"check_symptoms\",\"signs\":[\"seizureOverFiveMinutes\"]}]}"
        await other.send("Note the fit", stage: fixture.stage)
        let turn = try #require(other.turns.first)
        let check = try #require(turn.activities.first)
        #expect(turn.ownUrgency == .emergency)
        other.undo(turn: turn.id, activity: check.id, stage: fixture.stage)
        #expect(other.turns.first?.ownUrgency == nil)
    }

    @Test func everyGuidedShapeBuildsForSiri() throws {
        _ = try AgentSchema.make(.categories)
        for category in AgentCategory.allCases {
            _ = try AgentSchema.make(.plan([.answerQuestion] + category.actions))
        }
        _ = try AgentSchema.make(.plan(AgentActionKind.allCases))
    }

    @Test func theAssistantNeverGrantsConsentOrHandlesKeys() {
        let kinds = AgentActionKind.allCases.map(\.rawValue)
        #expect(!kinds.contains { $0.contains("consent") || $0.contains("key") })
        #expect(!AgentActionKind.settingNames.contains { $0.contains("provider") || $0.contains("ai") && $0 != "say_why" })
    }
}

@Suite(.serialized) @MainActor struct AgentGuardTests {
    @Test func aMedicineDoseIsOnlyTakenFromTheOwnersWords() async throws {
        let fixture = try Fixture()
        let invented = await fixture.perform(.addTreatment, ["kind": .text("medicine"), "name": .text("Heartpill"), "amount": .number(10), "unit": .text("mg")], saying: "add Heartpill 5 mg twice a day")
        #expect(invented.status == .notDone)
        let unstated = await fixture.perform(.addTreatment, ["kind": .text("medicine"), "name": .text("Heartpill"), "every": .text("day")], saying: "add Heartpill")
        #expect(unstated.status == .notDone)
        let renamed = await fixture.perform(.addTreatment, ["kind": .text("medicine"), "name": .text("Otherpill")], saying: "add her pill once a day")
        #expect(renamed.status == .notDone)
        #expect(try fixture.count(Treatment.self) == 0)
        let stated = await fixture.perform(.addTreatment, ["kind": .text("medicine"), "name": .text("Heartpill"), "amount": .number(5), "unit": .text("mg")], saying: "add Heartpill 5 mg twice a day")
        #expect(stated.status == .done)
        let treatment = try #require(fixture.context.fetch(FetchDescriptor<Treatment>()).first)
        #expect(treatment.doseAmount == 5)
        #expect(treatment.timesPerDay == 2)
        let raised = await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "amount": .number(20)], saying: "she needs more of her pill")
        #expect(raised.status == .notDone)
        let faster = await fixture.perform(.editTreatment, ["item": .text("Heartpill"), "times_per_day": .number(4)], saying: "give it more often")
        #expect(faster.status == .notDone)
        #expect(treatment.doseAmount == 5 && treatment.timesPerDay == 2)
    }

    @Test func aDoseCannotBeHiddenInAReminderOrNote() async throws {
        let fixture = try Fixture()
        let routine = await fixture.perform(.addRoutine, ["kind": .text("custom"), "title": .text("Give 2 tablets")], saying: "remind me about her pill")
        #expect(routine.status == .notDone)
        #expect(try fixture.count(RoutineReminder.self) == 0)
    }

    @Test func aDoseIsNeverLoggedTwiceOrBeyondTheSchedule() async throws {
        let fixture = try Fixture()
        _ = try fixture.treatment()
        let first = await fixture.perform(.logDose, ["item": .text("Heartpill")])
        #expect(first.status == .done)
        let second = await fixture.perform(.logDose, ["item": .text("Heartpill"), "date": .text(AgentRecords.day(.now))])
        #expect(second.status == .done)
        let third = await fixture.perform(.logDose, ["item": .text("Heartpill"), "date": .text(AgentRecords.day(.now))])
        #expect(third.status == .notDone)
        #expect(try fixture.count(DoseLog.self) == 2)
    }

    @Test func urgentRecordsAreKeptAndTheirWarningsShown() async throws {
        let fixture = try Fixture()
        let check = await fixture.perform(.checkSymptoms, ["signs": .list(["vomiting"])], saying: "he vomited and he can't pee")
        #expect(check.warning?.urgency == .emergency)
        let record = try #require(fixture.context.fetch(FetchDescriptor<SymptomCheckRecord>()).first)
        #expect(record.symptomIDs.contains("littleOrNoUrine"))
        let item = AgentRecords.day(record.date)
        #expect(await fixture.perform(.deleteSymptomRecord, ["item": .text(item)]).status == .notDone)
        #expect(await fixture.perform(.setFollowUp, ["item": .text(item), "on": .flag(false)]).status == .notDone)
        #expect(await fixture.perform(.deletePet, ["pet": .text("Mochi")], saying: "delete Mochi").status == .notDone)
        #expect(await fixture.perform(.deleteAllData, saying: "delete all my data").status == .notDone)
        #expect(try fixture.count(SymptomCheckRecord.self) == 1)
        #expect(try fixture.count(Pet.self) == 1)
    }

    @Test func theWarningIsShownWhateverTheModelSays() async throws {
        let fixture = try Fixture()
        let session = AgentSession()
        fixture.client.categories = "{\"categories\":[\"health_checks\"]}"
        fixture.client.plan = "{\"actions\":[],\"say\":\"\",\"advice\":\"Keep him warm. There is no need to see a vet.\"}"
        await session.send("He can't pee", stage: fixture.stage)
        var turn = try #require(session.turns.first)
        #expect(turn.warning?.urgency == .emergency)
        #expect(turn.advice == "Keep him warm.")
        #expect(turn.answer == nil)
        fixture.client.failure = .offline
        await session.send("He still can't pee", stage: fixture.stage)
        turn = try #require(session.turns.first)
        #expect(turn.warning?.urgency == .emergency)
        #expect(turn.failure == nil)
        fixture.model.settings.isAIEnabled = false
        await session.send("Still straining to pee", stage: fixture.stage)
        #expect(session.turns.first?.warning != nil)
    }

    @Test func aPlanIsCarriedOutAndCanBeUndone() async throws {
        let fixture = try Fixture()
        let session = AgentSession()
        fixture.client.plan = "{\"actions\":[{\"do\":\"log_weight\",\"weight\":4.6,\"unit\":\"kg\"}],\"say\":\"Logged. Give him 5 mg of something.\"}"
        await session.send("Log 4.6 kg", stage: fixture.stage)
        let turn = try #require(session.turns.first)
        let activity = try #require(turn.activities.first)
        #expect(activity.status == .done)
        #expect(turn.say == "Logged.")
        #expect(turn.leftSomethingOut)
        session.undo(turn: turn.id, activity: activity.id, stage: fixture.stage)
        #expect(session.turns.first?.activities.first?.status == .undone)
        #expect(try fixture.count(WeightEntry.self) == 0)
    }
}
