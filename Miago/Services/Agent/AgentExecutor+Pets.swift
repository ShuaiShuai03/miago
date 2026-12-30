import Foundation
import MiagoKit
import SwiftData
import UIKit

extension AgentExecutor {
    func applyPet(_ action: AgentAction, breed: BreedOutcome?) throws -> AgentActivity {
        switch action.kind {
        case .addPet:
            guard let species = action.text("species").flatMap(Species.init(rawValue:)), let name = action.text("name") else {
                throw AgentRefusal(String(localized: "Tell me the name and whether it’s a cat or a dog."))
            }
            var details = NewPetDetails(name: name, species: species)
            details.status = action.flag("preparing") == true ? .preparing : .active
            details.sex = action.text("sex").flatMap(Sex.init(rawValue:)) ?? .unknown
            details.isNeutered = action.flag("neutered") ?? false
            details.birthDate = action.text("birth_date") == nil ? nil : try day(action, "birth_date")
            details.weightKilograms = try action.number("weight_kg").map(validWeight)
            details.photo = attachment.flatMap(UIImage.init(data:))
            let pet = try OnboardingCompletion.finish(details, in: context, settings: settings, now: now)
            subject.petID = pet.id
            return .done(String(localized: "Added \(pet.name)"), pet.species.label, link: .route(.petProfile))
        case .editPet:
            return try editPet(action)
        case .switchPet:
            let pet = try pet(action)
            settings.selectedPetID = pet.id
            return .done(String(localized: "Switched to \(pet.name)"))
        case .deletePet:
            let pet = try pet(action)
            guard NameMention.mentions(pet.name, in: message) else {
                throw AgentRefusal(String(localized: "Say the name of the pet you want to delete."))
            }
            if Self.holdsWarnings(pet) {
                throw AgentRefusal(String(localized: "\(pet.name)’s record holds vet warnings, so Miago won’t delete it for you. You can manage your data yourself in Settings."), link: .route(.settingsData))
            }
            let name = pet.name
            if settings.selectedPetID == pet.id { settings.selectedPetID = nil }
            keepPhotos(of: pet)
            context.delete(pet)
            return .done(String(localized: "Deleted \(name) and their records"))
        case .changeStatus:
            return try changeStatus(action)
        case .setPetPhoto:
            let pet = try pet(action)
            guard let attachment else {
                throw AgentRefusal(String(localized: "Attach a photo to your message, or choose one on the profile."), link: .route(.petProfile))
            }
            keepPhoto(pet)
            pet.photo = attachment
            return .done(String(localized: "Changed \(pet.name)’s photo"), link: .route(.petProfile))
        case .identifyBreed:
            return try identifyBreed(action, outcome: breed)
        case .addLovedThing:
            let pet = try pet(action)
            let thing = action.text("text") ?? ""
            guard !pet.lovedThings.contains(thing) else { throw AgentRefusal(String(localized: "That’s already on the list.")) }
            pet.lovedThings.append(thing)
            return .done(String(localized: "Added to the things \(pet.name) loves"), thing)
        case .removeLovedThing:
            let pet = try pet(action)
            let thing = (action.text("text") ?? "").lowercased()
            guard let index = pet.lovedThings.firstIndex(where: { $0.lowercased() == thing }) else {
                throw AgentRefusal(String(localized: "Miago couldn’t tell which entry you mean."))
            }
            let removed = pet.lovedThings.remove(at: index)
            return .done(String(localized: "Removed from the things \(pet.name) loves"), removed)
        default:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        }
    }

    static func holdsWarnings(_ pet: Pet) -> Bool {
        if (pet.symptomChecks ?? []).contains(where: { UrgentProtection.protects($0.urgency) }) { return true }
        return (pet.assessments ?? []).contains { record in
            (try? AssessmentReport.decoded(from: record.payload))?.findings.contains { $0.status == .urgent } == true
        }
    }

    private func editPet(_ action: AgentAction) throws -> AgentActivity {
        let pet = try pet(action)
        var changed: [String] = []
        func setText(_ name: String, _ path: ReferenceWritableKeyPath<Pet, String>, _ label: String) {
            guard let value = action.text(name) else { return }
            pet[keyPath: path] = value
            changed.append("\(label): \(value)")
        }
        setText("name", \.name, String(localized: "Name"))
        setText("microchip", \.microchip, String(localized: "Microchip"))
        setText("vet_name", \.vetName, String(localized: "Vet"))
        setText("vet_clinic", \.vetClinic, String(localized: "Clinic"))
        setText("vet_phone", \.vetPhone, String(localized: "Vet phone"))
        setText("insurance", \.insurance, String(localized: "Insurance"))
        setText("food_note", \.foodNote, String(localized: "Food"))
        if let species = action.text("species").flatMap(Species.init(rawValue:)), species != pet.species {
            pet.species = species
            pet.breedIDs = []
            pet.isMixedBreed = false
            pet.breedSource = .unknown
            changed.append(species.label)
        }
        let names = action.list("breed")
        if !names.isEmpty || action.flag("mixed") != nil {
            if !names.isEmpty { pet.breedIDs = try breedIDs(names, species: pet.species) }
            if let mixed = action.flag("mixed") { pet.isMixedBreed = mixed }
            pet.breedSource = pet.breedIDs.isEmpty && !pet.isMixedBreed ? .unknown : .owner
            changed.append(pet.breedLabel)
        }
        if let sex = action.text("sex").flatMap(Sex.init(rawValue:)) {
            pet.sex = sex
            changed.append(sex.label)
        }
        if let neutered = action.flag("neutered") {
            pet.isNeutered = neutered
            changed.append(neutered ? String(localized: "neutered") : String(localized: "not neutered"))
        }
        if action.text("birth_date") != nil {
            let birth = try day(action, "birth_date")
            pet.birthDate = birth
            changed.append(String(localized: "Born \(Fmt.fullDay(birth))"))
        }
        if let estimated = action.flag("birth_date_estimated") {
            pet.birthDateIsEstimated = estimated
            changed.append(String(localized: "Birth date"))
        }
        if let region = action.text("region").flatMap(Region.init(rawValue:)) {
            pet.region = region
            changed.append(region.label)
        }
        if let lifestyle = action.text("lifestyle").flatMap(Lifestyle.init(rawValue:)) {
            pet.lifestyle = lifestyle
            changed.append(lifestyle.label)
        }
        if action.text("home_date") != nil {
            let home = try day(action, "home_date")
            pet.homeDate = home
            changed.append(String(localized: "Came home \(Fmt.fullDay(home))"))
        }
        guard !changed.isEmpty else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
        return .done(String(localized: "Updated \(pet.name)’s profile"), Fmt.alternatives(changed), link: .route(.petProfile))
    }

