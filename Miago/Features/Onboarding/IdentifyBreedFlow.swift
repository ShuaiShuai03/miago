import MiagoKit
import Observation
import SwiftData
import SwiftUI
import UIKit

@Observable
final class BreedIdentifySession {
    var photo: UIImage?
    var outcome: BreedOutcome?
    var attempt = 0
    var usesPhoto = false

    func start(with image: UIImage, petHasPhoto: Bool) {
        photo = image
        outcome = nil
        usesPhoto = !petHasPhoto
        attempt += 1
    }

    func retry() {
        outcome = nil
        attempt += 1
    }
}

private enum IdentifyStep: Hashable {
    case suggestion
    case limits
}

struct IdentifyBreedFlow: View {
    let petID: UUID

    @Query private var pets: [Pet]
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var session = BreedIdentifySession()
    @State private var path: [IdentifyStep] = []
    @State private var picker = BreedPickerState()
    @State private var saveFailed = false

    init(petID: UUID) {
        self.petID = petID
        let id = petID
        _pets = Query(filter: #Predicate<Pet> { $0.id == id })
    }

    var body: some View {
        @Bindable var picker = picker
        NavigationStack(path: $path) {
            Group {
                if let pet = pets.first {
                    AddPhotoStep(skipTitle: "Choose the breed myself") { image in
                        session.start(with: image, petHasPhoto: pet.photo != nil)
                        path = [.suggestion]
                    } onSkip: {
                        openPicker(.current, for: pet)
                    }
                    .navigationDestination(for: IdentifyStep.self) { step in
                        IdentifyStepView(step: step, session: session, pet: pet) { action in
                            handle(action, for: pet)
                        } onCancel: {
                            path.removeAll()
                        }
                    }
                    .sheet(isPresented: $picker.isPresented) {
                        BreedPickerSheet(
                            species: $picker.species,
                            selection: $picker.selection,
                            isMixed: $picker.isMixed,
                            suggestions: session.outcome?.candidates ?? []
                        ) {
                            apply(picker.choice, to: pet)
                        }
                        .miagoSheet()
                    }
                } else {
                    EmptyStateView(
                        title: "This pet isn’t here any more",
                        message: "Close this and choose a pet from Today."
                    )
                    .frame(maxHeight: .infinity)
                    .miagoScreenBackground()
                }
            }
            .navigationTitle("Identify breed")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    FlowCloseButton {
                        router.cover = nil
                    }
                }
            }
        }
        .alert("Couldn’t save", isPresented: $saveFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Nothing was changed. Check storage space and try again.")
        }
        .task {
            applyDebugStart()
        }
    }

    private func handle(_ action: BreedResultAction, for pet: Pet) {
        switch action {
        case .use(let candidate, let species):
            apply(BreedChoice(species: species, breedIDs: [candidate.breedID], isMixed: false, source: .owner), to: pet)
        case .saveMixed(let species, let candidates):
            apply(
                BreedChoice(species: species, breedIDs: candidates.mixedBreedIDs, isMixed: true, source: .photoSuggestion),
                to: pet
            )
        case .choose(let preset):
            openPicker(preset, for: pet)
        case .anotherPhoto:
            path.removeAll()
        case .retry:
            session.retry()
        case .showLimits:
            path.append(.limits)
        }
    }

    private func openPicker(_ preset: BreedPickerPreset, for pet: Pet) {
        let species = session.outcome?.species ?? pet.species
        picker.open(
            preset,
            species: species,
            current: species == pet.species ? pet.breedIDs : [],
            currentIsMixed: species == pet.species && pet.isMixedBreed,
            suggestions: session.outcome?.candidates ?? []
        )
    }

    private func apply(_ choice: BreedChoice, to pet: Pet) {
        do {
            try OnboardingCompletion.updateBreed(
                of: pet,
                with: choice,
                photo: session.usesPhoto ? session.photo : nil,
                in: context
            )
            router.cover = nil
        } catch {
            saveFailed = true
        }
    }

    private func applyDebugStart() {
        guard let step = OnboardingDebug.step, let photo = OnboardingDebug.stubPhoto, let pet = pets.first else { return }
        guard step == "result" || step == "analysing" else { return }
        session.start(with: photo, petHasPhoto: pet.photo != nil)
        path = [.suggestion]
    }
}

private struct IdentifyStepView: View {
    let step: IdentifyStep
    @Bindable var session: BreedIdentifySession
    let pet: Pet
    let onAction: (BreedResultAction) -> Void
    let onCancel: () -> Void

    var body: some View {
        switch step {
        case .suggestion:
            BreedSuggestionStep(
                photo: session.photo,
                outcome: session.outcome,
                attempt: session.attempt,
                analysingTitle: "Identify breed",
                existingPet: ExistingPetContext(name: pet.name, species: pet.species),
                usesPhoto: $session.usesPhoto,
                onOutcome: { session.outcome = $0 },
                onAction: onAction,
                onCancel: onCancel
            )
        case .limits:
            BreedLimitsScreen()
        }
    }
}
