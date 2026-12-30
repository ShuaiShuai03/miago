import MiagoKit
import SwiftData
import SwiftUI
import UIKit

struct TodayScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.scenePhase) private var scenePhase
    @State private var now = Date.now
    @State private var revision = 0

    var body: some View {
        Group {
            if let pet = CurrentPet.resolve(pets, settings: settings) {
                TodayContent(pet: pet, now: now, revision: revision)
                    .id(pet.id)
                    .navigationTitle("Today")
                    .navigationBarTitleDisplayMode(.inline)
                    .toolbar(removing: .title)
            } else {
                noPets
            }
        }
        .onAppear { now = .now }
        .onChange(of: scenePhase) { _, phase in
            if phase == .active { now = .now }
        }
        .onReceive(NotificationCenter.default.publisher(for: .miagoCareDataChanged).receive(on: RunLoop.main)) { _ in
            now = .now
            revision += 1
        }
        .onReceive(NotificationCenter.default.publisher(for: UIApplication.significantTimeChangeNotification).receive(on: RunLoop.main)) { _ in
            now = .now
        }
        .onReceive(NotificationCenter.default.publisher(for: .NSCalendarDayChanged).receive(on: RunLoop.main)) { _ in
            now = .now
        }
        .task {
            while !Task.isCancelled {
                let second = Calendar.current.component(.second, from: .now)
                try? await Task.sleep(for: .seconds(max(1, 60 - second)))
                if Task.isCancelled { break }
                now = .now
            }
        }
    }

    private var noPets: some View {
        ScreenScroll {
            EmptyStateView(
                title: "No pets yet",
                message: "Add your cat or dog to see their day, or start with the checklist if you’re still preparing."
            ) {
                VStack(spacing: Space.s12) {
                    Button {
                        router.present(.addPet(preparing: false))
                    } label: {
                        Label("Add my pet", systemImage: "plus")
                    }
                    .buttonStyle(.miagoPrimary)
                    .accessibilityIdentifier("today.addPet")
                    Button("I’m preparing for a pet") {
                        router.present(.addPet(preparing: true))
                    }
                    .buttonStyle(.miagoSecondary)
                    .accessibilityIdentifier("today.preparing")
                }
            }
            .padding(.top, Space.s40)
        }
        .navigationTitle("Today")
        .navigationBarTitleDisplayMode(.large)
    }
}

private struct TodayContent: View {
    let pet: Pet
    let now: Date
    let revision: Int
    @Environment(AppRouter.self) private var router
    @Environment(\.modelContext) private var context
    @Environment(\.horizontalSizeClass) private var horizontalSizeClass
    @Environment(\.verticalSizeClass) private var verticalSizeClass
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    private let calendar = Calendar.current

    var body: some View {
        if pet.isDeleted || pet.modelContext == nil {
            Color.clear.miagoScreenBackground()
        } else {
            let plan = pet.todayPlan(now: now, calendar: calendar)
            layout(plan: plan)
                .animation(reduceMotion ? nil : .snappy(duration: 0.3), value: plan)
        }
    }

    @ViewBuilder
    private func layout(plan: TodayPlan) -> some View {
        let hero = heroContent(plan: plan)
        if verticalSizeClass == .compact {
            ScreenScroll {
                TodayCompactHeader(pet: pet, content: hero)
                sections(plan: plan)
            }
        } else if PagesEnvironment.isTwoPage(horizontalSizeClass) {
            GeometryReader { outer in
                if outer.size.width > outer.size.height {
                    ScreenPages(style: .fixedLeading, leading: {
                        GeometryReader { proxy in
                            TodayHero(
                                pet: pet,
                                content: hero,
                                minHeight: proxy.size.height,
                                cornerRadius: Radius.r28,
                                now: now
                            )
                        }
                        .padding(.vertical, Space.s16)
                    }, trailing: {
                        sections(plan: plan)
                    })
                } else {
                    tallPages(plan: plan, hero: hero, container: outer)
                }
            }
        } else {
            GeometryReader { proxy in
                ScrollView {
                    VStack(spacing: 0) {
                        TodayHero(
                            pet: pet,
                            content: hero,
                            topInset: proxy.safeAreaInsets.top,
                            minHeight: heroHeight(container: proxy),
                            now: now
                        )
                        .padding(.top, -proxy.safeAreaInsets.top)
                        VStack(alignment: .leading, spacing: LayoutMetrics.sectionSpacing) {
                            sections(plan: plan)
                        }
                        .frame(maxWidth: LayoutMetrics.readableWidth, alignment: .leading)
                        .padding(.horizontal, LayoutMetrics.screenPadding)
                        .padding(.vertical, Space.s24)
                        .frame(maxWidth: .infinity)
                    }
                }
                .miagoScreenBackground()
            }
        }
    }

