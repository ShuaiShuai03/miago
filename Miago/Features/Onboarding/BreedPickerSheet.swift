import MiagoKit
import Observation
import SwiftUI

@Observable
final class BreedPickerState {
    var isPresented = false
    var species: Species = .cat
    var selection: [String] = []
    var isMixed = false
    var leadsOnward = false

    var choice: BreedChoice {
        BreedChoice(
            species: species,
            breedIDs: selection,
            isMixed: isMixed,
            source: selection.isEmpty && !isMixed ? .unknown : .owner
        )
    }

    func open(
        _ preset: BreedPickerPreset,
        species: Species,
        current: [String],
        currentIsMixed: Bool,
        suggestions: [BreedCandidate],
        leadsOnward: Bool = false
    ) {
        self.species = species
        switch preset {
        case .current:
            selection = current
            isMixed = currentIsMixed
        case .topSuggestion:
            selection = suggestions.first.map { [$0.breedID] } ?? []
            isMixed = false
        case .empty:
            selection = []
            isMixed = false
        case .mixed:
            selection = []
            isMixed = true
        }
        self.leadsOnward = leadsOnward
        isPresented = true
    }
}

struct BreedPickerSheet: View {
    nonisolated static let mixedLimit = 3

    @Binding private var species: Species
    @Binding private var selection: [String]
    @Binding private var isMixed: Bool
    private let suggestions: [BreedCandidate]
    private let onConfirm: (() -> Void)?
    private let openingSpecies: Species

    @State private var draftSpecies: Species
    @State private var draftSelection: [String]
    @State private var draftMixed: Bool
    @State private var query = ""
    @FocusState private var searchFocused: Bool
    @Environment(\.dismiss) private var dismiss

    init(
        species: Binding<Species>,
        selection: Binding<[String]>,
        isMixed: Binding<Bool>,
        suggestions: [BreedCandidate],
        onConfirm: (() -> Void)? = nil
    ) {
        _species = species
        _selection = selection
        _isMixed = isMixed
        self.suggestions = suggestions
        self.onConfirm = onConfirm
        openingSpecies = species.wrappedValue
        _draftSpecies = State(initialValue: species.wrappedValue)
        _draftSelection = State(initialValue: Array(selection.wrappedValue.prefix(isMixed.wrappedValue ? Self.mixedLimit : 1)))
        _draftMixed = State(initialValue: isMixed.wrappedValue)
    }

    var body: some View {
        SheetScaffold(title: "Choose breed", confirmTitle: "Done", onConfirm: confirm) {
            searchField
            ChoiceSegments(
                "Species",
                options: [
                    ChoiceOption(value: Species.cat, title: "Cat", identifier: "breedPicker.species.cat"),
                    ChoiceOption(value: Species.dog, title: "Dog", identifier: "breedPicker.species.dog")
                ],
                selection: speciesSelection
            )
            if !visibleSuggestions.isEmpty {
                section("Suggested from the photo") {
                    RowGroup {
                        ForEach(visibleSuggestions) { candidate in
                            breedRow(
                                id: candidate.breedID,
                                name: BreedCatalog.shared.name(candidate.breedID),
                                detail: candidate.confidence.word
                            )
                        }
                    }
                }
            }
            section("Always available") {
                RowGroup {
                    PickerRow(
                        title: Text("Mixed breed"),
                        detail: mixedDetail,
                        isSelected: draftMixed,
                        action: toggleMixed
                    )
                    .accessibilityIdentifier("breedPicker.mixed")
                    PickerRow(
                        title: Text("Not sure"),
                        detail: Text("Health checks use measurements instead"),
                        isSelected: !draftMixed && draftSelection.isEmpty,
                        action: chooseNotSure
                    )
                    .accessibilityIdentifier("breedPicker.notSure")
                }
            }
            section(draftSpecies == .cat ? "All cat breeds" : "All dog breeds") {
                breedList
            }
        }
        .accessibilityIdentifier("breedPicker")
    }

    private var searchField: some View {
        HStack(spacing: Space.s8) {
            Image(systemName: "magnifyingglass")
                .foregroundStyle(.mTextSecondary)
                .accessibilityHidden(true)
            TextField("Search breeds", text: $query)
                .font(.mBody)
                .foregroundStyle(.mTextPrimary)
                .textInputAutocapitalization(.never)
                .autocorrectionDisabled()
                .submitLabel(.search)
                .focused($searchFocused)
                .accessibilityIdentifier("breedPicker.search")
            if !query.isEmpty {
                Button {
                    query = ""
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.mTextTertiary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Clear search"))
            }
        }
        .padding(.leading, Space.s12)
        .padding(.trailing, query.isEmpty ? Space.s12 : 0)
        .frame(minHeight: 44)
        .background(.mSunken, in: RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
    }

    private func section<Content: View>(_ title: LocalizedStringKey, @ViewBuilder content: () -> Content) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel(title)
            content()
        }
    }

