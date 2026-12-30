import Foundation
import MiagoKit
import Observation
import SwiftData

struct AgentTurn: Codable, Identifiable {
    var id = UUID()
    var question: String
    var hasPhoto: Bool = false
    var record: [RecordLine] = []
    var petID: UUID?
    var warning: TriageResult?
    var warningPetName = ""
    var activities: [AgentActivity] = []
    var say = ""
    var advice = ""
    var answer: ModelAnswer?
    var leftSomethingOut = false
    var failure: ModelFailure?
    var isWorking = true
    var attachment: Data?
    var date = Date.now
    var earlierWarning: Urgency?
    var earlierWarningPetName = ""
    var warningPetID: UUID?
    var removedAdvice = false

    var ownUrgency: Urgency? {
        (standing.compactMap(Self.urgency) + [warning?.urgency].compactMap { $0 }).max()
    }

    private var standing: [AgentActivity] {
        activities.filter { $0.status == .done }
    }

    private static func urgency(of activity: AgentActivity) -> Urgency? {
        activity.warning?.urgency ?? (activity.alerts.isEmpty ? nil : .sameDay)
    }

    func urgency(about pet: UUID) -> Urgency? {
        let fromActivities = standing.filter { ($0.petID ?? petID) == pet }.compactMap(Self.urgency)
        let fromQuestion = (warningPetID ?? petID) == pet ? warning?.urgency : nil
        return (fromActivities + [fromQuestion].compactMap { $0 }).max()
    }

    private enum CodingKeys: String, CodingKey {
        case id, question, hasPhoto, record, petID, warning, warningPetName, activities, say, advice, answer, leftSomethingOut, date, earlierWarning, earlierWarningPetName, warningPetID, removedAdvice
    }

    init(question: String, hasPhoto: Bool = false) {
        self.question = question
        self.hasPhoto = hasPhoto
    }

    init(from decoder: Decoder) throws {
        let values = try decoder.container(keyedBy: CodingKeys.self)
        id = try values.decode(UUID.self, forKey: .id)
        question = try values.decode(String.self, forKey: .question)
        hasPhoto = try values.decode(Bool.self, forKey: .hasPhoto)
        record = try values.decode([RecordLine].self, forKey: .record)
        petID = try values.decodeIfPresent(UUID.self, forKey: .petID)
        warning = try values.decodeIfPresent(TriageResult.self, forKey: .warning)
        warningPetName = try values.decode(String.self, forKey: .warningPetName)
        activities = try values.decode([AgentActivity].self, forKey: .activities)
        say = try values.decode(String.self, forKey: .say)
        advice = try values.decode(String.self, forKey: .advice)
        answer = try values.decodeIfPresent(ModelAnswer.self, forKey: .answer)
        leftSomethingOut = try values.decode(Bool.self, forKey: .leftSomethingOut)
        date = try values.decode(Date.self, forKey: .date)
        earlierWarning = try values.decodeIfPresent(Urgency.self, forKey: .earlierWarning)
        earlierWarningPetName = try values.decodeIfPresent(String.self, forKey: .earlierWarningPetName) ?? ""
        warningPetID = try values.decodeIfPresent(UUID.self, forKey: .warningPetID)
        removedAdvice = try values.decodeIfPresent(Bool.self, forKey: .removedAdvice) ?? false
        isWorking = false
    }
}

struct AgentStage {
    let context: ModelContext
    let settings: AppSettings
    let router: AppRouter
    let model: ModelService

    var pets: [Pet] {
        (try? context.fetch(FetchDescriptor<Pet>(sortBy: [SortDescriptor(\.sortIndex)]))) ?? []
    }

    func open(_ activity: AgentActivity, in session: AgentSession) {
        guard let link = activity.link else { return }
        if case .share(let document) = link {
            session.share(document, stage: self)
            return
        }
        if let id = activity.petID, pets.contains(where: { $0.id == id }) { settings.selectedPetID = id }
        switch link {
        case .route(let route): router.push(route)
        case .sheet(let sheet): router.present(sheet)
        case .share: break
        }
    }
}

