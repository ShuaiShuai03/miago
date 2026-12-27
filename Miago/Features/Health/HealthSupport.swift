import MiagoKit
import SwiftData
import SwiftUI
import UIKit

enum Count {
    static func days(_ value: Int) -> String {
        value == 1 ? String(localized: "1 day") : String(localized: "\(value) days")
    }

    static func doses(_ value: Int) -> String {
        value == 1 ? String(localized: "1 dose") : String(localized: "\(value) doses")
    }

    static func weights(_ value: Int) -> String {
        value == 1 ? String(localized: "1 weight") : String(localized: "\(value) weights")
    }

    static func logEntries(_ value: Int) -> String {
        value == 1 ? String(localized: "1 log entry") : String(localized: "\(value) log entries")
    }

    static func entries(_ value: Int) -> String {
        value == 1 ? String(localized: "1 entry") : String(localized: "\(value) entries")
    }

    static func signs(_ value: Int) -> String {
        value == 1 ? String(localized: "1 sign") : String(localized: "\(value) signs")
    }

    static func things(_ value: Int) -> String {
        value == 1 ? String(localized: "One thing is missing.") : String(localized: "\(value) things are missing.")
    }
}

extension String {
    var lowercasedFirst: String {
        prefix(1).lowercased() + dropFirst()
    }

    var capitalisedFirst: String {
        prefix(1).uppercased() + dropFirst()
    }
}

extension Sex {
    var possessive: String {
        switch self {
        case .female: String(localized: "her")
        case .male: String(localized: "his")
        case .unknown: String(localized: "their")
        }
    }

    var subject: String {
        switch self {
        case .female: String(localized: "she")
        case .male: String(localized: "he")
        case .unknown: String(localized: "they")
        }
    }

    var standsVerb: String {
        switch self {
        case .female, .male: String(localized: "stands")
        case .unknown: String(localized: "stand")
        }
    }
}

extension Species {
    var word: String {
        switch self {
        case .cat: String(localized: "cat")
        case .dog: String(localized: "dog")
        }
    }
}

extension IntakeLevel {
    var label: String {
        switch self {
        case .less: String(localized: "Less")
        case .normal: String(localized: "Normal")
        case .more: String(localized: "More")
        }
    }
}

extension Urgency {
    var label: String {
        switch self {
        case .emergency: String(localized: "See a vet now")
        case .sameDay: String(localized: "See a vet today")
        case .monitor: String(localized: "Watch closely")
        }
    }

    var tone: Tone {
        switch self {
        case .emergency: .urgent
        case .sameDay: .caution
        case .monitor: .accent
        }
    }
}

extension SymptomDuration {
    var label: String {
        switch self {
        case .today: String(localized: "Today")
        case .twoToThreeDays: String(localized: "2 to 3 days")
        case .longer: String(localized: "Longer")
        }
    }

    var sincePhrase: String {
        switch self {
        case .today: String(localized: "since today")
        case .twoToThreeDays: String(localized: "for 2 to 3 days")
        case .longer: String(localized: "for more than 3 days")
        }
    }
}

enum HealthNavigation {
    static func path(of router: AppRouter) -> [Route] {
        switch router.selectedTab {
        case .today: router.todayPath
        case .health: router.healthPath
        case .care: router.carePath
        case .journey: router.journeyPath
        }
    }

    static func setPath(_ path: [Route], on router: AppRouter) {
        switch router.selectedTab {
        case .today: router.todayPath = path
        case .health: router.healthPath = path
        case .care: router.carePath = path
        case .journey: router.journeyPath = path
        }
    }

    static func replaceTop(of router: AppRouter, with route: Route) {
        var path = path(of: router)
        if path.isEmpty {
            path.append(route)
        } else {
            path[path.count - 1] = route
        }
        setPath(path, on: router)
    }

    static func pop(_ router: AppRouter) {
        var path = path(of: router)
        guard !path.isEmpty else { return }
        path.removeLast()
        setPath(path, on: router)
    }

    static func openCare(_ segment: CareSegment, router: AppRouter) {
        router.careSegment = segment
        router.selectedTab = .care
    }
}

struct IntakeSummary: Equatable {
    var latest: IntakeLevel?
    var latestDate: Date?
    var daysLogged: Int
    var windowDays: Int
}

enum IntakeLogging {
    static let windowDays = AssessmentOptions.standard.intakeWindowDays

    static func summary(kind: HealthEventKind, events: [HealthEvent], now: Date = .now, calendar: Calendar = .current) -> IntakeSummary {
        let relevant = events.filter { $0.kind == kind && $0.level != nil && $0.date <= now }
        let latest = relevant.max { $0.date < $1.date }
        let today = calendar.startOfDay(for: now)
        let first = calendar.date(byAdding: .day, value: -(windowDays - 1), to: today) ?? today
        let days = Set(relevant.map { calendar.startOfDay(for: $0.date) }.filter { $0 >= first })
        return IntakeSummary(latest: latest?.level, latestDate: latest?.date, daysLogged: days.count, windowDays: windowDays)
    }

    static func log(_ level: IntakeLevel, kind: HealthEventKind, for pet: Pet, in context: ModelContext, now: Date = .now, calendar: Calendar = .current) {
        let todays = (pet.healthEvents ?? []).first { $0.kind == kind && calendar.isDate($0.date, inSameDayAs: now) }
        if let todays {
            todays.level = level
            todays.date = now
        } else {
            let event = HealthEvent(date: now, kind: kind)
            event.level = level
            event.pet = pet
            context.insert(event)
        }
        CareActions.saved(context)
    }
}

