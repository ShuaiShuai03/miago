import MiagoKit
import PhotosUI
import SwiftData
import SwiftUI
import UIKit

struct LogNoteSheet: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @State private var date = Date.now
    @State private var pickerItem: PhotosPickerItem?
    @State private var photo: Data?
    @State private var isLoadingPhoto = false
    @State private var photoFailed = false
    @State private var addToStory = true

    var body: some View {
        if let pet = CurrentPet.resolve(pets, settings: settings) {
            SheetScaffold(title: "Note or photo", confirmTitle: "Save", confirmDisabled: !canSave, onConfirm: { save(for: pet) }) {
                form(for: pet)
            }
            .onChange(of: pickerItem) { _, item in
                Task { await loadPhoto(item) }
            }
        } else {
            SheetScaffold(title: "Note or photo") {
                EmptyStateView(title: "No pet yet", message: "Add a pet to start logging.")
            }
        }
    }

    private var trimmedText: String {
        text.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var canSave: Bool {
        !isLoadingPhoto && (!trimmedText.isEmpty || photo != nil)
    }

    static func split(_ note: String) -> (title: String, detail: String) {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let lineBreak = trimmed.firstIndex(where: \.isNewline) else { return (trimmed, "") }
        let title = trimmed[..<lineBreak].trimmingCharacters(in: .whitespacesAndNewlines)
        let detail = trimmed[lineBreak...].trimmingCharacters(in: .whitespacesAndNewlines)
        return (title, detail)
    }

    @ViewBuilder
    private func form(for pet: Pet) -> some View {
        MiagoField(label: "Note") {
            TextField("What happened today?", text: $text, axis: .vertical)
                .lineLimit(3...8)
                .padding(.vertical, Space.s12)
                .accessibilityIdentifier("logNote.text")
        }
        photoSection
        MiagoField(label: "When") {
            DatePicker(selection: $date, in: ...Date.now, displayedComponents: [.date, .hourAndMinute]) {
                Text("Date and time")
            }
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Space.s4)
            .accessibilityIdentifier("logNote.date")
        }
        RowGroup {
            ToggleRow(
                icon: "book.pages.fill",
                title: pet.name.isEmpty ? Text("Also add to the diary") : Text("Also add to \(pet.name)’s diary"),
                subtitle: Text("Shows in the diary as well as the health log"),
                isOn: $addToStory
            )
            .accessibilityIdentifier("logNote.addToStory")
        }
    }

    @ViewBuilder
    private var photoSection: some View {
        if let photo {
            PhotoView(data: photo)
                .frame(maxWidth: .infinity)
                .frame(height: 200)
                .clipShape(RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
                .overlay(alignment: .topTrailing) {
                    Button {
                        self.photo = nil
                        pickerItem = nil
                    } label: {
                        Image(systemName: "xmark")
                            .font(.footnote.weight(.bold))
                            .foregroundStyle(.mTextPrimary)
                            .frame(width: 32, height: 32)
                            .background(.mCard, in: Circle())
                            .frame(width: 44, height: 44)
                            .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel(Text("Remove photo"))
                    .accessibilityIdentifier("logNote.removePhoto")
                }
                .accessibilityLabel(Text("Chosen photo"))
        } else {
            PhotosPicker(selection: $pickerItem, matching: .images) {
                HStack(spacing: Space.s8) {
                    if isLoadingPhoto {
                        ProgressView().tint(.mAccent)
                    } else {
                        Image(systemName: "photo.on.rectangle")
                            .accessibilityHidden(true)
                    }
                    Text("Add a photo")
                }
            }
            .buttonStyle(.miagoTonal)
            .disabled(isLoadingPhoto)
            .accessibilityIdentifier("logNote.addPhoto")
            if photoFailed {
                BannerView("Couldn’t load that photo", message: "Nothing was lost. Try another photo.", tone: .caution, icon: "exclamationmark.triangle.fill")
            }
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem?) async {
        guard let item else { return }
        isLoadingPhoto = true
        photoFailed = false
        defer { isLoadingPhoto = false }
        guard let data = try? await item.loadTransferable(type: Data.self),
              let image = UIImage(data: data),
              let prepared = PhotoCodec.prepared(image) else {
            photoFailed = true
            return
        }
        photo = prepared
    }

    private func save(for pet: Pet) {
        guard canSave else { return }
        let when = min(date, .now)
        let parts = Self.split(text)
        let event = HealthEvent(date: when, kind: .note, title: parts.title, detail: parts.detail)
        event.photo = photo
        event.pet = pet
        context.insert(event)
        if addToStory {
            JourneyActions.saveMemory(nil, for: pet, caption: trimmedText, date: when, photo: photo, isMilestone: false, isLetter: false, in: context)
        }
        CareActions.saved(context)
        dismiss()
    }
}
