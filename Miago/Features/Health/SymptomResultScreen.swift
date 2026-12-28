import MiagoKit
import SwiftData
import SwiftUI

struct SymptomResultScreen: View {
    let recordID: UUID
    @Query private var records: [SymptomCheckRecord]
    @Environment(AppRouter.self) private var router

    init(recordID: UUID) {
        self.recordID = recordID
        _records = Query(filter: #Predicate<SymptomCheckRecord> { $0.id == recordID })
    }

    var body: some View {
        Group {
            if let record = records.first, let pet = record.pet {
                SymptomResultContent(pet: pet, record: record)
            } else {
                ScreenScroll {
                    EmptyStateView(icon: "stethoscope", title: "This check isn’t available", message: "It may have been removed. You can run a new one.") {
                        Button("Check a symptom") {
                            HealthNavigation.replaceTop(of: router, with: .symptomCheck)
                        }
                        .buttonStyle(.miago(.primary, fullWidth: false))
                    }
                }
            }
        }
        .navigationTitle("Symptom check")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct SymptomResultContent: View {
    let pet: Pet
    @Bindable var record: SymptomCheckRecord
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.openURL) private var openURL
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var showsAllSigns = false

    private static let shownEscalationSigns = 3

    private var result: TriageResult {
        Triage.evaluate(symptomIDs: record.symptomIDs, duration: record.duration, profile: pet.profile, now: record.date, calendar: .current)
    }

    var body: some View {
        let result = result
        let urgency = max(record.urgency, result.urgency)
        switch urgency {
        case .emergency, .sameDay:
            ScreenPages {
                headerCard(result: result, urgency: urgency)
            } leading: {
                ledToThis(result: result)
            } trailing: {
                aiView(result: result, urgency: urgency)
                tellTheVet
                Text("This is guidance from the signs you ticked, not a diagnosis.")
                    .font(.mCaption)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.horizontal, Space.s4)
                if urgency == .sameDay {
                    worseButton
                }
            }
            .bottomActions {
                vetButtons(urgency: urgency)
            }
        case .monitor:
            ScreenPages {
                headerCard(result: result, urgency: urgency)
            } leading: {
                soonerIf(result: result)
            } trailing: {
                aiView(result: result, urgency: urgency)
                followUpCard(result: result)
                sourceCard(result: result)
                Text("This is guidance from the signs you ticked, not a diagnosis. If you’re worried, call your vet.")
                    .font(.mCaption)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.horizontal, Space.s4)
                if typeSize.isAccessibilitySize {
                    worseButton
                }
            }
            .bottomActions {
                Button("Done") {
                    done()
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("symptomResult.done")
                if !typeSize.isAccessibilitySize {
                    worseButton
                }
            }
        }
    }

    private func aiView(result: TriageResult, urgency: Urgency) -> some View {
        let urgencyText: String = switch urgency {
        case .emergency: String(localized: "See a vet now")
        case .sameDay: String(localized: "See a vet today")
        case .monitor: String(localized: "Watch closely for \(result.followUpAfterHours ?? Triage.monitorFollowUpHours) hours")
        }
        let signs = record.symptomIDs.map { SymptomText.name(rawID: $0, species: pet.species) } + [record.duration.sincePhrase]
        return SymptomViewCard(pet: pet, recordID: record.id, urgency: urgency, urgencyText: urgencyText, signs: signs)
    }

    private func topDrivers(_ result: TriageResult, urgency: Urgency) -> [TriageDriver] {
        result.drivers.filter { $0.urgency == urgency }
    }

    private func headerCard(result: TriageResult, urgency: Urgency) -> some View {
        let drivers = topDrivers(result, urgency: urgency)
        let lead = drivers.first { $0.symptom != nil } ?? drivers.first
        let tone: Tone = urgency == .emergency ? .urgent : .caution
        let icon = switch urgency {
        case .emergency: "exclamationmark.circle.fill"
        case .sameDay: "exclamationmark.triangle.fill"
        case .monitor: "eye.fill"
        }
        let title: String = switch urgency {
        case .emergency: String(localized: "See a vet now")
        case .sameDay: String(localized: "See a vet today")
        case .monitor: String(localized: "Watch closely for \(result.followUpAfterHours ?? Triage.monitorFollowUpHours) hours")
        }
        let explanation: String
        if let lead {
            explanation = SymptomText.explanation(lead.reason, petName: pet.name)
        } else {
            switch urgency {
            case .emergency: explanation = String(localized: "This check came out as urgent when you ran it. Don’t wait: see a vet now.")
            case .sameDay: explanation = String(localized: "This check suggested a vet visit the same day.")
            case .monitor: explanation = String(localized: "No urgent signs were ticked.")
            }
        }
        return ToneCard(tone: tone) {
            HStack(alignment: .firstTextBaseline, spacing: Space.s8) {
                Image(systemName: icon)
                    .font(.title3.weight(.bold))
                    .accessibilityHidden(true)
                Text(verbatim: title)
                    .font(.mTitle2)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityAddTraits(.isHeader)
                    .accessibilityIdentifier("symptomResult.title")
            }
            .foregroundStyle(tone.foreground)
            Text(verbatim: explanation)
                .font(.mBody)
                .foregroundStyle(.mTextPrimary)
                .fixedSize(horizontal: false, vertical: true)
            if urgency != .monitor {
                if let reference = lead?.references.first {
                    SourceLine(text: SymptomText.sourceLine(reference))
                } else {
                    SourceLine(text: String(localized: "Miago’s cautious default, not a published threshold"))
                }
            }
        }
    }

    private func ledToThis(result: TriageResult) -> some View {
        let urgency = result.urgency
        let drivers = topDrivers(result, urgency: urgency)
        let drivingSigns = drivers.compactMap(\.symptom)
        let others = result.symptoms.filter { !drivingSigns.contains($0) }
        let since = record.duration.sincePhrase.capitalisedFirst
        return ScreenSection("What led to this") {
            RowGroup {
                ForEach(Array(drivers.enumerated()), id: \.offset) { _, driver in
                    DetailRow(
                        icon: urgency == .emergency ? "exclamationmark.triangle.fill" : "exclamationmark.circle.fill",
                        tone: urgency == .emergency ? .urgent : .caution,
                        title: Text(verbatim: driverTitle(driver, result: result)),
                        subtitle: Text(verbatim: SymptomText.driverNote(driver)),
                        showsChevron: false
                    )
                    .accessibilityElement(children: .combine)
                }
                DetailRow(
                    icon: "clock.fill",
                    tone: .accent,
                    title: Text(verbatim: others.isEmpty ? since : otherSigns(others)),
                    subtitle: Text(verbatim: others.isEmpty ? String(localized: "How long you’ve noticed it") : since),
                    showsChevron: false
                )
                .accessibilityElement(children: .combine)
            }
        }
    }

    private func driverTitle(_ driver: TriageDriver, result: TriageResult) -> String {
        if let symptom = driver.symptom {
            return SymptomText.name(symptom, species: pet.species)
        }
        if case .severalSignsTogether(let count) = driver.reason {
            return String(localized: "\(Count.signs(count)) at once")
        }
        return String(localized: "Several signs at once")
    }

    private func otherSigns(_ signs: [SymptomID]) -> String {
        let names = signs.map { SymptomText.name($0, species: pet.species) }
        guard let first = names.first else { return "" }
        return ([first] + names.dropFirst().map(\.lowercasedFirst)).joined(separator: " · ")
    }

    private var tellTheVet: some View {
        let brief = SymptomText.vetBrief(pet: pet, record: record, settings: settings)
        return ScreenSection("Tell the vet") {
            VStack(alignment: .leading, spacing: Space.s12) {
                Text(verbatim: brief)
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .textSelection(.enabled)
                    .accessibilityIdentifier("symptomResult.brief")
                ShareLink(item: brief) {
                    Label("Share summary", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(BannerActionButtonStyle())
                .accessibilityIdentifier("symptomResult.share")
            }
            .miagoCard()
        }
    }

    @ViewBuilder
    private func vetButtons(urgency: Urgency) -> some View {
        let digits = pet.vetPhone.filter { $0.isNumber || $0 == "+" }
        if !digits.isEmpty, let url = URL(string: "tel:\(digits)") {
            let names = [pet.vetName, pet.vetClinic].filter { !$0.isEmpty }
            Button {
                openURL(url)
            } label: {
                Label {
                    names.isEmpty ? Text("Call your vet") : Text("Call \(names.joined(separator: " · "))")
                } icon: {
                    Image(systemName: "phone.fill")
                }
            }
            .buttonStyle(.miago(urgency == .emergency ? .destructive : .primary))
            .accessibilityIdentifier("symptomResult.call")
        } else {
            Button {
                router.push(.petProfile)
            } label: {
                Label("Add your vet’s number", systemImage: "phone.badge.plus")
            }
            .buttonStyle(.miago(urgency == .emergency ? .destructive : .tonal))
            .accessibilityIdentifier("symptomResult.addVetNumber")
        }
        Button {
            let query = urgency == .emergency ? String(localized: "emergency vet", comment: "Search words sent to Maps") : String(localized: "vet", comment: "Search word sent to Maps")
            var components = URLComponents(string: "https://maps.apple.com/")
            components?.queryItems = [URLQueryItem(name: "q", value: query)]
            if let url = components?.url { openURL(url) }
        } label: {
            Label {
                urgency == .emergency ? Text("Find an emergency vet nearby") : Text("Find a vet nearby")
            } icon: {
                Image(systemName: "magnifyingglass")
            }
        }
        .buttonStyle(.miagoSecondary)
        .accessibilityIdentifier("symptomResult.findVet")
    }

    private func soonerIf(result: TriageResult) -> some View {
        let conditions = result.escalationConditions.filter { $0 != .anyEscalationSignAppears }
        let signs = result.escalationSigns
        let shownSigns = showsAllSigns ? signs : Array(signs.prefix(Self.shownEscalationSigns))
        return ScreenSection("See a vet sooner if") {
            VStack(alignment: .leading, spacing: Space.s12) {
                ForEach(Array(conditions.enumerated()), id: \.offset) { _, condition in
                    escalationRow(SymptomText.escalation(condition, petName: pet.name))
                }
                ForEach(shownSigns, id: \.self) { sign in
                    escalationRow(SymptomText.name(sign, species: pet.species))
                }
                if signs.count > Self.shownEscalationSigns {
                    Button {
                        showsAllSigns.toggle()
                    } label: {
                        showsAllSigns ? Text("Show fewer urgent signs") : Text("Show all \(signs.count) urgent signs")
                    }
                    .buttonStyle(.miago(.plain, fullWidth: false))
                    .accessibilityIdentifier("symptomResult.allSigns")
                }
            }
            .miagoCard()
        }
    }

    private func escalationRow(_ text: String) -> some View {
        HStack(alignment: .center, spacing: Space.s12) {
            IconTile(systemName: "exclamationmark.triangle.fill", tone: .urgent, size: 34)
            Text(verbatim: text)
                .font(.mSubheadlineEmphasized)
                .foregroundStyle(.mTextPrimary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .accessibilityElement(children: .combine)
    }

    private func followUpTarget(_ result: TriageResult) -> Date {
        let hours = result.followUpAfterHours ?? Triage.monitorFollowUpHours
        if let planned = result.followUpDate, planned > .now { return planned }
        return Date.now.addingTimeInterval(Double(hours) * 3600)
    }

    private func followUpTitle(_ date: Date) -> Text {
        let calendar = Calendar.current
        let time = Fmt.time(date)
        if calendar.isDateInTomorrow(date) { return Text("Check in tomorrow at \(time)") }
        if calendar.isDateInToday(date) { return Text("Check in today at \(time)") }
        return Text("Check in on \(Fmt.day(date)) at \(time)")
    }

    private func followUpCard(result: TriageResult) -> some View {
        let target = record.followUpDate ?? followUpTarget(result)
        let isOn = Binding<Bool>(
            get: { record.followUpDate != nil },
            set: { newValue in
                record.followUpDate = newValue ? followUpTarget(result) : nil
                CareActions.saved(context)
            }
        )
        return RowGroup {
            ToggleRow(
                icon: "bell.fill",
                title: followUpTitle(target),
                subtitle: Text("Why: to ask how \(pet.name) is and repeat this check"),
                isOn: isOn
            )
            .accessibilityIdentifier("symptomResult.followUp")
        }
    }

    @ViewBuilder
    private func sourceCard(result: TriageResult) -> some View {
        if let first = result.references.first {
            let reference = ReferenceLibrary.reference(first)
            CitationRow(title: reference.title, detail: reference.detail, url: reference.url)
                .padding(.horizontal, Space.s16)
                .padding(.vertical, Space.s4)
                .background(.mCard, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
                .miagoCardShadow()
        }
    }

    private var worseButton: some View {
        Button("It’s getting worse") {
            SymptomCheckDraft.pending = SymptomCheckDraft.Pending(symptomIDs: record.symptomIDs, duration: record.duration)
            let path = HealthNavigation.path(of: router)
            if path.count >= 2, path[path.count - 2] == .symptomCheck {
                HealthNavigation.pop(router)
            } else {
                HealthNavigation.replaceTop(of: router, with: .symptomCheck)
            }
        }
        .buttonStyle(.miagoPlain)
        .accessibilityIdentifier("symptomResult.worse")
    }

    private func done() {
        var path = HealthNavigation.path(of: router)
        guard !path.isEmpty else { return }
        path.removeLast()
        if path.last == .symptomCheck { path.removeLast() }
        HealthNavigation.setPath(path, on: router)
    }
}
