import MiagoKit
import SwiftData
import SwiftUI

struct ProfileBreedEditor: View {
    @Bindable var pet: Pet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var query = ""

    private var matches: [Breed] {
        BreedCatalog.shared.breeds(for: pet.species, matching: query)
    }

    private var selectedID: String? {
        pet.isMixedBreed ? nil : pet.breedIDs.first
    }

    var body: some View {
        SheetScaffold(title: "Choose breed") {
            HStack(spacing: Space.s8) {
                Image(systemName: "magnifyingglass")
                    .foregroundStyle(.mTextSecondary)
                    .accessibilityHidden(true)
                TextField("Search breeds", text: $query)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.search)
                    .accessibilityIdentifier("profile.breed.search")
            }
            .font(.mBody)
            .padding(.horizontal, Space.s12)
            .frame(minHeight: 44)
            .background(.mSunken, in: RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))

            GroupLabel("Always available")
            RowGroup {
                choice(
                    title: Text("Mixed breed"),
                    subtitle: nil,
                    isSelected: pet.isMixedBreed,
                    identifier: "profile.breed.mixed"
                ) {
                    pet.isMixedBreed = true
                    pet.breedIDs = []
                    pet.breedSource = .owner
                }
                choice(
                    title: Text("Not sure"),
                    subtitle: Text("Health checks use measurements instead"),
                    isSelected: !pet.isMixedBreed && pet.breedIDs.isEmpty,
                    identifier: "profile.breed.notSure"
                ) {
                    pet.isMixedBreed = false
                    pet.breedIDs = []
                    pet.breedSource = .unknown
                }
            }

            GroupLabel(pet.species == .cat ? "All cat breeds" : "All dog breeds")
            if matches.isEmpty {
                BannerView(
                    query.isEmpty ? "The breed list isn't available" : "No breed matches",
                    message: query.isEmpty ? "You can still choose mixed breed or not sure." : "Check the spelling, or choose mixed breed or not sure."
                )
            } else {
                RowGroup {
                    ForEach(matches) { breed in
                        choice(
                            title: Text(verbatim: breed.name),
                            subtitle: nil,
                            isSelected: selectedID == breed.id,
                            identifier: "profile.breed.\(breed.id)"
                        ) {
                            pet.isMixedBreed = false
                            pet.breedIDs = [breed.id]
                            pet.breedSource = .owner
                        }
                    }
                }
            }
        }
    }

    private func choice(title: Text, subtitle: Text?, isSelected: Bool, identifier: String, select: @escaping () -> Void) -> some View {
        Button {
            select()
            try? context.save()
            dismiss()
        } label: {
            DetailRow(title: title, subtitle: subtitle, showsChevron: false) {
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.mAccent)
                        .accessibilityHidden(true)
                }
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }
}