    private func breedIDs(_ names: [String], species: Species) throws -> [String] {
        try names.map { name in
            let wanted = name.lowercased()
            let all = BreedCatalog.shared.breeds(for: species)
            if let exact = all.first(where: { $0.nameEn.lowercased() == wanted || $0.nameZhHans == name || $0.id == name }) { return exact.id }
            let partial = all.filter { $0.nameEn.lowercased().contains(wanted) || $0.nameZhHans.contains(name) }
            guard partial.count == 1, let match = partial.first else {
                throw AgentRefusal(String(localized: "Miago doesn’t know the breed “\(name)”. Choose it on the profile."), link: .route(.petProfile))
            }
            return match.id
        }
    }

    private func changeStatus(_ action: AgentAction) throws -> AgentActivity {
        let pet = try pet(action)
        let wrongStatus = AgentRefusal(String(localized: "That change doesn’t fit \(pet.name)’s status now."))
        switch action.text("to") {
        case "arrived_home":
            guard pet.status == .preparing else { throw wrongStatus }
            JourneyActions.convertToHome(pet, arrival: try day(action), in: context, now: now, calendar: calendar)
            settings.selectedPetID = pet.id
            return .done(String(localized: "\(pet.name) is home"), link: .route(.welcomeHome))
        case "start_comfort_care":
            guard pet.status == .active else { throw wrongStatus }
            JourneyActions.startComfortCare(for: pet, in: context)
            return .done(String(localized: "Started comfort care for \(pet.name)"), link: .route(.comfortCare))
        case "end_comfort_care":
            guard pet.status == .comfortCare else { throw wrongStatus }
            JourneyActions.endComfortCare(for: pet, in: context)
            return .done(String(localized: "Ended comfort care for \(pet.name)"))
        case "passed_away":
            guard pet.status != .remembered else { throw wrongStatus }
            JourneyActions.markPassedAway(pet, on: try day(action), in: context)
            return .done(String(localized: "Remembering \(pet.name)"), String(localized: "Reminders for \(pet.name) have stopped."), link: .route(.remembrance))
        case "restore":
            guard pet.status == .remembered else { throw wrongStatus }
            pet.status = PetStatus(rawValue: pet.statusBeforeRemembranceRaw) ?? .active
            pet.passedDate = nil
            return .done(String(localized: "Restored \(pet.name)’s record"))
        default:
            throw wrongStatus
        }
    }

    private func identifyBreed(_ action: AgentAction, outcome: BreedOutcome?) throws -> AgentActivity {
        let pet = try pet(action)
        let link = AgentLink.sheet(.identifyBreed(pet: pet.id))
        guard let outcome else {
            throw AgentRefusal(String(localized: "Attach a photo to your message, or choose one in breed identification."), link: link)
        }
        let species: Species
        let ids: [String]
        let mixed: Bool
        switch outcome {
        case .match(let found, let candidates):
            species = found
            ids = Array(candidates.prefix(1).map(\.breedID))
            mixed = false
        case .mixed(let found, let candidates):
            species = found
            ids = Array(candidates.prefix(2).map(\.breedID))
            mixed = true
        case .unclear, .failed:
            throw AgentRefusal(String(localized: "Miago couldn’t identify a breed from this photo."), link: link)
        }
        guard species == pet.species, !ids.isEmpty else {
            throw AgentRefusal(String(localized: "The photo doesn’t look like \(pet.name)’s species, so nothing changed."), link: link)
        }
        pet.breedIDs = ids
        pet.isMixedBreed = mixed
        pet.breedSource = .photoSuggestion
        return .done(String(localized: "Breed suggestion saved for \(pet.name)"), pet.breedLabel, link: .route(.petProfile))
    }

    func validWeight(_ kilograms: Double) throws -> Double {
        guard kilograms >= 0.05, kilograms <= 150 else { throw AgentRefusal(String(localized: "That weight doesn’t look right.")) }
        return kilograms
    }
}
