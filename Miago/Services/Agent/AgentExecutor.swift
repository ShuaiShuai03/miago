import Foundation
import MiagoKit
import SwiftData
import UIKit

struct AgentExecutor {
    let context: ModelContext
    let settings: AppSettings
    let router: AppRouter
    var message: String
    var attachment: Data?
    var records = AgentRecords()
    var now: Date = .now
    var calendar: Calendar = .current
    var identifier: any BreedIdentifying = BreedIdentifierFactory.make()
    var blobs = AgentBlobs()
    var subject = AgentSubject()
    var isActive: () -> Bool = { true }

    var pets: [Pet] {
        (try? context.fetch(FetchDescriptor<Pet>(sortBy: [SortDescriptor(\.sortIndex)]))) ?? []
    }

    func perform(_ action: AgentAction) async -> AgentActivity {
        var executor = self
        executor.subject = AgentSubject()
        var activity = await executor.carryOut(action)
        if activity.petID == nil { activity.petID = executor.subject.petID }
        return activity
    }

    private func carryOut(_ action: AgentAction) async -> AgentActivity {
        do {
            try validate(action)
            var breed: BreedOutcome?
            if action.kind == .identifyBreed, let attachment, let image = UIImage(data: attachment) {
                breed = await identifier.identify(image)
                guard isActive() else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
            }
            try context.save()
            var executor = self
            executor.blobs = AgentBlobs()
            var before = try AgentUndo.snapshot(context: context, settings: settings)
            var activity: AgentActivity
            do {
                activity = try executor.apply(action, breed: breed)
            } catch {
                context.rollback()
                throw error
            }
            CareActions.saved(context)
            let kept = executor.blobs
            kept.restore(into: &before.archive)
            let existing = before.archive.photoOwnerIDs
            let after = try AgentUndo.snapshot(context: context, settings: settings) { kept.before.keys.contains($0) || !existing.contains($0) }
            let undo = AgentUndo(before: before, after: after)
            activity.undo = undo.isEmpty ? nil : undo
            return activity
        } catch let refusal as AgentRefusal {
            return AgentActivity(status: .notDone, title: Self.title(of: action.kind), detail: refusal.message, link: refusal.link)
        } catch {
            return AgentActivity(status: .notDone, title: Self.title(of: action.kind), detail: String(localized: "Miago couldn’t save that. Nothing changed."))
        }
    }

    func requireIntent(_ intent: OwnerIntent) throws {
        guard intent.expressed(in: message) else {
            throw AgentRefusal(String(localized: "Miago only does this when your own message asks for it. Say it directly, or do it yourself."))
        }
    }

    func keepPhoto(_ pet: Pet) {
        blobs.keep(pet.id, pet.photo)
    }

    func keepPhotos(of pet: Pet) {
        keepPhoto(pet)
        for event in pet.healthEvents ?? [] { blobs.keep(event.id, event.photo) }
        for document in pet.documents ?? [] { blobs.keep(document.id, document.image) }
        for memory in pet.memories ?? [] { blobs.keep(memory.id, memory.photo) }
        for figure in pet.figures ?? [] { blobs.keep(figure.id, figure.coat) }
    }

    var namedPets: [Pet] {
        pets.filter { NameMention.mentions($0.name, in: message) }
    }

    private func checkIntent(_ action: AgentAction) throws {
        if action.kind.removes { try requireIntent(action.kind == .deleteAllData ? .eraseAll : .delete) }
        switch action.kind {
        case .undoDone:
            try requireIntent(.notDone)
        case .changeStatus where action.text("to") == "passed_away":
            try requireIntent(.passedAway)
        case .changeSetting:
            let name = action.text("setting") ?? ""
            let off = ["false", "off", "no", "0"].contains((action.text("value") ?? "").lowercased())
            if ["medical_notifications", "time_sensitive_alerts", "repeat_if_not_logged"].contains(name), off { try requireIntent(.disable) }
            if name == "icloud_sync", !off { try requireIntent(.enable) }
        default:
            break
        }
    }

    func validate(_ action: AgentAction) throws {
        try checkIntent(action)
        if !action.missingParameters.isEmpty {
            throw AgentRefusal(String(localized: "Some details were missing. Say it again with a bit more detail."))
        }
        let known = pets.flatMap(PetRecordText.allowedNames)
        for (name, value) in action.values where !["amount", "unit"].contains(name) {
            let texts: [String] = switch value {
            case .text(let text): [text]
            case .list(let list): list
            default: []
            }
            if texts.contains(where: { DoseGuard.inventsDose($0, ownerWords: message) }) {
                throw AgentRefusal(String(localized: "Miago only writes down a medicine dose exactly as you state it."))
            }
            guard !["item", "pet", "value"].contains(name), action.kind != .removeLovedThing else { continue }
            if texts.contains(where: { !isOwnerText($0) && ModelOutputScreen.screen($0, allowedNames: known).leftSomethingOut }) {
                throw AgentRefusal(String(localized: "Miago won’t write down a medicine or dose that isn’t in your own words."))
            }
        }
    }

