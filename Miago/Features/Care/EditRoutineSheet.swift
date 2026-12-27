import MiagoKit
import SwiftData
import SwiftUI

struct EditRoutineSheet: View {
    let routineID: UUID?
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Query private var routines: [RoutineReminder]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        if let routineID {
            if let routine = routines.first(where: { $0.id == routineID && !$0.isDeleted }), let pet = routine.pet {
                RoutineForm(pet: pet, routine: routine)
            } else {
                missing
            }
        } else if let pet = CurrentPet.resolve(pets, settings: settings) {
            RoutineForm(pet: pet, routine: nil)
        } else {
            missing
        }
    }

    private var missing: some View {
        SheetScaffold(title: "Reminder") {
            EmptyStateView(icon: "bell.fill", title: "This reminder isn’t here any more", message: "It may have been removed. Close this and pick a reminder from Care.")
        }
    }
}

enum CareSnoozeOption: String, CaseIterable, Hashable {
    case laterToday
    case tomorrow
    case nextWeek

    static let laterTodayHours = 3

    var title: String {
        switch self {
        case .laterToday: String(localized: "Later today")
        case .tomorrow: String(localized: "Tomorrow")
        case .nextWeek: String(localized: "Next week")
        }
    }

    func date(minuteOfDay: Int, now: Date, calendar: Calendar) -> Date? {
        switch self {
        case .laterToday:
            guard let later = calendar.date(byAdding: .hour, value: Self.laterTodayHours, to: now), calendar.isDate(later, inSameDayAs: now) else { return nil }
            return later
        case .tomorrow:
            guard let day = calendar.date(byAdding: .day, value: 1, to: now) else { return nil }
            return Fmt.date(on: day, minuteOfDay: minuteOfDay, calendar: calendar)
        case .nextWeek:
            guard let day = calendar.date(byAdding: .day, value: 7, to: now) else { return nil }
            return Fmt.date(on: day, minuteOfDay: minuteOfDay, calendar: calendar)
        }
    }
}

enum CareRoutineOptions {
    static let frequencies: [Frequency] = [
        .daily,
        Frequency(unit: .day, timesPerDay: 2),
        Frequency(unit: .day, timesPerDay: 3),
        Frequency(unit: .day, interval: 2),
        .weekly,
        Frequency(unit: .week, interval: 2),
        Frequency(unit: .week, interval: 3),
        .monthly,
        Frequency(unit: .month, interval: 3),
        Frequency(unit: .month, interval: 6),
        .yearly
    ]

    static func kinds(for pet: Pet, now: Date = .now, calendar: Calendar = .current) -> [RoutineKind] {
        let base: [RoutineKind]
        switch pet.species {
        case .cat: base = [.play, .brushing, .toothBrushing, .litterBox, .nailTrim, .bathing, .weighIn, .healthCheck]
        case .dog: base = [.walk, .play, .brushing, .toothBrushing, .nailTrim, .bathing, .weighIn, .healthCheck]
        }
        let suggested = ReminderEngine.suggestedRoutines(profile: pet.profile, status: pet.status, now: now, calendar: calendar).map(\.kind)
        let existing = Set((pet.routines ?? []).filter { !$0.isDeleted }.map(\.kind))
        var result = base
        for kind in suggested where !result.contains(kind) { result.append(kind) }
        return result.filter { !existing.contains($0) } + [.custom]
    }

    static func chipTitle(_ kind: RoutineKind) -> String {
        kind == .custom ? String(localized: "Something else") : kind.label
    }
}

private struct RoutineForm: View {
    let pet: Pet
    let routine: RoutineReminder?
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var kind: RoutineKind
    @State private var customTitle: String
    @State private var frequency: Frequency
    @State private var weekday: Int
    @State private var time: Date
    @State private var adaptsToLog: Bool
    @State private var notify: Bool
    @State private var showsErrors = false
    @State private var saveFailed = false
    @State private var confirmsDelete = false
    private let kinds: [RoutineKind]

