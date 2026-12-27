import MiagoKit
import SwiftData
import SwiftUI

struct ReminderDetailSheet: View {
    let routineID: UUID
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]

    var body: some View {
        if let pet = pets.first(where: { ($0.routines ?? []).contains { $0.id == routineID } }),
           let routine = (pet.routines ?? []).first(where: { $0.id == routineID }) {
            ReminderDetailContent(pet: pet, routine: routine)
        } else {
            SheetScaffold(title: "Reminder") {
                EmptyStateView(icon: "bell.slash.fill", title: "Reminder not found", message: "It may have been removed.")
            }
        }
    }
}

enum ReminderRepeatMode: String, CaseIterable, Identifiable, Sendable {
    case daily
    case everyFewDays
    case weekly
    case everyFewWeeks
    case monthly

    var id: String { rawValue }

    init?(_ frequency: Frequency) {
        switch (frequency.unit, frequency.interval) {
        case (.day, 1): self = .daily
        case (.day, _): self = .everyFewDays
        case (.week, 1): self = .weekly
        case (.week, _): self = .everyFewWeeks
        case (.month, 1): self = .monthly
        case (.month, _), (.year, _), (.once, _): return nil
        }
    }

    var label: String {
        switch self {
        case .daily: String(localized: "Daily")
        case .everyFewDays: String(localized: "Every few days")
        case .weekly: String(localized: "Weekly")
        case .everyFewWeeks: String(localized: "Every few weeks")
        case .monthly: String(localized: "Monthly")
        }
    }

    func frequency(from current: Frequency) -> Frequency {
        switch self {
        case .daily:
            Frequency(unit: .day, interval: 1, timesPerDay: current.unit == .day && current.interval == 1 ? current.timesPerDay : 1)
        case .everyFewDays:
            Frequency(unit: .day, interval: current.unit == .day && current.interval > 1 ? current.interval : 2)
        case .weekly:
            Frequency(unit: .week, interval: 1)
        case .everyFewWeeks:
            Frequency(unit: .week, interval: current.unit == .week && current.interval > 1 ? current.interval : 2)
        case .monthly:
            Frequency(unit: .month, interval: 1)
        }
    }
}

private struct ReminderDetailContent: View {
    let pet: Pet
    @Bindable var routine: RoutineReminder
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var confirmsTurnOff = false
    private let calendar = Calendar.current

    var body: some View {
        let now = Date.now
        let due = ReminderEngine.routineDue(routine: routine.schedule, activities: pet.activityRecords, weights: pet.weightSamples, now: now, calendar: calendar)
        SheetScaffold(title: "\(routine.title)", confirmTitle: "Done", onConfirm: { dismiss() }) {
            whyCard(due: due, now: now)
            scheduleRows
            Button("Turn off this reminder") {
                confirmsTurnOff = true
            }
            .buttonStyle(.miagoDestructive)
            .accessibilityIdentifier("reminderDetail.turnOff")
        }
        .bottomActions {
            let layout = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(spacing: Space.s8)) : AnyLayout(HStackLayout(spacing: Space.s12))
            layout {
                snoozeMenu(now: now)
                Button {
                    markDone()
                } label: {
                    Label(due?.isDoneToday == true ? "Done today" : "Mark done", systemImage: "checkmark")
                }
                .buttonStyle(.miagoPrimary)
                .disabled(due?.isDoneToday == true)
                .accessibilityIdentifier("reminderDetail.markDone")
            }
        }
        .confirmationDialog("Turn off this reminder?", isPresented: $confirmsTurnOff, titleVisibility: .visible) {
            Button("Turn off", role: .destructive) {
                routine.isEnabled = false
                routine.snoozedUntil = nil
                CareActions.saved(context)
                dismiss()
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("You can turn it back on in Care › Routine.")
        }
        .onChange(of: routine.schedule) {
            CareActions.saved(context)
        }
    }

