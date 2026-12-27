import MiagoKit
import SwiftData
import SwiftUI

enum CareDoseTarget {
    static func resolve(course: TreatmentCourse, requested: Date, now: Date, calendar: Calendar) -> Date {
        let tolerance = TreatmentScheduling.exactMatchToleranceSeconds
        if let logged = course.logs.first(where: { abs($0.scheduledDate.timeIntervalSince(requested)) < tolerance }) {
            return logged.scheduledDate
        }
        let around = DateInterval(start: requested.addingTimeInterval(-tolerance), end: requested.addingTimeInterval(tolerance))
        if let scheduled = TreatmentScheduling.scheduledDates(for: course.schedule, in: around, calendar: calendar).first {
            return scheduled
        }
        if let next = TreatmentScheduling.nextDue(schedule: course.schedule, logs: course.logs, now: now, calendar: calendar) {
            if next.state == .due { return next.scheduledDate }
            if next.state == .upcoming, calendar.isDate(next.scheduledDate, inSameDayAs: now) { return next.scheduledDate }
        }
        return requested
    }

    static func occurrence(course: TreatmentCourse, at target: Date, now: Date, calendar: Calendar) -> DoseOccurrence? {
        let day = DateInterval(start: calendar.startOfDay(for: target), end: CareFmt.endOfDay(target, calendar: calendar))
        let all = TreatmentScheduling.occurrences(schedule: course.schedule, logs: course.logs, in: day, now: now, calendar: calendar)
        return all.first { abs($0.scheduledDate.timeIntervalSince(target)) < TreatmentScheduling.exactMatchToleranceSeconds }
    }

    static func existingLog(in treatment: Treatment, for target: Date, calendar: Calendar) -> DoseLog? {
        let logs = (treatment.doses ?? []).filter { !$0.isDeleted }
        if let exact = logs.first(where: { calendar.isDate($0.scheduledDate, equalTo: target, toGranularity: .minute) }) {
            return exact
        }
        let day = DateInterval(start: calendar.startOfDay(for: target), end: CareFmt.endOfDay(target, calendar: calendar))
        let scheduledThatDay = TreatmentScheduling.scheduledDates(for: treatment.schedule, in: day, calendar: calendar)
        let sameDay = logs.filter { calendar.isDate($0.scheduledDate, inSameDayAs: target) }
        if scheduledThatDay.count == 1, sameDay.count == 1 { return sameDay.first }
        return nil
    }

    static func statusText(state: DoseState?, target: Date, givenAt: Date?, now: Date, calendar: Calendar) -> String {
        let when = CareFmt.dayAndTimeInSentence(target, now: now, calendar: calendar)
        guard let state else { return String(localized: "Extra dose, \(when)") }
        switch state {
        case .upcoming:
            return calendar.isDate(target, inSameDayAs: now) ? String(localized: "Due \(when)") : String(localized: "Scheduled for \(when)")
        case .due:
            return calendar.isDate(target, inSameDayAs: now) ? String(localized: "Due \(when)") : String(localized: "Was due \(when)")
        case .missed:
            return String(localized: "Was due \(when)")
        case .given, .givenLate:
            let given = CareFmt.dayAndTimeInSentence(givenAt ?? target, now: now, calendar: calendar)
            return String(localized: "Given \(given)")
        case .skipped:
            return String(localized: "Skipped, was due \(when)")
        }
    }
}

struct LogDoseSheet: View {
    let treatmentID: UUID
    let scheduled: Date
    @Query private var matches: [Treatment]

