import MiagoKit
import SwiftData
import SwiftUI

struct PetSwitcherSheet: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        let current = CurrentPet.resolve(pets, settings: settings)
        let living = pets.filter { $0.status != .remembered }
        SheetScaffold(title: "Your pets") {
            if !living.isEmpty {
                RowGroup {
                    ForEach(living) { pet in
                        petRow(pet, isCurrent: pet.id == current?.id)
                    }
                }
            }
            Button {
                router.closeSheet { router.present(.addPet(preparing: false)) }
            } label: {
                Label("Add another pet", systemImage: "plus")
            }
            .buttonStyle(.miagoTonal)
            .accessibilityIdentifier("petSwitcher.add")
            RowGroup {
                if current != nil {
                    Button {
                        router.closeSheet { router.push(.petProfile) }
                    } label: {
                        ListRow("Pet profile", icon: "pawprint.fill", showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("petSwitcher.profile")
                }
                if living.count < pets.count {
                    Button {
                        router.closeSheet { router.open(.inMemory, in: .journey) }
                    } label: {
                        ListRow("In memory", subtitle: "Pets you have said goodbye to", icon: "heart.fill", tone: .memorial, showsChevron: true)
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("petSwitcher.inMemory")
                }
            }
        }
    }

    private func petRow(_ pet: Pet, isCurrent: Bool) -> some View {
        Button {
            settings.selectedPetID = pet.id
            dismiss()
        } label: {
            HStack(spacing: Space.s12) {
                PetAvatar(pet: pet, size: 44)
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: pet.name.isEmpty ? String(localized: "Your pet") : pet.name)
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                    Text(verbatim: detail(for: pet))
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
                if isCurrent {
                    CheckCircle(isOn: true, size: 22)
                }
            }
            .padding(.vertical, Space.s12)
            .padding(.horizontal, Space.s16)
            .frame(minHeight: 64)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isCurrent ? .isSelected : [])
        .accessibilityIdentifier("petSwitcher.pet.\(pet.name)")
    }

    private func detail(for pet: Pet) -> String {
        switch pet.status {
        case .preparing:
            TodayText.joined([pet.species.label, String(localized: "Preparing")])
        case .active, .comfortCare, .remembered:
            TodayText.joined([pet.species.label, pet.lifeStageLabel(), pet.ageText()])
        }
    }
}
