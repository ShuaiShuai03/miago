import Foundation
import MiagoKit
import Observation
import UIKit

nonisolated extension BreedOutcome {
    var species: Species? {
        switch self {
        case .match(let species, _), .mixed(let species, _): species
        case .unclear(let species, _): species
        case .failed: nil
        }
    }

    var candidates: [BreedCandidate] {
        switch self {
        case .match(_, let candidates), .mixed(_, let candidates): candidates
        case .unclear, .failed: []
        }
    }
}

nonisolated extension Array where Element == BreedCandidate {
    var mixedBreedIDs: [String] {
        let likely = filter { $0.confidence != .unlikely }
        return (likely.isEmpty ? self : likely).prefix(BreedPickerSheet.mixedLimit).map(\.breedID)
    }
}

nonisolated enum PetWeightInput: Equatable, Sendable {
    case empty
    case valid(kilograms: Double)
    case invalid

    static let plausibleKilograms: ClosedRange<Double> = 0.1...120

    static func parse(_ text: String, unit: WeightUnit) -> PetWeightInput {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }
        guard let value = number(from: trimmed) else { return .invalid }
        let kilograms = Fmt.kilograms(fromDisplay: value, unit: unit)
        guard kilograms.isFinite, plausibleKilograms.contains(kilograms) else { return .invalid }
        return .valid(kilograms: kilograms)
    }

    static func number(from text: String) -> Double? {
        var normalised = ""
        var separatorCount = 0
        var digitCount = 0
        for character in text {
            if let digit = character.wholeNumberValue {
                normalised.append(String(digit))
                digitCount += 1
            } else if character == "." || character == "," || character == "٫" {
                normalised.append(".")
                separatorCount += 1
            } else {
                return nil
            }
        }
        guard separatorCount <= 1, digitCount > 0 else { return nil }
        return Double(normalised)
    }

    static func displayBounds(unit: WeightUnit) -> (lower: String, upper: String) {
        let lower = Fmt.weightValue(plausibleKilograms.lowerBound, unit: unit)
        let upper = Fmt.weightValue(plausibleKilograms.upperBound, unit: unit)
        return (Fmt.number((lower * 10).rounded(.up) / 10), Fmt.number(upper.rounded(.down), maxFraction: 0))
    }
}

@Observable
final class AddPetDraft {
    var photo: UIImage?
    var outcome: BreedOutcome?
    var analysisAttempt = 0
    var species: Species?
    var asksSpecies = false
    var breedIDs: [String] = []
    var isMixed = false
    var breedSource: BreedSource = .unknown
    var breedCameFromPhoto = false
    var suggestions: [BreedCandidate] = []
    var name = ""
    var sex: Sex?
    var isNeutered = false
    var birthDate: Date?
    var usesEstimatedAge = false
    var estimatedYears = 0
    var estimatedMonths = 0
    var weightText = ""
    var lifestyle: Lifestyle = .indoors
    var region: Region = .suggested
    var homeDate: Date = .now

    var trimmedName: String {
        name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    var hasContent: Bool {
        photo != nil || !trimmedName.isEmpty || !breedIDs.isEmpty || isMixed
    }

    var hasBreed: Bool {
        isMixed || !breedIDs.isEmpty
    }

    var breedTitle: String {
        if isMixed {
            let names = breedIDs.map { BreedCatalog.shared.name($0) }
            return names.isEmpty ? String(localized: "Mixed breed") : String(localized: "Mixed: \(Fmt.list(names))")
        }
        if let first = breedIDs.first {
            return BreedCatalog.shared.name(first)
        }
        return String(localized: "Breed not set")
    }

    func startAnalysis(of image: UIImage) {
        photo = image
        outcome = nil
        suggestions = []
        clearBreed()
        analysisAttempt += 1
    }

    func retryAnalysis() {
        outcome = nil
        analysisAttempt += 1
    }

    func record(_ outcome: BreedOutcome) {
        self.outcome = outcome
        suggestions = outcome.candidates
        if let species = outcome.species {
            self.species = species
        }
    }

    func accept(_ choice: BreedChoice, fromPhoto: Bool) {
        species = choice.species
        breedIDs = choice.breedIDs
        isMixed = choice.isMixed
        breedSource = choice.source
        breedCameFromPhoto = fromPhoto && (choice.isMixed || !choice.breedIDs.isEmpty)
    }

    func clearBreed() {
        breedIDs = []
        isMixed = false
        breedSource = .unknown
        breedCameFromPhoto = false
    }

    func changeSpecies(to newSpecies: Species) {
        guard newSpecies != species else { return }
        species = newSpecies
        clearBreed()
    }

    func resolvedBirthDate(now: Date = .now, calendar: Calendar = .current) -> Date? {
        guard usesEstimatedAge else { return birthDate.map { calendar.startOfDay(for: $0) } }
        guard estimatedYears > 0 || estimatedMonths > 0 else { return nil }
        let components = DateComponents(year: -estimatedYears, month: -estimatedMonths)
        return calendar.date(byAdding: components, to: calendar.startOfDay(for: now))
    }

    func details(unit: WeightUnit, now: Date = .now) -> NewPetDetails? {
        guard let species, !trimmedName.isEmpty else { return nil }
        var kilograms: Double?
        switch PetWeightInput.parse(weightText, unit: unit) {
        case .empty: kilograms = nil
        case .valid(let value): kilograms = value
        case .invalid: return nil
        }
        let birth = resolvedBirthDate(now: now)
        return NewPetDetails(
            name: trimmedName,
            species: species,
            status: .active,
            breedIDs: breedIDs,
            isMixedBreed: isMixed,
            breedSource: breedSource,
            sex: sex ?? .unknown,
            isNeutered: isNeutered,
            birthDate: birth,
            birthDateIsEstimated: usesEstimatedAge && birth != nil,
            weightKilograms: kilograms,
            lifestyle: lifestyle,
            region: region,
            homeDate: Calendar.current.startOfDay(for: min(homeDate, now)),
            photo: photo
        )
    }
}
