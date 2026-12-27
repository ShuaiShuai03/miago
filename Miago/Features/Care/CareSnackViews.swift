import MiagoKit
import SwiftData
import SwiftUI

extension Pet {
    var sortedSnackPlan: [SnackPlanItem] {
        (snackPlan ?? [])
            .filter { !$0.isDeleted }
            .sorted { $0.minuteOfDay != $1.minuteOfDay ? $0.minuteOfDay < $1.minuteOfDay : $0.title < $1.title }
    }

    var sortedSnackItems: [SnackItem] {
        (snackItems ?? [])
            .filter { !$0.isDeleted }
            .sorted { $0.createdAt != $1.createdAt ? $0.createdAt < $1.createdAt : $0.name < $1.name }
    }

    func snackLogs(on day: Date, calendar: Calendar = .current) -> [SnackLog] {
        (snackLogs ?? [])
            .filter { !$0.isDeleted && calendar.isDate($0.date, inSameDayAs: day) }
            .sorted { $0.date < $1.date }
    }

    @MainActor
    func careSnackSummary(now: Date, calendar: Calendar = .current) -> CareSnackSummary {
        CareSnacks.summary(
            profile: profile,
            weightKg: latestWeight?.kilograms,
            logs: (snackLogs ?? []).filter { !$0.isDeleted }.map { SnackDayTotal(day: $0.date, kcal: $0.kcal) },
            now: now,
            calendar: calendar
        )
    }
}

struct CareSnackRow<Trailing: View>: View {
    let title: String
    let subtitle: String
    @ViewBuilder var trailing: () -> Trailing

    var body: some View {
        HStack(spacing: Space.s12) {
            IconTile(systemName: "carrot.fill", tone: .caution, size: 34)
            VStack(alignment: .leading, spacing: Space.s2) {
                Text(verbatim: title)
                    .font(.mBody)
                    .foregroundStyle(.mTextPrimary)
                Text(verbatim: subtitle)
                    .font(.mFootnote)
                    .foregroundStyle(.mTextSecondary)
            }
            .multilineTextAlignment(.leading)
            .frame(maxWidth: .infinity, alignment: .leading)
            trailing()
        }
        .padding(.vertical, Space.s12)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
        .contentShape(Rectangle())
    }
}