@Observable
final class AgentSession {
    var turns: [AgentTurn] = []
    var draft = ""
    var attachment: Data?
    var sharedFile: SharedFile?
    @ObservationIgnored private let history: AgentHistory?

    init(history: AgentHistory? = nil) {
        self.history = history
        turns = history?.load() ?? []
        _ = NotificationCenter.default.addObserver(forName: .miagoDataErased, object: nil, queue: nil) { [weak self] _ in
            MainActor.assumeIsolated { self?.forget() }
        }
    }

    var isWorking: Bool { turns.contains(where: \.isWorking) }

    func forget() {
        turns = []
        attachment = nil
        draft = ""
        history?.remove()
    }

    func share(_ document: SharedDocument, stage: AgentStage) {
        let pets = stage.pets
        let url: URL?
        switch document {
        case .vetSummary(let id, let reason):
            url = pets.first { $0.id == id }.flatMap { try? VetSummary.writePDF(VetSummary.make(pet: $0, reason: reason, settings: stage.settings)) }
        case .keepsakeBook(let id):
            url = pets.first { $0.id == id }.flatMap { try? KeepsakeBook.write(for: $0) }
        }
        sharedFile = url.map { SharedFile(url: $0) }
    }

    @discardableResult
    private func persist() -> Bool {
        history?.save(turns) ?? true
    }

    static let warningMemory: TimeInterval = 72 * 3600

    private func earlierWarning(before id: UUID, subjects: [Pet]) -> (urgency: Urgency, petName: String)? {
        let since = Date.now.addingTimeInterval(-Self.warningMemory)
        let recent = turns.filter { $0.id != id && $0.date > since }
        let found: [(urgency: Urgency, petName: String)] = subjects.compactMap { pet in
            let fromTurns = recent.compactMap { $0.urgency(about: pet.id) }
            let fromChecks = (pet.symptomChecks ?? []).filter { !$0.followUpDone && $0.date > since }.map(\.urgency)
            return (fromTurns + fromChecks).filter(UrgentProtection.protects).max().map { ($0, pet.name) }
        }
        return found.max { $0.urgency < $1.urgency }
    }

    func send(_ text: String, stage: AgentStage) async {
        let question = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !question.isEmpty, !isWorking else { return }
        if turns.isEmpty { turns = history?.load() ?? [] }
        var turn = AgentTurn(question: question, hasPhoto: attachment != nil)
        turn.attachment = attachment
        draft = ""
        attachment = nil
        turns.insert(turn, at: 0)
        await run(turn.id, stage: stage)
    }

    func retry(_ id: UUID, stage: AgentStage) async {
        guard !isWorking, let turn = turns.first(where: { $0.id == id }), turn.activities.isEmpty else { return }
        update(id) {
            $0.failure = nil
            $0.isWorking = true
        }
        await run(id, stage: stage)
    }

    func undo(turn: UUID, activity: UUID, stage: AgentStage) {
        guard !isWorking,
              let turnIndex = turns.firstIndex(where: { $0.id == turn }),
              let index = turns[turnIndex].activities.firstIndex(where: { $0.id == activity }),
              let undo = turns[turnIndex].activities[index].undo,
              turns[turnIndex].activities[index].status == .done else { return }
        do {
            if undo.settingsBefore["language"] != nil { AppRouter.pendingRoute = .askMiago }
            try undo.revert(context: stage.context, settings: stage.settings)
            turns[turnIndex].activities[index].status = .undone
            turns[turnIndex].activities[index].undoMessage = nil
        } catch AgentUndoFailure.changedSince {
            turns[turnIndex].activities[index].undoMessage = String(localized: "This has changed since, so nothing was undone. Undo the newer change first.")
        } catch AgentUndoFailure.gone {
            turns[turnIndex].activities[index].undoMessage = String(localized: "This record has since been deleted, so nothing was undone. Undo that first.")
        } catch AgentUndoFailure.addedToSince {
            turns[turnIndex].activities[index].undoMessage = String(localized: "You’ve added to this since, so undoing it would remove your entries too.")
        } catch AgentUndoFailure.parentGone {
            turns[turnIndex].activities[index].undoMessage = String(localized: "The record this belonged to has since been deleted. Undo that first.")
        } catch AgentUndoFailure.doseLoggedSince {
            turns[turnIndex].activities[index].undoMessage = String(localized: "That dose has been logged again since.")
        } catch {
            stage.context.rollback()
            turns[turnIndex].activities[index].undoMessage = String(localized: "Miago couldn’t undo this.")
        }
        persist()
    }

