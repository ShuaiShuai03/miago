import MiagoKit
import PetStudio
import SwiftUI

enum FigureText {
    static func step(_ step: PetFitStep) -> LocalizedStringKey {
        switch step {
        case .face: "Finding the face"
        case .body: "Shaping the body"
        case .coat: "Painting the coat"
        case .finish: "Adding the eyes"
        }
    }

    static func problemTitle(_ problem: FigureProblem, pet: Pet) -> String {
        switch problem {
        case .noPet: String(localized: "Miago can’t find a pet in this photo")
        case .otherSpecies(let kind):
            kind == .cat ? String(localized: "This looks like a cat") : String(localized: "This looks like a dog")
        case .severalPets: String(localized: "There is more than one pet here")
        case .faceHidden: String(localized: "The face can’t be seen clearly")
        case .turnedAway: String(localized: "The face is turned away")
        case .tooSmall: String(localized: "\(pet.displayName.sentenceCased) is too small in this photo")
        case .tooDark: String(localized: "This photo is too dark")
        case .blurry: String(localized: "This photo is blurry")
        case .colouredLight: String(localized: "Coloured light hides the real coat")
        case .readerUnavailable: String(localized: "Photo analysis isn’t available on this device")
        case .failed: String(localized: "The 3D pet couldn’t be made")
        }
    }

    static func problemAdvice(_ problem: FigureProblem, pet: Pet) -> String {
        switch problem {
        case .noPet: String(localized: "Choose a photo where your pet fills most of the frame.")
        case .otherSpecies: String(localized: "\(pet.displayName.sentenceCased) is saved as a \(pet.species.label.lowercased()). Choose another photo, or correct the profile.")
        case .severalPets: String(localized: "Choose a photo of \(pet.displayName) alone, or crop the others out first.")
        case .faceHidden: String(localized: "Both eyes and the nose need to be visible. Take one at your pet’s eye level.")
        case .turnedAway: String(localized: "Choose a photo where your pet looks towards the camera.")
        case .tooSmall: String(localized: "Move closer, or crop the photo so your pet fills it.")
        case .tooDark: String(localized: "Take one near a window in daylight, without flash.")
        case .blurry: String(localized: "Wait until your pet is still, then take it again.")
        case .colouredLight: String(localized: "Choose a photo taken in daylight or plain white light.")
        case .readerUnavailable: String(localized: "Nothing was changed. The photo stays in use.")
        case .failed: String(localized: "Nothing was changed. Try again, or use a different photo.")
        }
    }

    static func description(pet: Pet, phase: DayPhase) -> String {
        let name = pet.displayName.sentenceCased
        return switch phase.pose {
        case .sleep: String(localized: "\(name) in 3D, asleep with \(pet.pronouns.possessive) head on \(pet.pronouns.possessive) paws")
        case .lie: String(localized: "\(name) in 3D, lying down and resting")
        case .sit, .stand: String(localized: "\(name) in 3D, sitting and looking around")
        }
    }

    static func touch(_ spot: TouchSpot, pet: Pet, asleep: Bool) -> String {
        let name = pet.displayName.sentenceCased
        if asleep {
            return switch spot {
            case .head: String(localized: "\(name) sleeps on, a little closer to your hand")
            case .ear: String(localized: "An ear flicks. \(name) is still asleep")
            case .back: String(localized: "\(name) stirs and settles again")
            case .tail: String(localized: "\(name) opens one eye")
            }
        }
        return switch spot {
        case .head: String(localized: "\(name) closes both eyes and leans in")
        case .ear: String(localized: "\(name)’s ear flicks")
        case .back: String(localized: "\(name) turns to look at you")
        case .tail: String(localized: "\(name)’s tail swishes")
        }
    }

    static func reaction(_ mood: DiaryMood, pet: Pet) -> String {
        let name = pet.displayName.sentenceCased
        return switch mood {
        case .joyful: String(localized: "\(name) is happy with you")
        case .calm: String(localized: "\(name) relaxes with you")
        case .curious: String(localized: "\(name) tilts \(pet.pronouns.possessive) head to listen")
        case .tender: String(localized: "\(name) blinks slowly at you")
        case .worried: String(localized: "\(name) leans in to keep you company")
        }
    }
}
