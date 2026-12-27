import MiagoKit
import SwiftData
import SwiftUI

struct VaccineBannerCopy: Equatable {
    var title: String
    var message: String
}

enum RecordsText {
    static func status(_ plan: VaccinePlan) -> String {
        if plan.count(of: .overdue) > 0 { return String(localized: "Overdue") }
        if plan.count(of: .dueNow) > 0 { return String(localized: "Due now") }
        if plan.hasLoggedDoses { return String(localized: "Up to date") }
        return String(localized: "Not added")
    }

    static func basis(_ basis: VaccineBasis) -> String {
        switch basis {
        case .logged:
            String(localized: "Recorded by you.")
        case .coreSeries(_, let intervalWeeksLow, let intervalWeeksHigh, let finalDoseAtOrAfterWeeks):
            String(localized: "Puppy and kitten doses are given every \(intervalWeeksLow) to \(intervalWeeksHigh) weeks, with the last at \(finalDoseAtOrAfterWeeks) weeks or later.")
        case .coreInitialAfterSixteenWeeks(let atOrAfterWeeks):
            String(localized: "A first dose at \(atOrAfterWeeks) weeks or older starts the core vaccines.")
        case .coreSecondDoseForAdultCats(let intervalWeeksLow, let intervalWeeksHigh):
            String(localized: "Adult cats starting the core vaccines have a second dose \(intervalWeeksLow) to \(intervalWeeksHigh) weeks after the first.")
        case .coreFirstBooster(let considerFromWeeks):
            String(localized: "A first booster is considered from \(considerFromWeeks) weeks of age. Guidelines differ on the timing.")
        case .coreAdultBooster(_, let notMoreOftenThanYears):
            String(localized: "Adult core boosters are needed no more often than every \(notMoreOftenThanYears) years.")
        case .rabiesMainlandChinaDogs(let firstDoseAtMonths, let boosterEveryYears):
            boosterEveryYears == 1
                ? String(localized: "For dogs in mainland China: first dose from \(firstDoseAtMonths) months, then yearly. City rules vary.")
                : String(localized: "For dogs in mainland China: first dose from \(firstDoseAtMonths) months, then every \(boosterEveryYears) years. City rules vary.")
        case .rabiesLocalLaw:
            String(localized: "Rabies rules depend on local law.")
        case .leptospirosisWhereEndemic:
            String(localized: "Leptospirosis vaccination depends on local risk.")
        case .felineLeukaemiaWhereEndemic:
            String(localized: "Feline leukaemia vaccination depends on age, outdoor access and local risk.")
        }
    }

    static func nextBanner(_ plan: VaccinePlan, species: Species) -> VaccineBannerCopy {
        let vetFirst = String(localized: "Your vet’s plan comes first.")
        guard let step = plan.nextStep else {
            if plan.needsBirthDate {
                return VaccineBannerCopy(title: String(localized: "Add a birthday to see what comes next"), message: String(localized: "Vaccine timing depends on age. \(vetFirst)"))
            }
            if plan.hasLoggedDoses {
                return VaccineBannerCopy(title: String(localized: "Nothing due in the plan"), message: vetFirst)
            }
            return VaccineBannerCopy(title: String(localized: "Add vaccine dates to see what comes next"), message: vetFirst)
        }
        let name = ReminderText.vaccineStepTitle(step.kind, species: species).lowercasedFirst
        let reason = basis(step.basis)
        switch step.state {
        case .overdue:
            let ended = step.dueWindow?.latest.map { String(localized: "The suggested window ended \(Fmt.fullDay($0)).") } ?? String(localized: "The suggested window has passed.")
            return VaccineBannerCopy(title: String(localized: "Overdue: \(name)"), message: Fmt.sentences(ended, reason, vetFirst))
        case .dueNow:
            let window = step.dueWindow?.latest.map { String(localized: "Suggested by \(Fmt.fullDay($0)).") } ?? String(localized: "It is inside its suggested window.")
            return VaccineBannerCopy(title: String(localized: "Due now: \(name)"), message: Fmt.sentences(window, reason, vetFirst))
        case .upcoming:
            let title: String
            if let latest = step.dueWindow?.latest {
                title = String(localized: "Next: \(name) by \(Fmt.fullDay(latest))")
            } else if let earliest = step.dueWindow?.earliest {
                title = String(localized: "Next: \(name), not before \(Fmt.fullDay(earliest))")
            } else {
                title = String(localized: "Next: \(name)")
            }
            return VaccineBannerCopy(title: title, message: Fmt.sentences(reason, vetFirst))
        case .done:
            return VaccineBannerCopy(title: String(localized: "Done: \(name)"), message: vetFirst)
        case .askVet:
            return VaccineBannerCopy(title: String(localized: "To ask your vet: \(name)"), message: Fmt.sentences(reason, vetFirst))
        }
    }

