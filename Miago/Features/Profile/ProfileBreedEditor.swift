import MiagoKit
import SwiftData
import SwiftUI

struct ProfileBreedEditor: View {
    @Bindable var pet: Pet
    @Environment(\.modelContext) private var context
    @State private var species: Species
    @State private var selection: [String]
    @State private var isMixed: Bool

    init(pet: Pet) {
        self.pet = pet
        _species = State(initialValue: pet.species)
        _selection = State(initialValue: pet.breedIDs)
        _isMixed = State(initialValue: pet.isMixedBreed)
    }

    var body: some View {
        BreedPickerSheet(species: $species, selection: $selection, isMixed: $isMixed, suggestions: []) {
            pet.species = species
            pet.breedIDs = selection
            pet.isMixedBreed = isMixed
            pet.breedSource = selection.isEmpty && !isMixed ? .unknown : .owner
            CareActions.saved(context)
        }
    }
}
