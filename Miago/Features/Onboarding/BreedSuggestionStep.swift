import MiagoKit
import SwiftUI
import UIKit

enum BreedPickerPreset: Sendable {
    case current
    case topSuggestion
    case empty
    case mixed
}

enum BreedResultAction {
    case use(BreedCandidate, Species)
    case saveMixed(Species, [BreedCandidate])
    case choose(BreedPickerPreset)
    case anotherPhoto
    case retry
    case showLimits
}

struct ExistingPetContext: Equatable {
    let name: String
    let species: Species
}

struct BreedSuggestionStep: View {
    let photo: UIImage?
    let outcome: BreedOutcome?
    let attempt: Int
    var analysingTitle: LocalizedStringKey = "Add your pet"
    var existingPet: ExistingPetContext?
    var usesPhoto: Binding<Bool>?
    let onOutcome: (BreedOutcome) -> Void
    let onAction: (BreedResultAction) -> Void
    let onCancel: () -> Void

    var body: some View {
        Group {
            if let outcome {
                BreedResultView(
                    photo: photo,
                    outcome: outcome,
                    existingPet: existingPet,
                    usesPhoto: usesPhoto,
                    onAction: onAction
                )
                .transition(.opacity)
            } else {
                BreedAnalysingView(photo: photo, onCancel: onCancel)
                    .transition(.opacity)
                    .task(id: attempt) {
                        await analyse()
                    }
            }
        }
        .animation(.easeInOut(duration: 0.25), value: outcome == nil)
        .onChange(of: outcome == nil) { _, isAnalysing in
            if !isAnalysing { AccessibilityNotification.ScreenChanged().post() }
        }
        .navigationTitle(outcome == nil ? analysingTitle : "Breed suggestion")
        .navigationBarTitleDisplayMode(.inline)
    }

    private func analyse() async {
        guard let photo else {
            onOutcome(.failed)
            return
        }
        if OnboardingDebug.holdsAnalysis {
            try? await Task.sleep(for: .seconds(600))
        }
        guard !Task.isCancelled else { return }
        let result = await BreedIdentifierFactory.make().identify(photo)
        guard !Task.isCancelled else { return }
        onOutcome(result)
    }
}

private struct BreedAnalysingView: View {
    let photo: UIImage?
    let onCancel: () -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        OnboardingStepLayout {
            photoPanel
        } aside: {
            StepHeader(
                title: Text("Finding the closest breeds"),
                message: Text("This takes a few seconds and happens on your iPhone."),
                titleFont: .mTitle2
            )
            VStack(alignment: .leading, spacing: Space.s8) {
                SkeletonBlock(height: 12).padding(.trailing, Space.s40)
                SkeletonBlock(height: 12).padding(.trailing, Space.s12)
                SkeletonBlock(height: 12).padding(.trailing, 120)
            }
            HStack(spacing: Space.s12) {
                SkeletonBlock(height: 40, width: 40, radius: Radius.r12)
                VStack(alignment: .leading, spacing: Space.s8) {
                    SkeletonBlock(height: 12).padding(.trailing, Space.s40)
                    SkeletonBlock(height: 10).padding(.trailing, 110)
                }
            }
            .miagoCard()
        } actions: {
            Button("Cancel", action: onCancel)
                .buttonStyle(.miagoSecondary)
                .accessibilityIdentifier("onboarding.cancelAnalysis")
        }
    }

    private var photoPanel: some View {
        Color.mSunken
            .frame(height: dynamicTypeSize.isAccessibilitySize ? 200 : 282)
            .frame(maxWidth: .infinity)
            .overlay {
                if let photo {
                    Image(uiImage: photo)
                        .resizable()
                        .scaledToFill()
                        .accessibilityHidden(true)
                }
            }
            .clipped()
            .overlay {
                LinearGradient(
                    colors: [.black.opacity(0), .black.opacity(0.6)],
                    startPoint: .center,
                    endPoint: .bottom
                )
            }
            .overlay(alignment: .bottomLeading) {
                HStack(spacing: Space.s8) {
                    ProgressView()
                        .tint(.white)
                    Text("Looking at coat, ears and build…")
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.white)
                }
                .padding(Space.s16)
                .accessibilityElement(children: .combine)
                .accessibilityAddTraits(.updatesFrequently)
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.r28, style: .continuous))
            .accessibilityIdentifier("onboarding.analysing")
    }
}

