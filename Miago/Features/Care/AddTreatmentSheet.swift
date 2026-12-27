import MiagoKit
import SwiftData
import SwiftUI

struct AddTreatmentSheet: View {
    let kind: TreatmentKind?
    private let editing: Treatment?
    private let onDeleted: () -> Void
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    init(kind: TreatmentKind?) {
        self.kind = kind
        editing = nil
        onDeleted = {}
    }

    init(editing: Treatment, onDeleted: @escaping () -> Void = {}) {
        kind = editing.kind
        self.editing = editing
        self.onDeleted = onDeleted
    }

    var body: some View {
        if let pet = editing?.pet ?? CurrentPet.resolve(pets, settings: settings) {
            TreatmentForm(pet: pet, draft: TreatmentDraft(kind: kind ?? .medicine, pet: pet, editing: editing), editing: editing, onDeleted: onDeleted)
        } else {
            SheetScaffold(title: "Add treatment") {
                EmptyStateView(icon: "cross.case.fill", tone: .medical, title: "No pet yet", message: "Add a pet first, then add their treatments here.")
            }
        }
    }
}

enum TreatmentFrequencyMode: String, CaseIterable, Hashable {
    case daily
    case monthly
    case custom
}

struct TreatmentDraft {
    static let maxTimesPerDay = 6
    static let defaultMinutes = [480, 1200, 840, 660, 1020, 1380]

    var kind: TreatmentKind
    var name = ""
    var doseText = "1"
    var doseUnit = ""
    var withFood = false
    var vaccineType: VaccineType = .coreCombination
    var givenOn: Date = .now
    var clinic = ""
    var visitDate: Date
    var mode: TreatmentFrequencyMode = .daily
    var customInterval = 2
    var customUnit: FrequencyUnit = .day
    var timesPerDay = 1
    var times: [Date]
    var startDay: Date = .now
    var hasEnd = false
    var endDay: Date
    var prescriber = ""
    var timeSensitive = true

    init(kind: TreatmentKind, pet: Pet, editing: Treatment?, now: Date = .now, calendar: Calendar = .current) {
        self.kind = kind
        times = Self.defaultMinutes.map { Fmt.date(on: now, minuteOfDay: $0, calendar: calendar) }
        let tomorrow = calendar.date(byAdding: .day, value: 1, to: calendar.startOfDay(for: now)) ?? now
        visitDate = Fmt.date(on: tomorrow, minuteOfDay: 600, calendar: calendar)
        endDay = calendar.date(byAdding: .day, value: 7, to: now) ?? now
        clinic = pet.vetClinic
        guard let editing else { return }
        name = editing.name
        doseText = Fmt.number(editing.doseAmount, maxFraction: 2)
        doseUnit = editing.doseUnit
        withFood = editing.withFood
        vaccineType = editing.vaccineType
        clinic = editing.clinic
        prescriber = editing.prescriber
        timeSensitive = editing.isTimeSensitive
        startDay = editing.startDate
        visitDate = editing.startDate
        let givenLog = (editing.doses ?? []).filter { $0.status == .given }.max { $0.scheduledDate < $1.scheduledDate }
        givenOn = givenLog?.givenAt ?? editing.startDate
        if let end = editing.endDate {
            hasEnd = true
            endDay = end
        }
        let minutes = Array(Set(editing.minutesOfDay.filter { (0...1439).contains($0) })).sorted()
        let frequency = editing.frequency
        timesPerDay = min(max(1, minutes.count), Self.maxTimesPerDay)
        for (index, minute) in minutes.prefix(Self.maxTimesPerDay).enumerated() {
            times[index] = Fmt.date(on: now, minuteOfDay: minute, calendar: calendar)
        }
        switch frequency.unit {
        case .day:
            if frequency.interval == 1, timesPerDay == 1 {
                mode = .daily
            } else {
                mode = .custom
                customUnit = .day
                customInterval = frequency.interval
            }
        case .week:
            mode = .custom
            customUnit = .week
            customInterval = frequency.interval
        case .month:
            if frequency.interval == 1, timesPerDay == 1 {
                mode = .monthly
            } else {
                mode = .custom
                customUnit = .month
                customInterval = frequency.interval
            }
        case .year:
            mode = .custom
            customUnit = .month
            customInterval = frequency.interval * 12
        case .once:
            mode = .daily
        }
    }