    init(pet: Pet, routine: RoutineReminder?) {
        self.pet = pet
        self.routine = routine
        let calendar = Calendar.current
        let today = calendar.component(.weekday, from: .now)
        let options = CareRoutineOptions.kinds(for: pet)
        kinds = options
        if let routine {
            _kind = State(initialValue: routine.kind)
            _customTitle = State(initialValue: routine.customTitle)
            _frequency = State(initialValue: routine.frequency)
            _weekday = State(initialValue: routine.weekday ?? today)
            _time = State(initialValue: Fmt.date(on: .now, minuteOfDay: routine.minuteOfDay))
            _adaptsToLog = State(initialValue: routine.adaptsToLog)
            _notify = State(initialValue: routine.notify)
        } else {
            let first = options.first ?? .custom
            let suggestion = Self.suggestion(for: first, pet: pet)
            _kind = State(initialValue: first)
            _customTitle = State(initialValue: "")
            _frequency = State(initialValue: suggestion?.frequency ?? .weekly)
            _weekday = State(initialValue: suggestion?.weekday ?? today)
            _time = State(initialValue: Fmt.date(on: .now, minuteOfDay: suggestion?.minuteOfDay ?? 540))
            _adaptsToLog = State(initialValue: suggestion?.adaptsToLog ?? true)
            _notify = State(initialValue: true)
        }
    }

    private static func suggestion(for kind: RoutineKind, pet: Pet) -> RoutineSuggestion? {
        ReminderEngine.suggestedRoutines(profile: pet.profile, status: pet.status, now: .now, calendar: .current).first { $0.kind == kind }
    }

    private var trimmedTitle: String { customTitle.trimmingCharacters(in: .whitespacesAndNewlines) }
    private var titleMissing: Bool { kind == .custom && trimmedTitle.isEmpty }

    private var sheetTitle: String {
        guard let routine else { return String(localized: "Add a reminder") }
        return routine.title
    }

