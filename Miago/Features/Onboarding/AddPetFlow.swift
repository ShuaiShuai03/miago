import MiagoKit
import SwiftData
import SwiftUI

struct AddPetFlow: View {
    let preparing: Bool

    var body: some View {
        if preparing {
            PreparingPetFlow()
        } else {
            NewPetFlow()
        }
    }
}

enum AddPetStep: Hashable, Sendable {
    case suggestion
    case limits
    case details
    case notifications
    case modelSetup
}

struct FlowCloseButton: View {
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            Image(systemName: "xmark")
                .foregroundStyle(.mTextPrimary)
        }
        .accessibilityLabel(Text("Close"))
        .accessibilityIdentifier("onboarding.close")
    }
}

private struct NewPetFlow: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppSettings.self) private var settings
    @Environment(ModelService.self) private var model
    @Environment(\.modelContext) private var context
    @State private var draft = AddPetDraft()
    @State private var path: [AddPetStep] = []
    @State private var picker = BreedPickerState()
    @State private var confirmsDiscard = false
    @State private var saveFailed = false

    var body: some View {
        @Bindable var picker = picker
        NavigationStack(path: $path) {
            AddPhotoStep(skipTitle: "Skip and choose the breed myself") { image in
                draft.startAnalysis(of: image)
                path = [.suggestion]
            } onSkip: {
                showDetails()
            }
            .navigationTitle("Add your pet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    FlowCloseButton(action: close)
                }
            }
            .navigationDestination(for: AddPetStep.self) { step in
                NewPetStepView(
                    step: step,
                    draft: draft,
                    saveFailed: saveFailed,
                    onAction: handle,
                    onCancelAnalysis: { path.removeAll() },
                    onChooseBreed: { openPicker(.current, leadsToDetails: false) },
                    onContinue: continueFromDetails,
                    onNotificationsDone: { asked in
                        if asked { settings.notificationsAsked = true }
                        finishOrOfferModel()
                    },
                    siriStatus: model.siriStatus,
                    onModelSetupDone: { addsProvider in
                        if addsProvider {
                            model.settings.setupPromptShown = true
                        } else {
                            model.settings.skipAI()
                        }
                        if finish(), addsProvider {
                            router.push(.settingsModel)
                            router.replaceSheet(with: .editProvider(nil))
                        }
                    }
                )
            }
        }
        .sheet(isPresented: $picker.isPresented) {
            BreedPickerSheet(
                species: $picker.species,
                selection: $picker.selection,
                isMixed: $picker.isMixed,
                suggestions: draft.suggestions,
                onConfirm: pickerConfirmed
            )
            .miagoSheet()
        }
        .confirmationDialog("Stop adding this pet?", isPresented: $confirmsDiscard, titleVisibility: .visible) {
            Button("Discard", role: .destructive) {
                router.cover = nil
            }
            .accessibilityIdentifier("onboarding.discard")
            Button("Keep going", role: .cancel) {}
        } message: {
            Text("What you’ve entered so far won’t be saved.")
        }
        .task {
            await applyDebugStart()
        }
    }

    private func close() {
        if draft.hasContent {
            confirmsDiscard = true
        } else {
            router.cover = nil
        }
    }

    private func showDetails() {
        if draft.species == nil { draft.asksSpecies = true }
        saveFailed = false
        path.append(.details)
    }

    private func handle(_ action: BreedResultAction) {
        switch action {
        case .use(let candidate, let species):
            draft.accept(
                BreedChoice(species: species, breedIDs: [candidate.breedID], isMixed: false, source: .owner),
                fromPhoto: true
            )
            showDetails()
        case .saveMixed(let species, let candidates):
            draft.accept(
                BreedChoice(species: species, breedIDs: candidates.mixedBreedIDs, isMixed: true, source: .photoSuggestion),
                fromPhoto: true
            )
            showDetails()
        case .choose(let preset):
            openPicker(preset, leadsToDetails: true)
        case .anotherPhoto:
            path.removeAll()
        case .retry:
            draft.retryAnalysis()
        case .showLimits:
            path.append(.limits)
        }
    }

    private func openPicker(_ preset: BreedPickerPreset, leadsToDetails: Bool) {
        picker.open(
            preset,
            species: draft.species ?? .cat,
            current: draft.breedIDs,
            currentIsMixed: draft.isMixed,
            suggestions: draft.suggestions,
            leadsOnward: leadsToDetails
        )
    }

    private func pickerConfirmed() {
        draft.accept(picker.choice, fromPhoto: false)
        if picker.leadsOnward { showDetails() }
    }

    private func continueFromDetails() {
        saveFailed = false
        if settings.notificationsAsked {
            finishOrOfferModel()
        } else {
            path.append(.notifications)
        }
    }

    private func finishOrOfferModel() {
        if model.shouldOfferSetup, draft.details(unit: settings.weightUnit) != nil {
            path.append(.modelSetup)
        } else {
            finish()
        }
    }

    @discardableResult
    private func finish() -> Bool {
        guard let details = draft.details(unit: settings.weightUnit) else {
            path.removeAll { $0 == .notifications || $0 == .modelSetup }
            return false
        }
        do {
            try OnboardingCompletion.finish(details, in: context, settings: settings)
            router.cover = nil
            return true
        } catch {
            saveFailed = true
            return false
        }
    }

    private func applyDebugStart() async {
        guard let step = OnboardingDebug.step else { return }
        let photo = OnboardingDebug.stubPhoto
        switch step {
        case "analysing", "result":
            guard let photo else { return }
            draft.startAnalysis(of: photo)
            path = [.suggestion]
        case "limits":
            path = [.limits]
        case "details", "picker", "notifications", "modelSetup":
            if let photo {
                draft.startAnalysis(of: photo)
                let outcome = await BreedIdentifierFactory.make().identify(photo)
                draft.record(outcome)
                if case .match(let species, let candidates) = outcome, let top = candidates.first {
                    draft.accept(BreedChoice(species: species, breedIDs: [top.breedID], source: .owner), fromPhoto: true)
                }
                draft.name = "Biscuit"
            }
            if draft.species == nil { draft.asksSpecies = true }
            if step == "notifications" {
                if draft.species == nil { draft.species = .dog }
                draft.name = "Biscuit"
                path = [.details, .notifications]
            } else if step == "modelSetup" {
                if draft.species == nil { draft.species = .dog }
                draft.name = "Biscuit"
                path = [.details, .modelSetup]
            } else {
                path = [.details]
                if step == "picker" { openPicker(.current, leadsToDetails: false) }
            }
        default:
            break
        }
    }
}

