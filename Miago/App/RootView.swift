import MiagoKit
import SwiftData
import SwiftUI

enum AppTab: String, Hashable, CaseIterable, Sendable {
    case ask
    case today
    case health
    case care
    case journey

    static func atLaunch(hasOnboarded: Bool, isModelReady: Bool) -> AppTab {
        hasOnboarded && isModelReady ? .ask : .today
    }
}

struct RootView: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(ModelService.self) private var model
    @Environment(\.modelContext) private var context
    @State private var router = AppRouter()
    @Namespace private var dockNamespace

    private var themePhoto: Data? {
        CurrentPet.resolve(pets, settings: settings)?.photo
    }

    var body: some View {
        Group {
            if pets.isEmpty && !settings.hasOnboarded {
                WelcomeScreen()
            } else {
                tabs
            }
        }
        .environment(router)
        .environment(\.dockNamespace, dockNamespace)
        .sheet(item: sheetBinding, onDismiss: sheetDidClose) { route in
            SheetDestination(route: route)
                .miagoDockZoom(route, in: dockNamespace)
                .environment(router)
        }
        .fullScreenCover(item: coverBinding) { route in
            SheetDestination(route: route)
                .environment(router)
        }
        .tint(.mAccent)
        .onAppear(perform: chooseLaunchTab)
        .onChange(of: themePhoto, initial: true) { _, photo in
            PetTheme.shared.use(photo: photo)
        }
        .task {
            if !pets.isEmpty && !settings.hasOnboarded {
                settings.hasOnboarded = true
            }
            #if DEBUG
            await DebugLaunch.makeFigures(pets: pets, context: context)
            DebugLaunch.apply(router: router, settings: settings, pets: pets)
            #endif
        }
        .onChange(of: pets.map(\.id)) { _, ids in
            if let selected = settings.selectedPetID, !ids.contains(selected) {
                settings.selectedPetID = nil
            }
            if ids.isEmpty {
                router.resetAll()
            } else if !settings.hasOnboarded {
                settings.hasOnboarded = true
            }
        }
    }

    private func chooseLaunchTab() {
        guard !AppRouter.hasChosenLaunchTab else { return }
        AppRouter.hasChosenLaunchTab = true
        #if DEBUG
        if DebugLaunch.keepsTodayAtLaunch { return }
        #endif
        router.selectedTab = .atLaunch(hasOnboarded: settings.hasOnboarded || !pets.isEmpty, isModelReady: model.isReady)
    }

    private func sheetDidClose() {
        if router.sheet == nil { DockZoom.shared.source = nil }
        router.sheetDidClose()
    }

    private var sheetBinding: Binding<SheetRoute?> {
        Binding(get: { router.sheet }, set: { router.sheet = $0 })
    }

    private var coverBinding: Binding<SheetRoute?> {
        Binding(get: { router.cover }, set: { router.cover = $0 })
    }

    private var tabs: some View {
        @Bindable var router = router
        return TabView(selection: $router.selectedTab) {
            Tab("Ask Miago", systemImage: "sparkles", value: AppTab.ask) {
                NavigationStack(path: $router.askPath) {
                    AskMiagoScreen()
                        .miagoDockToolbar(.ask)
                        .routeDestinations()
                }
            }
            Tab("Today", systemImage: "house.fill", value: AppTab.today) {
                NavigationStack(path: $router.todayPath) {
                    TodayScreen()
                        .miagoDockToolbar(.today)
                        .routeDestinations()
                }
            }
            Tab("Health", systemImage: "heart.text.square.fill", value: AppTab.health) {
                NavigationStack(path: $router.healthPath) {
                    HealthScreen()
                        .miagoDockToolbar(.health)
                        .routeDestinations()
                }
            }
            Tab("Care", systemImage: "checklist", value: AppTab.care) {
                NavigationStack(path: $router.carePath) {
                    CareScreen()
                        .miagoDockToolbar(.care)
                        .routeDestinations()
                }
            }
            Tab("Journey", systemImage: "pawprint.fill", value: AppTab.journey) {
                NavigationStack(path: $router.journeyPath) {
                    JourneyScreen()
                        .miagoDockToolbar(.journey)
                        .routeDestinations()
                }
            }
        }
    }
}

