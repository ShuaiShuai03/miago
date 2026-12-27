import MiagoKit
import SwiftData
import SwiftUI

extension Pet {
    var sortedRoutines: [RoutineReminder] {
        (routines ?? [])
            .filter { !$0.isDeleted }
            .sorted { $0.createdAt != $1.createdAt ? $0.createdAt < $1.createdAt : $0.kindRaw < $1.kindRaw }
    }

    @MainActor
    func routineDue(_ routine: RoutineReminder, now: Date, calendar: Calendar = .current) -> RoutineDue? {
        ReminderEngine.routineDue(routine: routine.schedule, activities: activityRecords, weights: weightSamples, now: now, calendar: calendar)
    }
}

enum CareRoutineText {
    static func why(_ routine: RoutineReminder, pet: Pet, now: Date) -> String? {
        if let origin = ReminderText.originText(routine.suggestionReason, pet: pet) {
            return String(localized: "Why: \(origin)")
        }
        guard let due = pet.routineDue(routine, now: now) else { return nil }
        return ReminderText.why(due.reason, pet: pet)
    }

    static func rowSubtitle(_ routine: RoutineReminder, pet: Pet, now: Date) -> String {
        let schedule = CareText.routineSchedule(routine)
        guard routine.isEnabled else { return String(localized: "\(schedule). Turned off.") }
        var sentences = [Fmt.sentence(schedule)]
        if let snoozed = routine.snoozedUntil, snoozed > now {
            sentences.append(String(localized: "Snoozed until \(CareFmt.dayAndTimeInSentence(snoozed, now: now))."))
        }
        if let why = why(routine, pet: pet, now: now) {
            sentences.append(why)
        }
        return Fmt.sentences(sentences)
    }

    static func explanation(_ routine: RoutineReminder, pet: Pet, now: Date) -> String {
        var sentences: [String] = []
        if let origin = ReminderText.originText(routine.suggestionReason, pet: pet) {
            sentences.append(origin)
        }
        if let due = pet.routineDue(routine, now: now) {
            sentences.append(CareText.capitalizedSentence(ReminderText.explanation(due.reason, pet: pet)))
        }
        let phrase = CareText.frequencyPhrase(routine.frequency)
        sentences.append(routine.wasSuggested
            ? String(localized: "Miago suggested \(phrase); change it to suit \(pet.name).")
            : String(localized: "You set it for \(phrase)."))
        return Fmt.sentences(sentences)
    }

    static func quietHoursValue(_ settings: AppSettings) -> String {
        guard settings.quietHoursEnabled else { return String(localized: "Off") }
        return String(localized: "\(QuietHoursText.hour(settings.quietStartMinute)) to \(QuietHoursText.hour(settings.quietEndMinute))")
    }
}

struct CareRoutineLeading: View {
    let pet: Pet
    let now: Date
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context

    private var isPaused: Bool { pet.status != .active }

    var body: some View {
        let routines = pet.sortedRoutines
        if pet.status == .comfortCare {
            BannerView(
                "Routine reminders are resting",
                message: "During comfort care only comfort medicines and the daily check-in remind you. These reminders are kept and come back if comfort care ends.",
                tone: .memorial,
                icon: "heart.fill"
            )
            .accessibilityIdentifier("care.routine.paused")
        } else if pet.isCareReadOnly {
            BannerView(
                "\(pet.name)’s routine",
                message: "Kept just as it was. Nothing here sends reminders.",
                tone: .memorial,
                icon: "heart.fill"
            )
            .accessibilityIdentifier("care.routine.paused")
        } else {
            Text("Reminders adapt to \(pet.name)’s profile and what you log. Each one says why.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .padding(.horizontal, Space.s4)
                .accessibilityIdentifier("care.routine.intro")
        }
        if routines.isEmpty {
            if !isPaused {
                EmptyStateView(
                    icon: "bell.fill",
                    title: "No reminders yet",
                    message: "Start from suggestions that fit \(pet.name), or add your own."
                ) {
                    Button("Suggest reminders for \(pet.name)") {
                        CareActions.addSuggestedRoutines(to: pet, in: context)
                    }
                    .buttonStyle(.miagoPrimary)
                    .accessibilityIdentifier("care.routine.suggest")
                }
            }
        } else {
            RowGroup {
                ForEach(routines) { routine in
                    CareRoutineRow(routine: routine, pet: pet, now: now, isPaused: isPaused)
                }
            }
        }
    }
}

private struct CareRoutineRow: View {
    @Bindable var routine: RoutineReminder
    let pet: Pet
    let now: Date
    let isPaused: Bool
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context