    init(treatmentID: UUID, scheduled: Date) {
        self.treatmentID = treatmentID
        self.scheduled = scheduled
        _matches = Query(filter: #Predicate<Treatment> { $0.id == treatmentID })
    }

    var body: some View {
        if let treatment = matches.first(where: { !$0.isDeleted }) {
            LogDoseForm(treatment: treatment, requested: scheduled)
        } else {
            SheetScaffold(title: "Log dose") {
                EmptyStateView(
                    icon: "cross.case.fill",
                    tone: .medical,
                    title: "This treatment isn’t here any more",
                    message: "It may have been removed. Close this and pick a treatment from Care."
                )
            }
        }
    }
}

private enum GivenChoice: Hashable {
    case now
    case earlier
}

private struct LogDoseForm: View {
    let treatment: Treatment
    let target: Date
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var choice: GivenChoice
    @State private var earlierDate: Date
    @State private var skipReason: SkipReason?
    @State private var note: String
    @State private var saveFailed = false
    @State private var confirmsRemove = false

    init(treatment: Treatment, requested: Date) {
        self.treatment = treatment
        let now = Date.now
        let calendar = Calendar.current
        let resolved = CareDoseTarget.resolve(course: treatment.course, requested: requested, now: now, calendar: calendar)
        let existing = CareDoseTarget.existingLog(in: treatment, for: resolved, calendar: calendar)
        target = existing?.scheduledDate ?? resolved
        _choice = State(initialValue: existing?.givenAt == nil ? .now : .earlier)
        _earlierDate = State(initialValue: existing?.givenAt ?? now)
        _skipReason = State(initialValue: existing?.skipReason)
        _note = State(initialValue: existing?.note ?? "")
    }

    private var isVisit: Bool { treatment.kind == .vetVisit }
    private var isDosed: Bool { treatment.kind == .medicine || treatment.kind == .parasite }
    private var sex: Sex { treatment.pet?.sex ?? .unknown }

    private var existing: DoseLog? {
        CareDoseTarget.existingLog(in: treatment, for: target, calendar: .current)
    }

    private var occurrence: DoseOccurrence? {
        CareDoseTarget.occurrence(course: treatment.course, at: target, now: .now, calendar: .current)
    }

