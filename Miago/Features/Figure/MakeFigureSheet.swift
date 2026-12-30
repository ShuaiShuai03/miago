import MiagoKit
import PetStudio
import SwiftData
import SwiftUI
import UIKit

struct MakeFigureSheet: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        if let pet = CurrentPet.resolve(pets, settings: settings) {
            FigureMakerView(pet: pet)
        } else {
            SheetScaffold(title: "3D pet") {
                EmptyStateView(title: "No pet yet", message: "Add a pet first, then bring them to life here.")
            }
        }
    }
}

private struct FigureMakerView: View {
    let pet: Pet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var studio = FigureStudio()
    @State private var photo: UIImage?
    @State private var source: PhotoSource?
    @State private var isLoadingPhoto = false
    @State private var photoFailed = false
    @State private var cameraDenied = false
    @State private var isSaving = false
    @State private var saveFailed = false
    @State private var isScanning = false
    @ScaledMetric(relativeTo: .body) private var photoHeight: CGFloat = 280

    private var tone: Tone { pet.status == .remembered || pet.status == .comfortCare ? .memorial : .accent }

    var body: some View {
        SheetScaffold(title: "3D pet", confirmTitle: confirmTitle, confirmDisabled: isSaving, onConfirm: confirmTitle == nil ? nil : { keep() }) {
            switch studio.state {
            case .idle: intro
            case .working(let step, let value): working(step, value)
            case .failed(let problem): failed(problem)
            case .ready(let draft): ready(draft)
            }
        }
        .photoIntake(source: $source, isLoading: $isLoadingPhoto) { image in
            photoFailed = false
            start(with: image)
        } onFailure: {
            photoFailed = true
        }
        .onAppear {
            if photo == nil { photo = PhotoCodec.image(from: pet.photo) }
        }
        .onDisappear { if !isScanning { studio.cancel() } }
        .fullScreenCover(isPresented: $isScanning) {
            BodyScanView(pet: pet) { studio.setScan($0) }
        }
        .interactiveDismissDisabled(isSaving)
    }

    private var confirmTitle: LocalizedStringKey? {
        if case .ready = studio.state { return "Keep" }
        return nil
    }

    @ViewBuilder private var intro: some View {
        picture(photo)
        VStack(alignment: .leading, spacing: Space.s8) {
            Text("Choose a photo that shows the face")
                .font(.mTitle3)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            tip("eye.fill", "Both eyes and the nose are visible")
            tip("pawprint.fill", "More of the body in view gives a closer match")
            tip("sun.max.fill", "Daylight shows the real coat colour")
        }
        .miagoCard()
        messages
        if photo != nil {
            Button {
                if let photo { start(with: photo) }
            } label: {
                Label("Use this photo", systemImage: "wand.and.stars")
            }
            .buttonStyle(.miagoPrimary)
            .disabled(isLoadingPhoto)
            .accessibilityIdentifier("figure.useThisPhoto")
        }
        choices(isPrimary: photo == nil)
        Text("Everything happens on this iPhone. The photo is not uploaded.")
            .font(.mFootnote)
            .foregroundStyle(.mTextSecondary)
    }

    private func tip(_ icon: String, _ text: LocalizedStringKey) -> some View {
        Label {
            Text(text)
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
        } icon: {
            Image(systemName: icon)
                .font(.footnote.weight(.semibold))
                .foregroundStyle(tone.foreground)
                .accessibilityHidden(true)
        }
    }

    @ViewBuilder private var messages: some View {
        if photoFailed {
            BannerView("Couldn’t load that photo", message: "Nothing was lost. Try another photo.", tone: .caution, icon: "exclamationmark.triangle.fill")
        }
        if cameraDenied {
            BannerView("Camera access is off", message: "Turn it on in Settings, or choose a photo from your library.", tone: .neutral, icon: "camera.fill")
        }
    }

