import Foundation
import MiagoKit
import PetStudio

nonisolated enum FigureHints {
    private struct Trait: Sendable {
        var words: [String]
        var apply: @Sendable (inout PetHints) -> Void
    }

    private static let dogTraits: [Trait] = [
        Trait(words: ["pug", "bulldog", "boxer", "boston terrier", "pekingese", "shih tzu", "japanese chin", "griffon bruxellois", "brussels", "king charles spaniel", "bullmastiff", "lhasa", "dogue"]) { $0.muzzleLength = 0.42 },
        Trait(words: ["cavalier"]) { $0.muzzleLength = 0.7 },
        Trait(words: ["corgi", "dachshund", "basset", "dandie", "scottish terrier", "sealyham", "imaal", "skye", "pekingese"]) { hints in
            hints.legLength = 0.62
            hints.bodyLength = 1.08
        },
        Trait(words: ["greyhound", "whippet", "saluki", "borzoi", "sloughi", "azawakh", "deerhound", "wolfhound"]) { hints in
            hints.girth = 0.86
            hints.legLength = 1.14
            hints.muzzleLength = 1.25
        },
        Trait(words: ["pomeranian", "chow", "samoyed", "keeshond", "malamute", "newfoundland", "bernese", "leonberger", "pyrenees", "collie", "sheltie", "shetland sheepdog", "old english", "bearded", "afghan", "tibetan", "akita", "husky", "spitz", "samoyed"]) { $0.furLength = 0.72 },
        Trait(words: ["golden retriever", "spaniel", "setter", "poodle", "bichon", "maltese", "havanese", "yorkshire", "shih tzu", "schnauzer", "coton", "bolognese", "wheaten", "briard", "papillon"]) { $0.furLength = 0.6 },
        Trait(words: ["pug", "beagle", "boxer", "bulldog", "dobermann", "doberman", "great dane", "vizsla", "weimaraner", "pointer", "dalmatian", "greyhound", "whippet", "basenji", "pinscher", "pit bull", "rottweiler", "staffordshire", "chihuahua"]) { $0.furLength = 0.16 },
        Trait(words: ["akita", "shiba", "pug", "husky", "malamute", "samoyed", "spitz", "pomeranian", "basenji", "chow", "keeshond"]) { $0.tailCurl = 0.95 },
        Trait(words: ["pembroke", "bobtail", "schipperke", "french bulldog", "bulldog", "boston terrier"]) { $0.tailLength = 0.3 }
    ]

    private static let catTraits: [Trait] = [
        Trait(words: ["persian", "exotic", "himalayan"]) { hints in
            hints.muzzleLength = 0.62
            hints.legLength = 0.84
        },
        Trait(words: ["munchkin"]) { $0.legLength = 0.6 },
        Trait(words: ["maine coon", "norwegian", "siberian", "ragdoll", "persian", "himalayan", "birman", "angora", "turkish van", "somali", "balinese", "ragamuffin", "neva"]) { $0.furLength = 0.72 },
        Trait(words: ["sphynx", "donskoy", "peterbald"]) { $0.furLength = 0 },
        Trait(words: ["siamese", "oriental", "cornish", "devon", "abyssinian", "bengal", "burmese", "bombay", "egyptian", "singapura"]) { hints in
            hints.furLength = 0.18
            hints.girth = 0.92
        },
        Trait(words: ["scottish fold"]) { $0.earStyle = .folded },
        Trait(words: ["manx", "bobtail", "cymric"]) { $0.tailLength = 0.25 },
        Trait(words: ["british shorthair", "british longhair", "chartreux", "exotic", "scottish"]) { $0.girth = 1.08 }
    ]

    static func make(species: Species, breedNames: [String]) -> PetHints {
        var hints = PetHints()
        guard let name = breedNames.first?.lowercased(), breedNames.count == 1 else { return hints }
        for trait in species == .cat ? catTraits : dogTraits where trait.words.contains(where: name.contains) {
            trait.apply(&hints)
        }
        return hints
    }
}
