import MiagoKit
import PhotosUI
import SwiftData
import SwiftUI

struct AddMemorySheet: View {
    let isLetter: Bool
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        if let pet = CurrentPet.resolve(pets, settings: settings) {
            NewMemoryFlow(pet: pet, isLetter: isLetter) {
                dismiss()
            }
        } else {
            SheetScaffold(title: "New memory") {
                EmptyStateView(title: "No pet yet", message: "Add a pet first, then their story can start here.")
            }
        }
    }
}

private struct NewMemoryFlow: View {
    let pet: Pet
    let isLetter: Bool
    let onDone: () -> Void
    @State private var saved: Memory?

    var body: some View {
        if let saved, let look = StageLook(pet.figure), !saved.isDeleted {
            DiaryReactionView(pet: pet, look: look, memory: saved, onDone: onDone)
        } else {
            MemoryForm(pet: pet, existing: nil, isLetter: isLetter) { memory in
                if !isLetter, pet.figure?.coat != nil { saved = memory } else { onDone() }
            }
        }
    }
}

struct MemoryForm: View {
    let pet: Pet
    let existing: Memory?
    let isLetter: Bool
    var onDone: (Memory) -> Void
    @Environment(\.modelContext) private var context
    @Environment(\.scenePhase) private var scenePhase
    @Environment(AppSettings.self) private var settings
    @Environment(ModelService.self) private var model
    @State private var draft: DraftState = .idle
    @State private var caption: String
    @State private var date: Date
    @State private var photo: Data?
    @State private var isMilestone: Bool
    @State private var pickerItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    @State private var photoFailed = false
    @State private var dictation = DictationController()
    @State private var prompt: DiaryPrompt?
    @FocusState private var letterFocused: Bool
    @FocusState private var captionFocused: Bool
    @ScaledMetric(relativeTo: .body) private var photoHeight: CGFloat = 180

    init(pet: Pet, existing: Memory?, isLetter: Bool, onDone: @escaping (Memory) -> Void) {
        self.pet = pet
        self.existing = existing
        self.isLetter = isLetter
        self.onDone = onDone
        _caption = State(initialValue: existing?.caption ?? "")
        _date = State(initialValue: existing?.date ?? .now)
        _photo = State(initialValue: existing?.photo)
        _isMilestone = State(initialValue: existing?.isMilestone ?? false)
        _prompt = State(initialValue: existing == nil && !isLetter ? pet.diaryPrompt() : nil)
    }

    private var trimmed: String { caption.trimmingCharacters(in: .whitespacesAndNewlines) }

    private var canSave: Bool {
        guard !isLoadingPhoto else { return false }
        return isLetter ? !trimmed.isEmpty : (photo != nil || !trimmed.isEmpty)
    }

    private var title: LocalizedStringKey {
        if isLetter { return existing == nil ? "A note" : "Edit note" }
        return existing == nil ? "Diary" : "Edit diary page"
    }

    var body: some View {
        SheetScaffold(title: title, confirmTitle: "Save", confirmDisabled: !canSave, onConfirm: save) {
            if isLetter {
                letter
            } else {
                memory
            }
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            loadPhoto(item)
        }
        .onChange(of: scenePhase) { _, phase in
            if phase == .background { Task { await dictation.finish() } }
        }
        .onDisappear { dictation.cancel() }
    }

