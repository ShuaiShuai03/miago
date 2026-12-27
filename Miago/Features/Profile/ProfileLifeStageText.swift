import Foundation
import MiagoKit

enum ProfileLifeStageText {
    static func title(for pet: Pet, now: Date = .now) -> String? {
        pet.lifeStageLabel(now: now)
    }

    static func detail(for pet: Pet, now: Date = .now) -> String? {
        guard let result = pet.lifeStageResult(now: now) else { return nil }
        switch (pet.species, result.stage) {
        case (.cat, .juvenile): return String(localized: "Kitten, up to 1 year")
        case (.cat, .youngAdult): return String(localized: "Young adult, 1 to 6 years")
        case (.cat, .matureAdult): return String(localized: "Mature adult, 7 to 10 years")
        case (.cat, .senior): return String(localized: "Over 10 years")
        case (.dog, .juvenile): return String(localized: "Puppy, until growth ends")
        case (.dog, .youngAdult): return String(localized: "Young adult")
        case (.dog, .matureAdult):
            return result.seniorThresholdUnknown
                ? String(localized: "Adult. Senior timing depends on breed and size.")
                : String(localized: "Mature adult")
        case (.dog, .senior): return String(localized: "Last quarter of expected lifespan")
        }
    }
}
