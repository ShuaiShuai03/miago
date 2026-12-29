import Foundation
import MiagoKit
import Observation
import SwiftUI

enum Route: Codable, Hashable, Sendable {
    case weight
    case bodyCondition
    case symptomCheck
    case symptomResult(UUID)
    case assessmentRun
    case assessmentResult(UUID)
    case findingDetail(assessment: UUID, finding: String)
    case records
    case vetSummary(reason: String)
    case healthLog
    case treatmentDetail(UUID)
    case vaccinePlan
    case foodsToAvoid
    case stageGuide(JourneyStepKind)
    case preparing
    case welcomeHome
    case memories
    case seniorCheckIn
    case comfortCare
    case sayingGoodbye
    case remembrance
    case petProfile
    case petFigure
    case inMemory
    case settings
    case settingsAI
    case settingsModel
    case askMiago
    case settingsReferences
    case settingsNotifications
    case settingsData
    case healthDisclaimer
    case licences
    case qualityOfLifeTools
    case petLossSupport
}

enum JourneyStepKind: String, Codable, Hashable, CaseIterable, Sendable {
    case preparing
    case welcomeHome
    case juvenile
    case adult
    case senior
    case comfortCare
    case remembrance
}

enum SheetRoute: Codable, Identifiable, Hashable, Sendable {
    case petSwitcher
    case quickLog
    case logWeight
    case logDose(treatment: UUID, scheduled: Date)
    case addTreatment(TreatmentKind?)
    case addSnack(planItem: UUID?)
    case reminderDetail(routine: UUID)
    case editRoutine(UUID?)
    case logActivity(RoutineKind?)
    case logNote
    case addMemory(isLetter: Bool)
    case makeFigure
    case dayEntry
    case addDocument
    case language
    case editProvider(UUID?)
    case providerConsent(UUID)
    case addPet(preparing: Bool)
    case identifyBreed(pet: UUID)

    var id: String { String(describing: self) }

    var presentsFullScreen: Bool {
        switch self {
        case .addPet, .identifyBreed: true
        default: false
        }
    }
}

@Observable
final class AppRouter {
    var selectedTab: AppTab = .today
    var askPath: [Route] = []
    var todayPath: [Route] = []
    var healthPath: [Route] = []
    var carePath: [Route] = []
    var journeyPath: [Route] = []
    var sheet: SheetRoute?
    var cover: SheetRoute?
    var careSegment: CareSegment = .medical
    @ObservationIgnored private var afterSheet: (() -> Void)?

    static var pendingRoute: Route?
    static var hasChosenLaunchTab = false

    init() {
        guard let route = Self.pendingRoute else { return }
        if route == .askMiago {
            selectedTab = .ask
        } else {
            todayPath = [route]
        }
    }

    var currentPath: [Route] {
        get {
            switch selectedTab {
            case .ask: askPath
            case .today: todayPath
            case .health: healthPath
            case .care: carePath
            case .journey: journeyPath
            }
        }
        set {
            switch selectedTab {
            case .ask: askPath = newValue
            case .today: todayPath = newValue
            case .health: healthPath = newValue
            case .care: carePath = newValue
            case .journey: journeyPath = newValue
            }
        }
    }

    func showAsk() {
        sheet = nil
        askPath.removeAll()
        selectedTab = .ask
    }

    nonisolated deinit {}

    func push(_ route: Route) {
        if route == .askMiago {
            showAsk()
        } else {
            currentPath.append(route)
        }
    }

    func replaceTop(with route: Route) {
        currentPath = Array(currentPath.dropLast()) + [route]
    }

    func open(_ route: Route, in tab: AppTab) {
        sheet = nil
        selectedTab = tab
        push(route)
    }

    func present(_ route: SheetRoute) {
        if route.presentsFullScreen {
            sheet = nil
            cover = route
        } else {
            sheet = route
        }
    }

    func replaceSheet(with route: SheetRoute) {
        sheet = nil
        Task { @MainActor in
            try? await Task.sleep(for: .milliseconds(350))
            present(route)
        }
    }

    func closeSheet(then action: @escaping () -> Void) {
        afterSheet = action
        sheet = nil
    }

    func sheetDidClose() {
        let action = afterSheet
        afterSheet = nil
        action?()
    }

    func popToRoot() {
        currentPath.removeAll()
    }

    func resetAll() {
        askPath.removeAll()
        todayPath.removeAll()
        healthPath.removeAll()
        carePath.removeAll()
        journeyPath.removeAll()
        sheet = nil
        cover = nil
        selectedTab = .today
    }
}

enum CareSegment: String, CaseIterable, Hashable, Sendable {
    case medical
    case snacks
    case routine
}