private struct NewPetStepView: View {
    let step: AddPetStep
    let draft: AddPetDraft
    let saveFailed: Bool
    let onAction: (BreedResultAction) -> Void
    let onCancelAnalysis: () -> Void
    let onChooseBreed: () -> Void
    let onContinue: () -> Void
    let onNotificationsDone: (Bool) -> Void
    let siriStatus: SiriAIStatus
    let onModelSetupDone: (_ addsProvider: Bool) -> Void

    var body: some View {
        switch step {
        case .suggestion:
            BreedSuggestionStep(
                photo: draft.photo,
                outcome: draft.outcome,
                attempt: draft.analysisAttempt,
                onOutcome: { draft.record($0) },
                onAction: onAction,
                onCancel: onCancelAnalysis
            )
        case .limits:
            BreedLimitsScreen()
        case .details:
            PetDetailsStep(
                draft: draft,
                saveFailed: saveFailed,
                onChooseBreed: onChooseBreed,
                onContinue: onContinue
            )
        case .notifications:
            NotificationsStep(
                petName: draft.trimmedName,
                saveFailed: saveFailed,
                onFinish: onNotificationsDone
            )
        case .modelSetup:
            ModelSetupStep(
                status: siriStatus,
                saveFailed: saveFailed,
                onAddProvider: { onModelSetupDone(true) },
                onSkip: { onModelSetupDone(false) }
            )
        }
    }
}

