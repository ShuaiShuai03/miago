import MiagoKit
import SwiftData
import SwiftUI

struct HealthScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                HealthContent(pet: pet)
                    .id(pet.id)
            } else {
                HealthMissingPet()
            }
        }
        .navigationTitle("Health")
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct HealthContent: View {
    let pet: Pet
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @State private var shared: SharedFile?
    @State private var shareFailed = false

    private var isRemembered: Bool { pet.status == .remembered }

    private var hasNothingLogged: Bool {
        (pet.weights ?? []).isEmpty && (pet.bodyConditions ?? []).isEmpty && (pet.healthEvents ?? []).isEmpty
            && (pet.symptomChecks ?? []).isEmpty && (pet.assessments ?? []).isEmpty && (pet.treatments ?? []).isEmpty
            && (pet.documents ?? []).isEmpty
    }

    var body: some View {
        ScreenPages {
            PetContextRow(pet: pet, detail: pet.contextLine(settings: settings)) {
                router.present(.petSwitcher)
            }
            .accessibilityIdentifier("health.pet")
        } leading: {
            if hasNothingLogged {
                emptyState
            } else {
                checkCard
                if !isRemembered {
                    symptomBanner
                    askBanner
                }
            }
        } trailing: {
            if !hasNothingLogged {
                trends
                records
            }
        }
        .toolbar {
            if !hasNothingLogged {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        share()
                    } label: {
                        Image(systemName: "square.and.arrow.up")
                    }
                    .accessibilityLabel(Text("Share the summary for your vet"))
                    .accessibilityIdentifier("health.share")
                }
            }
        }
        .sheet(item: $shared) { file in
            ActivityShareSheet(items: [file.url])
                .presentationDetents([.medium, .large])
        }
        .alert("Couldn’t prepare the summary", isPresented: $shareFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Nothing was shared. Check storage space and try again.")
        }
        .task {
            HealthDebug.clearHealthDataIfAsked(for: pet, in: context)
        }
    }

    private func share() {
        let content = VetSummary.make(pet: pet, reason: VetSummary.suggestedReason(pet: pet), settings: settings)
        if let url = try? VetSummary.writePDF(content) {
            shared = SharedFile(url: url)
        } else {
            shareFailed = true
        }
    }

    @ViewBuilder private var emptyState: some View {
        if isRemembered {
            EmptyStateView(
                icon: "chart.line.uptrend.xyaxis",
                tone: .memorial,
                title: "Nothing was logged",
                message: "There are no health records for \(pet.name)."
            )
        } else {
            EmptyStateView(
                icon: "chart.line.uptrend.xyaxis",
                title: "Nothing logged yet",
                message: "Trends and health checks appear once there’s a weight and a few days of entries."
            ) {
                VStack(spacing: Space.s8) {
                    Button {
                        router.present(.logWeight)
                    } label: {
                        Label("Log first weight", systemImage: "scalemass.fill")
                    }
                    .buttonStyle(.miagoPrimary)
                    .accessibilityIdentifier("health.logFirstWeight")
                    Button("Check a symptom instead") {
                        router.push(.symptomCheck)
                    }
                    .buttonStyle(.miagoPlain)
                    .accessibilityIdentifier("health.symptomInstead")
                }
            }
            .padding(.top, Space.s24)
        }
    }

    private var latestRecord: AssessmentRecord? {
        (pet.assessments ?? []).max { $0.date < $1.date }
    }

    private var checkCard: some View {
        let record = latestRecord
        let report = record.flatMap { try? AssessmentReport.decoded(from: $0.payload) }
        let words = FindingContext(pet: pet, settings: settings)
        return VStack(alignment: .leading, spacing: Space.s12) {
            HStack(alignment: .firstTextBaseline) {
                Text("Health check")
                    .font(.mHeadline)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Spacer(minLength: Space.s8)
                if let record {
                    Text(verbatim: Fmt.day(record.date))
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            if let record {
                FlowLayout {
                    if let urgent = report?.counts.urgent, urgent > 0 {
                        Chip(LocalizedStringKey(FindingText.countChip(.urgent, count: urgent)), tone: .urgent, icon: FindingText.symbol(.urgent))
                    }
                    Chip(LocalizedStringKey(FindingText.countChip(.watch, count: report?.counts.watch ?? record.watchCount)), tone: .caution, icon: FindingText.symbol(.watch))
                    Chip(LocalizedStringKey(FindingText.countChip(.onTrack, count: record.onTrackCount)), tone: .ok, icon: FindingText.symbol(.onTrack))
                }
                .accessibilityElement(children: .combine)
                .accessibilityIdentifier("health.check.counts")
                Text(verbatim: report.map { FindingText.headline($0, context: words) } ?? FindingText.countsLine(watch: record.watchCount, onTrack: record.onTrackCount))
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                    .accessibilityIdentifier("health.check.summary")
                ViewThatFits(in: .horizontal) {
                    HStack(spacing: Space.s12) { checkButtons(record: record) }
                    VStack(spacing: Space.s8) { checkButtons(record: record) }
                }
            } else {
                (isRemembered
                    ? Text("No health check was run for \(pet.name).")
                    : Text("Compare what you’ve logged with published veterinary guidance. It runs on this iPhone and nothing is uploaded."))
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .fixedSize(horizontal: false, vertical: true)
                if !isRemembered {
                    runButton
                }
            }
        }
        .miagoCard()
    }

    @ViewBuilder
    private func checkButtons(record: AssessmentRecord) -> some View {
        Button("See results") {
            router.push(.assessmentResult(record.id))
        }
        .buttonStyle(isRemembered ? .miagoPrimary : .miagoTonal)
        .accessibilityIdentifier("health.seeResults")
        if !isRemembered {
            runButton
        }
    }

    private var runButton: some View {
        Button("Run check") {
            router.push(.assessmentRun)
        }
        .buttonStyle(.miagoPrimary)
        .accessibilityIdentifier("health.runCheck")
    }

    private var symptomBanner: some View {
        Button {
            router.push(.symptomCheck)
        } label: {
            HStack(spacing: Space.s12) {
                Image(systemName: "stethoscope")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Tone.urgent.foreground)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text("Worried about a symptom?")
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    Text("Check whether it needs a vet, and how soon.")
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: Space.s8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Tone.urgent.foreground)
                    .accessibilityHidden(true)
            }
            .padding(Space.s16)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(Tone.urgent.background, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("health.symptomCheck")
    }

    private var askBanner: some View {
        Button {
            router.push(.askMiago)
        } label: {
            HStack(spacing: Space.s12) {
                Image(systemName: "sparkles")
                    .font(.title3.weight(.semibold))
                    .foregroundStyle(Tone.accent.foreground)
                    .accessibilityHidden(true)
                VStack(alignment: .leading, spacing: Space.s2) {
                    Text("Ask Miago")
                        .font(.mSubheadlineEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    Text("Questions about \(pet.name)’s care, answered from the record and the guidelines.")
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
                Spacer(minLength: Space.s8)
                Image(systemName: "chevron.right")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(Tone.accent.foreground)
                    .accessibilityHidden(true)
            }
            .padding(Space.s16)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .background(Tone.accent.background, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
            .contentShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("health.askMiago")
    }

    private var trends: some View {
        ScreenSection("Trends") {
            if typeSize.isAccessibilitySize {
                VStack(spacing: Space.s12) {
                    weightTile
                    bodyTile
                    intakeTile(.appetite)
                    intakeTile(.water)
                }
            } else {
                VStack(spacing: Space.s12) {
                    HStack(alignment: .top, spacing: Space.s12) {
                        weightTile
                        bodyTile
                    }
                    .fixedSize(horizontal: false, vertical: true)
                    HStack(alignment: .top, spacing: Space.s12) {
                        intakeTile(.appetite)
                        intakeTile(.water)
                    }
                    .fixedSize(horizontal: false, vertical: true)
                }
            }
        }
    }

    private var weightTile: some View {
        let latest = pet.latestWeight
        let trend = BodyCondition.trend(weights: pet.weightSamples, windowDays: AssessmentOptions.standard.weightTrendWindowDays, now: .now, calendar: .current)
        let value = latest.map { Fmt.weight($0.kilograms, unit: settings.weightUnit) } ?? String(localized: "Not logged")
        let detail: String
        if let trend {
            detail = WeightTrendText.shortChange(trend, unit: settings.weightUnit)
        } else if let latest {
            detail = String(localized: "Logged \(Fmt.day(latest.date))")
        } else {
            detail = isRemembered ? String(localized: "No weights recorded") : String(localized: "Log a first weight")
        }
        return Button {
            router.push(.weight)
        } label: {
            TrendTile(icon: "scalemass.fill", label: Text("Weight"), value: value, detail: detail)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("health.trend.weight")
    }

    private var bodyTile: some View {
        let entry = pet.latestBodyCondition
        let assessment = entry.map { BodyCondition.assess(score: $0.score, species: pet.species, weightKg: pet.latestWeight?.kilograms) }
        let value = assessment.map { BodyConditionText.scoreOfNine($0.score) } ?? String(localized: "Not checked")
        let detail = assessment.map { BodyConditionText.category($0) }
            ?? (isRemembered ? String(localized: "No check recorded") : String(localized: "Three quick checks"))
        return Button {
            router.push(.bodyCondition)
        } label: {
            TrendTile(icon: "ruler.fill", label: Text("Body condition"), value: value, detail: detail)
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier("health.trend.bodyCondition")
    }

    @ViewBuilder
    private func intakeTile(_ kind: HealthEventKind) -> some View {
        let summary = IntakeLogging.summary(kind: kind, events: pet.healthEvents ?? [])
        let isWater = kind == .water
        let value = summary.latest?.label ?? String(localized: "Not logged")
        let detail: String = if summary.daysLogged > 0 {
            String(localized: "\(summary.daysLogged) of \(Count.days(summary.windowDays)) logged")
        } else if isRemembered {
            String(localized: "Nothing this week")
        } else {
            String(localized: "Tap to log today")
        }
        let tile = TrendTile(icon: isWater ? "drop.fill" : "fork.knife", label: isWater ? Text("Water") : Text("Appetite"), value: value, detail: detail)
        if isRemembered {
            tile
                .accessibilityIdentifier(isWater ? "health.trend.water" : "health.trend.appetite")
        } else {
            Menu {
                Section {
                    ForEach(IntakeLevel.allCases, id: \.self) { level in
                        Button {
                            IntakeLogging.log(level, kind: kind, for: pet, in: context)
                        } label: {
                            Text(verbatim: level.label)
                        }
                    }
                } header: {
                    isWater ? Text("Drinking today") : Text("Appetite today")
                }
            } label: {
                tile
            }
            .buttonStyle(.plain)
            .accessibilityHint(Text("Log today’s level"))
            .accessibilityIdentifier(isWater ? "health.trend.water" : "health.trend.appetite")
        }
    }

    private var records: some View {
        let plan = Vaccines.plan(profile: pet.profile, records: pet.vaccineRecords, now: .now, calendar: .current)
        let entryCount = HealthLog.entries(for: pet, unit: settings.weightUnit).count
        return ScreenSection("Records") {
            RowGroup {
                Button {
                    router.push(.records)
                } label: {
                    DetailRow(icon: "syringe.fill", title: Text("Vaccines and treatments"), value: Text(verbatim: RecordsText.status(plan)))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("health.records")
                Button {
                    router.push(.healthLog)
                } label: {
                    DetailRow(icon: "list.bullet", title: Text("Health log"), value: Text(verbatim: Count.entries(entryCount)))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("health.log")
                Button {
                    router.push(.vetSummary(reason: ""))
                } label: {
                    DetailRow(icon: "doc.text.fill", title: Text("Summary for your vet"), subtitle: Text("One page to share before a visit"))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("health.vetSummary")
            }
        }
    }
}

private struct TrendTile: View {
    let icon: String
    let label: Text
    let value: String
    let detail: String

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s4) {
            HStack(spacing: Space.s4) {
                Image(systemName: icon)
                    .font(.caption.weight(.semibold))
                    .accessibilityHidden(true)
                label.font(.mCaptionEmphasized)
            }
            .foregroundStyle(.mTextSecondary)
            Text(verbatim: value)
                .font(.mTitle2)
                .foregroundStyle(.mTextPrimary)
            Text(verbatim: detail)
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
        }
        .multilineTextAlignment(.leading)
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        .miagoCard()
        .contentShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        .accessibilityElement(children: .combine)
    }
}