    @ViewBuilder private func choices(isPrimary: Bool) -> some View {
        if CameraAccess.current != .unavailable {
            Button {
                Task { await openCamera() }
            } label: {
                Label("Take a photo", systemImage: "camera.fill")
            }
            .buttonStyle(.miago(isPrimary ? .primary : .tonal))
            .accessibilityIdentifier("figure.takePhoto")
        }
        Button {
            source = .library
        } label: {
            Label(photo == nil ? "Choose a photo" : "Choose another photo", systemImage: "photo.on.rectangle")
        }
        .buttonStyle(.miago(isPrimary && CameraAccess.current == .unavailable ? .primary : .secondary))
        .disabled(isLoadingPhoto)
        .accessibilityIdentifier("figure.choosePhoto")
    }

    private func openCamera() async {
        cameraDenied = false
        let access = await CameraAccess.request()
        if access == .ready { source = .camera } else { cameraDenied = true }
    }

    @ViewBuilder private func picture(_ image: UIImage?, dimmed: Bool = false) -> some View {
        Color.clear
            .frame(height: photoHeight)
            .frame(maxWidth: .infinity)
            .overlay {
                if let image {
                    Image(uiImage: image).resizable().scaledToFill()
                } else {
                    PhotoView(data: nil, placeholderSymbol: pet.species.symbol)
                }
            }
            .overlay {
                if dimmed { Color.mScrim }
                if isLoadingPhoto { ProgressView() }
            }
            .clipShape(RoundedRectangle(cornerRadius: Radius.r28, style: .continuous))
            .accessibilityElement()
            .accessibilityLabel(image == nil ? Text("No photo yet") : Text("Chosen photo"))
    }

    @ViewBuilder private func working(_ step: PetFitStep, _ value: Double) -> some View {
        ZStack {
            picture(photo, dimmed: true)
            RingProgress(fraction: value, tone: tone, lineWidth: 8)
                .frame(width: 92, height: 92)
                .animation(reduceMotion ? nil : .easeOut(duration: 0.4), value: value)
            Text(value, format: .percent.precision(.fractionLength(0)))
                .font(.mHeadline)
                .monospacedDigit()
                .foregroundStyle(.white)
                .shadow(color: .black.opacity(0.4), radius: 4)
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text(FigureText.step(step)))
        .accessibilityValue(Text(value, format: .percent.precision(.fractionLength(0))))
        .accessibilityAddTraits(.updatesFrequently)
        .accessibilityIdentifier("figure.progress")
        VStack(alignment: .leading, spacing: Space.s12) {
            ForEach(PetFitStep.allCases, id: \.self) { item in
                stepRow(item, current: step)
            }
        }
        .miagoCard()
        Button("Cancel") { studio.cancel() }
            .buttonStyle(.miagoPlain)
            .accessibilityIdentifier("figure.cancel")
    }