    private func isOwnerText(_ text: String) -> Bool {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines.union(.punctuationCharacters))
        return !trimmed.isEmpty && message.localizedCaseInsensitiveContains(trimmed)
    }

    func apply(_ action: AgentAction, breed: BreedOutcome?) throws -> AgentActivity {
        switch action.kind {
        case .answerQuestion:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        case .addPet, .editPet, .switchPet, .deletePet, .changeStatus, .setPetPhoto, .identifyBreed, .addLovedThing, .removeLovedThing:
            return try applyPet(action, breed: breed)
        case .logWeight, .editWeight, .deleteWeight, .logBodyCondition, .logNote, .deleteNote, .logActivity, .deleteActivity:
            return try applyHealthLog(action)
        case .checkSymptoms, .setFollowUp, .deleteSymptomRecord, .runHealthCheck, .addDocument, .deleteDocument:
            return try applyHealthCheck(action)
        case .addTreatment, .editTreatment, .deleteTreatment, .logDose, .editDose, .deleteDose:
            return try applyTreatment(action)
        case .addSnack, .editSnack, .deleteSnack, .logSnack, .deleteSnackLog, .addPlannedSnack, .editPlannedSnack, .deletePlannedSnack:
            return try applySnack(action)
        case .addRoutine, .editRoutine, .deleteRoutine, .markDone, .undoDone, .snoozeRoutine, .suggestRoutines:
            return try applyRoutine(action)
        case .addMemory, .editMemory, .deleteMemory, .saveDayEntry, .saveSeniorCheck, .setChecklistItem, .finishWelcome:
            return try applyJourney(action)
        case .changeSetting, .exportData, .importData, .deleteAllData, .shareDocument, .openScreen:
            return try applyApp(action)
        }
    }

    func pet(_ action: AgentAction) throws -> Pet {
        let found = try resolvedPet(action)
        subject.petID = found.id
        return found
    }

    private func resolvedPet(_ action: AgentAction) throws -> Pet {
        let all = pets
        if let name = action.text("pet") {
            let exact = [AgentActionKind.deletePet, .changeStatus].contains(action.kind)
            if let match = records.find(name, among: all, exactOnly: exact, names: { [$0.name] }) { return match }
            throw AgentRefusal(String(localized: "There’s no pet called \(name)."))
        }
        let named = namedPets
        if named.count == 1 { return named[0] }
        if named.count > 1 { throw AgentRefusal(String(localized: "Miago couldn’t tell which pet you mean.")) }
        guard let pet = CurrentPet.resolve(all, settings: settings) else {
            throw AgentRefusal(String(localized: "Add a pet first."), link: .sheet(.addPet(preparing: false)))
        }
        return pet
    }

    func item<Model: PersistentModel>(_ action: AgentAction, _ children: (Pet) -> [Model], newest: ([Model]) -> Model? = { $0.first }, names: (Model) -> [String]) throws -> (Model, Pet) {
        let found = try resolvedItem(action, children, newest: newest, names: names)
        subject.petID = found.1.id
        return found
    }

    private func resolvedItem<Model: PersistentModel>(_ action: AgentAction, _ children: (Pet) -> [Model], newest: ([Model]) -> Model?, names: (Model) -> [String]) throws -> (Model, Pet) {
        let wanted = action.text("item") ?? ""
        let all = pets
        let named = namedPets
        let current = CurrentPet.resolve(all, settings: settings)
        let exact = action.kind.removes
        let unclear = AgentRefusal(String(localized: "Miago couldn’t tell which entry you mean."))
        let ambiguous = AgentRefusal(String(localized: "More than one pet has an entry like that. Say which pet you mean."))
        func matches(in scope: [Pet]) -> [(Model, Pet)] {
            scope.compactMap { pet in
                records.find(wanted, among: children(pet), exactOnly: exact, names: names).map { ($0, pet) }
            }
        }
        if let referenced = records.referenced(wanted) as? Model,
           let owner = all.first(where: { pet in children(pet).contains { $0.persistentModelID == referenced.persistentModelID } }) {
            if !named.isEmpty, !named.contains(where: { $0.id == owner.id }) { throw ambiguous }
            return (referenced, owner)
        }
        let scope = named.isEmpty ? current.map { [$0] } ?? [] : named
        let found = matches(in: scope)
        if found.count > 1 { throw ambiguous }
        if let only = found.first { return only }
        if !exact, ["latest", "last", "最近一次", "最新"].contains(wanted.lowercased()) {
            if scope.count == 1, let entry = newest(children(scope[0])) { return (entry, scope[0]) }
            throw unclear
        }
        guard named.isEmpty else { throw unclear }
        let anywhere = matches(in: all)
        if anywhere.count > 1 { throw ambiguous }
        guard let only = anywhere.first else { throw unclear }
        return only
    }

    func day(_ action: AgentAction, _ name: String = "date") throws -> Date {
        guard action.text(name) != nil else { return now }
        guard let date = action.date(name, calendar: calendar) else { throw AgentRefusal(String(localized: "That date doesn’t look right.")) }
        if calendar.isDate(date, inSameDayAs: now) { return now }
        if date > now { throw AgentRefusal(String(localized: "That date is in the future.")) }
        return date
    }

    func future(_ action: AgentAction, _ name: String) throws -> Date? {
        guard action.text(name) != nil else { return nil }
        guard let date = action.date(name, calendar: calendar) else { throw AgentRefusal(String(localized: "That date doesn’t look right.")) }
        return date
    }

    static func title(of kind: AgentActionKind) -> String {
        switch kind {
        case .answerQuestion: String(localized: "Answer")
        case .addPet: String(localized: "Add a pet")
        case .editPet: String(localized: "Edit the profile")
        case .switchPet: String(localized: "Switch pet")
        case .deletePet: String(localized: "Delete a pet")
        case .changeStatus: String(localized: "Change life status")
        case .setPetPhoto: String(localized: "Change the photo")
        case .identifyBreed: String(localized: "Identify the breed")
        case .addLovedThing, .removeLovedThing: String(localized: "Things they love")
        case .logWeight: String(localized: "Log weight")
        case .editWeight: String(localized: "Edit a weight")
        case .deleteWeight: String(localized: "Delete a weight")
        case .logBodyCondition: String(localized: "Body condition")
        case .logNote: String(localized: "Add a note")
        case .deleteNote: String(localized: "Delete a note")
        case .logActivity: String(localized: "Log an activity")
        case .deleteActivity: String(localized: "Delete an activity")
        case .checkSymptoms: String(localized: "Symptom check")
        case .setFollowUp: String(localized: "Follow-up reminder")
        case .deleteSymptomRecord: String(localized: "Delete a symptom check")
        case .runHealthCheck: String(localized: "Health check")
        case .addDocument: String(localized: "Add a document")
        case .deleteDocument: String(localized: "Delete a document")
        case .addTreatment: String(localized: "Add a treatment")
        case .editTreatment: String(localized: "Edit a treatment")
        case .deleteTreatment: String(localized: "Delete a treatment")
        case .logDose: String(localized: "Log a dose")
        case .deleteDose: String(localized: "Delete a dose record")
        case .addSnack: String(localized: "Add a snack")
        case .editSnack: String(localized: "Edit a snack")
        case .deleteSnack: String(localized: "Delete a snack")
        case .logSnack: String(localized: "Log a snack")
        case .deleteSnackLog: String(localized: "Delete a snack entry")
        case .addPlannedSnack: String(localized: "Plan a snack")
        case .editPlannedSnack: String(localized: "Edit a planned snack")
        case .deletePlannedSnack: String(localized: "Delete a planned snack")
        case .addRoutine: String(localized: "Add a reminder")
        case .editRoutine: String(localized: "Edit a reminder")
        case .deleteRoutine: String(localized: "Delete a reminder")
        case .markDone: String(localized: "Mark done")
        case .undoDone: String(localized: "Mark not done")
        case .snoozeRoutine: String(localized: "Snooze a reminder")
        case .suggestRoutines: String(localized: "Add suggested reminders")
        case .addMemory: String(localized: "Add a memory")
        case .editMemory: String(localized: "Edit a memory")
        case .deleteMemory: String(localized: "Delete a memory")
        case .saveDayEntry: String(localized: "Rate the day")
        case .saveSeniorCheck: String(localized: "Senior check-in")
        case .setChecklistItem: String(localized: "Checklist")
        case .finishWelcome: String(localized: "Finish welcome home")
        case .changeSetting: String(localized: "Change a setting")
        case .exportData: String(localized: "Export data")
        case .importData: String(localized: "Import data")
        case .deleteAllData: String(localized: "Delete all data")
        case .editDose: String(localized: "Edit a dose record")
        case .shareDocument: String(localized: "Share a document")
        case .openScreen: String(localized: "Open a screen")
        }
    }
}

extension AgentActionKind {
    var removes: Bool {
        switch self {
        case .deletePet, .deleteWeight, .deleteNote, .deleteActivity, .deleteSymptomRecord, .deleteDocument, .deleteTreatment, .deleteDose,
             .deleteSnack, .deleteSnackLog, .deletePlannedSnack, .deleteRoutine, .deleteMemory, .deleteAllData, .removeLovedThing: true
        default: false
        }
    }
}