    @ViewBuilder private var letter: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            Text("Write a note to \(pet.displayName)")
                .font(.mTitle3)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            Text("Say whatever you would like to say. Take your time.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
        }
        TextEditor(text: $caption)
            .font(.mBody)
            .focused($letterFocused)
            .scrollContentBackground(.hidden)
            .padding(Space.s12)
            .frame(minHeight: 260)
            .background(.mCard, in: RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: Radius.r16, style: .continuous)
                    .strokeBorder(Tone.memorial.foreground.opacity(0.35), lineWidth: 1)
            }
            .accessibilityLabel(Text("Your note"))
            .accessibilityIdentifier("memory.letter")
        dateRow(tone: .memorial)
        HStack(alignment: .firstTextBaseline, spacing: Space.s4) {
            Image(systemName: "heart.fill")
                .font(.caption2)
                .accessibilityHidden(true)
            Text("This note is only for you. It is kept with \(pet.displayName)’s story.")
                .font(.mCaption)
        }
        .foregroundStyle(Tone.memorial.foreground)
    }

    @ViewBuilder private var memory: some View {
        if let prompt {
            DiaryPromptCard(invitation: DiaryPromptText.invitation(prompt, pet: pet), tone: pet.diaryTone, showsOpenings: trimmed.isEmpty && !dictation.isBusy) { opening in
                caption = opening
                captionFocused = true
            }
        }
        DiaryTextField(text: $caption, isFocused: $captionFocused, dictation: dictation, tone: pet.diaryTone)
        if model.isReady {
            DraftCaptionRow(state: draft, modelName: model.modelName, action: draftCaption)
        }
        photoArea
        if photoFailed {
            BannerView(
                "Couldn’t use that photo",
                message: "Nothing was changed. Try a different one.",
                tone: .neutral,
                icon: "exclamationmark.circle.fill"
            )
        }
        VStack(spacing: 0) {
            datePicker(tone: .accent)
            Divider().overlay(Color.mBorder).padding(.leading, Space.s16)
            ToggleRow(icon: "star.fill", title: Text("Mark as a milestone"), isOn: $isMilestone)
                .accessibilityIdentifier("memory.milestone")
        }
        .miagoSurface(radius: Radius.r20)
    }

    private func draftCaption() {
        guard !draft.isWorking else { return }
        draft = .working
        let calendar = Calendar.current
        let day = date
        var record = [VetSummary.identity(pet: pet, now: day, settings: settings)]
        let sameDay = HealthLog.entries(for: pet, unit: settings.weightUnit).filter { calendar.isDate($0.date, inSameDayAs: day) }
        record += sameDay.prefix(8).map { $0.detail.isEmpty ? $0.title : "\($0.title), \($0.detail)" }
        if let stage = pet.lifeStageLabel(now: day) { record.append(stage) }
        let task = ModelTask.draftCaption(petName: pet.name, day: Fmt.fullDay(day), record: record)
        Task {
            switch await model.run(task) {
            case .success(let text):
                if !text.isEmpty { caption = text.text }
                draft = .drafted(text)
            case .failure(let failure):
                draft = .failed(failure)
            }
        }
    }

    private func dateRow(tone: Tone) -> some View {
        datePicker(tone: tone)
            .miagoSurface(radius: Radius.r20)
    }

    private func datePicker(tone: Tone) -> some View {
        DatePicker(selection: $date, in: ...Date.now, displayedComponents: .date) {
            HStack(spacing: Space.s12) {
                IconTile(systemName: "calendar", tone: tone, size: 34)
                Text("Date")
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
            }
        }
        .tint(tone.foreground)
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
        .accessibilityIdentifier("memory.date")
    }

    @ViewBuilder private var photoArea: some View {
        if photo != nil {
            VStack(spacing: Space.s4) {
                Color.clear
                    .frame(height: photoHeight)
                    .frame(maxWidth: .infinity)
                    .overlay { PhotoView(data: photo) }
                    .clipShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
                    .overlay {
                        if isLoadingPhoto { ProgressView() }
                    }
                    .accessibilityLabel(Text("Chosen photo"))
                HStack(spacing: Space.s8) {
                    PhotosPicker("Change photo", selection: $pickerItem, matching: .images)
                        .buttonStyle(.miago(.plain, fullWidth: false))
                        .accessibilityIdentifier("memory.changePhoto")
                    Button("Remove photo") {
                        photo = nil
                        pickerItem = nil
                    }
                    .buttonStyle(.miago(.plain, fullWidth: false))
                    .accessibilityIdentifier("memory.removePhoto")
                }
            }
        } else {
            let label = AddPhotoLabel(isLoading: isLoadingPhoto, height: photoHeight)
            PhotosPicker(selection: $pickerItem, matching: .images) {
                label
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("memory.addPhoto")
        }
    }

    private func loadPhoto(_ item: PhotosPickerItem) {
        isLoadingPhoto = true
        photoFailed = false
        Task {
            let data = try? await item.loadTransferable(type: Data.self)
            let prepared = data.flatMap { UIImage(data: $0) }.flatMap { PhotoCodec.prepared($0) }
            if let prepared {
                photo = prepared
            } else {
                photoFailed = true
            }
            isLoadingPhoto = false
        }
    }

    private func save() {
        Task {
            await dictation.finish()
            store()
        }
    }

    private func store() {
        guard canSave else { return }
        let memory = JourneyActions.saveMemory(
            existing,
            for: pet,
            caption: caption,
            date: date,
            photo: isLetter ? nil : photo,
            isMilestone: isLetter ? false : isMilestone,
            isLetter: isLetter,
            promptID: prompt?.id,
            in: context
        )
        onDone(memory)
    }
}

private struct AddPhotoLabel: View {
    let isLoading: Bool
    let height: CGFloat

    var body: some View {
        VStack(spacing: Space.s8) {
            if isLoading {
                ProgressView()
            } else {
                Image(systemName: "photo.badge.plus")
                    .font(.title2)
                    .accessibilityHidden(true)
            }
            Text("Add a photo")
                .font(.mSubheadline)
        }
        .foregroundStyle(.mTextSecondary)
        .frame(maxWidth: .infinity)
        .frame(height: height)
        .background(.mSunken, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .overlay {
            RoundedRectangle(cornerRadius: Radius.r20, style: .continuous)
                .strokeBorder(.mBorderStrong, style: StrokeStyle(lineWidth: 1, dash: [5, 4]))
        }
        .contentShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
    }
}