    private var speciesSelection: Binding<Species> {
        Binding(
            get: { draftSpecies },
            set: { newSpecies in
                guard newSpecies != draftSpecies else { return }
                draftSpecies = newSpecies
                draftSelection = []
            }
        )
    }

    private var trimmedQuery: String {
        query.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var visibleSuggestions: [BreedCandidate] {
        guard trimmedQuery.isEmpty else { return [] }
        return suggestions.filter { candidate in
            guard candidate.confidence != .unlikely else { return false }
            if let breed = BreedCatalog.shared.breed(candidate.breedID) {
                return breed.species == draftSpecies
            }
            return draftSpecies == openingSpecies
        }
    }

    private var mixedDetail: Text {
        if draftMixed, !draftSelection.isEmpty {
            let names = draftSelection.map { BreedCatalog.shared.name($0) }
            return Text("Chosen: \(Fmt.list(names))")
        }
        return Text("Choose up to three breeds, or none")
    }

    private var reachedMixedLimit: Bool {
        draftMixed && draftSelection.count >= Self.mixedLimit
    }

    @ViewBuilder private var breedList: some View {
        let matches = BreedCatalog.shared.breeds(for: draftSpecies, matching: trimmedQuery)
        if BreedCatalog.shared.breeds.isEmpty {
            quietRow(
                title: Text("Breed list unavailable"),
                detail: Text("You can still choose Mixed breed or Not sure.")
            )
        } else if matches.isEmpty {
            quietRow(
                title: Text("No breeds match"),
                detail: Text("Check the spelling, or choose Mixed breed or Not sure.")
            )
        } else {
            LazyVStack(spacing: 0) {
                ForEach(Array(matches.enumerated()), id: \.element.id) { index, breed in
                    breedRow(id: breed.id, name: breed.name, detail: nil)
                    if index < matches.count - 1 {
                        Divider()
                            .overlay(Color.mBorder)
                            .padding(.leading, Space.s16)
                    }
                }
            }
            .background(.mCard, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
            .miagoCardShadow()
        }
    }

    private func quietRow(title: Text, detail: Text) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            title
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            detail
                .font(.mFootnote)
                .foregroundStyle(.mTextTertiary)
        }
        .miagoCard()
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("breedPicker.listStatus")
    }

    private func breedRow(id: String, name: String, detail: Text?) -> some View {
        let isSelected = draftSelection.contains(id)
        return PickerRow(
            title: Text(verbatim: name),
            detail: detail,
            isSelected: isSelected,
            isDimmed: reachedMixedLimit && !isSelected
        ) {
            toggleBreed(id)
        }
        .accessibilityIdentifier("breedPicker.breed.\(id)")
    }

    private func toggleBreed(_ id: String) {
        if draftMixed {
            if let index = draftSelection.firstIndex(of: id) {
                draftSelection.remove(at: index)
            } else if draftSelection.count < Self.mixedLimit {
                draftSelection.append(id)
            }
        } else {
            draftSelection = draftSelection == [id] ? [] : [id]
        }
    }

    private func toggleMixed() {
        draftMixed.toggle()
        if !draftMixed {
            draftSelection = Array(draftSelection.prefix(1))
        }
    }

    private func chooseNotSure() {
        draftMixed = false
        draftSelection = []
    }

    private func confirm() {
        species = draftSpecies
        selection = draftSelection
        isMixed = draftMixed
        onConfirm?()
        dismiss()
    }
}

private struct PickerRow: View {
    let title: Text
    var detail: Text?
    let isSelected: Bool
    var isDimmed: Bool = false
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: Space.s12) {
                VStack(alignment: .leading, spacing: Space.s2) {
                    title
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                    if let detail {
                        detail
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: Space.s8)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.mAccent)
                        .accessibilityHidden(true)
                }
            }
            .padding(.vertical, Space.s12)
            .padding(.horizontal, Space.s16)
            .frame(maxWidth: .infinity, minHeight: 52, alignment: .leading)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .opacity(isDimmed ? 0.45 : 1)
        .disabled(isDimmed)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}
