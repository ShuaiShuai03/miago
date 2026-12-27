import Foundation
import MiagoKit
import UIKit

protocol BreedIdentifying: Sendable {
    func identify(_ image: UIImage) async -> BreedOutcome
}

nonisolated struct UnavailableBreedIdentifier: BreedIdentifying {
    func identify(_ image: UIImage) async -> BreedOutcome {
        .failed
    }
}

nonisolated struct ScriptedBreedIdentifier: BreedIdentifying {
    let outcome: BreedOutcome
    var delay: Duration = .milliseconds(600)

    func identify(_ image: UIImage) async -> BreedOutcome {
        try? await Task.sleep(for: delay)
        return outcome
    }
}

enum BreedIdentifierFactory {
    static func make() -> any BreedIdentifying {
        let arguments = ProcessInfo.processInfo.arguments
        if let index = arguments.firstIndex(of: "-MiagoBreedOutcome"), arguments.indices.contains(index + 1) {
            switch arguments[index + 1] {
            case "match":
                return ScriptedBreedIdentifier(outcome: .match(species: .dog, candidates: [
                    BreedCandidate(breedID: "Q38783", confidence: .strong, probability: 0.91),
                    BreedCandidate(breedID: "Q29072", confidence: .possible, probability: 0.06),
                    BreedCandidate(breedID: "Q39075", confidence: .unlikely, probability: 0.01)
                ]))
            case "mixed":
                return ScriptedBreedIdentifier(outcome: .mixed(species: .dog, candidates: [
                    BreedCandidate(breedID: "Q39295", confidence: .possible, probability: 0.31),
                    BreedCandidate(breedID: "Q37710", confidence: .possible, probability: 0.24),
                    BreedCandidate(breedID: "Q38783", confidence: .unlikely, probability: 0.08)
                ]))
            case "unclear":
                return ScriptedBreedIdentifier(outcome: .unclear(species: nil, reasons: [.tooSmall, .tooDark, .partlyOutOfFrame]))
            default:
                return ScriptedBreedIdentifier(outcome: .failed)
            }
        }
        if let identifier = VisionBreedIdentifier() {
            return identifier
        }
        return UnavailableBreedIdentifier()
    }
}