    var body: some View {
        let existing = existing
        let occurrence = occurrence
        let statusText = CareDoseTarget.statusText(state: occurrence?.state, target: target, givenAt: occurrence?.givenAt, now: .now, calendar: .current)
        SheetScaffold(title: "\(treatment.displayName)") {
            if saveFailed { CareSaveFailedBanner() }
            ViewThatFits(in: .horizontal) {
                HStack(spacing: Space.s8) {
                    chips(statusText)
                }
                VStack(alignment: .leading, spacing: Space.s8) {
                    chips(statusText)
                }
            }
            if let existing {
                BannerView(
                    existing.status == .given ? "Already logged as given" : "Already logged as skipped",
                    message: "Change anything that isn’t right and save it again.",
                    tone: .neutral,
                    icon: "info.circle.fill"
                )
                .accessibilityIdentifier("logDose.existing")
            }
            RowGroup {
                Button {
                    choice = .now
                } label: {
                    DetailRow(
                        icon: "checkmark.circle.fill",
                        title: isVisit ? Text("Went just now") : Text("Given now"),
                        showsChevron: false
                    ) {
                        if choice == .now {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.mAccent)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(choice == .now ? .isSelected : [])
                .accessibilityIdentifier("logDose.givenNow")
                Button {
                    choice = .earlier
                } label: {
                    DetailRow(
                        icon: "clock.arrow.circlepath",
                        title: isVisit ? Text("Went earlier") : Text("Given earlier"),
                        value: choice == .earlier ? nil : Text("Pick a time"),
                        showsChevron: choice != .earlier
                    ) {
                        if choice == .earlier {
                            Image(systemName: "checkmark")
                                .font(.body.weight(.semibold))
                                .foregroundStyle(.mAccent)
                                .accessibilityHidden(true)
                        }
                    }
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(choice == .earlier ? .isSelected : [])
                .accessibilityIdentifier("logDose.givenEarlier")
                if choice == .earlier {
                    CareTimeRow(
                        title: Text("When"),
                        date: $earlierDate,
                        components: [.date, .hourAndMinute],
                        range: Date.distantPast...Date.now
                    )
                    .accessibilityIdentifier("logDose.earlierTime")
                }
            }
            if !isVisit {
                VStack(alignment: .leading, spacing: Space.s8) {
                    GroupLabel("If skipping, why?")
                    FlowLayout {
                        ForEach(SkipReason.allCases, id: \.self) { reason in
                            CareChoiceChip(title: CareText.skipReason(reason, sex: sex), isSelected: skipReason == reason, tone: .medical) {
                                skipReason = skipReason == reason ? nil : reason
                            }
                            .accessibilityIdentifier("logDose.skipReason.\(reason.rawValue)")
                        }
                    }
                }
            }
            MiagoField(label: "Note") {
                TextField("Optional", text: $note, axis: .vertical)
                    .lineLimit(1...4)
                    .padding(.vertical, Space.s8)
                    .accessibilityIdentifier("logDose.note")
            }
            if isDosed {
                BannerView(
                    "Missed a dose?",
                    message: "Don’t give two to catch up. Check the label or ask your vet.",
                    tone: .caution,
                    icon: "exclamationmark.triangle.fill"
                )
                .accessibilityIdentifier("logDose.neverDouble")
            }
            if existing != nil {
                Button(role: .destructive) {
                    confirmsRemove = true
                } label: {
                    Text("Remove this log")
                }
                .buttonStyle(.miagoPlain)
                .accessibilityIdentifier("logDose.remove")
            }
        }
        .bottomActions {
            Button {
                save(.given)
            } label: {
                Label {
                    Text(verbatim: givenTitle)
                } icon: {
                    Image(systemName: "checkmark")
                }
            }
            .buttonStyle(.miagoMedical)
            .accessibilityIdentifier("logDose.given")
            Button {
                save(.skipped)
            } label: {
                isVisit ? Text("Didn’t go") : Text("Skip this dose")
            }
            .buttonStyle(.miagoSecondary)
            .accessibilityIdentifier("logDose.skip")
        }
        .confirmationDialog("Remove this log?", isPresented: $confirmsRemove, titleVisibility: .visible) {
            Button("Remove", role: .destructive) { remove() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("The dose goes back to not being logged. The treatment and its other doses stay.")
        }
    }

    @ViewBuilder
    private func chips(_ statusText: String) -> some View {
        Chip("\(statusText)", tone: .medical, icon: "clock.fill")
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(Text(verbatim: statusText))
            .accessibilityIdentifier("logDose.status")
        let dose = CareText.doseText(amount: treatment.doseAmount, unit: treatment.doseUnit)
        if isDosed, !dose.isEmpty {
            Chip("\(dose)")
        }
        if isDosed, treatment.withFood {
            Chip("With food")
        }
    }

    private var givenTitle: String {
        switch choice {
        case .now:
            return isVisit ? String(localized: "Mark visit as done") : String(localized: "Log as given now")
        case .earlier:
            let when = CareFmt.dayAndTimeInSentence(earlierDate, now: .now)
            return isVisit ? String(localized: "Mark as done \(when)") : String(localized: "Log as given \(when)")
        }
    }

    private func save(_ status: DoseStatus) {
        let now = Date.now
        let givenAt: Date? = status == .given ? (choice == .earlier ? min(earlierDate, now) : now) : nil
        CareActions.logDose(
            for: treatment,
            scheduled: target,
            status: status,
            givenAt: givenAt,
            skipReason: skipReason,
            note: note.trimmingCharacters(in: .whitespacesAndNewlines),
            in: context,
            now: now
        )
        if context.hasChanges {
            saveFailed = true
        } else {
            dismiss()
        }
    }

    private func remove() {
        guard let existing else { return }
        context.delete(existing)
        if CareSave.commit(context) {
            dismiss()
        } else {
            saveFailed = true
        }
    }
}
