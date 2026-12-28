import MiagoKit
import SwiftUI
import UIKit

struct SecondOpinionCard: View {
    let photo: UIImage?
    let species: Species
    let candidates: [BreedCandidate]
    @Environment(ModelService.self) private var model
    @State private var state: ModelTextState = .idle

    var body: some View {
        if model.isReady, model.readsPhotos, photo != nil {
            Group {
                if state == .idle {
                    VStack(alignment: .leading, spacing: Space.s8) {
                        Text("Want a second opinion?")
                            .font(.mHeadline)
                            .foregroundStyle(.mTextPrimary)
                        Text(verbatim: invitation)
                            .font(.mSubheadline)
                            .foregroundStyle(.mTextSecondary)
                        Button(action: ask) {
                            Label("Ask for a second opinion", systemImage: "sparkles")
                        }
                        .buttonStyle(.miagoSmall)
                        .accessibilityIdentifier("breed.secondOpinion.ask")
                    }
                    .miagoCard()
                } else {
                    ModelTextCard(
                        state: state,
                        modelName: model.modelName,
                        title: "Second opinion",
                        workingText: "Looking at the photo…",
                        failureTitle: "Couldn’t get a second opinion",
                        note: "The photo was read by \(model.modelName). You decide the breed.",
                        onRetry: ask
                    )
                }
            }
        }
    }

    private var invitation: String {
        if let host = model.providerHost {
            return String(localized: "The AI model can look at the photo too. With \(model.modelName), the photo is sent to \(host).")
        }
        return String(localized: "The AI model can look at the photo too. Siri AI reads it on Apple’s system.")
    }

    private func ask() {
        guard state != .working, let photo, let data = PhotoCodec.prepared(photo, maxDimension: 768, quality: 0.7) else { return }
        state = .working
        let matches = candidates.prefix(3).map { "\(BreedCatalog.shared.name($0.breedID)) (\($0.confidence.plainWord))" }
        let task = ModelTask.breedSecondOpinion(species: species, closestMatches: Array(matches), photo: ModelPhoto(data: data))
        Task {
            switch await model.run(task) {
            case .success(let text): state = .done(text)
            case .failure(let failure): state = .failed(failure)
            }
        }
    }
}

extension BreedConfidence {
    var plainWord: String {
        switch self {
        case .strong: String(localized: "strong match")
        case .possible: String(localized: "possible")
        case .unlikely: String(localized: "unlikely")
        }
    }
}