private struct BreedResultView: View {
    let photo: UIImage?
    let outcome: BreedOutcome
    let existingPet: ExistingPetContext?
    let usesPhoto: Binding<Bool>?
    let onAction: (BreedResultAction) -> Void
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        OnboardingStepLayout {
            switch outcome {
            case .match(let species, let candidates):
                if let top = candidates.first {
                    matchContent(species: species, top: top, candidates: candidates)
                } else {
                    unclearContent(reasons: [])
                }
            case .mixed(let species, let candidates):
                mixedContent(species: species, candidates: candidates)
            case .unclear(_, let reasons):
                unclearContent(reasons: reasons)
            case .failed:
                failedContent
            }
        } aside: {
            switch outcome {
            case .match(let species, let candidates):
                if candidates.isEmpty {
                    unclearGuidance(reasons: [])
                } else {
                    matchGuidance(species: species)
                }
            case .mixed(let species, _):
                mixedGuidance(species: species)
            case .unclear(_, let reasons):
                unclearGuidance(reasons: reasons)
            case .failed:
                failedGuidance
            }
            if let usesPhoto, let existingPet, photo != nil {
                Toggle(isOn: usesPhoto) {
                    Text("Use this as \(existingPet.name)’s photo")
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                }
                .tint(.mAccent)
                .miagoCard()
                .accessibilityIdentifier("identifyBreed.usePhoto")
            }
        } actions: {
            switch outcome {
            case .match(let species, let candidates):
                if let top = candidates.first {
                    matchActions(species: species, top: top)
                } else {
                    unclearActions
                }
            case .mixed(let species, let candidates):
                mixedActions(species: species, candidates: candidates)
            case .unclear:
                unclearActions
            case .failed:
                failedActions
            }
        }
    }

    private func header<Badge: View>(title: Text, @ViewBuilder badge: () -> Badge) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Space.s12))
        return layout {
            PhotoThumbnail(image: photo)
            VStack(alignment: .leading, spacing: Space.s8) {
                badge()
                title
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("onboarding.resultTitle")
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func speciesChip(_ species: Species) -> some View {
        Chip(species == .cat ? "Cat" : "Dog", icon: species.symbol)
    }

    private func lead(_ text: Text) -> some View {
        text
            .font(.mBody)
            .foregroundStyle(.mTextSecondary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private func matchTitle(_ name: String) -> Text {
        let startsWithVowel = name.first.map { "AEIOUaeiou".contains($0) } ?? false
        return startsWithVowel ? Text("Looks most like an \(name)") : Text("Looks most like a \(name)")
    }

    @ViewBuilder private func speciesChangeNotice(_ species: Species) -> some View {
        if let existingPet, existingPet.species != species {
            switch species {
            case .dog:
                BannerView(
                    "\(existingPet.name) is saved as a cat",
                    message: "This photo looks like a dog. Using a suggestion from it changes the profile to a dog.",
                    tone: .caution,
                    icon: "exclamationmark.triangle.fill"
                )
            case .cat:
                BannerView(
                    "\(existingPet.name) is saved as a dog",
                    message: "This photo looks like a cat. Using a suggestion from it changes the profile to a cat.",
                    tone: .caution,
                    icon: "exclamationmark.triangle.fill"
                )
            }
        }
    }

    @ViewBuilder private func matchContent(species: Species, top: BreedCandidate, candidates: [BreedCandidate]) -> some View {
        header(title: matchTitle(BreedCatalog.shared.name(top.breedID))) {
            speciesChip(species)
        }
        GuidanceCard(label: Text("Closest matches")) {
            ForEach(candidates) { candidate in
                BreedCandidateRow(candidate: candidate)
            }
        }
        SecondOpinionCard(photo: photo, species: species, candidates: candidates)
    }

    @ViewBuilder private func matchGuidance(species: Species) -> some View {
        speciesChangeNotice(species)
        VStack(alignment: .leading, spacing: Space.s4) {
            BannerView(
                "A photo can only suggest a breed",
                message: "Appearance is a poor guide to ancestry, especially for mixed-breed pets. A DNA test is the reliable way to know."
            )
            LinkRow(title: "How suggestions work and their limits") {
                onAction(.showLimits)
            }
            .accessibilityIdentifier("onboarding.suggestionLimits")
        }
    }

    @ViewBuilder private func matchActions(species: Species, top: BreedCandidate) -> some View {
        Button {
            onAction(.use(top, species))
        } label: {
            Text("Use \(BreedCatalog.shared.name(top.breedID))")
        }
        .buttonStyle(.miagoPrimary)
        .accessibilityIdentifier("onboarding.useBreed")
        Button("It’s a mix, or I’m not sure") {
            onAction(.choose(.empty))
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("onboarding.mixOrNotSure")
        Button("Choose a different breed") {
            onAction(.choose(.topSuggestion))
        }
        .buttonStyle(.miagoPlain)
        .accessibilityIdentifier("onboarding.chooseBreed")
    }

    @ViewBuilder private func mixedContent(species: Species, candidates: [BreedCandidate]) -> some View {
        header(title: Text("Probably a mixed breed")) {
            speciesChip(species)
        }
        lead(Text("No single breed stands out. These are the closest looks, not a family tree."))
        if !candidates.isEmpty {
            GuidanceCard(label: Text("Looks a little like")) {
                ForEach(candidates) { candidate in
                    BreedCandidateRow(candidate: candidate)
                }
            }
            SecondOpinionCard(photo: photo, species: species, candidates: candidates)
        }
    }

    @ViewBuilder private func mixedGuidance(species: Species) -> some View {
        speciesChangeNotice(species)
        BannerView(
            "Health checks won’t rely on a guessed breed",
            message: "Weight and body condition are judged from your pet’s own measurements and age.",
            tone: .ok,
            icon: "checkmark.seal.fill"
        )
    }

    @ViewBuilder private func mixedActions(species: Species, candidates: [BreedCandidate]) -> some View {
        Button("Save as mixed breed") {
            onAction(.saveMixed(species, candidates))
        }
        .buttonStyle(.miagoPrimary)
        .accessibilityIdentifier("onboarding.saveMixed")
        Button("Choose breeds myself") {
            onAction(.choose(.mixed))
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("onboarding.chooseBreed")
        Button("Try another photo") {
            onAction(.anotherPhoto)
        }
        .buttonStyle(.miagoPlain)
        .accessibilityIdentifier("onboarding.anotherPhoto")
    }

    @ViewBuilder private func unclearContent(reasons: [UnclearReason]) -> some View {
        header(title: Text("We couldn’t get a clear look")) {
            Chip("Not enough to go on", tone: .caution, icon: "exclamationmark.triangle.fill")
        }
        if existingPet == nil {
            lead(Text("Rather than guess, Miago is leaving the breed blank."))
        } else {
            lead(Text("Rather than guess, Miago is leaving the breed as it is."))
        }
    }

    private func unclearGuidance(reasons: [UnclearReason]) -> some View {
        GuidanceCard(label: Text("What would help")) {
            ForEach(PhotoAdvice.advice(for: reasons), id: \.self) { advice in
                GuidanceRow(icon: advice.icon, title: advice.title, detail: advice.detail)
            }
        }
    }

    @ViewBuilder private var unclearActions: some View {
        Button {
            onAction(.anotherPhoto)
        } label: {
            Label("Retake photo", systemImage: "camera.fill")
        }
        .buttonStyle(.miagoPrimary)
        .accessibilityIdentifier("onboarding.anotherPhoto")
        Button("Choose breed myself") {
            onAction(.choose(.current))
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("onboarding.chooseBreed")
    }

    @ViewBuilder private var failedContent: some View {
        header(title: Text("We couldn’t analyse this photo")) {
            Chip("Something went wrong", tone: .urgent, icon: "exclamationmark.circle.fill")
        }
        if existingPet == nil {
            lead(Text("The on-device model didn’t finish. Your photo is saved and nothing was lost."))
        } else {
            lead(Text("The on-device model didn’t finish. Nothing was changed."))
        }
    }

    private var failedGuidance: some View {
        BannerView(
            "You can always set the breed yourself",
            message: "A photo is optional."
        )
    }

    @ViewBuilder private var failedActions: some View {
        Button {
            onAction(.retry)
        } label: {
            Label("Try again", systemImage: "arrow.clockwise")
        }
        .buttonStyle(.miagoPrimary)
        .accessibilityIdentifier("onboarding.retryAnalysis")
        Button("Choose breed myself") {
            onAction(.choose(.current))
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("onboarding.chooseBreed")
        Button("Use a different photo") {
            onAction(.anotherPhoto)
        }
        .buttonStyle(.miagoPlain)
        .accessibilityIdentifier("onboarding.anotherPhoto")
    }
}

extension BreedConfidence {
    var word: Text {
        switch self {
        case .strong: Text("Strong match")
        case .possible: Text("Possible")
        case .unlikely: Text("Unlikely")
        }
    }
}

private struct BreedCandidateRow: View {
    let candidate: BreedCandidate

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                    name
                    Spacer(minLength: Space.s8)
                    confidence
                }
                VStack(alignment: .leading, spacing: Space.s2) {
                    name
                    confidence
                }
            }
            Capsule()
                .fill(.mSunken)
                .frame(height: 6)
                .overlay(alignment: .leading) {
                    GeometryReader { proxy in
                        Capsule()
                            .fill(candidate.confidence == .strong ? Color.mAccent : Color.mBorderStrong)
                            .frame(width: proxy.size.width * candidate.confidence.barFraction)
                    }
                }
                .accessibilityHidden(true)
        }
        .accessibilityElement(children: .combine)
    }

    private var name: some View {
        Text(verbatim: BreedCatalog.shared.name(candidate.breedID))
            .font(.mBodyEmphasized)
            .foregroundStyle(.mTextPrimary)
            .fixedSize(horizontal: false, vertical: true)
    }

    private var confidence: some View {
        candidate.confidence.word
            .font(.mSubheadline)
            .foregroundStyle(.mTextSecondary)
    }
}

enum PhotoAdvice: Hashable, CaseIterable {
    case moveCloser
    case moreLight
    case wholeBody
    case onePet
    case holdSteady

    static func advice(for reasons: [UnclearReason]) -> [PhotoAdvice] {
        var result: [PhotoAdvice] = []
        for reason in reasons {
            let advice: PhotoAdvice? = switch reason {
            case .tooSmall, .noAnimal: .moveCloser
            case .tooDark: .moreLight
            case .partlyOutOfFrame: .wholeBody
            case .multipleAnimals: .onePet
            case .blurry: .holdSteady
            case .lowSignal: nil
            }
            if let advice, !result.contains(advice) { result.append(advice) }
        }
        return result.isEmpty ? [.moveCloser, .moreLight, .wholeBody] : result
    }

    var icon: String {
        switch self {
        case .moveCloser: "viewfinder"
        case .moreLight: "sun.max.fill"
        case .wholeBody: "pawprint.fill"
        case .onePet: "1.circle.fill"
        case .holdSteady: "hand.raised.fill"
        }
    }

    var title: Text {
        switch self {
        case .moveCloser: Text("Move closer")
        case .moreLight: Text("Find more light")
        case .wholeBody: Text("Show the whole body")
        case .onePet: Text("One pet at a time")
        case .holdSteady: Text("Hold steady")
        }
    }

    var detail: Text {
        switch self {
        case .moveCloser: Text("Your pet is small in the frame.")
        case .moreLight: Text("Face and coat are in shadow.")
        case .wholeBody: Text("A side-on photo works best.")
        case .onePet: Text("More than one animal is in the photo.")
        case .holdSteady: Text("The photo came out blurry.")
        }
    }
}
