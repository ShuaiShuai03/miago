import MiagoKit
import PetStudio
import RealityKit
import SwiftUI
import UIKit

struct BodyScanView: View {
    let pet: Pet
    let onFinish: (BodyScan) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var controller = BodyScanController()

    private var tone: Tone { pet.status == .comfortCare ? .memorial : .accent }

    var body: some View {
        NavigationStack {
            FoldReader { size, fold in
                if size.width > size.height {
                    let columns = PageLayout.columns(width: size.width, margin: LayoutMetrics.screenPadding, fold: fold)
                    HStack(spacing: columns.gutter) {
                        preview.frame(width: columns.leading)
                        ScrollView { panel }
                            .scrollBounceBehavior(.basedOnSize)
                            .frame(width: columns.trailing)
                    }
                    .padding(.horizontal, LayoutMetrics.screenPadding)
                    .padding(.bottom, Space.s12)
                } else {
                    VStack(spacing: Space.s16) {
                        preview.frame(minHeight: size.height * 0.3)
                        ScrollView { panel }
                            .scrollBounceBehavior(.basedOnSize)
                            .frame(maxHeight: size.height * 0.58)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                    .padding(.horizontal, LayoutMetrics.screenPadding)
                    .padding(.bottom, Space.s12)
                }
            }
            .miagoScreenBackground()
            .navigationTitle("Body scan")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(Text("Close"))
                    .accessibilityIdentifier("scan.close")
                }
            }
        }
        .task {
            UIApplication.shared.isIdleTimerDisabled = true
            await controller.begin(for: pet.species == .cat ? .cat : .dog)
        }
        .onDisappear {
            UIApplication.shared.isIdleTimerDisabled = false
            controller.stop()
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { controller.returnToApp() }
        }
        .onChange(of: hint) { _, hint in
            guard let hint else { return }
            AccessibilityNotification.Announcement(BodyScanText.title(hint, pet: pet)).post()
        }
        .sensoryFeedback(.success, trigger: isFinished) { _, now in now }
    }

    private var hint: BodyScanHint? {
        if case .scanning(let status) = controller.state { return status.hint }
        return nil
    }

    private var isFinished: Bool {
        if case .finished = controller.state { return true }
        return false
    }

    private var preview: some View {
        ZStack {
            Color.mSunken
            #if !targetEnvironment(simulator)
            if let lidar = controller.source as? LidarBodySource {
                CameraFeed(source: lidar)
            }
            #else
            Image(systemName: pet.species.symbol)
                .font(.system(size: 72))
                .foregroundStyle(tone.foreground)
            #endif
            if isFinished {
                Color.mScrim
                Image(systemName: "checkmark.circle.fill")
                    .font(.system(size: 64))
                    .foregroundStyle(.white)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: Radius.r28, style: .continuous))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Camera view"))
    }

    @ViewBuilder private var panel: some View {
        switch controller.state {
        case .starting:
            ProgressView()
                .frame(maxWidth: .infinity, minHeight: 120)
        case .scanning(let status):
            scanning(status)
        case .paused:
            message("Scan paused", "It goes on when the camera is available again.", icon: "pause.circle.fill")
        case .cameraDenied:
            VStack(spacing: Space.s12) {
                message("Camera access is off", "The scan needs the camera and the LiDAR scanner. Nothing is recorded.", icon: "camera.fill")
                Button("Open Settings") {
                    if let url = URL(string: UIApplication.openSettingsURLString) { openURL(url) }
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("scan.settings")
            }
        case .stopped:
            retry("The scan stopped", "Nothing was changed. Try again in a moment.")
        case .failed(let problem):
            switch problem {
            case .notEnough: retry("Not enough was measured", "Walk slowly around your pet while they stand, with the whole body in view.")
            case .unsteady: retry("The measurements don’t agree", "Your pet may have been running or partly hidden. Wait until they stand still, then scan again.")
            }
        case .finished(let scan):
            finished(scan)
        }
    }

    @ViewBuilder private func scanning(_ status: BodyScanStatus) -> some View {
        VStack(alignment: .leading, spacing: Space.s16) {
            HStack(alignment: .top, spacing: Space.s12) {
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: BodyScanText.title(status.hint, pet: pet))
                        .font(.mTitle3)
                        .foregroundStyle(.mTextPrimary)
                        .accessibilityAddTraits(.isHeader)
                        .accessibilityIdentifier("scan.hint")
                    Text(BodyScanText.advice(status.hint))
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                RingProgress(fraction: status.progress, tone: tone, lineWidth: 6)
                    .frame(width: 44, height: 44)
                    .accessibilityElement(children: .ignore)
                    .accessibilityLabel(Text("Scan progress"))
                    .accessibilityValue(Text(status.progress, format: .percent.precision(.fractionLength(0))))
                    .accessibilityIdentifier("scan.progress")
            }
            VStack(alignment: .leading, spacing: Space.s8) {
                ForEach(BodyScanPart.allCases, id: \.self) { part in
                    row(part, value: status.parts[part] ?? 0)
                }
            }
            if status.canFinish {
                Button("Use what is measured") { controller.finish() }
                    .buttonStyle(.miagoSecondary)
                    .accessibilityIdentifier("scan.finish")
            }
            Text("Measured on this iPhone. No picture or video is saved.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
        }
        .miagoCard()
    }

    private func row(_ part: BodyScanPart, value: Double) -> some View {
        HStack(spacing: Space.s12) {
            Image(systemName: value >= 1 ? "checkmark.circle.fill" : "circle.dotted")
                .foregroundStyle(value >= 1 ? tone.foreground : Color.mTextTertiary)
                .frame(width: 24)
                .accessibilityHidden(true)
            Text(BodyScanText.part(part))
                .font(.mBody)
                .foregroundStyle(.mTextPrimary)
        }
        .accessibilityElement(children: .combine)
        .accessibilityValue(value >= 1 ? Text("Done") : Text(value, format: .percent.precision(.fractionLength(0))))
    }

    private func message(_ title: LocalizedStringKey, _ text: LocalizedStringKey, icon: String) -> some View {
        BannerView(title, message: text, tone: .caution, icon: icon)
            .accessibilityElement(children: .combine)
            .accessibilityIdentifier("scan.message")
    }

    private func retry(_ title: LocalizedStringKey, _ text: LocalizedStringKey) -> some View {
        VStack(spacing: Space.s12) {
            message(title, text, icon: "exclamationmark.triangle.fill")
            Button("Scan again") { controller.start() }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("scan.again")
        }
    }

    private func finished(_ scan: BodyScan) -> some View {
        VStack(alignment: .leading, spacing: Space.s16) {
            Text("Body shape measured")
                .font(.mTitle3)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
                .accessibilityIdentifier("scan.result")
            BodyScanSummary(scan: scan)
            Button("Use this body shape") {
                onFinish(scan)
                dismiss()
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("scan.use")
            Button("Scan again") { controller.start() }
                .buttonStyle(.miagoSecondary)
                .accessibilityIdentifier("scan.again")
        }
        .miagoCard()
    }
}

struct BodyScanSummary: View {
    let scan: BodyScan

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            line("Neck to tail", scan.backLength)
            line("Front leg", scan.legLength)
            line("Body, top to bottom", scan.bodyDepth)
            Text("Approximate, with the coat included. They only shape the 3D pet and are not used for health.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
                .padding(.top, Space.s4)
        }
    }

    private func line(_ title: LocalizedStringKey, _ metres: Float) -> some View {
        ViewThatFits(in: .horizontal) {
            HStack {
                Text(title).foregroundStyle(.mTextSecondary)
                Spacer(minLength: Space.s12)
                Text(verbatim: BodyScanText.length(metres)).foregroundStyle(.mTextPrimary)
            }
            VStack(alignment: .leading) {
                Text(title).foregroundStyle(.mTextSecondary)
                Text(verbatim: BodyScanText.length(metres)).foregroundStyle(.mTextPrimary)
            }
        }
        .font(.mBody)
        .accessibilityElement(children: .combine)
    }
}

