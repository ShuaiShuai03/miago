import MiagoKit
import SwiftData
import SwiftUI

enum JourneyDefaults {
    static var store: UserDefaults {
        if ProcessInfo.processInfo.arguments.contains("-MiagoInMemory") {
            return UserDefaults(suiteName: "miago.uitest") ?? .standard
        }
        return .standard
    }
}

struct PreparingScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @AppStorage("journey.preparing.done", store: JourneyDefaults.store) private var standaloneDone = ""
    @AppStorage("journey.preparing.species", store: JourneyDefaults.store) private var standaloneSpecies = Species.cat.rawValue
    @State private var showsArrival = false

    private var preparingPet: Pet? {
        if let current = CurrentPet.resolve(pets, settings: settings), current.status == .preparing { return current }
        return pets.first { $0.status == .preparing }
    }

    private var species: Species {
        preparingPet?.species ?? Species(rawValue: standaloneSpecies) ?? .cat
    }

    private var done: [String] {
        preparingPet?.preparingDone ?? standaloneDone.split(separator: ",").map(String.init)
    }

    private var speciesBinding: Binding<Species> {
        Binding {
            species
        } set: { newValue in
            if let pet = preparingPet {
                pet.species = newValue
                try? context.save()
            } else {
                standaloneSpecies = newValue.rawValue
            }
        }
    }

    var body: some View {
        let groups = PreparingChecklist.groups(for: species)
        let progress = ChecklistProgress(groups: groups, done: done)
        ScreenPages(header: {
            Picker("Species", selection: speciesBinding) {
                Text("Cat").tag(Species.cat)
                Text("Dog").tag(Species.dog)
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("preparing.species")
        }, leading: {
            ProgressRingCard(
                progress: progress,
                title: String(localized: "\(progress.done) of \(progress.total) ready"),
                message: PreparingChecklist.message(progress)
            )
            .accessibilityIdentifier("preparing.progress")
            if let first = groups.first {
                group(first)
            }
        }, trailing: {
            ForEach(groups.dropFirst()) { item in
                group(item)
            }
        })
        .navigationTitle("Preparing for a pet")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .bottomActions {
            if preparingPet != nil {
                Button {
                    showsArrival = true
                } label: {
                    Label("My pet is home", systemImage: "house.fill")
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("preparing.petIsHome")
            } else {
                Button {
                    router.present(.addPet(preparing: false))
                } label: {
                    Label("Add my pet", systemImage: "plus")
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("preparing.addPet")
            }
        }
        .sheet(isPresented: $showsArrival) {
            if let pet = preparingPet {
                ArrivalSheet(pet: pet) { date in
                    arrived(pet, on: date)
                }
                .miagoSheet()
            }
        }
    }

    private func group(_ group: ChecklistGroup) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel(LocalizedStringKey(group.title))
            RowGroup {
                ForEach(group.items) { item in
                    row(item)
                }
            }
        }
    }

    @ViewBuilder
    private func row(_ item: ChecklistItem) -> some View {
        if item.action == .foodsToAvoid {
            CheckRow(title: item.title, isOn: done.contains(item.id), identifier: "preparing.item.\(item.id)") {
                toggle(item.id)
            } accessory: {
                Button {
                    router.open(.foodsToAvoid, in: .care)
                } label: {
                    Text(item.detail ?? "")
                        .font(.mFootnoteEmphasized)
                        .foregroundStyle(.mAccent)
                        .frame(minHeight: 32, alignment: .leading)
                        .contentShape(Rectangle().inset(by: -6))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("preparing.foodsToAvoid")
            }
        } else {
            CheckRow(title: item.title, detail: item.detail, isOn: done.contains(item.id), identifier: "preparing.item.\(item.id)") {
                toggle(item.id)
            }
        }
    }

    private func toggle(_ id: String) {
        if let pet = preparingPet {
            JourneyActions.togglePreparing(id, for: pet, in: context)
        } else {
            standaloneDone = Checklist.toggled(id, in: done).joined(separator: ",")
        }
    }

    private func arrived(_ pet: Pet, on date: Date) {
        JourneyActions.convertToHome(pet, arrival: date, in: context)
        settings.selectedPetID = pet.id
        showsArrival = false
        router.replaceCurrentStack(with: [.petProfile])
    }
}

private struct ArrivalSheet: View {
    let pet: Pet
    var onConfirm: (Date) -> Void
    @State private var date = Date.now

    var body: some View {
        SheetScaffold(title: "Welcome home") {
            Text("When did they come home?")
                .font(.mTitle3)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            DatePicker(selection: $date, in: ...Date.now, displayedComponents: .date) {
                Text("Arrival date")
            }
            .datePickerStyle(.compact)
            .tint(.mAccent)
            .padding(.horizontal, Space.s16)
            .frame(minHeight: 56)
            .background(.mCard, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
            .miagoCardShadow()
            .accessibilityIdentifier("preparing.arrival.date")
            VStack(alignment: .leading, spacing: Space.s8) {
                Text("Next, in the profile")
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                Text("Add a name, a photo, a birthday or best guess, and a first weight. Miago uses them for the life stage, the vaccine plan and the first weeks at home.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                WhyLine(text: String(localized: "Suggested care reminders are added now. You can change them in Care."))
            }
            .miagoCard()
            Button("Continue to the profile") {
                onConfirm(date)
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("preparing.arrival.confirm")
        }
    }
}