    private func tallPages(plan: TodayPlan, hero: TodayHeroContent, container proxy: GeometryProxy) -> some View {
        let margin = LayoutMetrics.screenPadding
        let columns = PageLayout.columns(width: proxy.size.width, margin: margin, fold: nil)
        return ScrollView {
            VStack(spacing: 0) {
                TodayHero(
                    pet: pet,
                    content: hero,
                    topInset: proxy.safeAreaInsets.top,
                    minHeight: min(300, proxy.size.height * 0.36) + proxy.safeAreaInsets.top,
                    now: now
                )
                .padding(.top, -proxy.safeAreaInsets.top)
                HStack(alignment: .top, spacing: columns.gutter) {
                    VStack(alignment: .leading, spacing: LayoutMetrics.sectionSpacing) {
                        primarySections(plan: plan)
                    }
                    .frame(width: columns.leading, alignment: .topLeading)
                    VStack(alignment: .leading, spacing: LayoutMetrics.sectionSpacing) {
                        secondarySections()
                    }
                    .frame(width: columns.trailing, alignment: .topLeading)
                }
                .padding(.horizontal, margin)
                .padding(.vertical, Space.s24)
            }
        }
        .miagoScreenBackground()
    }

    private func heroHeight(container proxy: GeometryProxy) -> CGFloat {
        let full = proxy.size.height + proxy.safeAreaInsets.top + proxy.safeAreaInsets.bottom
        return min(340 + proxy.safeAreaInsets.top, max(240, full * 0.52))
    }