    private func isActive(_ id: UUID) -> Bool {
        turns.contains { $0.id == id }
    }

    private func update(_ id: UUID, _ change: (inout AgentTurn) -> Void) {
        guard let index = turns.firstIndex(where: { $0.id == id }) else { return }
        change(&turns[index])
    }

    static func named(in question: String, pets: [Pet]) -> [Pet] {
        pets.filter { NameMention.mentions($0.name, in: question) }
    }

    static func warning(for question: String, pets: [Pet], current: Pet?, model: ModelService) -> (result: TriageResult, petName: String, petID: UUID?)? {
        var candidates = named(in: question, pets: pets)
        if let current, !candidates.contains(where: { $0.id == current.id }) { candidates.append(current) }
        var found: [(result: TriageResult, petName: String, petID: UUID?)] = candidates.compactMap { pet in
            model.warning(in: question, profile: pet.profile).map { ($0, pet.name, pet.id) }
        }
        if candidates.isEmpty {
            found = Species.allCases.compactMap { species in
                model.warning(in: question, profile: PetProfile(species: species)).map { ($0, "", nil) }
            }
        }
        let asked = named(in: question, pets: pets).map(\.id)
        let relevant = found.filter { match in match.petID.map(asked.contains) == true }
        let pool = asked.isEmpty || relevant.isEmpty ? found : relevant
        return pool.max { $0.result.urgency < $1.result.urgency }
    }

    private func recentLines(before id: UUID) -> [String] {
        turns.filter { $0.id != id }.prefix(2).reversed().flatMap { turn in
            ["Owner: \(String(turn.question.prefix(160)))"] + turn.activities.prefix(3).map { "App: \($0.title) \(String($0.detail.prefix(80))) [\($0.status == .done ? "done" : "not done")]" }
        }
    }