extension View {
    func routeDestinations() -> some View {
        navigationDestination(for: Route.self) { route in
            RouteDestination(route: route)
        }
    }
}

struct RouteDestination: View {
    let route: Route

    var body: some View {
        switch route {
        case .weight: WeightScreen()
        case .bodyCondition: BodyConditionScreen()
        case .symptomCheck: SymptomCheckScreen()
        case .symptomResult(let id): SymptomResultScreen(recordID: id)
        case .assessmentRun: AssessmentRunScreen()
        case .assessmentResult(let id): AssessmentResultScreen(recordID: id)
        case .findingDetail(let assessment, let finding): FindingDetailScreen(recordID: assessment, findingID: finding)
        case .records: RecordsScreen()
        case .vetSummary(let reason): VetSummaryScreen(reason: reason)
        case .healthLog: HealthLogScreen()
        case .treatmentDetail(let id): TreatmentDetailScreen(treatmentID: id)
        case .vaccinePlan: VaccinePlanScreen()
        case .foodsToAvoid: FoodsToAvoidScreen()
        case .stageGuide(let step): StageGuideScreen(step: step)
        case .preparing: PreparingScreen()
        case .welcomeHome: WelcomeHomeScreen()
        case .memories: MemoriesScreen()
        case .seniorCheckIn: SeniorCheckInScreen()
        case .comfortCare: ComfortCareScreen()
        case .sayingGoodbye: SayingGoodbyeScreen()
        case .remembrance: RemembranceScreen()
        case .petProfile: PetProfileScreen()
        case .petFigure: PetFigureScreen()
        case .inMemory: InMemoryScreen()
        case .settings: SettingsScreen()
        case .settingsAI: SettingsAIScreen()
        case .settingsModel: SettingsModelScreen()
        case .askMiago: AskMiagoScreen()
        case .settingsReferences: SettingsReferencesScreen()
        case .settingsNotifications: SettingsNotificationsScreen()
        case .settingsData: SettingsDataScreen()
        case .healthDisclaimer: HealthDisclaimerScreen()
        case .licences: LicencesScreen()
        case .qualityOfLifeTools: QualityOfLifeToolsScreen()
        case .petLossSupport: PetLossSupportScreen()
        }
    }
}

struct SheetDestination: View {
    let route: SheetRoute

    var body: some View {
        switch route {
        case .petSwitcher: PetSwitcherSheet().miagoSheet(detents: [.medium, .large])
        case .quickLog: QuickLogSheet().miagoSheet(detents: [.medium, .large])
        case .logWeight: LogWeightSheet().miagoSheet(detents: [.medium, .large])
        case .logDose(let treatment, let scheduled): LogDoseSheet(treatmentID: treatment, scheduled: scheduled).miagoSheet()
        case .addTreatment(let kind): AddTreatmentSheet(kind: kind).miagoSheet()
        case .addSnack(let planItem): AddSnackSheet(planItemID: planItem).miagoSheet()
        case .reminderDetail(let routine): ReminderDetailSheet(routineID: routine).miagoSheet()
        case .editRoutine(let id): EditRoutineSheet(routineID: id).miagoSheet()
        case .logActivity(let kind): LogActivitySheet(kind: kind).miagoSheet(detents: [.medium, .large])
        case .logNote: LogNoteSheet().miagoSheet(detents: [.medium, .large])
        case .addMemory(let isLetter): AddMemorySheet(isLetter: isLetter).miagoSheet()
        case .makeFigure: MakeFigureSheet().miagoSheet()
        case .dayEntry: DayEntrySheet().miagoSheet()
        case .addDocument: AddDocumentSheet().miagoSheet(detents: [.medium, .large])
        case .language: LanguageSheet().miagoSheet(detents: [.medium])
        case .editProvider(let id): ProviderSheet(providerID: id).miagoSheet()
        case .providerConsent(let id): ProviderConsentSheet(providerID: id).miagoSheet()
        case .addPet(let preparing): AddPetFlow(preparing: preparing)
        case .identifyBreed(let pet): IdentifyBreedFlow(petID: pet)
        }
    }
}
