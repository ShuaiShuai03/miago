import MiagoKit
import SwiftData
import SwiftUI

struct PetProfileScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @State private var isClosing = false

    var body: some View {
        Group {
            if isClosing {
                Color.clear.miagoScreenBackground()
            } else if let pet = CurrentPet.resolve(pets, settings: settings) {
                ProfileContent(pet: pet) { isClosing = true }
                    .id(pet.id)
            } else {
                ScreenScroll {
                    EmptyStateView(title: "No pet yet", message: "Add a pet to see their profile here.") {
                        Button("Add a pet") {
                            router.present(.addPet(preparing: false))
                        }
                        .buttonStyle(.miago(.primary, fullWidth: false))
                    }
                }
            }
        }
        .navigationTitle("Profile")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private enum ProfileEditor: String, Identifiable {
    case identity
    case breed
    case birthday
    case sex
    case microchip
    case vet
    case insurance

    var id: String { rawValue }
}

private enum ProfileConfirmation: String, Identifiable {
    case startComfortCare
    case endComfortCare
    case undoRemembrance
    case remove

    var id: String { rawValue }
}

private struct ProfileContent: View {
    @Bindable var pet: Pet
    var onRemoved: () -> Void
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var editor: ProfileEditor?
    @State private var confirmation: ProfileConfirmation?
    @State private var showsBreedOptions = false
    @State private var removeFailed = false

    private var isRemembered: Bool { pet.status == .remembered }
    private var tone: Tone { pet.status == .remembered || pet.status == .comfortCare ? .memorial : .accent }

    var body: some View {
        if pet.isDeleted || pet.modelContext == nil {
            Color.clear.miagoScreenBackground()
        } else {
            content
        }
    }

    private var content: some View {
        ScreenScroll {
            header
            if removeFailed {
                Banner.View(
                    tone: .urgent,
                    icon: "exclamationmark.circle.fill",
                    title: "Couldn't remove \(pet.name)",
                    message: "Nothing was deleted. Check storage space and try again."
                ) {
                    Button("Try again") { remove() }
                        .buttonStyle(BannerActionButtonStyle())
                }
            }
            aboutRows
            RowGroup {
                Button {
                    if pet.figure == nil { router.present(.makeFigure) } else { router.push(.petFigure) }
                } label: {
                    DetailRow(icon: "wand.and.stars", tone: tone, title: Text("3D pet"), subtitle: Text("Made from a photo, on this iPhone"), value: pet.figure == nil ? Text("Make") : Text("Open"))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("profile.figure")
            }
            ScreenSection("Care team") {
                RowGroup {
                    rowButton("profile.vet", editor: .vet) {
                        DetailRow(icon: "stethoscope", tone: tone, title: Text("Vet"), value: vetValue)
                    }
                    rowButton("profile.insurance", editor: .insurance) {
                        DetailRow(icon: "shield.lefthalf.filled", tone: tone, title: Text("Insurance"), value: textValue(pet.insurance))
                    }
                }
            }
            if isRemembered {
                remembranceSection
            } else {
                lifeStageSection
            }
            Button {
                confirmation = .remove
            } label: {
                Text("Remove \(pet.name)")
            }
            .buttonStyle(.miagoDestructive)
            .accessibilityIdentifier("profile.remove")
        }
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button {
                    editor = .identity
                } label: {
                    Image(systemName: "pencil")
                }
                .accessibilityLabel(Text("Edit name and photo"))
                .accessibilityIdentifier("profile.edit")
            }
        }
        .sheet(item: $editor) { editor in
            editorSheet(editor)
        }
        .confirmationDialog("Breed", isPresented: $showsBreedOptions, titleVisibility: .visible) {
            Button("Choose breed") { editor = .breed }
            Button("Suggest from a photo") { router.present(.identifyBreed(pet: pet.id)) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("A photo suggestion is a starting point. You can always correct it.")
        }
        .alert(confirmationTitle, isPresented: confirmationBinding, presenting: confirmation) { kind in
            confirmationActions(kind)
        } message: { kind in
            confirmationMessage(kind)
        }
    }

    private var header: some View {
        VStack(spacing: Space.s12) {
            PetAvatar(pet: pet, size: 112, ring: true)
                .miagoCardShadow()
            Text(verbatim: pet.name)
                .font(.mTitle1)
                .foregroundStyle(.mTextPrimary)
                .multilineTextAlignment(.center)
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s8) { chips }
                VStack(spacing: Space.s8) { chips }
            }
        }
        .frame(maxWidth: .infinity)
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("profile.header")
    }

    @ViewBuilder private var chips: some View {
        Chip(LocalizedStringKey(pet.species.label), icon: pet.species.symbol)
        if let stage = ProfileLifeStageText.title(for: pet) {
            Chip(LocalizedStringKey(stage), tone: .accent, icon: "pawprint.fill")
        }
        if pet.status == .comfortCare {
            Chip("Comfort care", tone: .memorial, icon: "heart.fill")
        }
        if isRemembered {
            Chip("In memory", tone: .memorial, icon: "heart.fill")
        }
    }

    private var aboutRows: some View {
        RowGroup {
            Button {
                showsBreedOptions = true
            } label: {
                DetailRow(icon: "camera.fill", tone: tone, title: Text("Breed"), subtitle: breedSubtitle, value: Text(verbatim: pet.breedLabel))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("profile.breed")

            rowButton("profile.birthday", editor: .birthday) {
                DetailRow(
                    icon: "birthday.cake.fill",
                    tone: tone,
                    title: Text("Birthday"),
                    subtitle: pet.birthDate != nil && pet.birthDateIsEstimated ? Text("Estimated") : nil,
                    value: pet.birthDate.map { Text(verbatim: Fmt.fullDay($0)) } ?? Text("Add")
                )
            }

            rowButton("profile.sex", editor: .sex) {
                DetailRow(icon: "heart.fill", tone: tone, title: Text("Sex"), value: sexValue)
            }

            weightRow

            Menu {
                Picker(selection: $pet.lifestyle) {
                    ForEach(Lifestyle.allCases, id: \.self) { option in
                        Text(verbatim: option.label).tag(option)
                    }
                } label: {
                    Text("Lives")
                }
            } label: {
                DetailRow(icon: "house.fill", tone: tone, title: Text("Lives"), value: Text(verbatim: pet.lifestyle.label))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("profile.lives")

            Menu {
                Picker(selection: $pet.region) {
                    ForEach(Region.allCases, id: \.self) { option in
                        Text(verbatim: option.label).tag(option)
                    }
                } label: {
                    Text("Region")
                }
            } label: {
                DetailRow(
                    icon: "globe",
                    tone: tone,
                    title: Text("Region"),
                    subtitle: Text("Sets vaccine and parasite guidance"),
                    value: Text(verbatim: pet.region.label)
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("profile.region")

            rowButton("profile.microchip", editor: .microchip) {
                DetailRow(icon: "link", tone: tone, title: Text("Microchip"), value: textValue(pet.microchip))
            }
        }
        .onChange(of: pet.regionRaw) { SettingsSignal.postNotificationSettingsChanged() }
    }

    @ViewBuilder private var weightRow: some View {
        let latest = pet.latestWeight.map { Text(verbatim: Fmt.weight($0.kilograms, unit: settings.weightUnit)) }
        if isRemembered {
            if let latest {
                DetailRow(icon: "scalemass.fill", tone: tone, title: Text("Weight"), subtitle: Text("Last recorded"), value: latest, showsChevron: false)
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("profile.weight")
            }
        } else {
            Button {
                router.present(.logWeight)
            } label: {
                DetailRow(icon: "scalemass.fill", tone: tone, title: Text("Weight"), value: latest ?? Text("Add"))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("profile.weight")
        }
    }

    private var lifeStageSection: some View {
        ScreenSection("Life stage") {
            RowGroup {
                journeyRow
                if pet.status == .active {
                    Button {
                        confirmation = .startComfortCare
                    } label: {
                        DetailRow(
                            icon: "heart.fill",
                            tone: tone,
                            title: Text("Start comfort care"),
                            subtitle: Text("For serious illness or the final stage. Softens the app and pauses routine reminders.")
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("profile.comfortCare")
                } else if pet.status == .comfortCare {
                    Button {
                        confirmation = .endComfortCare
                    } label: {
                        DetailRow(
                            icon: "heart.fill",
                            tone: tone,
                            title: Text("End comfort care"),
                            subtitle: Text("Returns to everyday care and turns routine reminders back on.")
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("profile.comfortCare")
                }
            }
        }
    }

    private var remembranceSection: some View {
        ScreenSection("In memory") {
            RowGroup {
                journeyRow
                Button {
                    confirmation = .undoRemembrance
                } label: {
                    DetailRow(
                        icon: "arrow.uturn.backward",
                        tone: tone,
                        title: Text("Undo — \(pet.name) has not passed away"),
                        subtitle: Text("Returns the profile to how it was. Memories and letters are kept.")
                    )
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("profile.undoRemembrance")
            }
        }
    }

    private var journeyRow: some View {
        Button {
            router.selectedTab = .journey
        } label: {
            DetailRow(
                icon: "pawprint.fill",
                tone: tone,
                title: journeyTitle,
                subtitle: journeySubtitle,
                value: Text("Journey")
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("profile.lifeStage")
    }

    private var journeyTitle: Text {
        if isRemembered {
            return Text("Remembering \(pet.name)")
        }
        if let title = ProfileLifeStageText.title(for: pet) {
            return Text(verbatim: title)
        }
        return Text("Life stage")
    }

    private var journeySubtitle: Text? {
        if isRemembered {
            return pet.passedDate.map { Text(verbatim: Fmt.fullDay($0)) }
        }
        if let detail = ProfileLifeStageText.detail(for: pet) {
            return Text(verbatim: detail)
        }
        return Text("Add a birthday to see the stage")
    }

    private var breedSubtitle: Text {
        if pet.breedIDs.isEmpty && !pet.isMixedBreed {
            return Text("Tap to choose or try a photo.")
        }
        switch pet.breedSource {
        case .owner: return Text("Chosen by you. Tap to change or try a photo.")
        case .photoSuggestion: return Text("Suggested from a photo. Tap to change or try again.")
        case .unknown: return Text("Tap to change or try a photo.")
        }
    }

    private var sexValue: Text {
        if pet.isNeutered {
            switch pet.sex {
            case .male: return Text("Male, neutered")
            case .female: return Text("Female, neutered")
            case .unknown: return Text("Neutered")
            }
        }
        return Text(verbatim: pet.sex.label)
    }

    private var vetValue: Text {
        let parts = [pet.vetName, pet.vetClinic].map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        if parts.isEmpty {
            return pet.vetPhone.isEmpty ? Text("Add") : Text(verbatim: pet.vetPhone)
        }
        return Text(verbatim: parts.joined(separator: " · "))
    }

    private func textValue(_ text: String) -> Text {
        text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? Text("Add") : Text(verbatim: text)
    }

    private func rowButton<Label: View>(_ identifier: String, editor target: ProfileEditor, @ViewBuilder label: () -> Label) -> some View {
        Button {
            editor = target
        } label: {
            label()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    @ViewBuilder private func editorSheet(_ editor: ProfileEditor) -> some View {
        switch editor {
        case .identity:
            ProfileIdentitySheet(pet: pet).miagoSheet()
        case .breed:
            ProfileBreedEditor(pet: pet).miagoSheet()
        case .birthday:
            ProfileBirthdaySheet(pet: pet).miagoSheet()
        case .sex:
            ProfileSexSheet(pet: pet).miagoSheet(detents: [.medium, .large])
        case .microchip:
            ProfileTextSheet(
                title: "Microchip",
                label: "Microchip number",
                footnote: "Usually 15 digits. It is on the vaccination card or the registration papers.",
                keyboard: .asciiCapable,
                identifier: "profile.microchip.field",
                text: pet.microchip
            ) { pet.microchip = $0 }
            .miagoSheet(detents: [.medium, .large])
        case .vet:
            ProfileVetSheet(pet: pet).miagoSheet()
        case .insurance:
            ProfileTextSheet(
                title: "Insurance",
                label: "Insurer and policy number",
                footnote: "Shown on the vet summary so it is at hand at the clinic.",
                keyboard: .default,
                identifier: "profile.insurance.field",
                text: pet.insurance
            ) { pet.insurance = $0 }
            .miagoSheet(detents: [.medium, .large])
        }
    }

    private var confirmationBinding: Binding<Bool> {
        Binding(get: { confirmation != nil }, set: { if !$0 { confirmation = nil } })
    }

    private var confirmationTitle: Text {
        switch confirmation {
        case .startComfortCare: Text("Start comfort care for \(pet.name)?")
        case .endComfortCare: Text("End comfort care for \(pet.name)?")
        case .undoRemembrance: Text("Undo for \(pet.name)?")
        case .remove: Text("Remove \(pet.name)?")
        case nil: Text(verbatim: "")
        }
    }

    @ViewBuilder private func confirmationActions(_ kind: ProfileConfirmation) -> some View {
        switch kind {
        case .startComfortCare:
            Button("Start comfort care") { setStatus(.comfortCare) }
            Button("Cancel", role: .cancel) {}
        case .endComfortCare:
            Button("End comfort care") { setStatus(.active) }
            Button("Cancel", role: .cancel) {}
        case .undoRemembrance:
            Button("Undo") { undoRemembrance() }
            Button("Cancel", role: .cancel) {}
        case .remove:
            Button("Remove \(pet.name)", role: .destructive) { remove() }
            Button("Export first") { router.push(.settingsData) }
            Button("Cancel", role: .cancel) {}
        }
    }

    private func confirmationMessage(_ kind: ProfileConfirmation) -> Text {
        switch kind {
        case .startComfortCare:
            Text("Comfort care is for serious illness or the final stage of life. Miago softens its wording and pauses routine reminders. Medicine reminders keep going. You can end it at any time.")
        case .endComfortCare:
            Text("Miago returns to everyday care and turns routine reminders back on.")
        case .undoRemembrance:
            Text("\(pet.name)'s profile returns to how it was and reminders start again. Memories and letters are kept.")
        case .remove:
            Text("\(pet.name)'s records and photos will be deleted from Miago. This can't be undone. You may want to export a backup first.")
        }
    }

    private func setStatus(_ status: PetStatus) {
        pet.status = status
        try? context.save()
        SettingsSignal.postNotificationSettingsChanged()
    }

    private func undoRemembrance() {
        let previous = PetStatus(rawValue: pet.statusBeforeRemembranceRaw) ?? .active
        pet.status = previous == .remembered ? .active : previous
        pet.passedDate = nil
        try? context.save()
        SettingsSignal.postNotificationSettingsChanged()
    }

    private func remove() {
        let wasSelected = settings.selectedPetID == pet.id
        do {
            context.delete(pet)
            try context.save()
        } catch {
            context.rollback()
            removeFailed = true
            return
        }
        onRemoved()
        if wasSelected {
            settings.selectedPetID = nil
        }
        router.popToRoot()
        SettingsSignal.postNotificationSettingsChanged()
    }
}