enum BodyScanText {
    static func title(_ hint: BodyScanHint, pet: Pet) -> String {
        let name = pet.displayName
        return switch hint {
        case .findPet: String(localized: "Point the camera at \(name)")
        case .tooDark: String(localized: "It is too dark here")
        case .moveCloser: String(localized: "Move a little closer")
        case .stepBack: String(localized: "Step back a little")
        case .showWholePet: String(localized: "Fit all of \(name) in the picture")
        case .standUp: String(localized: "Wait until \(name) stands")
        case .walkAround: String(localized: "Walk slowly around \(name)")
        case .showLegs: String(localized: "Lower the phone to see the legs")
        case .showFace: String(localized: "Now show \(name)’s face")
        case .keepGoing: String(localized: "Good, keep going")
        case .done: String(localized: "All measured")
        }
    }

    static func advice(_ hint: BodyScanHint) -> LocalizedStringKey {
        switch hint {
        case .findPet: "Hold the phone at your pet’s height, one to two metres away."
        case .tooDark: "Turn on a light. The scanner sees in the dark, but Miago also needs to recognise your pet."
        case .moveCloser: "One to two metres away works best."
        case .stepBack: "One to two metres away works best."
        case .showWholePet: "From the nose to the tail, with the paws on the floor."
        case .standUp: "The body can only be measured while your pet stands. A treat held up often helps."
        case .walkAround: "Your pet may move. Keep the whole body in view."
        case .showLegs: "Kneel down, so the front paws and elbows are in view."
        case .showFace: "The face shows how large the head is next to the body."
        case .keepGoing: "Your pet may move. Keep the whole body in view."
        case .done: "You can put the phone down."
        }
    }

    static func part(_ part: BodyScanPart) -> LocalizedStringKey {
        switch part {
        case .back: "Length of the back"
        case .legs: "Length of the legs"
        case .girth: "Fullness of the body"
        case .face: "Size of the head"
        }
    }

    static func length(_ metres: Float, locale: Locale = .current) -> String {
        let usesInches = locale.measurementSystem == .us
        let value = Measurement(value: Double(metres), unit: UnitLength.meters).converted(to: usesInches ? .inches : .centimeters)
        return value.formatted(.measurement(width: .abbreviated, usage: .asProvided, numberFormatStyle: .number.precision(.fractionLength(0))).locale(locale))
    }
}

#if !targetEnvironment(simulator)
private struct CameraFeed: UIViewRepresentable {
    let source: LidarBodySource

    func makeUIView(context: Context) -> ARView {
        let view = ARView(frame: .zero, cameraMode: .ar, automaticallyConfigureSession: false)
        view.session = source.session
        view.renderOptions = [.disableMotionBlur, .disableDepthOfField, .disablePersonOcclusion, .disableGroundingShadows, .disableFaceMesh, .disableHDR]
        return view
    }

    func updateUIView(_ view: ARView, context: Context) {}
}
#endif
