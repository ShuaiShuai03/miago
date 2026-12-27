import Charts
import MiagoKit
import SwiftData
import SwiftUI

enum WeightRange: String, CaseIterable, Identifiable, Sendable {
    case threeMonths
    case year
    case all

    var id: String { rawValue }

    var label: String {
        switch self {
        case .threeMonths: String(localized: "3 months")
        case .year: String(localized: "1 year")
        case .all: String(localized: "All")
        }
    }

    var days: Int? {
        switch self {
        case .threeMonths: 90
        case .year: 365
        case .all: nil
        }
    }
}

struct WeightScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                WeightContent(pet: pet)
                    .id(pet.id)
            } else {
                HealthMissingPet()
            }
        }
        .navigationTitle("Weight")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}

private struct WeightPoint: Identifiable {
    let id: UUID
    let date: Date
    let value: Double
    let isLatest: Bool
}

private struct WeightContent: View {
    let pet: Pet
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var typeSize
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @State private var range: WeightRange = .threeMonths
    @State private var editing: WeightEntry?
    @State private var pendingDelete: WeightEntry?

    private var unit: WeightUnit { settings.weightUnit }
    private var isRemembered: Bool { pet.status == .remembered }
    private var now: Date { pet.passedDate ?? .now }

    private var entries: [WeightEntry] {
        let all = pet.sortedWeights
        guard let days = range.days else { return all }
        let calendar = Calendar.current
        let from = calendar.date(byAdding: .day, value: -days, to: calendar.startOfDay(for: now)) ?? now
        return all.filter { $0.date >= from }
    }

    private var trend: WeightTrend? {
        if let days = range.days {
            return BodyCondition.trend(weights: pet.weightSamples, windowDays: days, now: now, calendar: .current)
        }
        return BodyCondition.trend(weights: pet.weightSamples, from: .distantPast, to: now, calendar: .current)
    }

    private var assessment: BodyConditionAssessment? {
        pet.latestBodyCondition.map {
            BodyCondition.assess(score: $0.score, species: pet.species, weightKg: pet.latestWeight?.kilograms)
        }
    }

    var body: some View {
        Group {
            if (pet.weights ?? []).isEmpty {
                ScreenScroll {
                    EmptyStateView(
                        icon: "scalemass.fill",
                        title: "No weights yet",
                        message: isRemembered ? "No weights were recorded for \(pet.name)." : "Log a weight to see the trend here."
                    ) {
                        if !isRemembered {
                            Button {
                                router.present(.logWeight)
                            } label: {
                                Label("Log first weight", systemImage: "scalemass.fill")
                            }
                            .buttonStyle(.miagoPrimary)
                            .accessibilityIdentifier("weight.logFirst")
                        }
                    }
                }
            } else {
                loaded
            }
        }
        .toolbar {
            if !isRemembered {
                ToolbarItem(placement: .primaryAction) {
                    Button {
                        router.present(.logWeight)
                    } label: {
                        Image(systemName: "plus")
                    }
                    .accessibilityLabel(Text("Log weight"))
                    .accessibilityIdentifier("weight.add")
                }
            }
        }
        .sheet(item: $editing) { entry in
            LogWeightSheet(entry: entry)
                .miagoSheet(detents: [.medium, .large])
        }
        .confirmationDialog("Delete this weight?", isPresented: deleteBinding, titleVisibility: .visible, presenting: pendingDelete) { entry in
            Button("Delete", role: .destructive) {
                context.delete(entry)
                CareActions.saved(context)
            }
            Button("Cancel", role: .cancel) {}
        } message: { entry in
            Text("\(Fmt.weight(entry.kilograms, unit: unit)) on \(Fmt.day(entry.date)) will be removed.")
        }
    }

    private var deleteBinding: Binding<Bool> {
        Binding(get: { pendingDelete != nil }, set: { if !$0 { pendingDelete = nil } })
    }