private struct PreparingPetFlow: View {
    @Environment(AppRouter.self) private var router
    @Environment(AppSettings.self) private var settings
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var species: Species?
    @State private var name = ""
    @State private var showsErrors = false
    @State private var saveFailed = false

    var body: some View {
        NavigationStack {
            OnboardingStepLayout {
                StepHeader(
                    title: Text("Who are you getting ready for?"),
                    message: Text("Miago sets up a checklist for the weeks before they come home. You can add their details once they arrive.")
                )
                VStack(alignment: .leading, spacing: Space.s4) {
                    speciesChoices
                    if showsErrors, species == nil {
                        Text("Choose cat or dog to continue.")
                            .font(.mCaption)
                            .foregroundStyle(Tone.urgent.foreground)
                    }
                }
            } aside: {
                VStack(alignment: .leading, spacing: Space.s4) {
                    MiagoField(label: "Working name (optional)") {
                        TextField("Working name", text: $name, prompt: Text(verbatim: defaultName))
                            .textInputAutocapitalization(.words)
                            .autocorrectionDisabled()
                            .submitLabel(.done)
                            .accessibilityIdentifier("onboarding.preparing.name")
                    }
                    Text("You can rename them at any time.")
                        .font(.mCaption)
                        .foregroundStyle(.mTextSecondary)
                }
                if saveFailed {
                    SaveFailedBanner()
                }
            } actions: {
                Button("Start the checklist", action: start)
                    .buttonStyle(.miagoPrimary)
                    .accessibilityIdentifier("onboarding.preparing.start")
            }
            .navigationTitle("Preparing for a pet")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    FlowCloseButton {
                        router.cover = nil
                    }
                }
            }
        }
    }

    private var defaultName: String {
        switch species {
        case .dog: String(localized: "My future dog")
        case .cat: String(localized: "My future cat")
        case nil: String(localized: "My future pet")
        }
    }

    private var speciesChoices: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(spacing: Space.s12))
            : AnyLayout(HStackLayout(spacing: Space.s12))
        return layout {
            speciesCard(.cat, title: "A cat", identifier: "onboarding.preparing.cat")
            speciesCard(.dog, title: "A dog", identifier: "onboarding.preparing.dog")
        }
    }

    private func speciesCard(_ option: Species, title: LocalizedStringKey, identifier: String) -> some View {
        let isSelected = species == option
        return Button {
            species = option
        } label: {
            VStack(alignment: .leading, spacing: Space.s12) {
                HStack(alignment: .top) {
                    IconTile(systemName: option.symbol, size: 48)
                    Spacer(minLength: Space.s8)
                    CheckCircle(isOn: isSelected, size: 24)
                }
                Text(title)
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
            }
            .padding(Space.s16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background {
                RoundedRectangle(cornerRadius: Radius.r20, style: .continuous)
                    .fill(.mCard)
                    .miagoCardShadow()
            }
            .overlay {
                RoundedRectangle(cornerRadius: Radius.r20, style: .continuous)
                    .strokeBorder(isSelected ? Color.mAccent : Color.clear, lineWidth: 2)
            }
            .contentShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier(identifier)
    }

    private func start() {
        guard let species else {
            showsErrors = true
            return
        }
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        let details = NewPetDetails(
            name: trimmed.isEmpty ? defaultName : trimmed,
            species: species,
            status: .preparing
        )
        do {
            try OnboardingCompletion.finish(details, in: context, settings: settings)
            router.cover = nil
            router.selectedTab = .journey
            router.popToRoot()
            router.push(.preparing)
        } catch {
            saveFailed = true
        }
    }
}
