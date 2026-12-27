import MiagoKit
import SwiftUI
import UIKit

struct PetDetailsStep: View {
    @Bindable var draft: AddPetDraft
    var saveFailed: Bool = false
    let onChooseBreed: () -> Void
    let onContinue: () -> Void

    @Environment(AppSettings.self) private var settings
    @State private var settingRowWidth: CGFloat = 400
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @FocusState private var focus: Field?
    @State private var showsErrors = false
    @State private var photoSource: PhotoSource?
    @State private var photoIsLoading = false
    @State private var photoFailed = false
    @State private var camera = CameraAccess.current

    private enum Field: Hashable {
        case name
        case weight
    }

    private enum Anchor: Hashable {
        case species
        case name
        case weight
    }

    var body: some View {
        ScrollViewReader { scroll in
            OnboardingStepLayout {
                photoHeader
                if draft.asksSpecies {
                    speciesSection
                        .id(Anchor.species)
                }
                nameField
                    .id(Anchor.name)
                breedRow
                sexSection
            } aside: {
                birthdaySection
                weightSection
                    .id(Anchor.weight)
                livesSection
                homeSection
                if saveFailed {
                    SaveFailedBanner()
                }
            } actions: {
                Button("Continue") {
                    submit(scroll)
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("onboarding.continue")
            }
        }
        .navigationTitle("About your pet")
        .navigationBarTitleDisplayMode(.inline)
        .photoIntake(source: $photoSource, isLoading: $photoIsLoading) { image in
            photoFailed = false
            draft.photo = image
        } onFailure: {
            photoFailed = true
        }
    }

    private var photoHeader: some View {
        VStack(spacing: Space.s8) {
            ZStack {
                if let photo = draft.photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                } else {
                    PhotoView(data: nil, placeholderSymbol: draft.species?.symbol ?? "pawprint.fill")
                }
                if photoIsLoading {
                    Color.mScrim
                    ProgressView().tint(.white)
                }
            }
            .frame(width: 96, height: 96)
            .clipShape(Circle())
            .overlay {
                Circle().strokeBorder(.mCard, lineWidth: 3)
            }
            .miagoCardShadow()
            .accessibilityHidden(true)
            Menu {
                if camera.canOfferCamera {
                    Button {
                        takePhoto()
                    } label: {
                        Label("Take a photo", systemImage: "camera")
                    }
                }
                Button {
                    photoSource = .library
                } label: {
                    Label("Choose from library", systemImage: "photo.on.rectangle")
                }
                if draft.photo != nil {
                    Button(role: .destructive) {
                        draft.photo = nil
                    } label: {
                        Label("Remove photo", systemImage: "trash")
                    }
                }
            } label: {
                Text(draft.photo == nil ? "Add a photo" : "Change photo")
                    .font(.mSubheadline)
                    .foregroundStyle(.mAccent)
                    .frame(minWidth: 44, minHeight: 44)
                    .contentShape(Rectangle())
            }
            .accessibilityIdentifier("onboarding.changePhoto")
            if photoFailed {
                Text("That photo couldn’t be opened. Try a different one.")
                    .font(.mCaption)
                    .foregroundStyle(Tone.urgent.foreground)
                    .multilineTextAlignment(.center)
            }
        }
        .frame(maxWidth: .infinity)
    }