struct CareSnacksLeading: View {
    let pet: Pet
    let summary: CareSnackSummary
    let now: Date
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .title2) private var ringSize: CGFloat = 96

    var body: some View {
        if pet.isCareReadOnly {
            rememberedContent
        } else {
            activeContent
        }
    }

    @ViewBuilder private var rememberedContent: some View {
        BannerView(
            "\(pet.name)’s snacks",
            message: "Kept just as it was. Nothing here sends reminders.",
            tone: .memorial,
            icon: "heart.fill"
        )
        .accessibilityIdentifier("care.snacks.remembered")
        let logs = (pet.snackLogs ?? []).filter { !$0.isDeleted }.sorted { $0.date > $1.date }.prefix(12)
        if !logs.isEmpty {
            ScreenSection("History") {
                RowGroup {
                    ForEach(Array(logs)) { log in
                        CareSnackRow(title: log.name, subtitle: "\(Fmt.day(log.date)) · \(CareFmt.pieces(log.pieces, unit: ""))") {
                            if log.kcal > 0 {
                                Text(verbatim: Fmt.kcal(log.kcal))
                                    .font(.mBody)
                                    .foregroundStyle(.mTextSecondary)
                            }
                        }
                        .accessibilityElement(children: .combine)
                    }
                }
            }
        }
    }

    @ViewBuilder private var activeContent: some View {
        if pet.status == .comfortCare {
            BannerView(
                "Treats are yours to give",
                message: "During comfort care Miago doesn’t count treats against an allowance or send snack reminders. You can still note them here.",
                tone: .memorial,
                icon: "heart.fill"
            )
            .accessibilityIdentifier("care.snacks.comfort")
        } else {
            switch summary {
            case .known(let allowance):
                allowanceCard(allowance)
                if let notice = CareSnacks.windowNotice(allowance) {
                    BannerView("\(notice)", tone: .caution, icon: "exclamationmark.triangle.fill")
                        .accessibilityIdentifier("care.snacks.windowNotice")
                }
            case .missing(let missing):
                missingCard(missing)
            }
        }
        ScreenSection("Today") {
            todayList
        }
    }

    private func allowanceCard(_ allowance: CareSnackAllowance) -> some View {
        let layout = dynamicTypeSize.isAccessibilitySize
            ? AnyLayout(VStackLayout(alignment: .leading, spacing: Space.s12))
            : AnyLayout(HStackLayout(alignment: .center, spacing: Space.s16))
        return VStack(alignment: .leading, spacing: Space.s12) {
            layout {
                ZStack {
                    RingProgress(fraction: allowance.day.fractionUsed, tone: .caution, lineWidth: 10)
                    VStack(spacing: 0) {
                        Text(verbatim: CareFmt.kcalNumber(allowance.day.usedKcal))
                            .font(.mTitle2)
                            .foregroundStyle(.mTextPrimary)
                        Text(verbatim: CareSnacks.ringCaption(allowance.day))
                            .font(.mCaption2)
                            .foregroundStyle(.mTextSecondary)
                    }
                    .padding(Space.s12)
                    .minimumScaleFactor(0.7)
                }
                .frame(width: ringSize, height: ringSize)
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text(verbatim: CareSnacks.ringAccessibility(allowance.day)))
                .accessibilityIdentifier("care.snacks.ring")
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: CareSnacks.headline(allowance.day))
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                        .accessibilityIdentifier("care.snacks.headline")
                    Text(verbatim: CareSnacks.capSentence(allowance))
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
            SourceLine(text: CareSnacks.sourceSentence(allowance))
        }
        .miagoCard()
    }

    private func missingCard(_ missing: [CareSnackMissing]) -> some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            HStack(alignment: .top, spacing: Space.s12) {
                IconTile(systemName: "scalemass.fill", tone: .neutral, size: 40)
                VStack(alignment: .leading, spacing: Space.s4) {
                    Text(verbatim: CareSnacks.missingTitle(missing, petName: pet.name))
                        .font(.mHeadline)
                        .foregroundStyle(.mTextPrimary)
                        .accessibilityIdentifier("care.snacks.missing")
                    Text(verbatim: CareSnacks.missingMessage(missing))
                        .font(.mSubheadline)
                        .foregroundStyle(.mTextSecondary)
                }
            }
            if missing.contains(.weight) {
                Button("Log a weight") {
                    router.present(.logWeight)
                }
                .buttonStyle(.miagoTonal)
                .accessibilityIdentifier("care.snacks.logWeight")
            }
            if missing.contains(.birthDate) {
                Button("Add the birthday in \(pet.name)’s profile") {
                    router.push(.petProfile)
                }
                .buttonStyle(.miagoTonal)
                .accessibilityIdentifier("care.snacks.addBirthday")
            }
        }
        .miagoCard()
    }

    @ViewBuilder private var todayList: some View {
        let logs = pet.snackLogs(on: now)
        let loggedPlanIDs = Set(logs.compactMap(\.planItemID))
        let planned = pet.status == .active ? pet.sortedSnackPlan.filter { $0.isEnabled && !loggedPlanIDs.contains($0.id) } : []
        if logs.isEmpty, planned.isEmpty {
            Text("Nothing logged today.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .miagoCard()
                .accessibilityIdentifier("care.snacks.todayEmpty")
        } else {
            RowGroup {
                ForEach(logs) { log in
                    CareSnackRow(title: log.name, subtitle: "\(CareFmt.time(log.date)) · \(CareFmt.pieces(log.pieces, unit: ""))") {
                        Text(verbatim: log.kcal > 0 ? Fmt.kcal(log.kcal) : String(localized: "kcal not known"))
                            .font(log.kcal > 0 ? .mBodyEmphasized : .mFootnote)
                            .foregroundStyle(log.kcal > 0 ? Color.mTextPrimary : Color.mTextSecondary)
                    }
                    .accessibilityElement(children: .combine)
                    .accessibilityIdentifier("care.snacks.logged")
                    .contextMenu {
                        Button(role: .destructive) {
                            remove(log)
                        } label: {
                            Label("Remove this snack", systemImage: "trash")
                        }
                    }
                    .accessibilityAction(named: Text("Remove this snack")) {
                        remove(log)
                    }
                }
                ForEach(planned) { item in
                    Button {
                        router.present(.addSnack(planItem: item.id))
                    } label: {
                        CareSnackRow(
                            title: item.title.isEmpty ? String(localized: "Planned snack") : item.title,
                            subtitle: String(localized: "Planned · \(CareFmt.time(minuteOfDay: item.minuteOfDay))")
                        ) {
                            if item.approxKcal > 0 {
                                Text("about \(CareFmt.kcalNumber(item.approxKcal))")
                                    .font(.mBodyEmphasized)
                                    .foregroundStyle(.mTextPrimary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityElement(children: .combine)
                    .accessibilityHint(Text("Logs this planned snack"))
                    .accessibilityIdentifier("care.snacks.planned")
                }
            }
        }
    }

    private func remove(_ log: SnackLog) {
        context.delete(log)
        CareActions.saved(context)
    }
}

struct CareSnacksTrailing: View {
    let pet: Pet
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @State private var showsPlanEditor = false

    var body: some View {
        if pet.status == .active {
            ScreenSection("Snack plan") {
                Button("Edit") {
                    showsPlanEditor = true
                }
                .buttonStyle(.miagoHeaderLink)
                .accessibilityLabel(Text("Edit snack plan"))
                .accessibilityIdentifier("care.snacks.editPlan")
            } content: {
                let plan = pet.sortedSnackPlan
                if plan.isEmpty {
                    Button {
                        showsPlanEditor = true
                    } label: {
                        DetailRow(
                            icon: "carrot.fill",
                            tone: .caution,
                            title: Text("Plan a regular snack"),
                            subtitle: Text("A quiet reminder at the time you choose")
                        )
                    }
                    .buttonStyle(.plain)
                    .background(.mCard, in: RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
                    .miagoCardShadow()
                    .accessibilityIdentifier("care.snacks.planEmpty")
                } else {
                    RowGroup {
                        ForEach(plan) { item in
                            SnackPlanToggleRow(item: item)
                        }
                    }
                }
            }
            .sheet(isPresented: $showsPlanEditor) {
                SnackPlanEditorSheet(pet: pet).miagoSheet()
            }
        }
        if !pet.isCareReadOnly {
            foodsRow
        }
    }

    private var foodsRow: some View {
        RowGroup {
            Button {
                router.push(.foodsToAvoid)
            } label: {
                DetailRow(
                    icon: "hand.raised.fill",
                    tone: .caution,
                    title: Text("Foods to avoid"),
                    subtitle: Text("Common toxic foods, with sources")
                )
            }
            .buttonStyle(.plain)
            .accessibilityIdentifier("care.foodsToAvoid")
        }
    }
}

private struct SnackPlanToggleRow: View {
    @Bindable var item: SnackPlanItem
    @Environment(\.modelContext) private var context

    var body: some View {
        ToggleRow(
            icon: "carrot.fill",
            tone: .caution,
            title: Text(verbatim: item.title.isEmpty ? String(localized: "Planned snack") : item.title),
            subtitle: Text(verbatim: subtitle),
            isOn: Binding(
                get: { item.notify },
                set: { newValue in
                    item.notify = newValue
                    CareActions.saved(context)
                }
            )
        )
        .accessibilityIdentifier("care.snacks.planToggle")
    }

    private var subtitle: String {
        let time = CareFmt.time(minuteOfDay: item.minuteOfDay)
        if !item.isEnabled { return String(localized: "\(time) · paused") }
        return item.notify ? String(localized: "\(time) · quiet reminder") : String(localized: "\(time) · no reminder")
    }
}

struct SnackPlanEditorSheet: View {
    let pet: Pet
    @Environment(\.modelContext) private var context
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetScaffold(title: "Snack plan", confirmTitle: "Done", onConfirm: finish) {
            Text("Planned snacks show on Today and can send a quiet reminder. They never count as urgent.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .padding(.horizontal, Space.s4)
            ForEach(pet.sortedSnackPlan) { item in
                SnackPlanItemEditor(item: item, snacks: pet.sortedSnackItems) {
                    context.delete(item)
                    CareActions.saved(context)
                }
            }
            Button {
                add()
            } label: {
                Label("Add a planned snack", systemImage: "plus")
            }
            .buttonStyle(.miagoTonal)
            .accessibilityIdentifier("care.plan.add")
        }
        .onDisappear {
            CareActions.saved(context)
        }
    }

    private func add() {
        let taken = Set(pet.sortedSnackPlan.map(\.minuteOfDay))
        let candidates = [480, 720, 1140, 900, 600]
        let minute = candidates.first { !taken.contains($0) } ?? 720
        let item = SnackPlanItem(title: String(localized: "Snack"), minuteOfDay: minute)
        item.pet = pet
        context.insert(item)
        CareActions.saved(context)
    }

    private func finish() {
        CareActions.saved(context)
        dismiss()
    }
}

private struct SnackPlanItemEditor: View {
    @Bindable var item: SnackPlanItem
    let snacks: [SnackItem]
    var onRemove: () -> Void
    @State private var kcalText: String

    init(item: SnackPlanItem, snacks: [SnackItem], onRemove: @escaping () -> Void) {
        self.item = item
        self.snacks = snacks
        self.onRemove = onRemove
        _kcalText = State(initialValue: item.approxKcal > 0 ? Fmt.number(item.approxKcal) : "")
    }

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            MiagoField(label: "Name") {
                TextField("e.g. Evening treat", text: $item.title)
                    .textInputAutocapitalization(.sentences)
                    .accessibilityIdentifier("care.plan.title")
            }
            RowGroup {
                CareTimeRow(icon: "clock.fill", tone: .caution, title: Text("Time"), date: timeBinding)
                    .accessibilityIdentifier("care.plan.time")
                if !snacks.isEmpty {
                    Menu {
                        Button("No particular snack") {
                            item.snackName = ""
                        }
                        ForEach(snacks) { snack in
                            Button {
                                item.snackName = snack.name
                            } label: {
                                Text(verbatim: snack.name)
                            }
                        }
                    } label: {
                        DetailRow(
                            icon: "carrot.fill",
                            tone: .caution,
                            title: Text("Snack"),
                            value: item.snackName.isEmpty ? Text("Any") : Text(verbatim: item.snackName)
                        )
                    }
                    .accessibilityIdentifier("care.plan.snack")
                }
                ToggleRow(
                    icon: "bell.fill",
                    tone: .caution,
                    title: Text("Quiet reminder"),
                    subtitle: Text("Delivered silently, never time-sensitive"),
                    isOn: $item.notify
                )
                .accessibilityIdentifier("care.plan.notify")
                ToggleRow(
                    icon: "calendar",
                    tone: .caution,
                    title: Text("In today’s plan"),
                    subtitle: Text("Turn off to pause it without removing it"),
                    isOn: $item.isEnabled
                )
                .accessibilityIdentifier("care.plan.enabled")
            }
            MiagoField(label: "About how many kcal (optional)") {
                TextField("e.g. 10", text: $kcalText)
                    .keyboardType(.decimalPad)
                    .accessibilityIdentifier("care.plan.kcal")
                    .onChange(of: kcalText) { _, text in
                        item.approxKcal = max(0, CareNumber.parse(text) ?? 0)
                    }
            }
            Button(role: .destructive, action: onRemove) {
                Text("Remove from the plan")
            }
            .buttonStyle(.miagoPlain)
            .accessibilityIdentifier("care.plan.remove")
        }
        .miagoCard()
    }

    private var timeBinding: Binding<Date> {
        Binding(
            get: { Fmt.date(on: .now, minuteOfDay: item.minuteOfDay) },
            set: { item.minuteOfDay = Fmt.minuteOfDay($0) }
        )
    }
}

enum CareNumber {
    static func parse(_ text: String) -> Double? {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return nil }
        if let value = try? Double(trimmed, format: .number) { return value }
        return Double(trimmed.replacingOccurrences(of: ",", with: "."))
    }
}
