import MiagoKit
import SwiftData
import SwiftUI

struct FindingDetailScreen: View {
    let recordID: UUID
    let findingID: String
    @Query private var records: [AssessmentRecord]

    init(recordID: UUID, findingID: String) {
        self.recordID = recordID
        self.findingID = findingID
        _records = Query(filter: #Predicate<AssessmentRecord> { $0.id == recordID })
    }

    var body: some View {
        Group {
            if let record = records.first,
               let pet = record.pet,
               let report = try? AssessmentReport.decoded(from: record.payload),
               let finding = FindingID(rawValue: findingID).flatMap(report.finding) {
                FindingDetailContent(pet: pet, report: report, finding: finding)
            } else {
                ScreenScroll {
                    EmptyStateView(icon: "doc.text.magnifyingglass", title: "This result isn’t available", message: "Run the health check again to see how each result was worked out.")
                }
            }
        }
        .navigationTitle("How we got this")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct FindingDetailContent: View {
    let pet: Pet
    let report: AssessmentReport
    let finding: Finding
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL

    private var words: FindingContext { FindingContext(pet: pet, settings: settings) }
    private var isRemembered: Bool { pet.status == .remembered }

    var body: some View {
        let copy = FindingText.copy(finding, context: words)
        ScreenPages {
            VStack(alignment: .leading, spacing: Space.s8) {
                Chip(LocalizedStringKey(FindingText.statusLabel(finding.status)), tone: FindingText.tone(finding.status), icon: FindingText.symbol(finding.status))
                Text(verbatim: copy.title)
                    .font(.mTitle1)
                    .foregroundStyle(.mTextPrimary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("finding.title")
                Text(verbatim: copy.summary)
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
            }
        } leading: {
            dataSection
            methodSection
        } trailing: {
            referenceSection
            actionSection
            caveatSection
            BannerView("Guidance, not a diagnosis", tone: .neutral)
        }
    }

    private var dataSection: some View {
        ScreenSection("Your data") {
            RowGroup {
                ForEach(Array(finding.evidence.enumerated()), id: \.offset) { _, point in
                    let row = FindingText.dataRow(point, context: words)
                    DetailRow(
                        icon: row.icon,
                        title: Text(verbatim: row.title),
                        subtitle: row.detail.map { Text(verbatim: $0) },
                        value: Text(verbatim: row.value),
                        showsChevron: false
                    )
                    .accessibilityElement(children: .combine)
                }
                DetailRow(
                    icon: pet.species.symbol,
                    title: Text("Species and age"),
                    value: Text(verbatim: speciesAndAge),
                    showsChevron: false
                )
                .accessibilityElement(children: .combine)
                if breedWasIgnored {
                    DetailRow(
                        icon: "camera.fill",
                        title: Text("Breed"),
                        subtitle: Text("Not used — suggested from a photo, so not relied on"),
                        value: Text("Not used"),
                        showsChevron: false
                    )
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("finding.breed")
                } else if report.breedDataUsed {
                    DetailRow(
                        icon: "camera.fill",
                        title: Text("Breed"),
                        subtitle: Text("Confirmed by you, so used for life stage"),
                        value: Text(verbatim: pet.breedLabel),
                        showsChevron: false
                    )
                    .accessibilityElement(children: .combine)
                }
            }
        }
    }

    private var breedWasIgnored: Bool {
        report.breedDataIgnoredAsUnverified || (pet.breedSource == .photoSuggestion && !pet.breedIDs.isEmpty)
    }

    private var speciesAndAge: String {
        var parts = [pet.species.label]
        if let birthDate = pet.birthDate {
            parts.append(Fmt.age(from: birthDate, to: report.date))
        } else {
            parts.append(String(localized: "age not set"))
        }
        return parts.joined(separator: " · ")
    }

    @ViewBuilder private var methodSection: some View {
        if !finding.method.isEmpty {
            ScreenSection("Method") {
                VStack(alignment: .leading, spacing: Space.s12) {
                    ForEach(Array(finding.method.enumerated()), id: \.offset) { _, step in
                        let line = FindingText.method(step, context: words)
                        VStack(alignment: .leading, spacing: Space.s8) {
                            Text(verbatim: line.text)
                                .font(.mSubheadline)
                                .foregroundStyle(.mTextSecondary)
                                .fixedSize(horizontal: false, vertical: true)
                            if let formula = line.formula {
                                Text(verbatim: formula)
                                    .font(.mSubheadlineEmphasized)
                                    .foregroundStyle(.mTextPrimary)
                                    .fixedSize(horizontal: false, vertical: true)
                                    .padding(Space.s12)
                                    .frame(maxWidth: .infinity, alignment: .leading)
                                    .background(.mSunken, in: RoundedRectangle(cornerRadius: Radius.r12, style: .continuous))
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
                .miagoCard()
                .accessibilityIdentifier("finding.method")
            }
        }
    }

    private var referenceSection: some View {
        ScreenSection("Reference") {
            if finding.references.isEmpty && finding.alternativeRanges.isEmpty {
                HStack(alignment: .top, spacing: Space.s12) {
                    IconTile(systemName: "calendar", tone: .medical, size: 34)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text("From the schedule you entered")
                            .font(.mSubheadlineEmphasized)
                            .foregroundStyle(.mTextPrimary)
                        Text("This result compares your own schedule with the dose log, so there is no guideline to cite.")
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                            .fixedSize(horizontal: false, vertical: true)
                    }
                }
                .miagoCard()
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("finding.ownSchedule")
            } else {
                RowGroup {
                    ForEach(ReferenceLibrary.references(finding.references)) { reference in
                        CitationRow(title: reference.title, detail: reference.detail, url: reference.url)
                            .padding(.horizontal, Space.s16)
                            .padding(.vertical, Space.s4)
                    }
                    ForEach(Array(finding.alternativeRanges.enumerated()), id: \.offset) { _, range in
                        let copy = FindingText.alternative(range, context: words)
                        CitationRow(title: copy.title, detail: copy.detail, url: ReferenceLibrary.reference(range.reference).url)
                            .padding(.horizontal, Space.s16)
                            .padding(.vertical, Space.s4)
                    }
                }
            }
        }
    }

    @ViewBuilder private var actionSection: some View {
        if !finding.actions.isEmpty {
            ScreenSection("What you can do") {
                RowGroup {
                    ForEach(finding.actions, id: \.self) { action in
                        actionRow(action)
                    }
                }
            }
        }
    }

    private var weighInRoutine: RoutineReminder? {
        (pet.routines ?? []).first { $0.kind == .weighIn }
    }

    private func actionCopy(_ action: SuggestedAction) -> FindingActionCopy {
        var copy = FindingText.action(action, context: words)
        switch action {
        case .keepTreatsWithinAllowance:
            if let allowance = pet.treatAllowance() {
                copy.detail = String(localized: "About \(Fmt.kcal(allowance.kcal)) a day for \(pet.name).")
            }
        case .logWeightRegularly:
            if let routine = weighInRoutine, routine.isEnabled {
                copy.title = String(localized: "Weigh \(routine.frequency.label.lowercasedFirst)")
                copy.detail = routine.notify ? String(localized: "Miago will remind you.") : String(localized: "It is on your routine list.")
            } else if !isRemembered {
                copy.detail = String(localized: "Add a weigh-in reminder.")
            }
        case .seeVetNow, .seeVetSoon, .talkToVet, .talkToVetAboutWeight, .doBodyConditionCheck, .logWeight, .logSnacks,
             .addVaccineRecords, .askVetAboutVaccines, .askVetAboutParasiteControl, .addParasiteSchedule, .logDueDose,
             .askVetAboutMissedDoses, .askVetBeforeChangingDoses, .enterMedicineScheduleIfAny, .runSymptomCheck,
             .completeFollowUpCheck, .keepWatching, .logAppetite, .logWater, .startToothBrushing, .brushTeethDaily,
             .addBirthDate, .keepGoing:
            break
        }
        return copy
    }

    private func handler(_ action: SuggestedAction) -> (() -> Void)? {
        guard !isRemembered else { return nil }
        switch action {
        case .seeVetNow, .seeVetSoon:
            let digits = pet.vetPhone.filter { $0.isNumber || $0 == "+" }
            guard !digits.isEmpty, let url = URL(string: "tel:\(digits)") else { return nil }
            return { openURL(url) }
        case .talkToVet, .talkToVetAboutWeight, .askVetAboutParasiteControl, .askVetAboutMissedDoses, .askVetBeforeChangingDoses,
             .keepWatching, .keepGoing, .logAppetite, .logWater:
            return nil
        case .doBodyConditionCheck:
            return { router.push(.bodyCondition) }
        case .logWeight:
            return { router.present(.logWeight) }
        case .logWeightRegularly:
            if let routine = weighInRoutine {
                return { router.present(.reminderDetail(routine: routine.id)) }
            }
            return { router.present(.editRoutine(nil)) }
        case .logSnacks, .keepTreatsWithinAllowance:
            return { HealthNavigation.openCare(.snacks, router: router) }
        case .addVaccineRecords:
            return { router.present(.addTreatment(.vaccine)) }
        case .askVetAboutVaccines:
            return { router.push(.vaccinePlan) }
        case .addParasiteSchedule:
            return { router.present(.addTreatment(.parasite)) }
        case .enterMedicineScheduleIfAny:
            return { router.present(.addTreatment(.medicine)) }
        case .logDueDose:
            var earliest: (treatment: UUID, scheduled: Date)?
            for treatment in pet.activeTreatments where treatment.isDosed {
                guard let occurrence = treatment.nextDue(), occurrence.state == .due else { continue }
                if let current = earliest, current.scheduled <= occurrence.scheduledDate { continue }
                earliest = (treatment.id, occurrence.scheduledDate)
            }
            if let earliest {
                return { router.present(.logDose(treatment: earliest.treatment, scheduled: earliest.scheduled)) }
            }
            return { HealthNavigation.openCare(.medical, router: router) }
        case .runSymptomCheck, .completeFollowUpCheck:
            return { router.push(.symptomCheck) }
        case .startToothBrushing, .brushTeethDaily:
            return { router.present(.logActivity(.toothBrushing)) }
        case .addBirthDate:
            return { router.push(.petProfile) }
        }
    }

    @ViewBuilder
    private func actionRow(_ action: SuggestedAction) -> some View {
        let copy = actionCopy(action)
        let row = DetailRow(
            icon: copy.icon,
            tone: copy.tone,
            title: Text(verbatim: copy.title),
            subtitle: Text(verbatim: copy.detail),
            showsChevron: false
        )
        if !isRemembered, action == .logAppetite || action == .logWater {
            let kind: HealthEventKind = action == .logWater ? .water : .appetite
            Menu {
                ForEach(IntakeLevel.allCases, id: \.self) { level in
                    Button {
                        IntakeLogging.log(level, kind: kind, for: pet, in: context)
                    } label: {
                        Text(verbatim: level.label)
                    }
                }
            } label: {
                DetailRow(icon: copy.icon, tone: copy.tone, title: Text(verbatim: copy.title), subtitle: Text(verbatim: copy.detail))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("finding.action.\(action.rawValue)")
        } else if let perform = handler(action) {
            Button(action: perform) {
                DetailRow(icon: copy.icon, tone: copy.tone, title: Text(verbatim: copy.title), subtitle: Text(verbatim: copy.detail))
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("finding.action.\(action.rawValue)")
        } else {
            row
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("finding.action.\(action.rawValue)")
        }
    }

    @ViewBuilder private var caveatSection: some View {
        let caveats = finding.caveats.filter { $0 != .guidanceNotDiagnosis }
        if !caveats.isEmpty {
            VStack(alignment: .leading, spacing: Space.s8) {
                ForEach(caveats, id: \.self) { caveat in
                    WhyLine(text: FindingText.caveat(caveat, context: words))
                }
            }
            .padding(.horizontal, Space.s4)
            .accessibilityIdentifier("finding.caveats")
        }
    }
}
