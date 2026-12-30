import MiagoKit
import SwiftData
import SwiftUI

struct AssessmentResultScreen: View {
    let recordID: UUID
    @Query private var records: [AssessmentRecord]
    @Environment(AppRouter.self) private var router

    init(recordID: UUID) {
        self.recordID = recordID
        _records = Query(filter: #Predicate<AssessmentRecord> { $0.id == recordID })
    }

    var body: some View {
        Group {
            if let record = records.first, let pet = record.pet, let report = try? AssessmentReport.decoded(from: record.payload) {
                AssessmentResultContent(pet: pet, record: record, report: report)
            } else {
                ScreenScroll {
                    EmptyStateView(icon: "heart.text.square.fill", title: "This check can’t be opened", message: "It may have been removed or saved by a newer version. Run the check again to see current results.") {
                        Button("Run check") {
                            HealthNavigation.replaceTop(of: router, with: .assessmentRun)
                        }
                        .buttonStyle(.miago(.primary, fullWidth: false))
                    }
                }
            }
        }
        .navigationTitle("Health check")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

struct FindingCard: View {
    let finding: Finding
    let context: FindingContext
    let action: () -> Void

    var body: some View {
        let copy = FindingText.copy(finding, context: context)
        Button(action: action) {
            HStack(alignment: .top, spacing: Space.s12) {
                StatusIcon(symbol: FindingText.symbol(finding.status), tone: FindingText.tone(finding.status))
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: copy.title)
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                    Text(verbatim: copy.summary)
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    SourceLine(text: FindingText.source(finding))
                        .padding(.top, Space.s2)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: 0)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.mTextTertiary)
                    .accessibilityHidden(true)
            }
            .miagoCard()
            .contentShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityElement(children: .combine)
        .accessibilityValue(Text(verbatim: FindingText.statusLabel(finding.status)))
        .accessibilityHint(Text("Shows how we got this"))
        .accessibilityIdentifier("assessment.finding.\(finding.id.rawValue)")
    }
}

private struct AssessmentResultContent: View {
    let pet: Pet
    let record: AssessmentRecord
    let report: AssessmentReport
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.dynamicTypeSize) private var typeSize

    private var words: FindingContext { FindingContext(pet: pet, settings: settings) }
    private var isRemembered: Bool { pet.status == .remembered }

    private func findings(_ status: FindingStatus) -> [Finding] {
        report.findings.filter { $0.status == status }
    }

    private var isSparse: Bool {
        report.counts.notEnoughData * 2 > report.findings.count
    }

    private var missingSources: [AssessmentDataSource] {
        var sources: [AssessmentDataSource] = []
        for finding in findings(.notEnoughData) {
            for step in finding.method {
                if case .missingData(let source) = step, !sources.contains(source), source != .symptomChecks {
                    sources.append(source)
                }
            }
        }
        return sources
    }

    private var plainFindings: [String] {
        (findings(.urgent) + findings(.watch) + findings(.onTrack)).map { finding in
            let copy = FindingText.copy(finding, context: words)
            return "\(FindingText.statusLabel(finding.status)): \(copy.title). \(copy.summary)"
        }
    }

    private var needsWeight: Bool {
        missingSources.contains(.weights)
    }

