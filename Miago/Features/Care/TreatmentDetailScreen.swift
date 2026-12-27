import MiagoKit
import SwiftData
import SwiftUI

struct TreatmentDetailScreen: View {
    let treatmentID: UUID
    @Query private var matches: [Treatment]

    init(treatmentID: UUID) {
        self.treatmentID = treatmentID
        _matches = Query(filter: #Predicate<Treatment> { $0.id == treatmentID })
    }

    var body: some View {
        Group {
            if let treatment = matches.first(where: { !$0.isDeleted }) {
                TreatmentDetailContent(treatment: treatment)
            } else {
                CareMissingView(title: "This treatment isn’t here any more", message: "It may have been removed. Go back to Care to see the others.")
            }
        }
        .navigationTitle("Treatment")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

struct TreatmentStatus: Hashable {
    var title: String
    var message: String
    var tone: Tone
    var icon: String

    static func make(course: TreatmentCourse, kind: TreatmentKind, clinic: String, readOnly: Bool, now: Date, calendar: Calendar) -> TreatmentStatus {
        let lastGiven = TreatmentScheduling.lastGivenDate(logs: course.logs)
        let lastMessage: String
        if let lastGiven {
            let days = max(0, CareFmt.daysBetween(lastGiven, now, calendar: calendar))
            let ago = ReminderText.daysAgo(days)
            lastMessage = kind == .vetVisit
                ? String(localized: "Marked as done on \(Fmt.day(lastGiven)), \(ago).")
                : String(localized: "Last given \(Fmt.day(lastGiven)), \(ago).")
        } else {
            lastMessage = kind == .vetVisit ? clinic : String(localized: "No dose logged yet.")
        }
        if readOnly {
            return TreatmentStatus(title: String(localized: "Part of the care record"), message: lastMessage, tone: .memorial, icon: "heart.fill")
        }
        guard course.schedule.isActive else {
            return TreatmentStatus(title: String(localized: "Stopped"), message: Fmt.sentences(String(localized: "Reminders are off and the history is kept."), lastMessage), tone: .neutral, icon: "pause.circle.fill")
        }
        guard let next = TreatmentScheduling.nextDue(schedule: course.schedule, logs: course.logs, now: now, calendar: calendar) else {
            let title: String
            switch kind {
            case .vaccine: title = lastGiven == nil ? String(localized: "Nothing scheduled") : String(localized: "Given")
            case .vetVisit: title = lastGiven == nil ? String(localized: "Visit closed") : String(localized: "Visit done")
            case .medicine, .parasite: title = String(localized: "Course finished")
            }
            return TreatmentStatus(title: title, message: lastMessage, tone: .ok, icon: "checkmark.circle.fill")
        }
        let when = CareFmt.dayAndTimeInSentence(next.scheduledDate, now: now, calendar: calendar)
        let isToday = calendar.isDate(next.scheduledDate, inSameDayAs: now)
        switch next.state {
        case .due where !isToday:
            return TreatmentStatus(title: String(localized: "Overdue since \(when)"), message: lastMessage, tone: .caution, icon: "exclamationmark.circle.fill")
        case .due, .upcoming:
            let title = isToday ? String(localized: "Due \(when)") : String(localized: "Next due \(when)")
            return TreatmentStatus(title: title, message: lastMessage, tone: .medical, icon: "calendar.badge.clock")
        case .given, .givenLate, .skipped, .missed:
            return TreatmentStatus(title: String(localized: "Up to date"), message: lastMessage, tone: .ok, icon: "checkmark.circle.fill")
        }
    }
}

private struct TreatmentDetailContent: View {
    @Bindable var treatment: Treatment
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @State private var showsEditor = false
    @State private var confirmsStop = false

    private var readOnly: Bool { treatment.pet?.isCareReadOnly ?? false }
    private var isDosed: Bool { treatment.kind == .medicine || treatment.kind == .parasite }
    private var isRecurring: Bool { treatment.frequency.unit != .once }

    var body: some View {
        TimelineView(.periodic(from: .now, by: 60)) { _ in
            content(now: .now)
        }
        .toolbar {
            if !readOnly {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        showsEditor = true
                    } label: {
                        Image(systemName: "pencil")
                    }
                    .accessibilityLabel(Text("Edit treatment"))
                    .accessibilityIdentifier("treatment.edit")
                }
            }
        }
        .sheet(isPresented: $showsEditor) {
            AddTreatmentSheet(editing: treatment) {
                dismiss()
            }
            .miagoSheet()
        }
        .alert("Stop this treatment?", isPresented: $confirmsStop) {
            Button("Stop", role: .destructive) { setActive(false) }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Reminders for it stop. The dose history stays in the record, and you can resume it later.")
        }
    }

    @ViewBuilder
    private func content(now: Date) -> some View {
        let calendar = Calendar.current
        let course = treatment.course
        let next = readOnly ? nil : treatment.nextDue(now: now, calendar: calendar)
        let loggable = next.flatMap { occurrence -> DoseOccurrence? in
            occurrence.state == .due || calendar.isDate(occurrence.scheduledDate, inSameDayAs: now) ? occurrence : nil
        }
        ScreenPages(header: {
            header
            statusBanner(TreatmentStatus.make(course: course, kind: treatment.kind, clinic: treatment.clinic, readOnly: readOnly, now: now, calendar: calendar))
        }, leading: {
            if !readOnly, isDosed || isRecurring {
                strip(course: course, now: now, calendar: calendar)
            }
            details(showsAlertToggle: !readOnly && treatment.isActive && next != nil)
        }, trailing: {
            if isDosed, !readOnly {
                BannerView(
                    "Schedule comes from the product label you entered",
                    message: "Check the label or ask your vet before changing a dose. Miago doesn’t suggest doses.",
                    tone: .neutral,
                    icon: "info.circle.fill"
                )
                .accessibilityIdentifier("treatment.labelNote")
            }
            if treatment.kind == .parasite, !readOnly, let pet = treatment.pet {
                ParasiteGuidanceCard(pet: pet, now: now)
            }
            history(course: course, now: now, calendar: calendar)
            if !readOnly {
                stopOrResume
            }
        })
        .careBottomActions(loggable != nil) {
            if let loggable {
                Button {
                    router.present(.logDose(treatment: treatment.id, scheduled: loggable.scheduledDate))
                } label: {
                    Label {
                        Text(verbatim: logTitle(loggable, now: now, calendar: calendar))
                    } icon: {
                        Image(systemName: "checkmark")
                    }
                }
                .buttonStyle(.miagoMedical)
                .accessibilityIdentifier("treatment.logDose")
            }
        }
    }

    private func logTitle(_ occurrence: DoseOccurrence, now: Date, calendar: Calendar) -> String {
        if treatment.kind == .vetVisit { return String(localized: "Log this visit") }
        return calendar.isDate(occurrence.scheduledDate, inSameDayAs: now)
            ? String(localized: "Log today’s dose")
            : String(localized: "Log the overdue dose")
    }

    private var header: some View {
        HStack(alignment: .center, spacing: Space.s12) {
            IconTile(systemName: treatment.kind == .parasite ? "cross.case.fill" : treatment.kind.symbol, tone: readOnly ? .memorial : .medical, size: 52)
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(verbatim: treatment.displayName)
                    .font(.mTitle2)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                let headline = CareText.treatmentHeadline(treatment)
                if !headline.isEmpty {
                    Text(verbatim: headline)
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("treatment.header")
    }

    private func statusBanner(_ status: TreatmentStatus) -> some View {
        Group {
            if status.message.isEmpty {
                BannerView("\(status.title)", tone: status.tone, icon: status.icon)
            } else {
                BannerView("\(status.title)", message: "\(status.message)", tone: status.tone, icon: status.icon)
            }
        }
        .accessibilityIdentifier("treatment.status")
    }

    private func strip(course: TreatmentCourse, now: Date, calendar: Calendar) -> some View {
        let occurrences = TreatmentScheduling.lastOccurrences(schedule: course.schedule, logs: course.logs, count: 6, now: now, calendar: calendar)
        let yearStart = calendar.dateInterval(of: .year, for: now)?.start ?? now
        let adherence = TreatmentScheduling.adherence(schedule: course.schedule, logs: course.logs, from: yearStart, to: now, now: now, calendar: calendar)
        return VStack(alignment: .leading, spacing: Space.s12) {
            Text("Last six doses")
                .font(.mFootnoteEmphasized)
                .foregroundStyle(.mTextPrimary)
                .accessibilityAddTraits(.isHeader)
            if occurrences.isEmpty {
                Text("The first dose is still to come.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            } else {
                DoseStripView(occurrences: occurrences, frequency: course.schedule.frequency)
                Text(verbatim: CareDoseStrip.adherenceSentence(adherence))
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .accessibilityIdentifier("treatment.adherence")
            }
        }
        .miagoCard()
    }

    private func details(showsAlertToggle: Bool) -> some View {
        RowGroup {
            if isDosed || !treatment.prescriber.isEmpty {
                DetailRow(icon: "stethoscope", title: Text("Prescribed by"), value: prescriberValue, showsChevron: false)
                    .accessibilityElement(children: .combine)
            }
            if !isDosed, !treatment.clinic.isEmpty {
                DetailRow(icon: "building.2.fill", title: Text("Clinic"), value: Text(verbatim: treatment.clinic), showsChevron: false)
                    .accessibilityElement(children: .combine)
            }
            DetailRow(icon: "calendar", title: startTitle, value: Text(verbatim: startValue), showsChevron: false)
                .accessibilityElement(children: .combine)
            if let end = treatment.endDate {
                DetailRow(icon: "calendar.badge.checkmark", title: Text("Ends"), value: Text(verbatim: Fmt.fullDay(end)), showsChevron: false)
                    .accessibilityElement(children: .combine)
            }
            if showsAlertToggle {
                ToggleRow(
                    icon: "bell.badge.fill",
                    title: Text("Time-sensitive alert"),
                    subtitle: treatment.kind == .vetVisit ? Text("Breaks through Focus so the visit isn’t missed") : Text("Breaks through Focus so a dose isn’t missed"),
                    isOn: Binding(
                        get: { treatment.isTimeSensitive },
                        set: { newValue in
                            treatment.isTimeSensitive = newValue
                            CareActions.saved(context)
                        }
                    )
                )
                .accessibilityIdentifier("treatment.timeSensitive")
            }
        }
    }

    private var prescriberValue: Text {
        let parts = [treatment.prescriber, treatment.clinic].filter { !$0.isEmpty }
        return parts.isEmpty ? Text("Not noted") : Text(verbatim: Fmt.phrases(parts))
    }

    private var startTitle: Text {
        switch treatment.kind {
        case .medicine, .parasite: Text("Started")
        case .vaccine: isRecurring ? Text("First given") : Text("Given on")
        case .vetVisit: Text("Date")
        }
    }

    private var startValue: String {
        treatment.kind == .vetVisit ? Fmt.dayAndTime(day: Fmt.fullDay(treatment.startDate), time: CareFmt.time(treatment.startDate)) : Fmt.fullDay(treatment.startDate)
    }

    @ViewBuilder
    private func history(course: TreatmentCourse, now: Date, calendar: Calendar) -> some View {
        let occurrences = TreatmentScheduling.lastOccurrences(schedule: course.schedule, logs: course.logs, count: 12, now: now, calendar: calendar)
            .filter { readOnly ? ($0.state.isGiven || $0.state == .skipped) : $0.state != .upcoming }
            .reversed()
        if !occurrences.isEmpty {
            ScreenSection(isDosed ? "Dose history" : "History") {
                RowGroup {
                    ForEach(Array(occurrences)) { occurrence in
                        historyRow(occurrence, now: now, calendar: calendar)
                    }
                }
            }
        }
    }

    private func historyRow(_ occurrence: DoseOccurrence, now: Date, calendar: Calendar) -> some View {
        let gentle = treatment.pet?.status == .comfortCare
        var subtitle = ""
        switch occurrence.state {
        case .given, .givenLate:
            if let givenAt = occurrence.givenAt {
                subtitle = String(localized: "Given \(CareFmt.dayAndTimeInSentence(givenAt, now: now, calendar: calendar))")
            }
            if case .givenLate(let days) = occurrence.state {
                subtitle = CareText.lateDetail(days: days)
            }
        case .skipped:
            if let reason = occurrence.skipReason {
                subtitle = CareText.skipReason(reason, sex: treatment.pet?.sex ?? .unknown)
            }
        case .missed:
            subtitle = readOnly ? "" : String(localized: "Tap to log what happened")
        case .due:
            subtitle = readOnly ? "" : String(localized: "Tap to log it")
        case .upcoming:
            break
        }
        let note = CareDoseTarget.existingLog(in: treatment, for: occurrence.scheduledDate, calendar: calendar)?.note ?? ""
        if !note.isEmpty {
            subtitle = subtitle.isEmpty ? note : "\(subtitle) · \(note)"
        }
        let sameYear = calendar.isDate(occurrence.scheduledDate, equalTo: now, toGranularity: .year)
        return CareMedicalRow(
            primary: CareFmt.dayMonth(occurrence.scheduledDate),
            secondary: sameYear ? CareFmt.time(occurrence.scheduledDate) : CareFmt.year(occurrence.scheduledDate),
            title: CareText.badge(for: occurrence.state, gentle: gentle).text,
            subtitle: subtitle,
            rowIdentifier: "treatment.history.row",
            action: {
                guard !readOnly else { return }
                router.present(.logDose(treatment: treatment.id, scheduled: occurrence.scheduledDate))
            }
        )
    }

    @ViewBuilder private var stopOrResume: some View {
        if !treatment.isActive {
            Button("Resume this treatment") {
                setActive(true)
            }
            .buttonStyle(.miagoSecondary)
            .accessibilityIdentifier("treatment.resume")
        } else if isDosed || isRecurring {
            Button("Stop this treatment") {
                confirmsStop = true
            }
            .buttonStyle(.miagoDestructive)
            .accessibilityIdentifier("treatment.stop")
        }
    }

    private func setActive(_ isActive: Bool) {
        treatment.isActive = isActive
        CareActions.saved(context)
    }
}

struct DoseStripView: View {
    let occurrences: [DoseOccurrence]
    let frequency: Frequency
    @ScaledMetric(relativeTo: .caption) private var markSize: CGFloat = 30

    var body: some View {
        ViewThatFits(in: .horizontal) {
            HStack(alignment: .top, spacing: Space.s4) {
                marks
            }
            LazyVGrid(columns: [GridItem(.adaptive(minimum: markSize + Space.s8), spacing: Space.s4, alignment: .top)], alignment: .leading, spacing: Space.s8) {
                marks
            }
        }
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Last doses"))
        .accessibilityValue(Text(verbatim: CareDoseStrip.summary(occurrences, frequency: frequency)))
        .accessibilityIdentifier("treatment.strip")
    }

    private var marks: some View {
        ForEach(occurrences) { occurrence in
            let mark = CareDoseStrip.mark(for: occurrence.state)
            VStack(spacing: Space.s4) {
                ZStack {
                    if mark.isFilled {
                        Circle().fill(mark.tone.background)
                    } else {
                        Circle().strokeBorder(mark.tone.foreground, style: StrokeStyle(lineWidth: 1.5, dash: [3, 3]))
                    }
                    Image(systemName: mark.symbol)
                        .font(.system(size: markSize * (mark.symbol == "circle.fill" ? 0.3 : 0.42), weight: .bold))
                        .foregroundStyle(mark.tone.foreground)
                }
                .frame(width: markSize, height: markSize)
                Text(verbatim: CareDoseStrip.label(for: occurrence, frequency: frequency))
                    .font(.mCaption2)
                    .foregroundStyle(.mTextSecondary)
                    .lineLimit(1)
                    .minimumScaleFactor(0.7)
            }
            .frame(maxWidth: .infinity)
        }
    }
}

struct ParasiteGuidanceCard: View {
    let pet: Pet
    let now: Date

    var body: some View {
        let result = ParasiteGuidance.guidance(for: pet.profile, now: now, calendar: .current)
        let facts = result.facts.filter { !$0.needsReviewBeforeUse }
        var shownIDs: [ReferenceID] = []
        for fact in facts where !shownIDs.contains(fact.reference) { shownIDs.append(fact.reference) }
        let references = ReferenceLibrary.references(shownIDs.isEmpty ? result.references : shownIDs)
        return VStack(alignment: .leading, spacing: Space.s12) {
            HStack(spacing: Space.s8) {
                Image(systemName: "book.closed.fill")
                    .foregroundStyle(Tone.medical.foreground)
                    .accessibilityHidden(true)
                Text("What the guidelines say")
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
            }
            Text(verbatim: CareParasiteText.intro(result, region: pet.region))
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            ForEach(facts) { fact in
                HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                    Text(verbatim: "•")
                        .accessibilityHidden(true)
                    Text(verbatim: CareParasiteText.sentence(fact))
                }
                .font(.mSubheadline)
                .foregroundStyle(.mTextPrimary)
            }
            Text("This is background, not a schedule. Miago doesn’t turn it into reminders: follow the product label and your vet.")
                .font(.mFootnoteEmphasized)
                .foregroundStyle(.mTextPrimary)
            if !result.ageWasKnown {
                WhyLine(text: String(localized: "Without a birthday, the guidance for adults is shown."))
            }
            VStack(alignment: .leading, spacing: 0) {
                ForEach(references) { reference in
                    CitationRow(title: reference.title, detail: reference.detail, url: reference.url)
                }
            }
        }
        .miagoCard()
        .accessibilityIdentifier("treatment.guidelines")
    }
}
