import SwiftUI
import UIKit

struct AddPhotoStep: View {
    let skipTitle: LocalizedStringKey
    let onPhoto: (UIImage) -> Void
    let onSkip: () -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var camera = CameraAccess.current
    @State private var source: PhotoSource?
    @State private var isLoading = false
    @State private var loadFailed = false

    var body: some View {
        OnboardingStepLayout {
            if camera == .denied {
                deniedContent
            } else {
                standardContent
            }
        } aside: {
            if camera == .denied {
                deniedGuidance
            } else {
                standardGuidance
            }
            if loadFailed {
                BannerView(
                    "That photo couldn’t be opened",
                    message: "Nothing was changed. Try a different photo.",
                    tone: .urgent,
                    icon: "exclamationmark.circle.fill"
                )
            }
        } actions: {
            actions
        }
        .photoIntake(source: $source, isLoading: $isLoading) { image in
            loadFailed = false
            onPhoto(image)
        } onFailure: {
            loadFailed = true
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { camera = CameraAccess.current }
        }
    }

    @ViewBuilder private var standardContent: some View {
        StepHeader(
            title: Text("Start with a photo"),
            message: Text("Miago suggests a breed from the photo. You can always correct it.")
        )
        PhotoPlaceholder(
            icon: "camera.viewfinder",
            caption: Text("Whole body and face, in good light"),
            isLoading: isLoading
        )
    }

    @ViewBuilder private var standardGuidance: some View {
        GuidanceCard {
            GuidanceRow(
                icon: "sun.max.fill",
                title: Text("Use daylight"),
                detail: Text("Coat colour and markings matter.")
            )
            GuidanceRow(
                icon: "viewfinder",
                title: Text("One pet, filling the frame"),
                detail: Text("Side-on or facing you both work.")
            )
        }
        BannerView(
            "Photos are analysed on this iPhone",
            message: "They are not uploaded or shared.",
            icon: "lock.shield.fill"
        )
    }

    @ViewBuilder private var deniedContent: some View {
        StepHeader(
            title: Text("Camera access is off"),
            message: Text("Miago can’t open the camera until it’s allowed in Settings. You can still pick a photo or skip this step.")
        )
        PhotoPlaceholder(
            icon: "camera.fill",
            caption: Text("Camera not available"),
            isLoading: isLoading
        )
    }

    private var deniedGuidance: some View {
        BannerView(
            "Settings › Miago › Camera",
            message: "Turn it on, then come back.",
            icon: "gearshape.fill"
        )
    }

    @ViewBuilder private var actions: some View {
        if camera == .denied {
            Button {
                if let url = AppSettingsLink.url { openURL(url) }
            } label: {
                Label("Open Settings", systemImage: "gearshape.fill")
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("onboarding.openCameraSettings")
        } else if camera.canOfferCamera {
            Button {
                takePhoto()
            } label: {
                Label("Take a photo", systemImage: "camera.fill")
            }
            .buttonStyle(.miagoPrimary)
            .disabled(isLoading)
            .accessibilityIdentifier("onboarding.takePhoto")
        }
        Button {
            source = .library
        } label: {
            Label("Choose from library", systemImage: "photo.on.rectangle")
        }
        .buttonStyle(.miago(camera == .unavailable ? .primary : .secondary))
        .disabled(isLoading)
        .accessibilityIdentifier("onboarding.chooseLibrary")
        Button(skipTitle, action: onSkip)
            .buttonStyle(.miagoPlain)
            .accessibilityIdentifier("onboarding.skipPhoto")
    }

    private func takePhoto() {
        switch camera {
        case .ready:
            source = .camera
        case .needsRequest:
            Task {
                camera = await CameraAccess.request()
                if camera == .ready { source = .camera }
            }
        case .denied, .unavailable:
            break
        }
    }
}