    var isDosed: Bool { kind == .medicine || kind == .parasite }

    var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }

    var doseAmount: Double? {
        guard let value = CareNumber.parse(doseText), value > 0, value.isFinite else { return nil }
        return value
    }

    func minutes(calendar: Calendar = .current) -> [Int] {
        let count = mode == .custom ? timesPerDay : 1
        return times.prefix(count).map { Fmt.minuteOfDay($0, calendar: calendar) }
    }

    var frequency: Frequency {
        switch mode {
        case .daily: .daily
        case .monthly: .monthly
        case .custom: Frequency(unit: customUnit, interval: customInterval, timesPerDay: timesPerDay)
        }
    }

    var nameError: LocalizedStringKey? {
        guard trimmedName.isEmpty else { return nil }
        switch kind {
        case .medicine, .parasite: return "Enter the name on the label."
        case .vaccine: return vaccineType == .other ? "Enter the vaccine’s name." : nil
        case .vetVisit: return nil
        }
    }

    var doseError: LocalizedStringKey? {
        guard isDosed else { return nil }
        let unit = doseUnit.trimmingCharacters(in: .whitespacesAndNewlines)
        let text = doseText.trimmingCharacters(in: .whitespacesAndNewlines)
        if unit.isEmpty, text.isEmpty { return nil }
        return doseAmount == nil ? "Enter the amount on the label, above 0." : nil
    }

    func timesError(calendar: Calendar = .current) -> LocalizedStringKey? {
        guard isDosed else { return nil }
        let all = minutes(calendar: calendar)
        return Set(all).count == all.count ? nil : "Two doses have the same time."
    }

    func endError(calendar: Calendar = .current) -> LocalizedStringKey? {
        guard isDosed, hasEnd else { return nil }
        return calendar.startOfDay(for: endDay) < calendar.startOfDay(for: startDay) ? "The end date is before the start." : nil
    }

    func isValid(calendar: Calendar = .current) -> Bool {
        nameError == nil && doseError == nil && timesError(calendar: calendar) == nil && endError(calendar: calendar) == nil
    }

    func apply(to treatment: Treatment, now: Date = .now, calendar: Calendar = .current) {
        treatment.kind = kind
        let trimmedClinic = clinic.trimmingCharacters(in: .whitespacesAndNewlines)
        switch kind {
        case .medicine, .parasite:
            treatment.name = trimmedName
            treatment.prescriber = prescriber.trimmingCharacters(in: .whitespacesAndNewlines)
            treatment.doseUnit = doseUnit.trimmingCharacters(in: .whitespacesAndNewlines)
            treatment.doseAmount = doseAmount ?? 1
            treatment.withFood = withFood
            let sorted = minutes(calendar: calendar).sorted()
            treatment.frequency = frequency
            treatment.minutesOfDay = sorted
            treatment.startDate = Fmt.date(on: startDay, minuteOfDay: sorted.first ?? 480, calendar: calendar)
            treatment.endDate = hasEnd ? calendar.startOfDay(for: endDay) : nil
            treatment.isTimeSensitive = timeSensitive
        case .vaccine:
            treatment.clinic = trimmedClinic
            treatment.name = trimmedName.isEmpty ? CareText.defaultVaccineName(vaccineType) : trimmedName
            treatment.vaccineType = vaccineType
            let given = givenDate(now: now, calendar: calendar)
            let logs = (treatment.doses ?? []).filter { !$0.isDeleted }
            if logs.count <= 1 {
                if logs.isEmpty { treatment.frequency = .once }
                treatment.startDate = given
                treatment.minutesOfDay = [Fmt.minuteOfDay(given, calendar: calendar)]
                treatment.endDate = nil
            }
            if let log = logs.filter({ $0.status == .given }).max(by: { $0.scheduledDate < $1.scheduledDate }) {
                if logs.count == 1 { log.scheduledDate = given }
                if !calendar.isDate(log.givenAt ?? .distantPast, inSameDayAs: given) {
                    log.givenAt = given
                    log.wasEdited = true
                }
            } else if logs.isEmpty {
                let log = DoseLog(scheduledDate: given, status: .given, givenAt: given, loggedAt: now)
                log.treatment = treatment
                treatment.modelContext?.insert(log)
            }
        case .vetVisit:
            treatment.clinic = trimmedClinic
            treatment.name = trimmedName.isEmpty ? String(localized: "Vet visit") : trimmedName
            treatment.frequency = .once
            treatment.startDate = visitDate
            treatment.minutesOfDay = [Fmt.minuteOfDay(visitDate, calendar: calendar)]
            treatment.endDate = nil
            treatment.isTimeSensitive = timeSensitive
        }
    }

    func givenDate(now: Date, calendar: Calendar) -> Date {
        if calendar.isDate(givenOn, inSameDayAs: now) { return min(givenOn, now) }
        return Fmt.date(on: givenOn, minuteOfDay: 720, calendar: calendar)
    }
}