    private func run(_ id: UUID, stage: AgentStage) async {
        guard let turn = turns.first(where: { $0.id == id }) else { return }
        let pets = stage.pets
        let current = CurrentPet.resolve(pets, settings: stage.settings)
        let found = Self.warning(for: turn.question, pets: pets, current: current, model: stage.model)
        let named = Self.named(in: turn.question, pets: pets)
        let subject = named.count == 1 ? named.first : current
        let record = subject.map { PetRecordText.lines(pet: $0, settings: stage.settings) } ?? []
        let carried = earlierWarning(before: id, subjects: named.isEmpty ? current.map { [$0] } ?? [] : named)
        let earlier = carried?.urgency
        update(id) {
            $0.warning = found?.result
            $0.warningPetName = found?.petName ?? ""
            $0.warningPetID = found?.petID
            $0.petID = subject?.id
            $0.record = record
            $0.earlierWarning = found == nil ? earlier : nil
            $0.earlierWarningPetName = found == nil ? carried?.petName ?? "" : ""
        }
        defer {
            if isActive(id) {
                update(id) { $0.isWorking = false }
                persist()
            }
        }
        guard stage.model.isReady else {
            if found == nil { update(id) { $0.failure = .modelUnavailable } }
            return
        }
        var executor = AgentExecutor(context: stage.context, settings: stage.settings, router: stage.router, message: turn.question, attachment: turn.attachment)
        executor.isActive = { self.isActive(id) }
        let request = AgentRequest(
            message: turn.question,
            now: AgentRecords.now(executor.now),
            petName: current?.name,
            history: recentLines(before: id),
            hasPhoto: turn.attachment != nil,
            warnings: found.map { [$0.result.urgency.rawValue] + $0.result.symptoms.map(\.rawValue) } ?? earlier.map { [$0.rawValue] } ?? []
        )
        let focus = named + (current.map { pet in named.contains { $0.id == pet.id } ? [] : [pet] } ?? [])
        var records = AgentRecords()
        let planned = await stage.model.plan(request) { categories in
            isActive(id) ? records.lines(categories: categories, pets: pets, focus: focus, settings: stage.settings) : []
        }
        guard isActive(id) else { return }
        let plan: AgentPlan
        switch planned {
        case .failure(let failure):
            if found == nil { update(id) { $0.failure = failure } }
            return
        case .success(let value):
            plan = value
        }
        let actions = plan.actions.filter { $0.kind != .answerQuestion }
        executor.records = records
        for action in actions {
            executor.now = .now
            let activity = await executor.perform(action)
            guard isActive(id) else { return }
            update(id) { $0.activities.append(activity) }
            if !persist(), let undo = activity.undo, (try? undo.revert(context: stage.context, settings: stage.settings)) != nil {
                update(id) {
                    $0.activities[$0.activities.count - 1] = AgentActivity(status: .notDone, title: activity.title, detail: String(localized: "Miago couldn’t keep a way to undo this, so nothing changed."))
                }
                continue
            }
            if case .share(let document) = activity.link, activity.status == .opened {
                share(document, stage: stage)
            }
        }
        let allowed = stage.pets.flatMap(PetRecordText.allowedNames)
        let own = turns.first { $0.id == id }?.ownUrgency
        let urgency = [own, earlier, found?.result.urgency].compactMap { $0 }.max()
        var removed = false
        func screened(_ text: String) -> ScreenedText {
            let clean = ModelOutputScreen.screen(text, allowedNames: allowed)
            let result = AdviceScreen.screen(clean, urgency: urgency)
            if result.text != clean.text { removed = true }
            return result
        }
        let say = actions.isEmpty ? ScreenedText(text: "", leftSomethingOut: false) : screened(plan.say)
        let advice = screened(plan.advice)
        update(id) {
            $0.removedAdvice = removed
            $0.say = say.text
            $0.advice = advice.text
            $0.leftSomethingOut = say.leftSomethingOut || advice.leftSomethingOut
        }
        if actions.isEmpty, found == nil {
            await answer(id, question: turn.question, record: record, petID: subject?.id, urgency: urgency, stage: stage)
        }
        if stage.pets.isEmpty, !pets.isEmpty {
            reopen(stage.router)
        }
    }

    private func answer(_ id: UUID, question: String, record: [RecordLine], petID: UUID?, urgency: Urgency?, stage: AgentStage) async {
        guard let pet = stage.pets.first(where: { $0.id == petID }) else {
            update(id) {
                if $0.advice.isEmpty { $0.say = String(localized: "Tell me what to do, for example “add a cat called Mochi”.") }
            }
            return
        }
        let outcome = await stage.model.ask(question, petName: pet.name, profile: pet.profile, record: record.map(\.text), references: PetRecordText.references(for: pet), allowedNames: PetRecordText.allowedNames(pet: pet))
        update(id) {
            switch outcome {
            case .warning(let result):
                $0.warning = result
                $0.warningPetName = pet.name
            case .answer(var answer, let leftOut):
                let kept = AdviceScreen.screen(ScreenedText(text: answer.text, leftSomethingOut: leftOut), urgency: urgency).text
                if kept != answer.text { $0.removedAdvice = true }
                answer.text = kept
                $0.answer = answer
                $0.leftSomethingOut = leftOut || $0.leftSomethingOut
            case .failed(let failure):
                $0.failure = failure
            }
        }
    }

    private func reopen(_ router: AppRouter) {
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(600))
            if router.todayPath.last != .askMiago {
                router.selectedTab = .today
                router.push(.askMiago)
            }
        }
    }
}