struct HealthMissingPet: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScreenScroll {
            EmptyStateView(title: "No pet yet", message: "Add a pet to track their health here.") {
                Button("Add a pet") {
                    router.present(.addPet(preparing: false))
                }
                .buttonStyle(.miago(.primary, fullWidth: false))
            }
        }
    }
}

struct DateEntryRow: View {
    @Binding var date: Date
    var components: DatePickerComponents = [.date, .hourAndMinute]
    let identifier: String
    @Environment(\.dynamicTypeSize) private var typeSize

    var body: some View {
        Group {
            if typeSize.isAccessibilitySize {
                VStack(alignment: .leading, spacing: Space.s8) {
                    HStack(spacing: Space.s12) {
                        IconTile(systemName: "calendar", size: 34)
                        label
                    }
                    DatePicker(selection: $date, in: ...Date.now, displayedComponents: components) {
                        Text("Date")
                    }
                    .labelsHidden()
                    .tint(.mAccent)
                    .accessibilityIdentifier(identifier)
                }
            } else {
                HStack(spacing: Space.s12) {
                    IconTile(systemName: "calendar", size: 34)
                    DatePicker(selection: $date, in: ...Date.now, displayedComponents: components) {
                        label
                    }
                    .tint(.mAccent)
                    .accessibilityIdentifier(identifier)
                }
            }
        }
        .miagoCard(padding: Space.s12)
    }

    private var label: some View {
        Text("Date")
            .font(.mBody)
            .foregroundStyle(.mTextPrimary)
    }
}

struct StatusIcon: View {
    let symbol: String
    let tone: Tone
    var size: CGFloat = 36

    var body: some View {
        Image(systemName: symbol)
            .font(.system(size: size * 0.5, weight: .semibold))
            .foregroundStyle(tone.foreground)
            .frame(width: size, height: size)
            .background(tone.background, in: Circle())
            .accessibilityHidden(true)
    }
}

struct ToneCard<Content: View>: View {
    let tone: Tone
    @ViewBuilder var content: () -> Content

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            content()
        }
        .padding(Space.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(tone.background, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
    }
}

struct SwipeToDelete<Content: View>: View {
    var isEnabled: Bool = true
    let deleteLabel: Text
    let onDelete: () -> Void
    @ViewBuilder var content: () -> Content
    @State private var position = ScrollPosition(edge: .leading)
    @ScaledMetric(relativeTo: .body) private var actionWidth: CGFloat = 76

    var body: some View {
        if isEnabled {
            swipeable
        } else {
            content()
        }
    }

    private var swipeable: some View {
        ScrollView(.horizontal, showsIndicators: false) {
            HStack(spacing: 0) {
                content()
                    .containerRelativeFrame(.horizontal)
                Button {
                    withAnimation(.snappy(duration: 0.22)) { position.scrollTo(edge: .leading) }
                    onDelete()
                } label: {
                    Image(systemName: "trash.fill")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.mOnAccent)
                        .frame(width: actionWidth)
                        .frame(maxHeight: .infinity)
                        .background(Tone.urgent.foreground)
                        .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel(deleteLabel)
                .accessibilityIdentifier("swipe.delete")
            }
        }
        .scrollTargetBehavior(RevealActionBehavior(actionWidth: actionWidth))
        .scrollPosition($position)
        .accessibilityAction(named: deleteLabel, onDelete)
        .contentShape(.contextMenuPreview, Rectangle())
        .contextMenu {
            Button(role: .destructive, action: onDelete) {
                Label {
                    deleteLabel
                } icon: {
                    Image(systemName: "trash")
                }
            }
        }
    }
}

nonisolated struct RevealActionBehavior: ScrollTargetBehavior {
    let actionWidth: CGFloat

    func updateTarget(_ target: inout ScrollTarget, context: TargetContext) {
        target.rect.origin.x = target.rect.minX > actionWidth / 2 ? actionWidth : 0
    }
}

struct ActivityShareSheet: UIViewControllerRepresentable {
    let items: [Any]

    func makeUIViewController(context: Context) -> UIActivityViewController {
        UIActivityViewController(activityItems: items, applicationActivities: nil)
    }

    func updateUIViewController(_ controller: UIActivityViewController, context: Context) {}
}

struct SharedFile: Identifiable {
    let url: URL
    var id: URL { url }
}

enum HealthDebug {
    static func flag(_ name: String) -> Bool {
        #if DEBUG
        ProcessInfo.processInfo.arguments.contains(name)
        #else
        false
        #endif
    }

    private static var didClear = false

    static var stageMilliseconds: Int {
        flag("-MiagoSlowCheck") ? 1_500 : AssessmentRunner.minimumStageMilliseconds
    }

    static func clearHealthDataIfAsked(for pet: Pet, in context: ModelContext) {
        #if DEBUG
        guard flag("-MiagoHealthEmpty"), !didClear else { return }
        didClear = true
        for weight in pet.weights ?? [] { context.delete(weight) }
        for entry in pet.bodyConditions ?? [] { context.delete(entry) }
        for event in pet.healthEvents ?? [] { context.delete(event) }
        for check in pet.symptomChecks ?? [] { context.delete(check) }
        for record in pet.assessments ?? [] { context.delete(record) }
        for treatment in pet.treatments ?? [] { context.delete(treatment) }
        for log in pet.snackLogs ?? [] { context.delete(log) }
        for activity in pet.activities ?? [] { context.delete(activity) }
        for document in pet.documents ?? [] { context.delete(document) }
        try? context.save()
        #endif
    }
}
