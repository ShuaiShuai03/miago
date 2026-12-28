import MiagoKit
import SwiftData
import SwiftUI

enum AppTab: String, Hashable, CaseIterable, Sendable {
    case today
    case health
    case care
    case journey
}

struct RootView: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @State private var router = AppRouter()

    var body: some View {
        Group {
            if pets.isEmpty && !settings.hasOnboarded {
                WelcomeScreen()
            } else {
                tabs
            }
        }
        .environment(router)
        .sheet(item: sheetBinding) { route in
            SheetDestination(route: route)
                .environment(router)
        }
        .fullScreenCover(item: coverBinding) { route in
            SheetDestination(route: route)
                .environment(router)
        }
        .task {
            if !pets.isEmpty && !settings.hasOnboarded {
                settings.hasOnboarded = true
            }
            #if DEBUG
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

    private var sheetBinding: Binding<SheetRoute?> {
        Binding(get: { router.sheet }, set: { router.sheet = $0 })
    }

    private var coverBinding: Binding<SheetRoute?> {
        Binding(get: { router.cover }, set: { router.cover = $0 })
    }

    private var tabs: some View {
        @Bindable var router = router
        return TabView(selection: $router.selectedTab) {
            Tab("Today", systemImage: "house.fill", value: AppTab.today) {
                NavigationStack(path: $router.todayPath) {
                    TodayScreen().routeDestinations()
                }
            }
            Tab("Health", systemImage: "heart.text.square.fill", value: AppTab.health) {
                NavigationStack(path: $router.healthPath) {
                    HealthScreen().routeDestinations()
                }
            }
            Tab("Care", systemImage: "checklist", value: AppTab.care) {
                NavigationStack(path: $router.carePath) {
                    CareScreen().routeDestinations()
                }
            }
            Tab("Journey", systemImage: "pawprint.fill", value: AppTab.journey) {
                NavigationStack(path: $router.journeyPath) {
                    JourneyScreen().routeDestinations()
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
