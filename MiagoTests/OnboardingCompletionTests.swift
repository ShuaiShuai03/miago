import Foundation
import MiagoKit
import SwiftData
import Testing
import UIKit
@testable import Miago

@MainActor
private func makeContext() throws -> ModelContext {
    let schema = Schema(MiagoSchema.models)
    let configuration = ModelConfiguration("TempOnboarding\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
    return ModelContext(try ModelContainer(for: schema, configurations: [configuration]))
}

@MainActor
private func makeSettings() -> AppSettings {
    let suite = "miago.temp.\(UUID().uuidString)"
    return AppSettings(defaults: UserDefaults(suiteName: suite)!)
}

@MainActor
@Test func finishSavesPetWeightAndSelection() throws {
    let context = try makeContext()
    let settings = makeSettings()
    let existing = Pet(name: "Old", species: .cat)
    existing.sortIndex = 4
    context.insert(existing)
    let draft = AddPetDraft()
    draft.photo = UIGraphicsImageRenderer(size: CGSize(width: 40, height: 30)).image { _ in }
    draft.record(.match(species: .dog, candidates: [BreedCandidate(breedID: "Q1", confidence: .strong, probability: 0.9)]))
    draft.accept(BreedChoice(species: .dog, breedIDs: ["Q1"], isMixed: false, source: .owner), fromPhoto: true)
    draft.name = "  Biscuit "
    draft.sex = .male
    draft.isNeutered = true
    draft.usesEstimatedAge = true
    draft.estimatedYears = 2
    draft.estimatedMonths = 3
    draft.weightText = "7.8"
    draft.lifestyle = .both
    draft.region = .europe
    let now = Date.now
    let details = try #require(draft.details(unit: .kilograms, now: now))
    let pet = try OnboardingCompletion.finish(details, in: context, settings: settings, now: now)
    #expect(pet.name == "Biscuit")
    #expect(pet.species == .dog)
    #expect(pet.breedIDs == ["Q1"])
    #expect(pet.breedSource == .owner)
    #expect(pet.isMixedBreed == false)
    #expect(pet.sex == .male)
    #expect(pet.isNeutered)
    #expect(pet.birthDateIsEstimated)
    let months = Calendar.current.dateComponents([.month], from: try #require(pet.birthDate), to: now).month
    #expect(months == 27)
    #expect(pet.lifestyle == .both)
    #expect(pet.region == .europe)
    #expect(pet.status == .active)
    #expect(pet.sortIndex == 5)
    #expect(pet.photo != nil)
    #expect(pet.homeDate == Calendar.current.startOfDay(for: now))
    #expect(pet.weights?.count == 1)
    #expect(abs((pet.latestWeight?.kilograms ?? 0) - 7.8) < 0.0001)
    #expect(settings.selectedPetID == pet.id)
    #expect(try context.fetchCount(FetchDescriptor<Pet>()) == 2)
    #expect(try context.fetchCount(FetchDescriptor<WeightEntry>()) == 1)
}

@MainActor
@Test func draftValidationAndWeightUnits() throws {
    let draft = AddPetDraft()
    #expect(draft.details(unit: .kilograms) == nil)
    draft.name = "Mo"
    #expect(draft.details(unit: .kilograms) == nil)
    draft.species = .cat
    let plain = try #require(draft.details(unit: .kilograms))
    #expect(plain.weightKilograms == nil)
    #expect(plain.birthDate == nil)
    #expect(plain.breedSource == .unknown)
    #expect(plain.sex == .unknown)
    draft.weightText = "460"
    #expect(draft.details(unit: .kilograms) == nil)
    draft.weightText = "0"
    #expect(draft.details(unit: .kilograms) == nil)
    draft.weightText = "abc"
    #expect(draft.details(unit: .kilograms) == nil)
    draft.weightText = "11"
    let pounds = try #require(draft.details(unit: .pounds))
    #expect(abs((pounds.weightKilograms ?? 0) - 4.9895) < 0.001)
    #expect(PetWeightInput.parse("4,6", unit: .kilograms) == .valid(kilograms: 4.6))
    #expect(PetWeightInput.parse(" 4.6 ", unit: .kilograms) == .valid(kilograms: 4.6))
    #expect(PetWeightInput.parse("٤٫٦", unit: .kilograms) == .valid(kilograms: 4.6))
    #expect(PetWeightInput.parse("7.8kg", unit: .kilograms) == .invalid)
    #expect(PetWeightInput.parse("1,234.5", unit: .kilograms) == .invalid)
    #expect(PetWeightInput.parse("-3", unit: .kilograms) == .invalid)
    #expect(PetWeightInput.parse(".", unit: .kilograms) == .invalid)
    #expect(PetWeightInput.parse("", unit: .kilograms) == .empty)
    let bounds = PetWeightInput.displayBounds(unit: .kilograms)
    #expect(bounds.lower == "0.1")
    #expect(bounds.upper == "120")
    let candidates = [
        BreedCandidate(breedID: "A", confidence: .possible, probability: 0.3),
        BreedCandidate(breedID: "B", confidence: .possible, probability: 0.2),
        BreedCandidate(breedID: "C", confidence: .unlikely, probability: 0.1)
    ]
    #expect(candidates.mixedBreedIDs == ["A", "B"])
    #expect(PhotoAdvice.advice(for: [.tooSmall, .tooDark, .partlyOutOfFrame]) == [.moveCloser, .moreLight, .wholeBody])
    #expect(PhotoAdvice.advice(for: [.multipleAnimals, .blurry, .noAnimal]) == [.onePet, .holdSteady, .moveCloser])
    #expect(PhotoAdvice.advice(for: [.lowSignal]).count == 3)
}

@MainActor
@Test func preparingPetAndBreedUpdate() throws {
    let context = try makeContext()
    let settings = makeSettings()
    let pet = try OnboardingCompletion.finish(NewPetDetails(name: "My future dog", species: .dog, status: .preparing), in: context, settings: settings)
    #expect(pet.status == .preparing)
    #expect(pet.homeDate == nil)
    #expect(pet.sortIndex == 0)
    #expect(pet.weights?.isEmpty ?? true)
    #expect(settings.selectedPetID == pet.id)
    try OnboardingCompletion.updateBreed(of: pet, with: BreedChoice(species: .cat, breedIDs: ["X", "Y"], isMixed: true, source: .photoSuggestion), photo: nil, in: context)
    #expect(pet.species == .cat)
    #expect(pet.breedIDs == ["X", "Y"])
    #expect(pet.isMixedBreed)
    #expect(pet.breedSource == .photoSuggestion)
    #expect(pet.photo == nil)
}
