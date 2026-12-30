import MiagoKit
import SwiftUI

struct PlainWordsCard: View {
    let pet: Pet
    let recordID: UUID
    let findings: [String]
    var urgency: Urgency?
    @Environment(ModelService.self) private var model
    @Environment(AppRouter.self) private var router
    @State private var state: ModelTextState = .idle
    @State private var removedAdvice = false

    var body: some View {
        Group {
            if model.isReady {
                ModelTextCard(
                    state: state,
                    modelName: model.modelName,
                    title: "AI view and advice",
                    failureTitle: "Couldn’t get the AI view",
                    note: removedAdvice
                        ? "Advice that played down a vet warning was left out. The warnings and findings come from the guideline rules."
                        : "Written by AI and it can be wrong. The vet warnings and findings come from the guideline rules, with their sources.",
                    onRetry: { Task { await load() } }
                )
            } else {
                ModelOffCard(readiness: model.readiness, onSetUp: openSetup)
            }
        }
        .task(id: "\(recordID)|\(model.modelName)|\(model.isReady)") {
            await load()
        }
    }

    private func openSetup() {
        if case .providerNeedsConsent(let provider) = model.readiness {
            router.present(.providerConsent(provider.id))
        } else {
            router.push(.settingsModel)
        }
    }

    private func load() async {
        guard model.isReady, !findings.isEmpty else { return }
        if let cached = model.explanation(for: recordID.uuidString) {
            show(cached, urgency: urgency)
            return
        }
        state = .working
        switch await model.explain(key: recordID.uuidString, petName: pet.name, findings: findings, allowedNames: PetRecordText.allowedNames(pet: pet)) {
        case .success(let text): show(text, urgency: urgency)
        case .failure(let failure): state = .failed(failure)
        }
    }

    private func show(_ text: ScreenedText, urgency: Urgency?) {
        let result = AdviceScreen.screen(text, urgency: urgency)
        removedAdvice = result.text != text.text
        state = .done(result)
    }
}

struct SymptomViewCard: View {
    let pet: Pet
    let recordID: UUID
    let urgency: Urgency
    let urgencyText: String
    let signs: [String]
    @Environment(ModelService.self) private var model
    @Environment(AppRouter.self) private var router
    @State private var state: ModelTextState = .idle
    @State private var removedAdvice = false

    var body: some View {
        Group {
            if model.isReady {
                ModelTextCard(
                    state: state,
                    modelName: model.modelName,
                    title: "AI view and advice",
                    workingText: "Looking through the record…",
                    failureTitle: "Couldn’t get the AI view",
                    note: removedAdvice
                        ? "Advice that played down a vet warning was left out. The warning above comes from the rules and always applies."
                        : "Written by AI and it can be wrong. The vet warning above comes from the rules and always applies.",
                    onRetry: { Task { await load() } }
                )
            } else {
                ModelOffCard(readiness: model.readiness, onSetUp: openSetup)
            }
        }
        .task(id: "\(recordID)|\(model.modelName)|\(model.isReady)") {
            await load()
        }
    }

    private func openSetup() {
        if case .providerNeedsConsent(let provider) = model.readiness {
            router.present(.providerConsent(provider.id))
        } else {
            router.push(.settingsModel)
        }
    }

    private func load() async {
        guard model.isReady, !signs.isEmpty else { return }
        state = .working
        let task = ModelTask.judgeSymptoms(petName: pet.name, urgency: urgencyText, signs: signs)
        switch await model.cached("symptoms.\(recordID.uuidString)", task: task, allowedNames: PetRecordText.allowedNames(pet: pet)) {
        case .success(let text):
            let result = AdviceScreen.screen(text, urgency: urgency)
            removedAdvice = result.text != text.text
            state = .done(result)
        case .failure(let failure): state = .failed(failure)
        }
    }
}