    private var speciesSection: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            fieldLabel("Cat or dog?")
            ChoiceSegments(
                "Cat or dog?",
                options: [
                    ChoiceOption(value: Species.cat, title: "Cat", identifier: "onboarding.species.cat"),
                    ChoiceOption(value: Species.dog, title: "Dog", identifier: "onboarding.species.dog")
                ],
                selection: Binding<Species?>(
                    get: { draft.species },
                    set: { newValue in
                        if let newValue { draft.changeSpecies(to: newValue) }
                    }
                )
            )
            if showsErrors, draft.species == nil {
                errorText("Choose cat or dog to continue.")
            }
        }
    }

    private var nameField: some View {
        MiagoField(label: "Name", error: showsErrors && draft.trimmedName.isEmpty ? "Enter your pet’s name." : nil) {
            TextField("Name", text: $draft.name, prompt: Text("What do you call them?"))
                .textInputAutocapitalization(.words)
                .autocorrectionDisabled()
                .submitLabel(.done)
                .focused($focus, equals: .name)
                .accessibilityIdentifier("onboarding.name")
        }
    }

    private var breedRow: some View {
        Button(action: onChooseBreed) {
            HStack(spacing: Space.s12) {
                if !dynamicTypeSize.isAccessibilitySize {
                    IconTile(systemName: draft.species?.symbol ?? "pawprint.fill", size: 34)
                }
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text(verbatim: draft.breedTitle)
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                    breedCaption
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: Space.s8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.mTextTertiary)
                    .accessibilityHidden(true)
            }
            .frame(minHeight: 44)
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .miagoCard(padding: Space.s16)
        .accessibilityIdentifier("onboarding.breed")
        .accessibilityHint(Text("Opens the breed list"))
    }

    private var breedCaption: Text {
        if !draft.hasBreed {
            return Text("Breed · optional, tap to choose")
        }
        if draft.breedCameFromPhoto {
            return Text("Breed · suggested from photo, tap to correct")
        }
        return Text("Breed · chosen by you, tap to change")
    }

    private var sexSection: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            VStack(alignment: .leading, spacing: Space.s4) {
                fieldLabel("Sex")
                ChoiceSegments(
                    "Sex",
                    options: [
                        ChoiceOption(value: Sex.male, title: "Male", identifier: "onboarding.sex.male"),
                        ChoiceOption(value: Sex.female, title: "Female", identifier: "onboarding.sex.female")
                    ],
                    selection: $draft.sex
                )
            }
            Toggle(isOn: $draft.isNeutered) {
                Text("Neutered")
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
            }
            .tint(.mAccent)
            .miagoCard(padding: Space.s16)
            .accessibilityIdentifier("onboarding.neutered")
        }
    }

    @ViewBuilder private var birthdaySection: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            if draft.usesEstimatedAge {
                fieldLabel("Estimated age")
                VStack(spacing: 0) {
                    Stepper(value: $draft.estimatedYears, in: 0...30) {
                        Text("^[\(draft.estimatedYears) year](inflect: true)")
                            .font(.mBody)
                            .foregroundStyle(.mTextPrimary)
                    }
                    .padding(.vertical, Space.s8)
                    .accessibilityIdentifier("onboarding.ageYears")
                    Divider().overlay(Color.mBorder)
                    Stepper(value: $draft.estimatedMonths, in: 0...11) {
                        Text("^[\(draft.estimatedMonths) month](inflect: true)")
                            .font(.mBody)
                            .foregroundStyle(.mTextPrimary)
                    }
                    .padding(.vertical, Space.s8)
                    .accessibilityIdentifier("onboarding.ageMonths")
                }
                .miagoCard(padding: Space.s16)
                helperButton("Know the birthday? Enter the date instead.") {
                    draft.usesEstimatedAge = false
                }
                .accessibilityIdentifier("onboarding.useBirthday")
            } else {
                MiagoField(label: "Birthday") {
                    birthdayControl
                }
                helperButton("Not sure? Enter an estimated age instead.") {
                    draft.usesEstimatedAge = true
                }
                .accessibilityIdentifier("onboarding.useEstimatedAge")
            }
        }
    }

    @ViewBuilder private var birthdayControl: some View {
        if draft.birthDate != nil {
            HStack(spacing: Space.s8) {
                DatePicker(
                    "Birthday",
                    selection: Binding<Date>(
                        get: { draft.birthDate ?? .now },
                        set: { draft.birthDate = $0 }
                    ),
                    in: Self.earliestBirthday...Date.now,
                    displayedComponents: .date
                )
                .labelsHidden()
                .accessibilityIdentifier("onboarding.birthday")
                Spacer(minLength: 0)
                Button {
                    draft.birthDate = nil
                } label: {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundStyle(.mTextTertiary)
                        .frame(width: 44, height: 44)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("Clear birthday"))
            }
        } else {
            Button {
                draft.birthDate = .now
            } label: {
                Text("Add a date")
                    .font(.mBody)
                    .foregroundStyle(.mTextTertiary)
                    .frame(maxWidth: .infinity, minHeight: 44, alignment: .leading)
                    .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("onboarding.addBirthday")
        }
    }

    private var weightSection: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            MiagoField(label: "Weight", error: weightError) {
                HStack(spacing: Space.s8) {
                    TextField("Weight", text: $draft.weightText, prompt: Text("Optional"))
                        .keyboardType(.decimalPad)
                        .focused($focus, equals: .weight)
                        .accessibilityIdentifier("onboarding.weight")
                    Text(verbatim: Fmt.unitSymbol(settings.weightUnit))
                        .font(.mBody)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            Text("Weigh on the same scale each time if you can.")
                .font(.mCaption)
                .foregroundStyle(.mTextSecondary)
        }
        .toolbar {
            ToolbarItemGroup(placement: .keyboard) {
                Spacer()
                Button("Done") {
                    focus = nil
                }
            }
        }
    }

    private var weightError: LocalizedStringKey? {
        guard showsErrors, PetWeightInput.parse(draft.weightText, unit: settings.weightUnit) == .invalid else { return nil }
        let bounds = PetWeightInput.displayBounds(unit: settings.weightUnit)
        return "Enter a weight between \(bounds.lower) and \(bounds.upper) \(Fmt.unitSymbol(settings.weightUnit))."
    }

    private var livesSection: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            fieldLabel("Lives")
            ChoiceSegments(
                "Lives",
                options: [
                    ChoiceOption(value: Lifestyle.indoors, title: "Indoors", identifier: "onboarding.lives.indoors"),
                    ChoiceOption(value: Lifestyle.outdoors, title: "Outdoors", identifier: "onboarding.lives.outdoors"),
                    ChoiceOption(value: Lifestyle.both, title: "Both", identifier: "onboarding.lives.both")
                ],
                selection: $draft.lifestyle
            )
        }
    }

    private var homeSection: some View {
        RowGroup {
            Menu {
                Picker("Region", selection: $draft.region) {
                    ForEach(Region.allCases, id: \.self) { region in
                        Text(verbatim: region.label).tag(region)
                    }
                }
            } label: {
                settingRow(
                    icon: "globe",
                    title: Text("Region"),
                    detail: Text("Sets vaccine and parasite guidance")
                ) {
                    HStack(spacing: Space.s8) {
                        Text(verbatim: draft.region.label)
                            .font(.mBody)
                            .foregroundStyle(.mTextSecondary)
                            .multilineTextAlignment(.trailing)
                        Image(systemName: "chevron.up.chevron.down")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.mTextTertiary)
                            .accessibilityHidden(true)
                    }
                }
            }
            .accessibilityIdentifier("onboarding.region")
            settingRow(
                icon: "house.fill",
                title: Text("Came home"),
                detail: Text("Change this if they’ve been with you longer")
            ) {
                DatePicker(
                    "Came home",
                    selection: $draft.homeDate,
                    in: Self.earliestBirthday...Date.now,
                    displayedComponents: .date
                )
                .labelsHidden()
                .accessibilityIdentifier("onboarding.homeDate")
            }
        }
    }

    private func settingRow<Trailing: View>(
        icon: String,
        title: Text,
        detail: Text,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        let stacks = dynamicTypeSize.isAccessibilitySize || settingRowWidth < 330
        let layout = stacks
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s8))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Space.s12))
        return layout {
            HStack(spacing: Space.s12) {
                IconTile(systemName: icon, size: 34)
                VStack(alignment: .leading, spacing: Space.s2) {
                    title
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                    detail
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            trailing()
                .padding(.leading, stacks && !dynamicTypeSize.isAccessibilitySize ? 34 + Space.s12 : 0)
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
        .frame(maxWidth: .infinity, alignment: .leading)
        .contentShape(Rectangle())
        .onGeometryChange(for: CGFloat.self) { proxy in
            proxy.size.width
        } action: { width in
            settingRowWidth = width
        }
    }

    private func fieldLabel(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.mCaptionEmphasized)
            .foregroundStyle(.mTextSecondary)
            .accessibilityAddTraits(.isHeader)
    }

    private func errorText(_ text: LocalizedStringKey) -> some View {
        Text(text)
            .font(.mCaption)
            .foregroundStyle(Tone.urgent.foreground)
    }

    private func helperButton(_ title: LocalizedStringKey, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            Text(title)
                .font(.mCaption)
                .foregroundStyle(.mAccent)
                .multilineTextAlignment(.leading)
                .frame(maxWidth: .infinity, minHeight: 44, alignment: .topLeading)
                .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }

    private static var earliestBirthday: Date {
        Calendar.current.date(byAdding: .year, value: -40, to: .now) ?? .distantPast
    }

    private func takePhoto() {
        switch camera {
        case .ready:
            photoSource = .camera
        case .needsRequest:
            Task {
                camera = await CameraAccess.request()
                if camera == .ready { photoSource = .camera }
            }
        case .denied, .unavailable:
            break
        }
    }

    private func submit(_ scroll: ScrollViewProxy) {
        focus = nil
        showsErrors = true
        let weightIsInvalid = PetWeightInput.parse(draft.weightText, unit: settings.weightUnit) == .invalid
        if draft.species == nil {
            draft.asksSpecies = true
            withAnimation { scroll.scrollTo(Anchor.species, anchor: .top) }
            return
        }
        if draft.trimmedName.isEmpty {
            withAnimation { scroll.scrollTo(Anchor.name, anchor: .top) }
            focus = .name
            return
        }
        if weightIsInvalid {
            withAnimation { scroll.scrollTo(Anchor.weight, anchor: .center) }
            focus = .weight
            return
        }
        onContinue()
    }
}