    var body: some View {
        SheetScaffold(title: "\(sheetTitle)", confirmTitle: "Save", onConfirm: save) {
            if saveFailed { CareSaveFailedBanner() }
            if let routine {
                whyCard(routine)
            } else {
                kindPicker
            }
            if kind == .custom {
                MiagoField(label: "What to remember", error: showsErrors && titleMissing ? "Give the reminder a name." : nil) {
                    TextField("e.g. Clean the water fountain", text: $customTitle)
                        .textInputAutocapitalization(.sentences)
                        .accessibilityIdentifier("routine.title")
                }
            }
            scheduleRows
            if let routine {
                snoozeSection(routine)
                Button {
                    setEnabled(!routine.isEnabled, routine)
                } label: {
                    routine.isEnabled ? Text("Turn off this reminder") : Text("Turn on this reminder")
                }
                .buttonStyle(.miago(routine.isEnabled ? .destructive : .tonal))
                .accessibilityIdentifier("routine.toggleEnabled")
                Button(role: .destructive) {
                    confirmsDelete = true
                } label: {
                    Text("Delete this reminder")
                }
                .buttonStyle(.miagoPlain)
                .accessibilityIdentifier("routine.delete")
            }
        }
        .confirmationDialog("Delete this reminder?", isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button("Delete", role: .destructive) { delete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The reminder is removed. What you already logged stays in the record.")
        }
    }

    private func whyCard(_ routine: RoutineReminder) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            HStack(spacing: Space.s8) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.mAccent)
                    .accessibilityHidden(true)
                Text("Why you’re seeing this")
                    .font(.mSubheadlineEmphasized)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(verbatim: CareRoutineText.explanation(routine, pet: pet, now: .now))
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .accessibilityIdentifier("routine.why")
        }
        .miagoCard()
    }

    private var kindPicker: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel("Reminder for \(pet.name)")
            FlowLayout {
                ForEach(kinds, id: \.self) { option in
                    CareChoiceChip(title: CareRoutineOptions.chipTitle(option), isSelected: kind == option) {
                        choose(option)
                    }
                    .accessibilityIdentifier("routine.kind.\(option.rawValue)")
                }
            }
        }
    }

    private var scheduleRows: some View {
        RowGroup {
            Menu {
                ForEach(frequencyOptions, id: \.self) { option in
                    Button {
                        frequency = option
                    } label: {
                        if option == frequency {
                            Label {
                                Text(verbatim: option.label)
                            } icon: {
                                Image(systemName: "checkmark")
                            }
                        } else {
                            Text(verbatim: option.label)
                        }
                    }
                }
            } label: {
                DetailRow(icon: "repeat", title: Text("Repeats"), value: Text(verbatim: frequency.label))
            }
            .accessibilityIdentifier("routine.repeats")
            if frequency.unit == .week {
                Menu {
                    ForEach(1...7, id: \.self) { day in
                        Button {
                            weekday = day
                        } label: {
                            Text(verbatim: weekdayName(day))
                        }
                    }
                } label: {
                    DetailRow(icon: "calendar", title: Text("Day"), value: Text(verbatim: weekdayName(weekday)))
                }
                .accessibilityIdentifier("routine.weekday")
            }
            CareTimeRow(icon: "clock.fill", title: Text("Time"), date: $time)
                .accessibilityIdentifier("routine.time")
            ToggleRow(
                icon: "wand.and.stars",
                title: Text("Adjust to what I log"),
                subtitle: Text("The next one counts from the last time you logged it"),
                isOn: $adaptsToLog
            )
            .accessibilityIdentifier("routine.adapts")
            ToggleRow(icon: "bell.fill", title: Text("Notify me"), isOn: $notify)
                .accessibilityIdentifier("routine.notify")
        }
    }

    private func snoozeSection(_ routine: RoutineReminder) -> some View {
        let now = Date.now
        let calendar = Calendar.current
        return VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel("Snooze")
            if let snoozed = routine.snoozedUntil, snoozed > now {
                Text("Snoozed until \(CareFmt.dayAndTimeInSentence(snoozed, now: now, calendar: calendar)).")
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.horizontal, Space.s4)
                    .accessibilityIdentifier("routine.snoozedUntil")
            }
            FlowLayout {
                ForEach(CareSnoozeOption.allCases, id: \.self) { option in
                    if let date = option.date(minuteOfDay: Fmt.minuteOfDay(time), now: now, calendar: calendar) {
                        CareChoiceChip(title: option.title, isSelected: false) {
                            CareActions.snooze(routine, until: date, in: context)
                            dismiss()
                        }
                        .accessibilityIdentifier("routine.snooze.\(option.rawValue)")
                    }
                }
                if let snoozed = routine.snoozedUntil, snoozed > now {
                    CareChoiceChip(title: String(localized: "Stop snoozing"), isSelected: false) {
                        routine.snoozedUntil = nil
                        CareActions.saved(context)
                    }
                    .accessibilityIdentifier("routine.snooze.clear")
                }
            }
        }
    }

    private var frequencyOptions: [Frequency] {
        CareRoutineOptions.frequencies.contains(frequency) ? CareRoutineOptions.frequencies : [frequency] + CareRoutineOptions.frequencies
    }

    private func weekdayName(_ day: Int) -> String {
        let symbols = Calendar.current.weekdaySymbols
        return symbols.indices.contains(day - 1) ? symbols[day - 1] : ""
    }

    private func choose(_ option: RoutineKind) {
        kind = option
        guard let suggestion = Self.suggestion(for: option, pet: pet) else { return }
        frequency = suggestion.frequency
        time = Fmt.date(on: .now, minuteOfDay: suggestion.minuteOfDay)
        adaptsToLog = suggestion.adaptsToLog
        if let day = suggestion.weekday { weekday = day }
    }

    private func save() {
        guard !titleMissing else {
            showsErrors = true
            return
        }
        let minute = Fmt.minuteOfDay(time)
        let target: RoutineReminder
        if let routine {
            target = routine
        } else {
            target = RoutineReminder(kind: kind, frequency: frequency, minuteOfDay: minute)
            if let suggestion = Self.suggestion(for: kind, pet: pet) {
                target.durationMinutes = suggestion.durationMinutes
            }
            target.pet = pet
            context.insert(target)
        }
        target.customTitle = kind == .custom ? trimmedTitle : target.customTitle
        target.frequency = frequency
        target.weekday = frequency.unit == .week ? weekday : nil
        target.minuteOfDay = minute
        target.adaptsToLog = adaptsToLog
        target.notify = notify
        if CareSave.commit(context) {
            dismiss()
        } else {
            saveFailed = true
        }
    }

    private func setEnabled(_ isEnabled: Bool, _ routine: RoutineReminder) {
        routine.isEnabled = isEnabled
        if isEnabled { routine.snoozedUntil = nil }
        if CareSave.commit(context) {
            dismiss()
        } else {
            saveFailed = true
        }
    }

    private func delete() {
        guard let routine else { return }
        context.delete(routine)
        if CareSave.commit(context) {
            dismiss()
        } else {
            saveFailed = true
        }
    }
}
