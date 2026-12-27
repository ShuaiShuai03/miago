import MiagoKit
import PhotosUI
import SwiftData
import SwiftUI

struct ProfileIdentitySheet: View {
    @Bindable var pet: Pet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var name: String
    @State private var photo: Data?
    @State private var pickerItem: PhotosPickerItem?
    @State private var isLoadingPhoto = false
    @State private var photoFailed = false

    init(pet: Pet) {
        self.pet = pet
        _name = State(initialValue: pet.name)
        _photo = State(initialValue: pet.photo)
    }

    private var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var body: some View {
        SheetScaffold(title: "Name and photo", confirmTitle: "Save", confirmDisabled: trimmedName.isEmpty || isLoadingPhoto, onConfirm: save) {
            VStack(spacing: Space.s8) {
                PhotoView(data: photo, placeholderSymbol: pet.species.symbol)
                    .frame(width: 112, height: 112)
                    .clipShape(Circle())
                    .overlay {
                        Circle().strokeBorder(.mCard, lineWidth: 4)
                    }
                    .overlay {
                        if isLoadingPhoto {
                            ProgressView()
                        }
                    }
                    .miagoCardShadow()
                    .accessibilityHidden(true)
                PhotosPicker(photo == nil ? "Choose photo" : "Change photo", selection: $pickerItem, matching: .images)
                .buttonStyle(.miago(.plain, fullWidth: false))
                .accessibilityIdentifier("profile.edit.photo")
                if photo != nil {
                    Button("Remove photo") {
                        photo = nil
                        pickerItem = nil
                    }
                    .buttonStyle(.miago(.plain, fullWidth: false))
                    .accessibilityIdentifier("profile.edit.removePhoto")
                }
            }
            .frame(maxWidth: .infinity)
            if photoFailed {
                BannerView(
                    "Couldn't use that photo",
                    message: "Your current photo is unchanged. Try a different one.",
                    tone: .urgent,
                    icon: "exclamationmark.circle.fill"
                )
            }
            MiagoField(label: "Name", error: trimmedName.isEmpty ? "Enter a name." : nil) {
                TextField("Name", text: $name)
                    .textInputAutocapitalization(.words)
                    .submitLabel(.done)
                    .accessibilityIdentifier("profile.edit.name")
            }
            WhyLine(text: String(localized: "Photos stay on this iPhone, and in your private iCloud if sync is on."))
        }
        .onChange(of: pickerItem) { _, item in
            guard let item else { return }
            loadPhoto(item)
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
        pet.name = trimmedName
        pet.photo = photo
        try? context.save()
        dismiss()
    }
}

struct ProfileBirthdaySheet: View {
    @Bindable var pet: Pet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var date: Date
    @State private var isEstimated: Bool

    init(pet: Pet) {
        self.pet = pet
        _date = State(initialValue: pet.birthDate ?? .now)
        _isEstimated = State(initialValue: pet.birthDateIsEstimated)
    }

    var body: some View {
        SheetScaffold(title: "Birthday", confirmTitle: "Save", onConfirm: save) {
            DatePicker(selection: $date, in: ...Date.now, displayedComponents: .date) {
                Text("Birthday")
            }
            .datePickerStyle(.graphical)
            .tint(.mAccent)
            .miagoCard(padding: Space.s8)
            .accessibilityIdentifier("profile.birthday.picker")
            RowGroup {
                ToggleRow(
                    title: Text("This is an estimate"),
                    subtitle: Text("Use this when you only know roughly how old they are."),
                    isOn: $isEstimated
                )
                .accessibilityIdentifier("profile.birthday.estimated")
            }
            WhyLine(text: String(localized: "Age sets the life stage, and the vaccine and check-up timing that goes with it."))
            if pet.birthDate != nil {
                Button("Remove birthday") {
                    pet.birthDate = nil
                    pet.birthDateIsEstimated = false
                    finish()
                }
                .buttonStyle(.miagoPlain)
                .accessibilityIdentifier("profile.birthday.remove")
            }
        }
    }

    private func save() {
        pet.birthDate = Calendar.current.startOfDay(for: date)
        pet.birthDateIsEstimated = isEstimated
        finish()
    }