    @ViewBuilder private var loaded: some View {
        let pages = ScreenPages {
            Picker(selection: $range) {
                ForEach(WeightRange.allCases) { option in
                    Text(verbatim: option.label).tag(option)
                }
            } label: {
                Text("Range")
            }
            .pickerStyle(.segmented)
            .accessibilityIdentifier("weight.range")
        } leading: {
            chartCard
            findingCard
        } trailing: {
            entriesSection
        }
        if isRemembered {
            pages
        } else {
            pages.bottomActions {
                Button {
                    router.present(.logWeight)
                } label: {
                    Label("Log weight", systemImage: "plus")
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("weight.log")
            }
        }
    }

    private var chartCard: some View {
        let shown = entries
        let trend = trend
        let ideal = assessment?.estimatedIdealWeightKg
        return VStack(alignment: .leading, spacing: Space.s12) {
            ViewThatFits(in: .horizontal) {
                HStack(alignment: .top, spacing: Space.s8) {
                    headline(latest: shown.first ?? pet.latestWeight, trend: trend)
                    Spacer(minLength: Space.s8)
                    changeChip(trend)
                }
                VStack(alignment: .leading, spacing: Space.s8) {
                    headline(latest: shown.first ?? pet.latestWeight, trend: trend)
                    changeChip(trend)
                }
            }
            if shown.isEmpty {
                Text("No weights in this range. Try a longer one.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .frame(maxWidth: .infinity, minHeight: 120)
                    .multilineTextAlignment(.center)
            } else {
                chart(entries: shown, ideal: ideal)
            }
            if let ideal {
                HStack(spacing: Space.s8) {
                    RoundedRectangle(cornerRadius: 3, style: .continuous)
                        .fill(Tone.ok.background)
                        .overlay {
                            RoundedRectangle(cornerRadius: 3, style: .continuous).strokeBorder(Tone.ok.foreground.opacity(0.4), lineWidth: 1)
                        }
                        .frame(width: 14, height: 14)
                        .accessibilityHidden(true)
                    Text("Estimated ideal, about \(Fmt.weight(ideal, unit: unit))")
                        .font(.mCaption)
                        .foregroundStyle(.mTextSecondary)
                }
                .accessibilityIdentifier("weight.ideal")
            }
        }
        .miagoCard()
    }

    private func headline(latest: WeightEntry?, trend: WeightTrend?) -> some View {
        VStack(alignment: .leading, spacing: Space.s2) {
            Text(verbatim: latest.map { Fmt.weight($0.kilograms, unit: unit) } ?? "–")
                .font(.mTitle1)
                .foregroundStyle(.mTextPrimary)
                .accessibilityIdentifier("weight.latest")
            if let latest {
                Text(verbatim: trend.map { WeightTrendText.headlineDetail($0, latestDate: latest.date, unit: unit) } ?? Fmt.day(latest.date))
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
            }
        }
    }

    @ViewBuilder
    private func changeChip(_ trend: WeightTrend?) -> some View {
        if let trend {
            let direction = WeightTrendText.direction(trend, unit: unit)
            let icon = switch direction {
            case .gaining: "arrow.up.right"
            case .losing: "arrow.down.right"
            case .steady: "arrow.right"
            }
            Chip(LocalizedStringKey(WeightTrendText.chip(trend, unit: unit)), tone: (assessment?.isConcern ?? false) && direction != .steady ? .caution : .neutral, icon: icon)
                .accessibilityIdentifier("weight.change")
        }
    }

    private func chart(entries: [WeightEntry], ideal: Double?) -> some View {
        let ordered = entries.sorted { $0.date < $1.date }
        let latestID = ordered.last?.id
        let points = ordered.map { WeightPoint(id: $0.id, date: $0.date, value: Fmt.weightValue($0.kilograms, unit: unit), isLatest: $0.id == latestID) }
        let idealValue = ideal.map { Fmt.weightValue($0, unit: unit) }
        let values = points.map(\.value) + (idealValue.map { [$0] } ?? [])
        let low = values.min() ?? 0
        let high = values.max() ?? 1
        let padding = max((high - low) * 0.25, 0.2)
        return Chart {
            if let idealValue {
                RuleMark(y: .value("Estimated ideal", idealValue))
                    .lineStyle(StrokeStyle(lineWidth: 16, lineCap: .butt))
                    .foregroundStyle(Tone.ok.background)
            }
            ForEach(points) { point in
                LineMark(x: .value("Date", point.date), y: .value("Weight", point.value))
                    .interpolationMethod(.monotone)
                    .foregroundStyle(Color.mAccent)
                    .lineStyle(StrokeStyle(lineWidth: 2.5, lineCap: .round, lineJoin: .round))
                PointMark(x: .value("Date", point.date), y: .value("Weight", point.value))
                    .foregroundStyle(Color.mAccent)
                    .symbolSize(point.isLatest ? 90 : 36)
            }
        }
        .chartYScale(domain: (low - padding)...(high + padding))
        .chartXScale(range: .plotDimension(padding: 12))
        .chartYAxis {
            AxisMarks(position: .trailing, values: .automatic(desiredCount: 3)) { _ in
                AxisGridLine().foregroundStyle(Color.mBorder)
                AxisValueLabel().foregroundStyle(Color.mTextSecondary)
            }
        }
        .chartXAxis {
            AxisMarks(values: .automatic(desiredCount: typeSize.isAccessibilitySize ? 2 : 4)) { _ in
                AxisValueLabel(format: .dateTime.day().month(.abbreviated)).foregroundStyle(Color.mTextSecondary)
            }
        }
        .frame(height: verticalSizeClass == .compact ? 120 : 180)
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Weight chart"))
        .accessibilityValue(Text(verbatim: chartSummary(ordered: ordered, ideal: ideal)))
        .accessibilityIdentifier("weight.chart")
    }

    private func chartSummary(ordered: [WeightEntry], ideal: Double?) -> String {
        guard let first = ordered.first, let last = ordered.last else { return String(localized: "No weights in this range.") }
        var sentences: [String] = []
        if ordered.count == 1 {
            sentences.append(String(localized: "1 entry: \(Fmt.weight(first.kilograms, unit: unit)) on \(Fmt.day(first.date))."))
        } else {
            sentences.append(String(localized: "\(ordered.count) entries from \(Fmt.day(first.date)) to \(Fmt.day(last.date)), \(Fmt.weight(first.kilograms, unit: unit)) to \(Fmt.weight(last.kilograms, unit: unit))."))
        }
        if let ideal {
            sentences.append(String(localized: "Estimated ideal weight is about \(Fmt.weight(ideal, unit: unit))."))
        }
        return sentences.joined(separator: " ")
    }

    private var findingCard: some View {
        let trend = trend
        let copy = WeightTrendText.finding(
            trend: trend,
            lossCheck: BodyCondition.lossRateCheck(trend: trend, species: pet.species),
            assessment: assessment,
            entryCount: entries.count,
            petName: pet.name,
            sex: pet.sex,
            unit: unit
        )
        return Button {
            router.push(.bodyCondition)
        } label: {
            HStack(alignment: .top, spacing: Space.s12) {
                StatusIcon(symbol: copy.symbol, tone: copy.tone)
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: copy.title)
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                    Text(verbatim: copy.message)
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                        .fixedSize(horizontal: false, vertical: true)
                    SourceLine(text: copy.source)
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
        .accessibilityHint(Text("Opens the body condition check"))
        .accessibilityIdentifier("weight.finding")
    }

    private var entriesSection: some View {
        ScreenSection("Entries") {
            if entries.isEmpty {
                Text("No entries in this range.")
                    .font(.mSubheadline)
                    .foregroundStyle(.mTextSecondary)
                    .padding(.horizontal, Space.s4)
            } else {
                RowGroup {
                    ForEach(entries) { entry in
                        SwipeToDelete(isEnabled: !isRemembered, deleteLabel: Text("Delete"), onDelete: { pendingDelete = entry }) {
                            Button {
                                if !isRemembered { editing = entry }
                            } label: {
                                entryRow(entry)
                            }
                            .buttonStyle(.plain)
                            .accessibilityIdentifier("weight.entry")
                        }
                    }
                }
                .clipShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
                .miagoCardShadow()
            }
        }
    }

    private func entryRow(_ entry: WeightEntry) -> some View {
        HStack(spacing: Space.s12) {
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(verbatim: Fmt.day(entry.date))
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
                if !entry.note.isEmpty {
                    Text(verbatim: entry.note)
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            .multilineTextAlignment(.leading)
            Spacer(minLength: Space.s8)
            Text(verbatim: Fmt.weight(entry.kilograms, unit: unit))
                .font(.mBody)
                .foregroundStyle(.mTextSecondary)
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
        .contentShape(Rectangle())
    }
}