    static func question(_ step: VaccineStep, petName: String) -> String {
        switch step.kind {
        case .coreSeriesDose, .coreInitialDose, .coreSecondDose, .coreLoggedDose:
            String(localized: "Is another core vaccine dose needed, and when?")
        case .coreFirstBooster:
            String(localized: "When should \(petName) have the first booster?")
        case .coreAdultBooster:
            String(localized: "When is the next core booster due?")
        case .rabiesFirstDose, .rabiesBooster, .rabiesLocalRule:
            String(localized: "Is a rabies vaccine required where you live, and how often?")
        case .leptospirosisDiscussion:
            String(localized: "Is leptospirosis a risk where you live?")
        case .felineLeukaemiaDiscussion:
            String(localized: "Does \(petName) need the feline leukaemia vaccine?")
        }
    }

    static func joined(_ parts: [String?]) -> String {
        parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }
}

enum RecordsSegment: String, CaseIterable, Identifiable, Sendable {
    case vaccines
    case treatments
    case vetVisits

    var id: String { rawValue }

    var label: String {
        switch self {
        case .vaccines: String(localized: "Vaccines")
        case .treatments: String(localized: "Treatments")
        case .vetVisits: String(localized: "Vet visits")
        }
    }
}

struct RecordsScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                RecordsContent(pet: pet)
                    .id(pet.id)
            } else {
                HealthMissingPet()
            }
        }
        .navigationTitle("Records")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct RecordsContent: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @State private var segment: RecordsSegment = .vaccines
    @State private var viewing: PetDocument?

    private var isRemembered: Bool { pet.status == .remembered }

    private func treatments(_ kinds: [TreatmentKind]) -> [Treatment] {
        (pet.treatments ?? [])
            .filter { kinds.contains($0.kind) }
            .sorted { first, second in
                let firstDate = first.lastGivenDate ?? first.startDate
                let secondDate = second.lastGivenDate ?? second.startDate
                if firstDate != secondDate { return firstDate > secondDate }
                return first.name.localizedStandardCompare(second.name) == .orderedAscending
            }
    }

    var body: some View {
        ScreenPages {
            Picker(selection: $segment) {
                ForEach(RecordsSegment.allCases) { option in
                    Text(verbatim: option.label).tag(option)
                }
            } label: {
                Text("Record type")
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("records.segment")
        } leading: {
            switch segment {
            case .vaccines: vaccines
            case .treatments: dosed
            case .vetVisits: visits
            }
        } trailing: {
            documents
            BannerView(
                "Keep your own copy",
                message: "Clinics don’t share records with each other automatically.",
                tone: .neutral,
                icon: "lightbulb.fill"
            )
        }
        .toolbar {
            if !isRemembered {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        add()
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(addLabel)
                    .accessibilityIdentifier("records.add")
                }
            }
        }
        .fullScreenCover(item: $viewing) { document in
            DocumentViewer(document: document, canDelete: !isRemembered)
        }
    }

    private var addLabel: Text {
        switch segment {
        case .vaccines: Text("Add a vaccine")
        case .treatments: Text("Add a treatment")
        case .vetVisits: Text("Add a vet visit")
        }
    }

    private func add() {
        switch segment {
        case .vaccines: router.present(.addTreatment(.vaccine))
        case .treatments: router.present(.addTreatment(.medicine))
        case .vetVisits: router.present(.addTreatment(.vetVisit))
        }
    }

    private func emptyCard(_ message: Text, action: Text) -> some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            message
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
            if !isRemembered {
                Button {
                    add()
                } label: {
                    action
                }
                .buttonStyle(.miagoSmall)
                .accessibilityIdentifier("records.addFirst")
            }
        }
        .miagoCard()
        .accessibilityIdentifier("records.empty")
    }

    private func treatmentRow(_ treatment: Treatment, subtitle: String) -> some View {
        Button {
            router.push(.treatmentDetail(treatment.id))
        } label: {
            DetailRow(
                icon: treatment.kind == .parasite ? "cross.case.fill" : treatment.kind.symbol,
                title: Text(verbatim: treatment.name.isEmpty ? treatment.kind.label : treatment.name),
                subtitle: Text(verbatim: subtitle)
            )
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("records.row")
    }

    @ViewBuilder private var vaccines: some View {
        let records = treatments([.vaccine])
        let plan = Vaccines.plan(profile: pet.profile, records: pet.vaccineRecords, now: pet.passedDate ?? .now, calendar: .current)
        if records.isEmpty {
            emptyCard(Text("No vaccines recorded yet. Copy the dates from the vaccination booklet."), action: Text("Add a vaccine"))
        } else {
            RowGroup {
                ForEach(records) { treatment in
                    treatmentRow(treatment, subtitle: RecordsText.joined([
                        Fmt.fullDay(treatment.lastGivenDate ?? treatment.startDate),
                        treatment.clinic,
                        treatment.note.lowercasedFirst
                    ]))
                }
            }
        }
        if !isRemembered {
            let banner = RecordsText.nextBanner(plan, species: pet.species)
            Button {
                router.push(.vaccinePlan)
            } label: {
                Banner.View(tone: .medical, icon: "calendar.badge.clock", title: LocalizedStringKey(banner.title), message: LocalizedStringKey(banner.message)) {
                    EmptyView()
                }
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Opens the vaccine plan"))
            .accessibilityIdentifier("records.next")
            let questions = plan.steps(in: .askVet)
            if !questions.isEmpty {
                VStack(alignment: .leading, spacing: Space.s8) {
                    GroupLabel("To ask your vet")
                    RowGroup {
                        ForEach(questions) { step in
                            DetailRow(
                                icon: "questionmark.bubble.fill",
                                tone: .medical,
                                title: Text(verbatim: RecordsText.question(step, petName: pet.name)),
                                subtitle: Text(verbatim: RecordsText.basis(step.basis)),
                                showsChevron: false
                            )
                            .accessibilityElement(children: .combine)
                        }
                    }
                }
                .accessibilityIdentifier("records.questions")
            }
        }
    }

    @ViewBuilder private var dosed: some View {
        let records = treatments([.medicine, .parasite])
        if records.isEmpty {
            emptyCard(Text("No medicines or parasite treatments yet."), action: Text("Add a treatment"))
        } else {
            RowGroup {
                ForEach(records) { treatment in
                    treatmentRow(treatment, subtitle: RecordsText.joined([
                        treatment.frequency.label,
                        treatment.lastGivenDate.map { String(localized: "last given \(Fmt.fullDay($0))") } ?? String(localized: "no dose logged yet"),
                        treatment.isActive ? nil : String(localized: "ended"),
                        treatment.clinic
                    ]))
                }
            }
        }
    }

    @ViewBuilder private var visits: some View {
        let records = treatments([.vetVisit])
        let events = (pet.healthEvents ?? []).filter { $0.kind == .vetVisit }.sorted { $0.date > $1.date }
        if records.isEmpty && events.isEmpty {
            emptyCard(Text("No vet visits yet. Add one to keep the date, clinic and what was said."), action: Text("Add a vet visit"))
        } else {
            RowGroup {
                ForEach(records) { treatment in
                    treatmentRow(treatment, subtitle: RecordsText.joined([
                        Fmt.fullDay(treatment.startDate),
                        treatment.clinic,
                        treatment.note
                    ]))
                }
                ForEach(events) { event in
                    DetailRow(
                        icon: "stethoscope",
                        title: Text(verbatim: event.title.isEmpty ? String(localized: "Vet visit") : event.title),
                        subtitle: Text(verbatim: RecordsText.joined([Fmt.fullDay(event.date), event.detail])),
                        showsChevron: false
                    )
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var documents: some View {
        let items = (pet.documents ?? []).sorted { $0.date > $1.date }
        return ScreenSection("Documents") {
            if items.isEmpty && isRemembered {
                Text("No documents were saved.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.horizontal, Space.s4)
            } else {
                RowGroup {
                    ForEach(items) { document in
                        Button {
                            viewing = document
                        } label: {
                            HStack(spacing: Space.s12) {
                                PhotoView(data: document.image, placeholderSymbol: "doc.text.fill")
                                    .frame(width: 40, height: 40)
                                    .clipShape(RoundedRectangle(cornerRadius: Radius.r8, style: .continuous))
                                    .accessibilityHidden(true)
                                VStack(alignment: .leading, spacing: Space.s2) {
                                    Text(verbatim: document.title.isEmpty ? String(localized: "Document") : document.title)
                                        .font(.mBody)
                                        .foregroundStyle(.mTextPrimary)
                                    Text("Photo · added \(Fmt.fullDay(document.date))")
                                        .font(.mFootnote)
                                        .foregroundStyle(.mTextSecondary)
                                }
                                .multilineTextAlignment(.leading)
                                Spacer(minLength: Space.s8)
                                Image(systemName: "chevron.right")
                                    .font(.footnote.weight(.semibold))
                                    .foregroundStyle(.mTextTertiary)
                                    .accessibilityHidden(true)
                            }
                            .padding(.vertical, Space.s12)
                            .padding(.horizontal, Space.s16)
                            .frame(minHeight: 56)
                            .contentShape(Rectangle())
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("records.document")
                    }
                    if !isRemembered {
                        Button {
                            router.present(.addDocument)
                        } label: {
                            DetailRow(icon: "doc.badge.plus", title: Text("Add a document or photo"), showsChevron: false)
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("records.addDocument")
                    }
                }
            }
        }
    }
}

private struct DocumentViewer: View {
    let document: PetDocument
    let canDelete: Bool
    @Environment(\.dismiss) private var dismiss
    @Environment(\.modelContext) private var context
    @State private var zoom: CGFloat = 1
    @State private var confirmDelete = false

    var body: some View {
        NavigationStack {
            ZStack {
                Color.black.ignoresSafeArea()
                if let image = PhotoCodec.image(from: document.image) {
                    Image(uiImage: image)
                        .resizable()
                        .scaledToFit()
                        .scaleEffect(zoom)
                        .gesture(
                            MagnifyGesture()
                                .onChanged { value in zoom = min(max(value.magnification, 1), 4) }
                                .onEnded { _ in withAnimation(.snappy) { zoom = 1 } }
                        )
                        .accessibilityLabel(Text(verbatim: document.title))
                        .accessibilityIdentifier("document.image")
                } else {
                    Text("This document has no photo.")
                        .font(.mBody)
                        .foregroundStyle(.white)
                }
            }
            .navigationTitle(Text(verbatim: document.title))
            .navigationBarTitleDisplayMode(.inline)
            .toolbarColorScheme(.dark, for: .navigationBar)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button {
                        dismiss()
                    } label: {
                        Image(systemName: "xmark")
                    }
                    .accessibilityLabel(Text("Close"))
                    .accessibilityIdentifier("document.close")
                }
                if canDelete {
                    ToolbarItem(placement: .destructiveAction) {
                        Button {
                            confirmDelete = true
                        } label: {
                            Image(systemName: "trash")
                        }
                        .accessibilityLabel(Text("Delete document"))
                        .accessibilityIdentifier("document.delete")
                    }
                }
            }
            .confirmationDialog("Delete this document?", isPresented: $confirmDelete, titleVisibility: .visible) {
                Button("Delete", role: .destructive) {
                    context.delete(document)
                    CareActions.saved(context)
                    dismiss()
                }
                Button("Cancel", role: .cancel) {}
            } message: {
                Text("The photo is removed from Miago. Your own copy is not affected.")
            }
        }
    }
}
