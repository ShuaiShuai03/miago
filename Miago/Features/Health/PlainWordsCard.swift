import MiagoKit
import SwiftUI

struct PlainWordsCard: View {
    let pet: Pet
    let recordID: UUID
    let findings: [String]
    @Environment(ModelService.self) private var model
    @Environment(AppRouter.self) private var router
    @State private var state: ModelTextState = .idle

    var body: some View {
        Group {
            if model.isReady {
                ModelTextCard(
                    state: state,
                    modelName: model.modelName,
                    title: "In plain words",
                    note: "Wording only. Every finding below comes from the guideline rules, with its source.",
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
            state = .done(cached)
            return
        }
        state = .working
        switch await model.explain(key: recordID.uuidString, petName: pet.name, findings: findings, allowedNames: PetRecordText.allowedNames(pet: pet)) {
        case .success(let text): state = .done(text)
        case .failure(let failure): state = .failed(failure)
        }
    }
}
