import MiagoKit
import SwiftData
import SwiftUI

enum WeightEntryCheck {
    static let minimumKg = 0.1
    static let maximumKg = 120.0
    static let unusualChangeFraction = 0.3

    enum Result: Equatable {
        case empty
        case notANumber
        case outOfRange(Double)
        case valid(Double)
    }

    static func parse(_ text: String, unit: WeightUnit) -> Result {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return .empty }
        guard let shown = Double(trimmed.replacingOccurrences(of: ",", with: ".")), shown.isFinite else { return .notANumber }
        let kilograms = Fmt.kilograms(fromDisplay: shown, unit: unit)
        guard kilograms >= minimumKg, kilograms <= maximumKg else { return .outOfRange(kilograms) }
        return .valid(kilograms)
    }

    static func isUnusual(_ kilograms: Double, comparedWith last: Double?) -> Bool {
        guard let last, last > 0 else { return false }
        return abs(kilograms - last) / last > unusualChangeFraction
    }

    static func rangeText(unit: WeightUnit) -> String {
        let low = Fmt.number(Fmt.weightValue(minimumKg, unit: unit))
        let high = Fmt.number(Fmt.weightValue(maximumKg, unit: unit), maxFraction: 0)
        return String(localized: "Enter a weight between \(low) and \(high) \(Fmt.unitSymbol(unit)).")
    }
}

struct LogWeightSheet: View {
    var entry: WeightEntry?
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    init(entry: WeightEntry? = nil) {
        self.entry = entry
    }

    var body: some View {
        if let pet = entry?.pet ?? CurrentPet.resolve(pets, settings: settings) {
            LogWeightForm(pet: pet, entry: entry, unit: settings.weightUnit)
        } else {
            SheetScaffold(title: "Log weight") {
                EmptyStateView(title: "No pet yet", message: "Add a pet before logging a weight.")
            }
        }
    }
}

private struct LogWeightForm: View {
    let pet: Pet
    let entry: WeightEntry?
    let unit: WeightUnit
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var text: String
    @State private var date: Date
    @State private var note: String
    @State private var attempted = false
    @State private var saveFailed = false
    @State private var confirmUnusual = false
    @State private var confirmDelete = false
    @State private var simulatedFailureUsed = false
    @FocusState private var weightFocused: Bool

    init(pet: Pet, entry: WeightEntry?, unit: WeightUnit) {
        self.pet = pet
        self.entry = entry
        self.unit = unit
        _text = State(initialValue: entry.map { Fmt.number(Fmt.weightValue($0.kilograms, unit: unit), maxFraction: 2) } ?? "")
        _date = State(initialValue: entry?.date ?? .now)
        _note = State(initialValue: entry?.note ?? "")
    }

    private var result: WeightEntryCheck.Result {
        WeightEntryCheck.parse(text, unit: unit)
    }

    private var reference: WeightEntry? {
        (pet.weights ?? []).filter { $0.id != entry?.id }.max { $0.date < $1.date }
    }

    private var errorText: LocalizedStringKey? {
        switch result {
        case .valid:
            return nil
        case .empty:
            return attempted ? "Enter a weight." : nil
        case .notANumber:
            return "Enter the weight as a number."
        case .outOfRange(let kilograms):
            guard attempted || kilograms > WeightEntryCheck.maximumKg else { return nil }
            return LocalizedStringKey(WeightEntryCheck.rangeText(unit: unit))
        }
    }

    var body: some View {
        SheetScaffold(title: entry == nil ? "Log weight" : "Edit weight", confirmTitle: "Save", confirmDisabled: result == .empty, onConfirm: attemptSave) {
            if saveFailed {
                BannerView(
                    "Couldn’t save",
                    message: "Your entry is still here. Check storage space and try again.",
                    tone: .urgent,
                    icon: "exclamationmark.circle.fill"
                )
                .accessibilityIdentifier("logWeight.saveFailed")
            }
            MiagoField(label: "Weight", error: errorText) {
                HStack(spacing: Space.s8) {
                    TextField("0.0", text: $text)
                        .keyboardType(.decimalPad)
                        .focused($weightFocused)
                        .accessibilityLabel(Text("Weight in \(Fmt.unitSymbol(unit))"))
                        .accessibilityIdentifier("logWeight.weight")
                    Text(verbatim: Fmt.unitSymbol(unit))
                        .foregroundStyle(.mTextSecondary)
                        .accessibilityHidden(true)
                }
            }
            DateEntryRow(date: $date, identifier: "logWeight.date")
            MiagoField(label: "Note") {
                TextField("Optional", text: $note)
                    .submitLabel(.done)
                    .accessibilityIdentifier("logWeight.note")
            }
            BannerView(
                "No pet scale?",
                message: "Weigh yourself holding \(pet.name), then subtract your own weight.",
                tone: .neutral,
                icon: "lightbulb.fill"
            )
            if saveFailed {
                Button {
                    attemptSave()
                } label: {
                    Label("Try again", systemImage: "arrow.clockwise")
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("logWeight.tryAgain")
            }
            if entry != nil {
                Button("Delete entry") {
                    confirmDelete = true
                }
                .buttonStyle(.miagoDestructive)
                .accessibilityIdentifier("logWeight.delete")
            }
        }
        .onAppear {
            if entry == nil { weightFocused = true }
        }
        .alert("Is \(shownWeight) right?", isPresented: $confirmUnusual) {
            Button("Save anyway") { save() }
            Button("Check the number", role: .cancel) {}
        } message: {
            if let reference {
                Text("The last entry was \(Fmt.weight(reference.kilograms, unit: unit)) on \(Fmt.day(reference.date)). Save it if the new number is correct.")
            }
        }
        .confirmationDialog("Delete this weight?", isPresented: $confirmDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { deleteEntry() }
            Button("Cancel", role: .cancel) {}
        }
    }

    private var shownWeight: String {
        if case .valid(let kilograms) = result { return Fmt.weight(kilograms, unit: unit) }
        return text
    }

    private func attemptSave() {
        attempted = true
        guard case .valid(let kilograms) = result else { return }
        if WeightEntryCheck.isUnusual(kilograms, comparedWith: reference?.kilograms) {
            confirmUnusual = true
            return
        }
        save()
    }

    private func save() {
        guard case .valid(let kilograms) = result else { return }
        let trimmedNote = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if HealthDebug.flag("-MiagoFailWeightSave"), !simulatedFailureUsed {
            simulatedFailureUsed = true
            showFailure()
            return
        }
        if let entry {
            entry.kilograms = kilograms
            entry.date = date
            entry.note = trimmedNote
            CareActions.saved(context)
            if context.hasChanges {
                showFailure()
                return
            }
        } else {
            let created = CareActions.logWeight(kilograms, date: date, note: trimmedNote, for: pet, in: context)
            if context.hasChanges {
                context.delete(created)
                showFailure()
                return
            }
        }
        dismiss()
    }

    private func showFailure() {
        weightFocused = false
        saveFailed = true
    }

    private func deleteEntry() {
        guard let entry else { return }
        context.delete(entry)
        CareActions.saved(context)
        dismiss()
    }
}
