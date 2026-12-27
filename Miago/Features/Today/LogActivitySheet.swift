import MiagoKit
import SwiftData
import SwiftUI

struct LogActivitySheet: View {
    let kind: RoutineKind?
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var selection: RoutineKind?
    @State private var customTitle = ""
    @State private var date = Date.now
    @State private var durationText = ""
    @State private var note = ""

    init(kind: RoutineKind?) {
        self.kind = kind
        _selection = State(initialValue: kind)
    }

    static func choices(for species: Species, including preselected: RoutineKind?) -> [RoutineKind] {
        var kinds: [RoutineKind]
        switch species {
        case .dog: kinds = [.walk, .play, .brushing, .nailTrim, .toothBrushing, .bathing]
        case .cat: kinds = [.litterBox, .play, .brushing, .nailTrim, .toothBrushing, .bathing]
        }
        if let preselected, preselected != .custom, !kinds.contains(preselected) {
            kinds.insert(preselected, at: 0)
        }
        return kinds + [.custom]
    }

    var body: some View {
        if let pet = CurrentPet.resolve(pets, settings: settings) {
            SheetScaffold(title: "Log activity", confirmTitle: "Save", confirmDisabled: !canSave, onConfirm: { save(for: pet) }) {
                form(for: pet)
            }
        } else {
            SheetScaffold(title: "Log activity") {
                EmptyStateView(title: "No pet yet", message: "Add a pet to start logging.")
            }
        }
    }

    private var trimmedTitle: String {
        customTitle.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private var durationMinutes: Int? {
        let trimmed = durationText.trimmingCharacters(in: .whitespaces)
        if trimmed.isEmpty { return 0 }
        guard let value = Int(trimmed), (0...1440).contains(value) else { return nil }
        return value
    }

    private var canSave: Bool {
        guard let selection, durationMinutes != nil else { return false }
        return selection != .custom || !trimmedTitle.isEmpty
    }

    @ViewBuilder
    private func form(for pet: Pet) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel("Activity")
            let chips = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s8)) : AnyLayout(FlowLayout())
            chips {
                ForEach(Self.choices(for: pet.species, including: kind), id: \.self) { choice in
                    choiceButton(choice)
                }
            }
        }
        if selection == .custom {
            MiagoField(label: "What was it?") {
                TextField("For example, ear cleaning", text: $customTitle)
                    .accessibilityIdentifier("logActivity.customTitle")
            }
        }
        MiagoField(label: "When") {
            DatePicker(selection: $date, in: ...Date.now, displayedComponents: [.date, .hourAndMinute]) {
                Text("Date and time")
            }
            .labelsHidden()
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(.vertical, Space.s4)
            .accessibilityIdentifier("logActivity.date")
        }
        MiagoField(label: "Duration (optional)", error: durationMinutes == nil ? "Enter minutes between 0 and 1440." : nil) {
            HStack(spacing: Space.s8) {
                TextField("0", text: $durationText)
                    .keyboardType(.numberPad)
                    .accessibilityIdentifier("logActivity.duration")
                Text("min")
                    .foregroundStyle(.mTextSecondary)
            }
        }
        MiagoField(label: "Note (optional)") {
            TextField("Anything worth remembering", text: $note, axis: .vertical)
                .lineLimit(1...4)
                .padding(.vertical, Space.s12)
                .accessibilityIdentifier("logActivity.note")
        }
    }

    private func choiceButton(_ choice: RoutineKind) -> some View {
        let isSelected = selection == choice
        return Button {
            selection = choice
        } label: {
            HStack(spacing: Space.s8) {
                Image(systemName: choice == .custom ? "plus" : choice.symbol)
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
                Text(verbatim: choice == .custom ? String(localized: "Something else") : choice.label)
                    .font(.mSubheadlineEmphasized)
                    .multilineTextAlignment(.leading)
            }
            .padding(.vertical, Space.s8)
            .foregroundStyle(isSelected ? Color.mOnAccent : Color.mTextPrimary)
            .padding(.horizontal, Space.s16)
            .frame(minHeight: 44)
            .background(isSelected ? Color.mAccent : Color.mCard, in: Capsule())
            .overlay {
                if !isSelected {
                    Capsule().strokeBorder(.mBorderStrong, lineWidth: 1)
                }
            }
            .contentShape(Capsule())
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
        .accessibilityIdentifier("logActivity.kind.\(choice.rawValue)")
    }

    private func save(for pet: Pet) {
        guard let selection, let durationMinutes, canSave else { return }
        CareActions.logActivity(
            selection,
            date: min(date, .now),
            durationMinutes: durationMinutes,
            customTitle: selection == .custom ? trimmedTitle : "",
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            for: pet,
            in: context
        )
        dismiss()
    }
}