private struct TreatmentForm: View {
    let pet: Pet
    let editing: Treatment?
    let onDeleted: () -> Void
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @State private var draft: TreatmentDraft
    @State private var showsErrors = false
    @State private var saveFailed = false
    @State private var confirmsDelete = false

    init(pet: Pet, draft: TreatmentDraft, editing: Treatment?, onDeleted: @escaping () -> Void) {
        self.pet = pet
        self.editing = editing
        self.onDeleted = onDeleted
        _draft = State(initialValue: draft)
    }

    var body: some View {
        SheetScaffold(title: editing == nil ? "Add treatment" : "Edit treatment", confirmTitle: "Save", onConfirm: save) {
            if saveFailed { CareSaveFailedBanner() }
            if editing == nil { kindTiles }
            nameField
            switch draft.kind {
            case .medicine, .parasite:
                doseFields
                frequencySection
                scheduleRows
                prescriberField
            case .vaccine:
                vaccineFields
            case .vetVisit:
                visitFields
            }
            BannerView(
                "Enter what your vet or the label says",
                message: "Miago keeps the schedule. It doesn’t suggest medicines or doses.",
                tone: .neutral,
                icon: "info.circle.fill"
            )
            if editing != nil {
                Button(role: .destructive) {
                    confirmsDelete = true
                } label: {
                    Text("Delete this treatment")
                }
                .buttonStyle(.miagoDestructive)
                .accessibilityIdentifier("treatment.delete")
            }
        }
        .confirmationDialog("Delete this treatment?", isPresented: $confirmsDelete, titleVisibility: .visible) {
            Button("Delete treatment and its history", role: .destructive) { delete() }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("This removes the treatment and every dose logged for it. To keep the history, stop the treatment instead.")
        }
    }

