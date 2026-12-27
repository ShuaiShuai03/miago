import MiagoKit
import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct AddDocumentSheet: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var title = ""
    @State private var date = Date.now
    @State private var image: Data?
    @State private var pickerItem: PhotosPickerItem?
    @State private var isLoading = false
    @State private var photoFailed = false
    @State private var showsCamera = false

    private var trimmedTitle: String { title.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var pet: Pet? { CurrentPet.resolve(pets, settings: settings) }

    var body: some View {
        SheetScaffold(
            title: "Add a document",
            confirmTitle: "Save",
            confirmDisabled: trimmedTitle.isEmpty || image == nil || isLoading || pet == nil,
            onConfirm: save
        ) {
            if image != nil || isLoading {
                PhotoView(data: image, placeholderSymbol: "doc.text.fill")
                    .frame(maxWidth: .infinity)
                    .frame(height: 180)
                    .clipShape(RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
                    .overlay {
                        if isLoading { ProgressView() }
                    }
                    .accessibilityLabel(Text("Chosen photo"))
                    .accessibilityIdentifier("addDocument.preview")
            }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s12) { photoButtons }
                VStack(spacing: Space.s8) { photoButtons }
            }
            if photoFailed {
                BannerView(
                    "Couldn’t use that photo",
                    message: "Nothing was saved. Try a different one.",
                    tone: .urgent,
                    icon: "exclamationmark.circle.fill"
                )
            }
            MiagoField(label: "Title") {
                TextField("Vaccination booklet", text: $title)
                    .textInputAutocapitalization(.sentences)
                    .submitLabel(.done)
                    .accessibilityIdentifier("addDocument.title")
            }
            DateEntryRow(date: $date, components: .date, identifier: "addDocument.date")
            WhyLine(text: String(localized: "Photos stay on this iPhone, and in your private iCloud if sync is on."))
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            load(item)
        }
        .fullScreenCover(isPresented: $showsCamera) {
            CameraPicker { captured in
                showsCamera = false
                guard let captured else { return }
                use(PhotoCodec.prepared(captured))
            }
            .ignoresSafeArea()
        }
    }

    @ViewBuilder private var photoButtons: some View {
        let hasPhoto = image != nil
        PhotosPicker(selection: $pickerItem, matching: .images) {
            if hasPhoto {
                Label("Change photo", systemImage: "photo.on.rectangle")
            } else {
                Label("Choose photo", systemImage: "photo.on.rectangle")
            }
        }
        .buttonStyle(.miagoTonal)
        .accessibilityIdentifier("addDocument.choose")
        if UIImagePickerController.isSourceTypeAvailable(.camera) {
            Button {
                showsCamera = true
            } label: {
                Label("Take photo", systemImage: "camera.fill")
            }
            .buttonStyle(.miagoTonal)
            .accessibilityIdentifier("addDocument.camera")
        }
    }

    private func load(_ item: PhotosPickerItem) {
        isLoading = true
        photoFailed = false
        Task {
            let data = try? await item.loadTransferable(type: Data.self)
            use(data.flatMap { UIImage(data: $0) }.flatMap { PhotoCodec.prepared($0) })
            isLoading = false
        }
    }

    private func use(_ prepared: Data?) {
        if let prepared {
            image = prepared
            photoFailed = false
        } else {
            photoFailed = true
        }
    }

    private func save() {
        guard let pet, let image else { return }
        let document = PetDocument(date: date, title: trimmedTitle, image: image)
        document.pet = pet
        context.insert(document)
        CareActions.saved(context)
        dismiss()
    }
}

private struct CameraPicker: UIViewControllerRepresentable {
    let onFinish: (UIImage?) -> Void

    func makeCoordinator() -> Coordinator {
        Coordinator(onFinish: onFinish)
    }

    func makeUIViewController(context: Context) -> UIImagePickerController {
        let picker = UIImagePickerController()
        picker.sourceType = .camera
        picker.delegate = context.coordinator
        return picker
    }

    func updateUIViewController(_ controller: UIImagePickerController, context: Context) {}

    final class Coordinator: NSObject, UIImagePickerControllerDelegate, UINavigationControllerDelegate {
        let onFinish: (UIImage?) -> Void

        init(onFinish: @escaping (UIImage?) -> Void) {
            self.onFinish = onFinish
        }

        func imagePickerController(_ picker: UIImagePickerController, didFinishPickingMediaWithInfo info: [UIImagePickerController.InfoKey: Any]) {
            onFinish(info[.originalImage] as? UIImage)
        }

        func imagePickerControllerDidCancel(_ picker: UIImagePickerController) {
            onFinish(nil)
        }
    }
}
