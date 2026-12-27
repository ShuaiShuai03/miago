import Foundation
import MiagoKit

enum ProfileLifeStageText {
    static func stage(species: Species, birthDate: Date?, now: Date = .now, calendar: Calendar = .current) -> LifeStage? {
        guard let birthDate else { return nil }
        let years = calendar.dateComponents([.year], from: birthDate, to: max(now, birthDate)).year ?? 0
        switch species {
        case .cat:
            if years < 1 { return .juvenile }
            if years < 7 { return .youngAdult }
            if years <= 10 { return .matureAdult }
            return .senior
        case .dog:
            if years < 1 { return .juvenile }
            if years < 7 { return .youngAdult }
            return .senior
        }
    }

    static func stage(for pet: Pet, now: Date = .now) -> LifeStage? {
        stage(species: pet.species, birthDate: pet.birthDate, now: pet.passedDate ?? now)
    }

    static func title(for pet: Pet, now: Date = .now) -> String? {
        stage(for: pet, now: now)?.label(for: pet.species)
    }

    static func detail(for pet: Pet, now: Date = .now) -> String? {
        guard let stage = stage(for: pet, now: now) else { return nil }
        switch (pet.species, stage) {
        case (_, .juvenile): return String(localized: "Up to 1 year")
        case (.cat, .youngAdult): return String(localized: "Young adult, 1 to 6 years")
        case (.cat, .matureAdult): return String(localized: "Mature adult, 7 to 10 years")
        case (.cat, .senior): return String(localized: "Over 10 years")
        case (.dog, .youngAdult), (.dog, .matureAdult): return String(localized: "1 to 6 years")
        case (.dog, .senior): return String(localized: "7 years and over")
        }
    }
}