    private var kindTiles: some View {
        LazyVGrid(columns: Array(repeating: GridItem(.flexible(), spacing: Space.s8), count: dynamicTypeSize.isAccessibilitySize ? 2 : 4), spacing: Space.s8) {
            ForEach(TreatmentKind.allCases, id: \.self) { kind in
                let isSelected = draft.kind == kind
                Button {
                    draft.kind = kind
                } label: {
                    VStack(spacing: Space.s4) {
                        Image(systemName: kind.symbol)
                            .font(.title3)
                            .accessibilityHidden(true)
                        Text(verbatim: kind.label)
                            .font(.mCaptionEmphasized)
                            .multilineTextAlignment(.center)
                    }
                    .foregroundStyle(isSelected ? Tone.medical.foreground : Color.mTextSecondary)
                    .frame(maxWidth: .infinity, minHeight: 64)
                    .padding(.vertical, Space.s4)
                    .background(isSelected ? Tone.medical.background : Color.mCard, in: RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
                    .overlay {
                        RoundedRectangle(cornerRadius: Radius.r16, style: .continuous)
                            .strokeBorder(isSelected ? Tone.medical.foreground : Color.mBorderStrong, lineWidth: isSelected ? 2 : 1)
                    }
                    .contentShape(RoundedRectangle(cornerRadius: Radius.r16, style: .continuous))
                }
                .buttonStyle(.plain)
                .accessibilityAddTraits(isSelected ? .isSelected : [])
                .accessibilityIdentifier("treatment.kind.\(kind.rawValue)")
            }
        }
    }

    @ViewBuilder private var nameField: some View {
        switch draft.kind {
        case .medicine, .parasite:
            MiagoField(label: "Name", error: showsErrors ? draft.nameError : nil) {
                TextField("e.g. the name on the label", text: $draft.name)
                    .textInputAutocapitalization(.sentences)
                    .accessibilityIdentifier("treatment.name")
            }
        case .vaccine:
            MiagoField(label: draft.vaccineType == .other ? "Name" : "Name (optional)", error: showsErrors ? draft.nameError : nil) {
                TextField("e.g. the name on the vaccine record", text: $draft.name)
                    .textInputAutocapitalization(.sentences)
                    .accessibilityIdentifier("treatment.name")
            }
        case .vetVisit:
            MiagoField(label: "Reason for the visit") {
                TextField("e.g. Yearly check-up", text: $draft.name)
                    .textInputAutocapitalization(.sentences)
                    .accessibilityIdentifier("treatment.name")
            }
        }
    }

    private var doseFields: some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s12))
            : AnyLayout(HStackLayout(alignment: .top, spacing: Space.s12))
        return layout {
            MiagoField(label: "Dose", error: showsErrors ? draft.doseError : nil) {
                HStack(spacing: Space.s8) {
                    TextField("1", text: $draft.doseText)
                        .keyboardType(.decimalPad)
                        .frame(maxWidth: 64)
                        .accessibilityLabel(Text("Dose amount"))
                        .accessibilityIdentifier("treatment.doseAmount")
                    TextField("tablet", text: $draft.doseUnit)
                        .textInputAutocapitalization(.never)
                        .multilineTextAlignment(.trailing)
                        .accessibilityLabel(Text("Dose unit"))
                        .accessibilityIdentifier("treatment.doseUnit")
                }
            }
            MiagoField(label: "With") {
                Picker(selection: $draft.withFood) {
                    Text(verbatim: String(localized: "treatment.with.food", defaultValue: "Food", comment: "Option for a medicine that is given with food")).tag(true)
                    Text("Not noted").tag(false)
                } label: {
                    Text("With")
                }
                .pickerStyle(.menu)
                .tint(.mTextPrimary)
                .frame(maxWidth: .infinity, alignment: .leading)
                .accessibilityIdentifier("treatment.withFood")
            }
        }
    }

    private var frequencySection: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel("How often")
            Picker(selection: $draft.mode) {
                Text("Daily").tag(TreatmentFrequencyMode.daily)
                Text("Monthly").tag(TreatmentFrequencyMode.monthly)
                Text("Custom").tag(TreatmentFrequencyMode.custom)
            } label: {
                Text("How often")
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("treatment.frequency")
            if draft.mode == .custom {
                RowGroup {
                    CareStepperRow(
                        title: Text("Repeats"),
                        valueText: CareText.capitalizedSentence(CareText.frequencyPhrase(Frequency(unit: draft.customUnit, interval: draft.customInterval))),
                        value: $draft.customInterval,
                        range: 1...60
                    )
                    .accessibilityIdentifier("treatment.customInterval")
                    Picker(selection: $draft.customUnit) {
                        Text("Days").tag(FrequencyUnit.day)
                        Text("Weeks").tag(FrequencyUnit.week)
                        Text("Months").tag(FrequencyUnit.month)
                    } label: {
                        Text("Unit")
                    }
                    .pickerStyle(.segmented)
                    .padding(.vertical, Space.s8)
                    .padding(.horizontal, Space.s16)
                    .accessibilityIdentifier("treatment.customUnit")
                    CareStepperRow(
                        title: Text("Doses on those days"),
                        valueText: Count.doses(draft.timesPerDay),
                        value: $draft.timesPerDay,
                        range: 1...TreatmentDraft.maxTimesPerDay
                    )
                    .accessibilityIdentifier("treatment.timesPerDay")
                }
            }
        }
    }

    private var scheduleRows: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            RowGroup {
                CareTimeRow(icon: "calendar", title: Text("Starts"), date: $draft.startDay, components: .date)
                    .accessibilityIdentifier("treatment.starts")
                let count = draft.mode == .custom ? draft.timesPerDay : 1
                ForEach(0..<count, id: \.self) { index in
                    CareTimeRow(icon: "clock.fill", title: count == 1 ? Text("Time") : Text("Dose \(index + 1)"), date: $draft.times[index])
                        .accessibilityIdentifier("treatment.time.\(index)")
                }
                ToggleRow(icon: "calendar.badge.checkmark", title: Text("Has an end date"), isOn: $draft.hasEnd)
                    .accessibilityIdentifier("treatment.hasEnd")
                if draft.hasEnd {
                    CareTimeRow(title: Text("Ends"), date: $draft.endDay, components: .date)
                        .accessibilityIdentifier("treatment.ends")
                }
                ToggleRow(
                    icon: "bell.badge.fill",
                    title: Text("Time-sensitive alert"),
                    subtitle: Text("Breaks through Focus so a dose isn’t missed"),
                    isOn: $draft.timeSensitive
                )
                .accessibilityIdentifier("treatment.timeSensitive")
            }
            if showsErrors, let error = draft.timesError() ?? draft.endError() {
                Text(error)
                    .font(.mCaption)
                    .foregroundStyle(Tone.urgent.foreground)
                    .padding(.horizontal, Space.s4)
                    .accessibilityIdentifier("treatment.scheduleError")
            }
        }
    }

    private var prescriberField: some View {
        MiagoField(label: "Prescribed by (optional)") {
            TextField(pet.vetName.isEmpty ? String(localized: "e.g. your vet’s name") : pet.vetName, text: $draft.prescriber)
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier("treatment.prescriber")
        }
    }

    @ViewBuilder private var vaccineFields: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel("Type")
            FlowLayout {
                ForEach(VaccineType.allCases, id: \.self) { type in
                    CareChoiceChip(title: CareText.vaccineTypeLabel(type), isSelected: draft.vaccineType == type, tone: .medical) {
                        draft.vaccineType = type
                    }
                    .accessibilityIdentifier("treatment.vaccineType.\(type.rawValue)")
                }
            }
        }
        RowGroup {
            CareTimeRow(icon: "calendar", title: Text("Given on"), date: $draft.givenOn, components: .date, range: Date.distantPast...Date.now)
                .accessibilityIdentifier("treatment.givenOn")
        }
        clinicField
        WhyLine(text: String(localized: "Saving adds this to \(pet.name)’s vaccine record and marks the matching step in the vaccine plan as done."))
            .padding(.horizontal, Space.s4)
    }

    @ViewBuilder private var visitFields: some View {
        RowGroup {
            CareTimeRow(icon: "calendar", title: Text("Date and time"), date: $draft.visitDate, components: [.date, .hourAndMinute])
                .accessibilityIdentifier("treatment.visitDate")
            ToggleRow(
                icon: "bell.badge.fill",
                title: Text("Time-sensitive alert"),
                subtitle: Text("Breaks through Focus so the visit isn’t missed"),
                isOn: $draft.timeSensitive
            )
            .accessibilityIdentifier("treatment.timeSensitive")
        }
        clinicField
    }

    private var clinicField: some View {
        MiagoField(label: "Clinic (optional)") {
            TextField("e.g. the clinic’s name", text: $draft.clinic)
                .textInputAutocapitalization(.words)
                .accessibilityIdentifier("treatment.clinic")
        }
    }

    private func save() {
        guard draft.isValid() else {
            showsErrors = true
            return
        }
        let treatment: Treatment
        if let editing {
            treatment = editing
        } else {
            treatment = Treatment(kind: draft.kind, name: draft.trimmedName)
            treatment.pet = pet
            treatment.isComfortCare = pet.status == .comfortCare && draft.isDosed
            context.insert(treatment)
        }
        draft.apply(to: treatment)
        if CareSave.commit(context) {
            dismiss()
        } else {
            saveFailed = true
        }
    }

    private func delete() {
        guard let editing else { return }
        context.delete(editing)
        if CareSave.commit(context) {
            dismiss()
            onDeleted()
        } else {
            saveFailed = true
        }
    }
}
