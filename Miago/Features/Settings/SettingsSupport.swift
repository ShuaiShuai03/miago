import SwiftUI
import UIKit

enum SettingsDebugOverride {
    static var notificationState: NotificationPermissionState? {
        #if DEBUG
        DebugLaunch.value("-MiagoNotificationStatus").flatMap(NotificationPermissionState.init(rawValue:))
        #else
        nil
        #endif
    }

    static func syncState(_ actual: SyncState) -> SyncState {
        #if DEBUG
        switch DebugLaunch.value("-MiagoSyncState") {
        case "on": .on
        case "paused": .paused("")
        case "off": .off
        default: actual
        }
        #else
        actual
        #endif
    }
}

enum SystemSettingsLink {
    static var app: URL? { URL(string: UIApplication.openSettingsURLString) }
    static var notifications: URL? { URL(string: UIApplication.openNotificationSettingsURLString) }
}

enum SettingsSignal {
    static let notificationSettingsChanged = Notification.Name("MiagoNotificationSettingsChanged")

    static func postNotificationSettingsChanged() {
        NotificationCenter.default.post(name: notificationSettingsChanged, object: nil)
    }
}

struct ICloudSyncRow: View {
    var showsStatus: Bool
    @Environment(AppSettings.self) private var settings
    @Environment(\.syncState) private var launchSyncState

    var body: some View {
        @Bindable var settings = settings
        ToggleRow(icon: "icloud.fill", title: Text("iCloud sync"), subtitle: subtitle, isOn: $settings.iCloudSyncEnabled)
            .accessibilityIdentifier("settings.icloudSync")
    }

    private var subtitle: Text {
        guard showsStatus else {
            return Text("Keeps your pets on your devices, in your private iCloud")
        }
        guard settings.iCloudSyncEnabled else {
            return Text("Off. Records stay on this iPhone.")
        }
        let state = SettingsDebugOverride.syncState(launchSyncState)
        if state == .off {
            return Text("Not syncing yet")
        }
        if let last = settings.lastSyncDate {
            return Text("Last synced \(last, format: .relative(presentation: .named))")
        }
        return state == .on ? Text("Waiting for the first sync") : Text("Paused")
    }
}

struct SyncRestartNote: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.syncState) private var launchSyncState

    var body: some View {
        let running = SettingsDebugOverride.syncState(launchSyncState) != .off
        if settings.iCloudSyncEnabled != running {
            WhyLine(text: settings.iCloudSyncEnabled
                ? String(localized: "iCloud sync turns on the next time Miago opens.")
                : String(localized: "iCloud sync turns off the next time Miago opens."))
                .padding(.horizontal, Space.s4)
                .accessibilityIdentifier("settings.icloudSync.note")
        }
    }
}
