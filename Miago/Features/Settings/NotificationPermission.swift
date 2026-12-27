import Observation
import UserNotifications

enum NotificationPermissionState: String, Sendable {
    case unknown
    case notAsked
    case denied
    case allowed
}

@Observable
final class NotificationPermission {
    private(set) var state: NotificationPermissionState = .unknown

    func refresh() async {
        if let override = SettingsDebugOverride.notificationState {
            state = override
            return
        }
        switch await Self.authorizationStatus() {
        case .notDetermined: state = .notAsked
        case .denied: state = .denied
        default: state = .allowed
        }
    }

    func request(settings: AppSettings) async {
        _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
        settings.notificationsAsked = true
        await refresh()
    }

    private nonisolated static func authorizationStatus() async -> UNAuthorizationStatus {
        await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }
}
