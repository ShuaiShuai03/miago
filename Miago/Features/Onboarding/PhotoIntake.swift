import AVFoundation
import PhotosUI
import SwiftUI
import UIKit

enum CameraAccess: Equatable, Sendable {
    case unavailable
    case needsRequest
    case ready
    case denied

    static var current: CameraAccess {
        if let forced = OnboardingDebug.cameraAccess { return forced }
        guard hasCamera else { return .unavailable }
        switch AVCaptureDevice.authorizationStatus(for: .video) {
        case .authorized: return .ready
        case .notDetermined: return .needsRequest
        default: return .denied
        }
    }

    static var hasCamera: Bool {
        UIImagePickerController.isSourceTypeAvailable(.camera)
    }

    static func request() async -> CameraAccess {
        guard hasCamera else { return current }
        _ = await AVCaptureDevice.requestAccess(for: .video)
        return current
    }

    var canOfferCamera: Bool {
        self == .ready || self == .needsRequest
    }
}

enum PhotoSource: Equatable, Sendable {
    case camera
    case library
}

nonisolated enum PhotoLoading {
    @concurrent
    static func image(from data: Data?, maxDimension: CGFloat = 1600) async -> UIImage? {
        guard let data, let image = UIImage(data: data) else { return nil }
        return await normalised(image, maxDimension: maxDimension)
    }

    @concurrent
    static func normalised(_ image: UIImage, maxDimension: CGFloat = 1600) async -> UIImage? {
        let width = image.size.width * image.scale
        let height = image.size.height * image.scale
        let longest = max(width, height)
        guard longest > 0 else { return nil }
        let ratio = min(1, maxDimension / longest)
        let size = CGSize(width: (width * ratio).rounded(), height: (height * ratio).rounded())
        let format = UIGraphicsImageRendererFormat()
        format.scale = 1
        format.opaque = true
        return UIGraphicsImageRenderer(size: size, format: format).image { _ in
            image.draw(in: CGRect(origin: .zero, size: size))
        }
    }
}

struct CameraCapture: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let controller = UIImagePickerController()
        controller.sourceType = .camera
        controller.cameraCaptureMode = .photo
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        private let onFinish: (UIImage?) -> Void

        init(onFinish: @escaping (UIImage?) -> Void) {
            self.onFinish = onFinish
        }

        func imagePickerController(
            _ picker: UIImagePickerController,
            didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]
        ) {
            onFinish(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}

struct PhotoIntake: ViewModifier {
    @Binding var source: PhotoSource?
    @Binding var isLoading: Bool
    let onImage: (UIImage) -> Void
    let onFailure: () -> Void
    @State private var item: PhotosPickerItem?

    func body(content: Content) -> some View {
        content
            .photosPicker(isPresented: libraryIsPresented, selection: $item, matching: .images)
            .fullScreenCover(isPresented: cameraIsPresented) {
                CameraCapture { image in
                    source = nil
                    if let image { prepare(image) }
                }
                .ignoresSafeArea()
            }
            .onChange(of: source) { _, newSource in
                guard newSource == .library, let stub = OnboardingDebug.stubPhoto else { return }
                source = nil
                onImage(stub)
            }
            .onChange(of: item) { _, newItem in
                guard let newItem else { return }
                item = nil
                load(newItem)
            }
    }

    private var libraryIsPresented: Binding<Bool> {
        Binding(
            get: { source == .library && OnboardingDebug.stubPhoto == nil },
            set: { isPresented in
                if !isPresented, source == .library { source = nil }
            }
        )
    }

    private var cameraIsPresented: Binding<Bool> {
        Binding(
            get: { source == .camera && CameraAccess.hasCamera },
            set: { isPresented in
                if !isPresented, source == .camera { source = nil }
            }
        )
    }

    private func load(_ item: PhotosPickerItem) {
        isLoading = true
        Task {
            let data = try? await item.loadTransferable(type: Data.self)
            let image = await PhotoLoading.image(from: data)
            isLoading = false
            if let image {
                onImage(image)
            } else {
                onFailure()
            }
        }
    }

    private func prepare(_ image: UIImage) {
        isLoading = true
        Task {
            let prepared = await PhotoLoading.normalised(image)
            isLoading = false
            if let prepared {
                onImage(prepared)
            } else {
                onFailure()
            }
        }
    }
}

extension View {
    func photoIntake(
        source: Binding<PhotoSource?>,
        isLoading: Binding<Bool>,
        onImage: @escaping (UIImage) -> Void,
        onFailure: @escaping () -> Void
    ) -> some View {
        modifier(PhotoIntake(source: source, isLoading: isLoading, onImage: onImage, onFailure: onFailure))
    }
}