    var body: some View {
        let flagged = findings(.urgent) + findings(.watch)
        let onTrack = findings(.onTrack)
        let missing = findings(.notEnoughData)
        ScreenPages {
            header
            if isSparse {
                BannerView(
                    "Not enough to check yet",
                    message: LocalizedStringKey(String(localized: "Miago won’t guess. \(Count.things(missingSources.count))")),
                    tone: .neutral
                )
                .accessibilityIdentifier("assessment.sparse")
            } else {
                BannerView(
                    "Guidance, not a diagnosis",
                    message: "It reflects only what’s been logged. If you’re worried about \(pet.name), see a vet.",
                    tone: .neutral
                )
                .accessibilityIdentifier("assessment.guidance")
            }
        } leading: {
            if isSparse {
                missingList
                section(title: Text("What we can say"), flagged + onTrack)
            } else {
                section(title: Text("See a vet"), findings(.urgent))
                if !plainFindings.isEmpty {
                    PlainWordsCard(pet: pet, recordID: record.id, findings: plainFindings, urgency: findings(.urgent).isEmpty ? nil : .sameDay)
                }
                section(title: Text("To watch"), findings(.watch))
                if flagged.isEmpty {
                    section(title: Text("On track"), onTrack)
                }
            }
        } trailing: {
            if !isSparse, !flagged.isEmpty {
                section(title: Text("On track"), onTrack)
            }
            section(title: Text("Not enough data"), missing)
            if typeSize.isAccessibilitySize {
                referencesButton
            }
            if isSparse {
                Text("This is guidance from what’s been logged, not a diagnosis. If you’re worried about \(pet.name), see a vet.")
                    .font(.mCaption)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.horizontal, Space.s4)
            }
        }
        .bottomActions {
            if isSparse, needsWeight, !isRemembered {
                Button {
                    router.present(.logWeight)
                } label: {
                    Label("Log weight", systemImage: "scalemass.fill")
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("assessment.logWeight")
            } else {
                Button {
                    router.push(.vetSummary(reason: ""))
                } label: {
                    Label("Share with your vet", systemImage: "square.and.arrow.up")
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("assessment.share")
            }
            if !typeSize.isAccessibilitySize {
                referencesButton
            }
        }
        .toolbar {
            if !isRemembered {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        HealthNavigation.replaceTop(of: router, with: .assessmentRun)
                    } label: {
                        Image(systemName: "arrow.clockwise")
                    }
                    .accessibilityLabel(Text("Run the check again"))
                    .accessibilityIdentifier("assessment.runAgain")
                }
            }
        }
    }

    private var referencesButton: some View {
        Button("All references") {
            router.push(.settingsReferences)
        }
        .buttonStyle(.miagoPlain)
        .accessibilityIdentifier("assessment.references")
    }

    private var header: some View {
        HStack(spacing: Space.s12) {
            PetAvatar(pet: pet, size: 56)
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(verbatim: "\(pet.name) · \(Fmt.day(record.date))")
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                Text(verbatim: FindingText.dataSources(report.dataSources, context: words))
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .accessibilityElement(children: .combine)
        .accessibilityIdentifier("assessment.header")
    }

    private var missingList: some View {
        RowGroup {
            ForEach(missingSources, id: \.self) { source in
                let copy = FindingText.missingItem(source)
                HStack(spacing: Space.s12) {
                    CheckCircle(isOn: false)
                    VStack(alignment: .leading, spacing: Space.s2) {
                        Text(verbatim: copy.title)
                            .font(.mBody)
                            .foregroundStyle(.mTextPrimary)
                        Text(verbatim: copy.summary)
                            .font(.mFootnote)
                            .foregroundStyle(.mTextSecondary)
                    }
                    Spacer(minLength: 0)
                }
                .padding(.vertical, Space.s12)
                .padding(.horizontal, Space.s16)
                .frame(minHeight: 56)
                .accessibilityElement(children: .combine)
            }
        }
    }

    @ViewBuilder
    private func section(title: Text, _ findings: [Finding]) -> some View {
        if !findings.isEmpty {
            VStack(alignment: .leading, spacing: LayoutMetrics.cardSpacing) {
                title
                    .font(.mTitle3)
                    .foregroundStyle(.mTextPrimary)
                    .padding(.horizontal, Space.s4)
                    .accessibilityAddTraits(.isHeader)
                ForEach(findings) { finding in
                    FindingCard(finding: finding, context: words) {
                        router.push(.findingDetail(assessment: record.id, finding: finding.id.rawValue))
                    }
                }
            }
        }
    }
}