    var body: some View {
        HStack(spacing: Space.s12) {
            Button {
                router.present(.editRoutine(routine.id))
            } label: {
                HStack(spacing: Space.s12) {
                    IconTile(systemName: routine.kind.symbol, tone: isPaused ? .neutral : .accent, size: 34)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(verbatim: routine.title)
                            .font(.mBody)
                            .foregroundStyle(.mTextPrimary)
                        Text(verbatim: subtitle)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                    .multilineTextAlignment(.leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .contentShape(Rectangle())
            }
            .buttonStyle(.plain)
            .disabled(isPaused)
            .accessibilityElement(children: .combine)
            .accessibilityHint(Text("Opens this reminder"))
            .accessibilityIdentifier("care.routine.row.\(routine.kindRaw)")
            if !isPaused {
                Toggle(isOn: enabledBinding) {
                    Text(verbatim: routine.title)
                }
                .labelsHidden()
                .tint(.mAccent)
                .accessibilityIdentifier("care.routine.toggle.\(routine.kindRaw)")
            }
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
    }

    private var subtitle: String {
        isPaused ? Fmt.sentence(CareText.routineSchedule(routine)) : CareRoutineText.rowSubtitle(routine, pet: pet, now: now)
    }

    private var enabledBinding: Binding<Bool> {
        Binding(
            get: { routine.isEnabled },
            set: { newValue in
                routine.isEnabled = newValue
                if newValue { routine.snoozedUntil = nil }
                CareActions.saved(context)
            }
        )
    }
}

struct CareRoutineTrailing: View {
    let pet: Pet
    @Environment(AppSettings.self) private var settings
    @State private var showsQuietHours = false

    var body: some View {
        if pet.status == .active {
            ScreenSection("Quiet hours") {
                RowGroup {
                    Button {
                        showsQuietHours = true
                    } label: {
                        DetailRow(
                            icon: "moon.fill",
                            title: settings.quietHoursEnabled ? Text("No routine or snack alerts") : Text("Quiet hours are off"),
                            subtitle: Text("Medical reminders still come through"),
                            value: Text(verbatim: CareRoutineText.quietHoursValue(settings))
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("care.routine.quietHours")
                }
            }
            .sheet(isPresented: $showsQuietHours) {
                CareQuietHoursSheet().miagoSheet(detents: [.medium, .large])
            }
        }
    }
}

struct CareQuietHoursSheet: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        SheetScaffold(title: "Quiet hours") {
            RowGroup {
                ToggleRow(
                    icon: "moon.fill",
                    title: Text("Quiet hours"),
                    subtitle: Text("Snack and routine reminders stay silent during these hours."),
                    isOn: $settings.quietHoursEnabled
                )
                .accessibilityIdentifier("care.quietHours.enabled")
                if settings.quietHoursEnabled {
                    CareTimeRow(title: Text("From"), date: minuteBinding($settings.quietStartMinute))
                        .accessibilityIdentifier("care.quietHours.start")
                    CareTimeRow(title: Text("Until"), date: minuteBinding($settings.quietEndMinute))
                        .accessibilityIdentifier("care.quietHours.end")
                }
            }
            BannerView(
                "Medical reminders still come through",
                message: "Medicine, vaccine and deworming reminders marked time-sensitive are delivered during quiet hours.",
                tone: .medical,
                icon: "cross.case.fill"
            )
        }
        .onChange(of: [settings.quietHoursEnabled ? 1 : 0, settings.quietStartMinute, settings.quietEndMinute]) {
            NotificationCenter.default.post(name: .miagoNotificationSettingsChanged, object: nil)
        }
    }

    private func minuteBinding(_ minute: Binding<Int>) -> Binding<Date> {
        Binding(
            get: { Fmt.date(on: .now, minuteOfDay: minute.wrappedValue) },
            set: { minute.wrappedValue = Fmt.minuteOfDay($0) }
        )
    }
}