    private var displayName: String {
        pet.name.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func heroContent(plan: TodayPlan) -> TodayHeroContent {
        let summary = TodayText.summary(plan: plan, status: pet.status, now: now, calendar: calendar)
        switch pet.status {
        case .preparing:
            return TodayHeroContent(
                greeting: TodayText.greeting(name: "", now: now, calendar: calendar),
                summary: summary,
                stage: String(localized: "Preparing")
            )
        case .remembered:
            return TodayHeroContent(
                greeting: displayName.isEmpty ? String(localized: "In memory") : displayName,
                summary: summary,
                stage: String(localized: "In memory")
            )
        case .comfortCare:
            return TodayHeroContent(
                greeting: TodayText.greeting(name: displayName, now: now, calendar: calendar),
                summary: summary,
                stage: stageText
            )
        case .active:
            return TodayHeroContent(
                greeting: TodayText.greeting(name: displayName, now: now, calendar: calendar),
                summary: summary,
                stage: stageText
            )
        }
    }

    private var stageText: String? {
        let text = TodayText.joined([pet.lifeStageLabel(now: now), pet.ageText(now: now)])
        return text.isEmpty ? nil : text
    }

    @ViewBuilder
    private func sections(plan: TodayPlan) -> some View {
        primarySections(plan: plan)
        secondarySections()
    }

    @ViewBuilder
    private func primarySections(plan: TodayPlan) -> some View {
        switch pet.status {
        case .preparing:
            preparingCard
        case .remembered:
            remembranceCard
        case .comfortCare:
            reminderSections(plan: plan, isComfortCare: true)
        case .active:
            reminderSections(plan: plan, isComfortCare: false)
        }
    }

    @ViewBuilder
    private func secondarySections() -> some View {
        switch pet.status {
        case .preparing, .remembered:
            EmptyView()
        case .comfortCare:
            TodayLinkCard(
                icon: "heart.fill",
                tone: .memorial,
                title: Text("Comfort care"),
                message: Text("Good days, hard days and the comfort plan"),
                identifier: "today.comfortCare"
            ) {
                router.open(.comfortCare, in: .journey)
            }
            diaryCard
            quickLog
        case .active:
            if !pet.isGone, pet.figure == nil, pet.photo != nil {
                TodayLinkCard(
                    icon: "wand.and.stars",
                    title: Text("Bring \(pet.displayName) to life"),
                    message: Text("Make a 3D pet from a photo"),
                    identifier: "today.makeFigure"
                ) {
                    router.present(.makeFigure)
                }
            }
            diaryCard
            TodayTreatsCard(petName: displayName, snackDay: pet.snackDay(now: now, calendar: calendar)) {
                router.careSegment = .snacks
                router.selectedTab = .care
            } onLogWeight: {
                router.present(.logWeight)
            }
            quickLog
        }
    }

    private var diaryCard: some View {
        TodayDiaryCard(pet: pet, now: now) {
            router.present(.addMemory(isLetter: false))
        } onOpen: {
            router.push(.memories)
        }
    }

    @ViewBuilder
    private func reminderSections(plan: TodayPlan, isComfortCare: Bool) -> some View {
        let medicalFirst = plan.needsAttention
            + plan.todaysCare.filter { $0.category == .medical }
            + plan.completed.filter { $0.category == .medical }
        let attention = isComfortCare ? medicalFirst.sorted { $0.dueDate < $1.dueDate } : medicalFirst
        let care = plan.todaysCare.filter { $0.category != .medical }
            + plan.completed.filter { $0.category != .medical }
        if !attention.isEmpty {
            ScreenSection(isComfortCare ? "Comfort plan" : "Needs attention") {
                ForEach(attention) { item in
                    card(item, isComfortCare: isComfortCare)
                }
            }
        }
        ScreenSection("Today’s care") {
            if !isComfortCare {
                Button("Edit") {
                    router.careSegment = .routine
                    router.selectedTab = .care
                }
                .buttonStyle(.plain)
                .contentShape(Rectangle().inset(by: -Space.s12))
                .accessibilityLabel(Text("Edit routine"))
                .accessibilityIdentifier("today.editRoutine")
            }
        } content: {
            if care.isEmpty {
                TodayEmptyLine(text: emptyLine(attentionIsEmpty: attention.isEmpty, isComfortCare: isComfortCare), tone: isComfortCare ? .memorial : .accent)
            } else {
                ForEach(care) { item in
                    card(item, isComfortCare: isComfortCare)
                }
            }
        }
    }

    private func emptyLine(attentionIsEmpty: Bool, isComfortCare: Bool) -> String {
        if isComfortCare {
            return displayName.isEmpty
                ? String(localized: "Nothing else is due today. Take each day as it comes.")
                : String(localized: "Nothing else is due today. Take each day with \(displayName) as it comes.")
        }
        if attentionIsEmpty {
            return displayName.isEmpty
                ? String(localized: "Nothing is due today. Enjoy the day together.")
                : String(localized: "Nothing is due today. Enjoy the day with \(displayName).")
        }
        return String(localized: "No other care is planned for today.")
    }

    private var preparingCard: some View {
        TodayStatusCard(
            icon: "checklist",
            title: Text("Preparing for a pet"),
            message: Text("No rush. Work through the checklist before they arrive, and reminders start once your pet is home.")
        ) {
            Button("Open the checklist") {
                router.open(.preparing, in: .journey)
            }
            .buttonStyle(.miagoPrimary)
            .accessibilityIdentifier("today.openPreparing")
        }
    }

    private var remembranceCard: some View {
        TodayStatusCard(
            icon: "heart.fill",
            tone: .memorial,
            title: displayName.isEmpty ? Text("Reminders have stopped") : Text("\(displayName)’s reminders have stopped"),
            message: Text("Records, photos and the diary are kept for as long as you want them.")
        ) {
            Button {
                router.open(.remembrance, in: .journey)
            } label: {
                Text("Visit the remembrance page")
            }
            .buttonStyle(.miagoSmall(.memorial))
            .accessibilityIdentifier("today.openRemembrance")
        }
    }

    private var quickLog: some View {
        ScreenSection("Quick log") {
            Button("More") {
                router.present(.quickLog)
            }
            .buttonStyle(.plain)
            .contentShape(Rectangle().inset(by: -Space.s12))
            .accessibilityLabel(Text("More ways to log"))
            .accessibilityIdentifier("today.quickLogMore")
        } content: {
            GlassEffectContainer(spacing: Space.s4) {
                Grid(horizontalSpacing: Space.s8, verticalSpacing: Space.s8) {
                    if dynamicTypeSize.isAccessibilitySize {
                        GridRow {
                            weightTile
                            snackTile
                        }
                        GridRow {
                            symptomTile
                            noteTile
                        }
                    } else {
                        GridRow {
                            weightTile
                            snackTile
                            symptomTile
                            noteTile
                        }
                    }
                }
            }
        }
    }

    private var weightTile: some View {
        TodayQuickLogTile(title: "Weight", icon: "scalemass.fill", identifier: "today.quickLog.weight") {
            router.present(.logWeight)
        }
    }

    private var snackTile: some View {
        TodayQuickLogTile(title: "Snack", icon: "carrot.fill", identifier: "today.quickLog.snack") {
            router.present(.addSnack(planItem: nil))
        }
    }

    private var symptomTile: some View {
        TodayQuickLogTile(title: "Symptom", icon: "stethoscope", identifier: "today.quickLog.symptom") {
            router.open(.symptomCheck, in: .health)
        }
    }

    private var noteTile: some View {
        TodayQuickLogTile(title: "Note", icon: "note.text", identifier: "today.quickLog.note") {
            router.present(.logNote)
        }
    }

    private func card(_ item: ReminderItem, isComfortCare: Bool) -> some View {
        let title = ReminderText.title(for: item, pet: pet)
        let isMedical = item.category == .medical
        let comfortTone: Tone? = isComfortCare && !isMedical ? .memorial : nil
        return TodayReminderCard(
            title: title,
            timing: TodayText.timing(for: item, detail: detail(for: item), now: now, calendar: calendar),
            why: ReminderText.why(item.reason, pet: pet),
            symbol: ReminderText.symbol(for: item.kind),
            tone: comfortTone ?? item.category.tone,
            timingTone: isMedical ? .medical : nil,
            checkTone: comfortTone ?? (isMedical ? .medical : .accent),
            isDone: item.isDone,
            checkLabel: checkLabel(for: item, title: title),
            onOpen: { open(item) },
            onCheck: { check(item) }
        )
    }

    private func treatment(_ id: UUID?) -> Treatment? {
        (pet.treatments ?? []).first { $0.id == id }
    }

    private func routine(_ id: UUID?) -> RoutineReminder? {
        (pet.routines ?? []).first { $0.id == id }
    }

    private func snackLog(for item: ReminderItem) -> SnackLog? {
        (pet.snackLogs ?? [])
            .filter { $0.planItemID == item.sourceID && calendar.isDate($0.date, inSameDayAs: now) }
            .max { $0.date < $1.date }
    }

    private func activitiesToday(for routine: RoutineReminder) -> [ActivityLog] {
        (pet.activities ?? []).filter { log in
            log.kind == routine.kind
                && (routine.kind != .custom || log.customTitle == routine.customTitle)
                && calendar.isDate(log.date, inSameDayAs: now)
        }
    }

    private func detail(for item: ReminderItem) -> TodayItemDetail {
        switch item.kind {
        case .dose:
            guard let treatment = treatment(item.sourceID) else { return TodayItemDetail() }
            let logs = treatment.doses ?? []
            let log = logs.first { calendar.isDate($0.scheduledDate, equalTo: item.dueDate, toGranularity: .minute) }
                ?? logs.first { calendar.isDate($0.scheduledDate, inSameDayAs: item.dueDate) }
            return TodayItemDetail(frequency: treatment.frequency, completedAt: log?.givenAt)
        case .routine(let kind):
            guard let routine = routine(item.sourceID) else { return TodayItemDetail() }
            var dates = activitiesToday(for: routine).map(\.date)
            if kind == .weighIn {
                dates += (pet.weights ?? []).map(\.date).filter { calendar.isDate($0, inSameDayAs: now) }
            }
            return TodayItemDetail(frequency: routine.frequency, durationMinutes: routine.durationMinutes, completedAt: dates.max())
        case .snack:
            let log = snackLog(for: item)
            return TodayItemDetail(completedAt: log?.date, kcal: log?.kcal)
        case .vaccine, .symptomFollowUp, .dayDiary:
            return TodayItemDetail()
        }
    }

    private func checkLabel(for item: ReminderItem, title: String) -> String {
        switch item.kind {
        case .dose:
            item.isDone ? String(localized: "Edit the log for \(title)") : String(localized: "Log \(title)")
        case .routine:
            item.isDone ? String(localized: "Undo \(title)") : String(localized: "Mark \(title) done")
        case .snack:
            item.isDone ? String(localized: "Undo \(title)") : String(localized: "Log \(title)")
        case .vaccine:
            String(localized: "Open the vaccine plan")
        case .symptomFollowUp:
            String(localized: "Start the check-in")
        case .dayDiary:
            item.isDone ? String(localized: "Edit today’s note") : String(localized: "Add today’s note")
        }
    }

    private func openSnacks() {
        router.careSegment = .snacks
        router.selectedTab = .care
    }

    private func open(_ item: ReminderItem) {
        switch item.kind {
        case .dose:
            if let id = item.sourceID { router.open(.treatmentDetail(id), in: .care) }
        case .routine:
            if let id = item.sourceID { router.present(.reminderDetail(routine: id)) }
        case .snack:
            openSnacks()
        case .vaccine:
            router.open(.vaccinePlan, in: .care)
        case .symptomFollowUp:
            router.open(.symptomCheck, in: .health)
        case .dayDiary:
            router.present(.dayEntry)
        }
    }

    private func check(_ item: ReminderItem) {
        switch item.kind {
        case .dose:
            if let id = item.sourceID { router.present(.logDose(treatment: id, scheduled: item.dueDate)) }
        case .routine(let kind):
            guard let routine = routine(item.sourceID) else { return }
            if item.isDone {
                if activitiesToday(for: routine).isEmpty {
                    if kind == .weighIn { router.open(.weight, in: .health) }
                } else {
                    CareActions.undoDone(routine, for: pet, in: context, now: now, calendar: calendar)
                }
            } else if kind == .weighIn {
                router.present(.logWeight)
            } else {
                CareActions.markDone(routine, for: pet, in: context)
            }
        case .snack:
            checkSnack(item)
        case .vaccine:
            router.open(.vaccinePlan, in: .care)
        case .symptomFollowUp:
            router.open(.symptomCheck, in: .health)
        case .dayDiary:
            router.present(.dayEntry)
        }
    }

    private func checkSnack(_ item: ReminderItem) {
        if item.isDone {
            if let log = snackLog(for: item) {
                context.delete(log)
                CareActions.saved(context)
            }
            return
        }
        guard let plan = (pet.snackPlan ?? []).first(where: { $0.id == item.sourceID }) else { return }
        guard plan.approxKcal > 0 else {
            router.present(.addSnack(planItem: plan.id))
            return
        }
        let name = plan.snackName.isEmpty ? plan.title : plan.snackName
        let perPiece = (pet.snackItems ?? []).first { $0.name == name }?.kcalPerPiece ?? 0
        let pieces = perPiece > 0 ? plan.approxKcal / perPiece : 1
        CareActions.logSnack(name: name, pieces: pieces, kcal: plan.approxKcal, planItemID: plan.id, for: pet, in: context)
    }
}