    private func whyCard(due: RoutineDue?, now: Date) -> some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            HStack(spacing: Space.s8) {
                Image(systemName: "info.circle.fill")
                    .foregroundStyle(.mAccent)
                    .accessibilityHidden(true)
                Text("Why you’re seeing this")
                    .font(.mSubheadlineEmphasized)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(verbatim: explanation(due: due))
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
                .accessibilityIdentifier("reminderDetail.why")
            let chips = dynamicTypeSize.isAccessibilitySize ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s8)) : AnyLayout(FlowLayout())
            chips {
                if let last = due?.lastLogged {
                    Chip("Log: last logged \(Fmt.day(last))")
                } else {
                    Chip("Log: nothing logged yet")
                }
                if routine.adaptsToLog {
                    Chip("Your usual time")
                }
                if let snoozed = routine.snoozedUntil, snoozed > now {
                    Chip("Snoozed until \(Fmt.dayAndTime(snoozed, now: now))", icon: "moon.zzz.fill")
                }
            }
        }
        .miagoCard()
    }

    private func explanation(due: RoutineDue?) -> String {
        guard let due else {
            return routine.isEnabled
                ? String(localized: "This reminder has nothing left to do.")
                : String(localized: "This reminder is turned off.")
        }
        let reason = TodayText.sentenceCased(ReminderText.explanation(due.reason, pet: pet))
        guard let origin = ReminderText.originText(routine.suggestionReason, pet: pet) else { return reason }
        return Fmt.sentences(reason, origin)
    }

    private var modeBinding: Binding<ReminderRepeatMode?> {
        Binding {
            ReminderRepeatMode(routine.frequency)
        } set: { mode in
            guard let mode else { return }
            routine.frequency = mode.frequency(from: routine.frequency)
        }
    }

    private var timeBinding: Binding<Date> {
        Binding {
            Fmt.date(on: .now, minuteOfDay: routine.minuteOfDay, calendar: calendar)
        } set: { date in
            routine.minuteOfDay = Fmt.minuteOfDay(date, calendar: calendar)
        }
    }

    private var weekdayBinding: Binding<Int> {
        Binding {
            routine.weekday ?? calendar.component(.weekday, from: routine.createdAt)
        } set: { weekday in
            routine.weekday = weekday
        }
    }

    private var scheduleRows: some View {
        RowGroup {
            Menu {
                Picker("Repeats", selection: modeBinding) {
                    ForEach(ReminderRepeatMode.allCases) { mode in
                        Text(verbatim: mode.label).tag(Optional(mode))
                    }
                }
            } label: {
                DetailRow(icon: "repeat", title: Text("Repeats"), value: Text(verbatim: routine.frequency.label))
            }
            .accessibilityIdentifier("reminderDetail.repeats")
            switch ReminderRepeatMode(routine.frequency) {
            case .daily:
                stepperRow(icon: "number", value: $routine.timesPerDay, range: 1...6) {
                    routine.timesPerDay == 1 ? Text("Once a day") : Text("\(routine.timesPerDay) times a day")
                }
            case .everyFewDays:
                stepperRow(icon: "number", value: $routine.frequencyInterval, range: 2...30) {
                    Text("Every \(routine.frequencyInterval) days")
                }
            case .everyFewWeeks:
                stepperRow(icon: "number", value: $routine.frequencyInterval, range: 2...12) {
                    Text("Every \(routine.frequencyInterval) weeks")
                }
            case .weekly, .monthly, .none:
                EmptyView()
            }
            if routine.frequency.unit == .week {
                Menu {
                    Picker("Day", selection: weekdayBinding) {
                        ForEach(1...7, id: \.self) { weekday in
                            Text(verbatim: weekdayName(weekday)).tag(weekday)
                        }
                    }
                } label: {
                    DetailRow(icon: "calendar", title: Text("Day"), value: Text(verbatim: weekdayName(weekdayBinding.wrappedValue)))
                }
                .accessibilityIdentifier("reminderDetail.weekday")
            }
            HStack(spacing: Space.s12) {
                IconTile(systemName: "clock.fill", size: 34)
                DatePicker(selection: timeBinding, displayedComponents: .hourAndMinute) {
                    Text("Time")
                        .font(.mBody)
                        .foregroundStyle(.mTextPrimary)
                }
                .accessibilityIdentifier("reminderDetail.time")
            }
            .padding(.vertical, Space.s8)
            .padding(.horizontal, Space.s16)
            .frame(minHeight: 56)
            ToggleRow(
                icon: "wand.and.stars",
                title: Text("Adjust to what I log"),
                subtitle: Text("Moves the next reminder when you log it early or late"),
                isOn: $routine.adaptsToLog
            )
            .accessibilityIdentifier("reminderDetail.adapts")
        }
    }

    private func stepperRow(icon: String, value: Binding<Int>, range: ClosedRange<Int>, @ViewBuilder label: () -> Text) -> some View {
        HStack(spacing: Space.s12) {
            IconTile(systemName: icon, size: 34)
            Stepper(value: value, in: range) {
                label()
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
            }
        }
        .padding(.vertical, Space.s8)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
    }

    private func weekdayName(_ weekday: Int) -> String {
        let symbols = calendar.standaloneWeekdaySymbols
        guard symbols.indices.contains(weekday - 1) else { return "" }
        return symbols[weekday - 1]
    }

    private func snoozeMenu(now: Date) -> some View {
        let laterToday = now.addingTimeInterval(3 * 60 * 60)
        let tomorrow = Fmt.date(on: calendar.date(byAdding: .day, value: 1, to: now) ?? now, minuteOfDay: routine.minuteOfDay, calendar: calendar)
        let nextWeek = Fmt.date(on: calendar.date(byAdding: .day, value: 7, to: now) ?? now, minuteOfDay: routine.minuteOfDay, calendar: calendar)
        return Menu {
            if calendar.isDate(laterToday, inSameDayAs: now) {
                Button("Later today") { snooze(until: laterToday) }
            }
            Button("Tomorrow") { snooze(until: tomorrow) }
            Button("Next week") { snooze(until: nextWeek) }
        } label: {
            Label("Snooze", systemImage: "moon.zzz.fill")
                .font(.mHeadline)
                .foregroundStyle(.mAccent)
                .padding(.horizontal, Space.s20)
                .padding(.vertical, Space.s12)
                .frame(maxWidth: .infinity, minHeight: 50)
                .background(.mAccentSubtle, in: RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
                .contentShape(RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
        }
        .accessibilityIdentifier("reminderDetail.snooze")
    }

    private func snooze(until date: Date) {
        CareActions.snooze(routine, until: date, in: context)
        dismiss()
    }

    private func markDone() {
        if routine.kind == .weighIn {
            router.replaceSheet(with: .logWeight)
            return
        }
        CareActions.markDone(routine, for: pet, in: context)
        dismiss()
    }
}
