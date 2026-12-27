import Foundation
import MiagoKit
import SwiftData
import UIKit

struct BreedChoice: Equatable {
    var species: Species
    var breedIDs: [String] = []
    var isMixed: Bool = false
    var source: BreedSource = .unknown
}

struct NewPetDetails {
    var name: String
    var species: Species
    var status: PetStatus = .active
    var breedIDs: [String] = []
    var isMixedBreed: Bool = false
    var breedSource: BreedSource = .unknown
    var sex: Sex = .unknown
    var isNeutered: Bool = false
    var birthDate: Date?
    var birthDateIsEstimated: Bool = false
    var weightKilograms: Double?
    var lifestyle: Lifestyle = .indoors
    var region: Region = .suggested
    var homeDate: Date?
    var photo: UIImage?
}

enum OnboardingCompletion {
    @discardableResult
    static func finish(
        _ details: NewPetDetails,
        in context: ModelContext,
        settings: AppSettings,
        now: Date = .now
    ) throws -> Pet {
        let pet = Pet(name: details.name, species: details.species, status: details.status)
        pet.breedIDs = details.breedIDs
        pet.isMixedBreed = details.isMixedBreed
        pet.breedSource = details.breedSource
        pet.sex = details.sex
        pet.isNeutered = details.isNeutered
        pet.birthDate = details.birthDate
        pet.birthDateIsEstimated = details.birthDate != nil && details.birthDateIsEstimated
        pet.lifestyle = details.lifestyle
        pet.region = details.region
        pet.homeDate = details.homeDate
        pet.createdAt = now
        pet.photo = details.photo.flatMap { PhotoCodec.prepared($0) }
        let highestIndex = (try? context.fetch(FetchDescriptor<Pet>()))?.map(\.sortIndex).max()
        pet.sortIndex = highestIndex.map { $0 + 1 } ?? 0
        context.insert(pet)
        if let kilograms = details.weightKilograms {
            let entry = WeightEntry(date: now, kilograms: kilograms)
            entry.pet = pet
            context.insert(entry)
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        settings.selectedPetID = pet.id
        if pet.status == .active {
            CareActions.addSuggestedRoutines(to: pet, in: context, now: now)
        } else {
            CareActions.saved(context)
        }
        return pet
    }

    static func updateBreed(
        of pet: Pet,
        with choice: BreedChoice,
        photo: UIImage?,
        in context: ModelContext
    ) throws {
        pet.species = choice.species
        pet.breedIDs = choice.breedIDs
        pet.isMixedBreed = choice.isMixed
        pet.breedSource = choice.source
        if let photo, let data = PhotoCodec.prepared(photo) {
            pet.photo = data
        }
        do {
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
    }
}
