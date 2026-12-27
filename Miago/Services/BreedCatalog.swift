import Foundation
import MiagoKit

nonisolated struct Breed: Codable, Identifiable, Hashable, Sendable {
    let id: String
    let species: Species
    let nameEn: String
    let nameZhHans: String
    var medianLifespanYears: Double?
    var sizeClass: SizeClass?

    var name: String {
        let language = LanguageSwitch.locale.language.languageCode?.identifier ?? "en"
        return language == "zh" && !nameZhHans.isEmpty ? nameZhHans : nameEn
    }
}

nonisolated struct BreedFile: Codable, Sendable {
    let source: String?
    let retrieved: String?
    let breeds: [Breed]
}

nonisolated enum BreedConfidence: String, Codable, Sendable {
    case strong
    case possible
    case unlikely

    var barFraction: Double {
        switch self {
        case .strong: 0.76
        case .possible: 0.42
        case .unlikely: 0.16
        }
    }
}

nonisolated struct BreedCandidate: Identifiable, Hashable, Sendable {
    let breedID: String
    let confidence: BreedConfidence
    let probability: Double

    var id: String { breedID }
}

nonisolated enum UnclearReason: String, CaseIterable, Sendable {
    case noAnimal
    case multipleAnimals
    case tooSmall
    case tooDark
    case blurry
    case partlyOutOfFrame
    case lowSignal
}

nonisolated enum BreedOutcome: Sendable {
    case match(species: Species, candidates: [BreedCandidate])
    case mixed(species: Species, candidates: [BreedCandidate])
    case unclear(species: Species?, reasons: [UnclearReason])
    case failed
}

nonisolated final class BreedCatalog: Sendable {
    static let shared = BreedCatalog()

    let breeds: [Breed]
    private let byID: [String: Breed]

    init(bundle: Bundle = .main) {
        var loaded: [Breed] = []
        if let url = bundle.url(forResource: "Breeds", withExtension: "json"),
           let data = try? Data(contentsOf: url) {
            if let file = try? JSONDecoder().decode(BreedFile.self, from: data) {
                loaded = file.breeds
            } else if let list = try? JSONDecoder().decode([Breed].self, from: data) {
                loaded = list
            }
        }
        breeds = loaded
        byID = Dictionary(loaded.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
    }

    func breed(_ id: String) -> Breed? {
        byID[id]
    }

    func name(_ id: String) -> String {
        byID[id]?.name ?? id
    }

    func breeds(for species: Species, matching query: String = "") -> [Breed] {
        let trimmed = query.trimmingCharacters(in: .whitespacesAndNewlines)
        return breeds
            .filter { $0.species == species }
            .filter { trimmed.isEmpty || $0.nameEn.localizedCaseInsensitiveContains(trimmed) || $0.nameZhHans.localizedCaseInsensitiveContains(trimmed) }
            .sorted { $0.name.localizedStandardCompare($1.name) == .orderedAscending }
    }
}

extension Pet {
    var breedLabel: String {
        if isMixedBreed {
            let names = breedIDs.map { BreedCatalog.shared.name($0) }
            return names.isEmpty ? String(localized: "Mixed breed") : String(localized: "Mixed: \(Fmt.list(names))")
        }
        if let first = breedIDs.first {
            return BreedCatalog.shared.name(first)
        }
        return String(localized: "Breed not set")
    }

    var knownBreed: Breed? {
        guard !isMixedBreed, breedSource == .owner, let first = breedIDs.first else { return nil }
        return BreedCatalog.shared.breed(first)
    }
}