    private func stepRow(_ item: PetFitStep, current: PetFitStep) -> some View {
        let order = PetFitStep.allCases
        let position = order.firstIndex(of: item) ?? 0
        let now = order.firstIndex(of: current) ?? 0
        return HStack(spacing: Space.s12) {
            Group {
                if position < now {
                    Image(systemName: "checkmark.circle.fill").foregroundStyle(tone.foreground)
                } else if position == now {
                    ProgressView().tint(tone.foreground)
                } else {
                    Image(systemName: "circle").foregroundStyle(.mTextTertiary)
                }
            }
            .frame(width: 24, height: 24)
            .accessibilityHidden(true)
            Text(FigureText.step(item))
                .font(position == now ? .mBodyEmphasized : .mBody)
                .foregroundStyle(position <= now ? Color.mTextPrimary : Color.mTextSecondary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(position < now ? Text("Done") : position == now ? Text("In progress") : Text("Not done"))
    }

    @ViewBuilder private func failed(_ problem: FigureProblem) -> some View {
        picture(photo)
        Banner.View(
            tone: .caution,
            icon: "exclamationmark.triangle.fill",
            title: LocalizedStringKey(FigureText.problemTitle(problem, pet: pet)),
            message: LocalizedStringKey(FigureText.problemAdvice(problem, pet: pet))
        ) { EmptyView() }
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("figure.problem")
        messages
        choices(isPrimary: true)
        if problem == .failed {
            Button("Try again") {
                if let photo { start(with: photo) }
            }
            .buttonStyle(.miagoSecondary)
            .accessibilityIdentifier("figure.retry")
        }
    }

    @ViewBuilder private func ready(_ draft: FigureDraft) -> some View {
        ZStack {
            StageBackdrop(phase: .day)
            PetFigureView(pet: pet, look: StageLook(draft), phase: .day, framing: .room, cue: StageCue.arrival(draft.id))
        }
        .frame(height: max(320, photoHeight * 1.35))
        .clipShape(RoundedRectangle(cornerRadius: Radius.r28, style: .continuous))
        if saveFailed {
            BannerView("The 3D pet couldn’t be saved", message: "Check storage space and try again.", tone: .caution, icon: "exclamationmark.triangle.fill")
        }
        VStack(alignment: .leading, spacing: Space.s12) {
            Text("Say hello to \(pet.displayName)")
                .font(.mTitle3)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("figure.hello")
            Text("What the photo doesn’t show, such as the other side, is filled in from the coat you can see.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            Text("Coat length")
                .font(.mSubheadlineEmphasized)
                .foregroundStyle(.mTextPrimary)
            Slider(value: Binding(get: { Double(draft.furLength) }, set: { studio.setFurLength(Float($0)) }), in: 0...1) {
                Text("Coat length")
            } minimumValueLabel: {
                Text("Short").font(.mFootnote)
            } maximumValueLabel: {
                Text("Long").font(.mFootnote)
            }
            .tint(tone.foreground)
            .accessibilityIdentifier("figure.furLength")
        }
        .miagoCard()
        if draft.scan != nil || BodyScanController.isSupported {
            BodyScanCard(scan: draft.scan) {
                isScanning = true
            } onRemove: {
                studio.setScan(nil)
            }
        }
        Button {
            keep()
        } label: {
            if isSaving { ProgressView() } else { Text("Keep this 3D pet") }
        }
        .buttonStyle(.miagoPrimary)
        .disabled(isSaving)
        .accessibilityIdentifier("figure.keep")
        Button("Try another photo") {
            studio.cancel()
        }
        .buttonStyle(.miagoSecondary)
        .disabled(isSaving)
        .accessibilityIdentifier("figure.tryAnother")
    }

    private func start(with image: UIImage) {
        photo = image
        saveFailed = false
        studio.make(from: image, for: pet)
    }

    private func keep() {
        guard case .ready(let draft) = studio.state, !isSaving else { return }
        isSaving = true
        saveFailed = false
        Task {
            let saved = await FigureStore.save(draft, for: pet, in: context)
            isSaving = false
            if saved != nil { dismiss() } else { saveFailed = true }
        }
    }
}

private struct BodyScanCard: View {
    let scan: BodyScan?
    let onScan: () -> Void
    let onRemove: () -> Void

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            Text(scan == nil ? "Match the real body" : "Body shape measured")
                .font(.mSubheadlineEmphasized)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier(scan == nil ? "figure.scanOffer" : "figure.scanned")
            if let scan {
                BodyScanSummary(scan: scan)
            } else {
                Text("Walk around your pet with this iPhone. Its LiDAR scanner measures the back, the legs and how full the body is.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
            if BodyScanController.isSupported {
                Button(action: onScan) {
                    Label(scan == nil ? "Scan the body" : "Scan again", systemImage: "viewfinder")
                }
                .buttonStyle(.miagoTonal)
                .accessibilityIdentifier("figure.scan")
            }
            if scan != nil {
                Button("Use the photo only", action: onRemove)
                    .buttonStyle(.miagoPlain)
                    .accessibilityIdentifier("figure.removeScan")
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .miagoCard()
    }
}

extension StageCue {
    private static var arrivals: [UUID: StageCue] = [:]

    static func arrival(_ id: UUID) -> StageCue {
        if let known = arrivals[id] { return known }
        let cue = StageCue(PetReaction.joyful)
        arrivals = [id: cue]
        return cue
    }
}