    private func finish() {
        try? context.save()
        SettingsSignal.postNotificationSettingsChanged()
        dismiss()
    }
}

struct ProfileSexSheet: View {
    @Bindable var pet: Pet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var sex: Sex
    @State private var isNeutered: Bool

    init(pet: Pet) {
        self.pet = pet
        _sex = State(initialValue: pet.sex)
        _isNeutered = State(initialValue: pet.isNeutered)
    }

    var body: some View {
        SheetScaffold(title: "Sex", confirmTitle: "Save", onConfirm: save) {
            Picker(selection: $sex) {
                ForEach([Sex.male, Sex.female, Sex.unknown], id: \.self) { option in
                    Text(verbatim: option.label).tag(option)
                }
            } label: {
                Text("Sex")
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("profile.sex.picker")
            RowGroup {
                ToggleRow(title: Text("Neutered"), subtitle: Text("Spayed or castrated"), isOn: $isNeutered)
                    .accessibilityIdentifier("profile.sex.neutered")
            }
            WhyLine(text: String(localized: "Sex and neutering change the calorie estimate used for food and treats."))
        }
    }

    private func save() {
        pet.sex = sex
        pet.isNeutered = isNeutered
        try? context.save()
        dismiss()
    }
}

struct ProfileTextSheet: View {
    let title: LocalizedStringKey
    let label: LocalizedStringKey
    let footnote: LocalizedStringKey
    let keyboard: UIKeyboardType
    let identifier: String
    let onSave: (String) -> Void
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var text: String
    @FocusState private var isFocused: Bool

    init(
        title: LocalizedStringKey,
        label: LocalizedStringKey,
        footnote: LocalizedStringKey,
        keyboard: UIKeyboardType,
        identifier: String,
        text: String,
        onSave: @escaping (String) -> Void
    ) {
        self.title = title
        self.label = label
        self.footnote = footnote
        self.keyboard = keyboard
        self.identifier = identifier
        self.onSave = onSave
        _text = State(initialValue: text)
    }

    var body: some View {
        SheetScaffold(title: title, confirmTitle: "Save", onConfirm: save) {
            MiagoField(label: label) {
                TextField(label, text: $text)
                    .keyboardType(keyboard)
                    .autocorrectionDisabled()
                    .textInputAutocapitalization(.never)
                    .submitLabel(.done)
                    .focused($isFocused)
                    .onSubmit(save)
                    .accessibilityIdentifier(identifier)
            }
            Text(footnote)
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
                .padding(.horizontal, Space.s4)
        }
        .onAppear { isFocused = true }
    }

    private func save() {
        onSave(text.trimmingCharacters(in: .whitespacesAndNewlines))
        try? context.save()
        dismiss()
    }
}

struct ProfileVetSheet: View {
    @Bindable var pet: Pet
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var name: String
    @State private var clinic: String
    @State private var phone: String

    init(pet: Pet) {
        self.pet = pet
        _name = State(initialValue: pet.vetName)
        _clinic = State(initialValue: pet.vetClinic)
        _phone = State(initialValue: pet.vetPhone)
    }

    var body: some View {
        SheetScaffold(title: "Vet", confirmTitle: "Save", onConfirm: save) {
            MiagoField(label: "Vet's name") {
                TextField("Vet's name", text: $name)
                    .textContentType(.name)
                    .textInputAutocapitalization(.words)
                    .accessibilityIdentifier("profile.vet.name")
            }
            MiagoField(label: "Clinic") {
                TextField("Clinic", text: $clinic)
                    .textContentType(.organizationName)
                    .textInputAutocapitalization(.words)
                    .accessibilityIdentifier("profile.vet.clinic")
            }
            MiagoField(label: "Phone") {
                TextField("Phone", text: $phone)
                    .textContentType(.telephoneNumber)
                    .keyboardType(.phonePad)
                    .accessibilityIdentifier("profile.vet.phone")
            }
            WhyLine(text: String(localized: "With a phone number, you can call your vet straight from a symptom result."))
        }
    }

    private func save() {
        pet.vetName = name.trimmingCharacters(in: .whitespacesAndNewlines)
        pet.vetClinic = clinic.trimmingCharacters(in: .whitespacesAndNewlines)
        pet.vetPhone = phone.trimmingCharacters(in: .whitespacesAndNewlines)
        try? context.save()
        dismiss()
    }
}
