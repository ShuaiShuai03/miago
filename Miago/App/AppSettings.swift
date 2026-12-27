import Foundation
import Observation
import SwiftUI

nonisolated enum WeightUnit: String, CaseIterable, Sendable {
    case kilograms
    case pounds
}

enum AppearanceChoice: String, CaseIterable, Sendable {
    case system
    case light
    case dark

    var colorScheme: ColorScheme? {
        switch self {
        case .system: nil
        case .light: .light
        case .dark: .dark
        }
    }
}

@Observable
final class AppSettings {
    private let defaults: UserDefaults

    var selectedPetID: UUID? { didSet { defaults.set(selectedPetID?.uuidString, forKey: Keys.selectedPetID) } }
    var weightUnit: WeightUnit { didSet { defaults.set(weightUnit.rawValue, forKey: Keys.weightUnit) } }
    var appearance: AppearanceChoice { didSet { defaults.set(appearance.rawValue, forKey: Keys.appearance) } }
    var iCloudSyncEnabled: Bool { didSet { defaults.set(iCloudSyncEnabled, forKey: Keys.iCloudSync) } }
    var notificationsAsked: Bool { didSet { defaults.set(notificationsAsked, forKey: Keys.notificationsAsked) } }
    var medicalNotifications: Bool { didSet { defaults.set(medicalNotifications, forKey: Keys.medical) } }
    var medicalTimeSensitive: Bool { didSet { defaults.set(medicalTimeSensitive, forKey: Keys.timeSensitive) } }
    var medicalRepeatIfNotLogged: Bool { didSet { defaults.set(medicalRepeatIfNotLogged, forKey: Keys.repeatMedical) } }
    var snackNotifications: Bool { didSet { defaults.set(snackNotifications, forKey: Keys.snack) } }
    var routineNotifications: Bool { didSet { defaults.set(routineNotifications, forKey: Keys.routine) } }
    var checkInNotifications: Bool { didSet { defaults.set(checkInNotifications, forKey: Keys.checkIn) } }
    var quietHoursEnabled: Bool { didSet { defaults.set(quietHoursEnabled, forKey: Keys.quietEnabled) } }
    var quietStartMinute: Int { didSet { defaults.set(quietStartMinute, forKey: Keys.quietStart) } }
    var quietEndMinute: Int { didSet { defaults.set(quietEndMinute, forKey: Keys.quietEnd) } }
    var notificationsSayWhy: Bool { didSet { defaults.set(notificationsSayWhy, forKey: Keys.sayWhy) } }
    var language: AppLanguage {
        didSet {
            LanguageSwitch.persist(language, in: defaults)
            LanguageSwitch.apply(language)
        }
    }
    var hasOnboarded: Bool { didSet { defaults.set(hasOnboarded, forKey: Keys.hasOnboarded) } }
    var lastSyncDate: Date? { didSet { defaults.set(lastSyncDate, forKey: Keys.lastSync) } }

    init(defaults: UserDefaults = .standard) {
        self.defaults = defaults
        defaults.register(defaults: [
            Keys.medical: true, Keys.timeSensitive: true, Keys.repeatMedical: true, Keys.snack: true,
            Keys.routine: true, Keys.checkIn: true, Keys.quietEnabled: true, Keys.quietStart: 22 * 60,
            Keys.quietEnd: 7 * 60, Keys.sayWhy: true
        ])
        selectedPetID = defaults.string(forKey: Keys.selectedPetID).flatMap(UUID.init(uuidString:))
        weightUnit = WeightUnit(rawValue: defaults.string(forKey: Keys.weightUnit) ?? "") ?? .kilograms
        appearance = AppearanceChoice(rawValue: defaults.string(forKey: Keys.appearance) ?? "") ?? .system
        iCloudSyncEnabled = defaults.bool(forKey: Keys.iCloudSync)
        notificationsAsked = defaults.bool(forKey: Keys.notificationsAsked)
        medicalNotifications = defaults.bool(forKey: Keys.medical)
        medicalTimeSensitive = defaults.bool(forKey: Keys.timeSensitive)
        medicalRepeatIfNotLogged = defaults.bool(forKey: Keys.repeatMedical)
        snackNotifications = defaults.bool(forKey: Keys.snack)
        routineNotifications = defaults.bool(forKey: Keys.routine)
        checkInNotifications = defaults.bool(forKey: Keys.checkIn)
        quietHoursEnabled = defaults.bool(forKey: Keys.quietEnabled)
        quietStartMinute = defaults.integer(forKey: Keys.quietStart)
        quietEndMinute = defaults.integer(forKey: Keys.quietEnd)
        notificationsSayWhy = defaults.bool(forKey: Keys.sayWhy)
        language = LanguageSwitch.stored(in: defaults)
        hasOnboarded = defaults.bool(forKey: Keys.hasOnboarded)
        lastSyncDate = defaults.object(forKey: Keys.lastSync) as? Date
    }

    private enum Keys {
        static let selectedPetID = "selectedPetID"
        static let weightUnit = "weightUnit"
        static let appearance = "appearance"
        static let iCloudSync = "iCloudSyncEnabled"
        static let notificationsAsked = "notificationsAsked"
        static let medical = "notify.medical"
        static let timeSensitive = "notify.medical.timeSensitive"
        static let repeatMedical = "notify.medical.repeat"
        static let snack = "notify.snack"
        static let routine = "notify.routine"
        static let checkIn = "notify.checkIn"
        static let quietEnabled = "quiet.enabled"
        static let quietStart = "quiet.start"
        static let quietEnd = "quiet.end"
        static let sayWhy = "notify.sayWhy"
        static let hasOnboarded = "hasOnboarded"
        static let lastSync = "sync.last"
    }
}
