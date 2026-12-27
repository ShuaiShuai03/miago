import Foundation
import MiagoKit
import SwiftData
import UserNotifications

nonisolated enum NotificationLevel: String, Sendable {
    case timeSensitive
    case active
    case passive
}

nonisolated struct NotificationDraft: Identifiable, Hashable, Sendable {
    let id: String
    let petID: UUID
    let title: String
    let body: String
    let fireDate: Date
    let category: ReminderCategory
    let level: NotificationLevel
    let isFollowUp: Bool
}

enum NotificationPlanner {
    static let pendingLimit = 64

    static func preferences(from settings: AppSettings) -> NotificationPreferences {
        NotificationPreferences(
            medicalEnabled: settings.medicalNotifications,
            snackEnabled: settings.snackNotifications,
            routineEnabled: settings.routineNotifications,
            checkInEnabled: settings.checkInNotifications,
            quietHoursEnabled: settings.quietHoursEnabled,
            quietStartMinute: settings.quietStartMinute,
            quietEndMinute: settings.quietEndMinute,
            timeSensitiveEnabled: settings.medicalTimeSensitive,
            followUpRepeatEnabled: settings.medicalRepeatIfNotLogged
        )
    }

    static func drafts(pets: [Pet], settings: AppSettings, now: Date = .now, calendar: Calendar = .current) -> [NotificationDraft] {
        let preferences = preferences(from: settings)
        var drafts: [NotificationDraft] = []
        for pet in pets where pet.receivesReminders {
            let planned = ReminderEngine.notifications(input: pet.reminderInput(), settings: preferences, now: now, calendar: calendar)
            for notification in planned {
                drafts.append(draft(notification, pet: pet, settings: settings))
            }
        }
        let ordered = drafts.sorted { first, second in
            if first.fireDate != second.fireDate { return first.fireDate < second.fireDate }
            if (first.category == .medical) != (second.category == .medical) { return first.category == .medical }
            return first.id < second.id
        }
        return Array(ordered.prefix(pendingLimit))
    }

    static func draft(_ notification: PlannedNotification, pet: Pet, settings: AppSettings) -> NotificationDraft {
        let subject = ReminderText.title(kind: notification.kind, sourceID: notification.sourceID, pet: pet)
        let title: String
        switch notification.kind {
        case .symptomFollowUp, .dayDiary:
            title = subject
        default:
            title = notification.isFollowUp
                ? String(localized: "\(pet.name): \(subject) not logged yet")
                : String(localized: "\(pet.name): \(subject)")
        }
        let body = settings.notificationsSayWhy
            ? ReminderText.why(notification.reason, pet: pet)
            : String(localized: "Open Miago to log it or change the reminder.")
        let level: NotificationLevel
        switch notification.category {
        case .medical: level = notification.isTimeSensitive ? .timeSensitive : .active
        case .snack: level = .passive
        case .routine, .checkIn: level = .active
        }
        return NotificationDraft(
            id: "miago.\(pet.id.uuidString).\(notification.id)",
            petID: pet.id,
            title: title,
            body: body,
            fireDate: notification.fireDate,
            category: notification.category,
            level: level,
            isFollowUp: notification.isFollowUp
        )
    }
}

@Observable
final class NotificationScheduler {
    static let shared = NotificationScheduler()

    private(set) var authorization: UNAuthorizationStatus = .notDetermined
    private(set) var lastScheduledCount = 0
    private var container: ModelContainer?
    private var settings: AppSettings?
    private var isEnabled = true
    private var observers: [NSObjectProtocol] = []
    private var pending: Task<Void, Never>?

    func configure(container: ModelContainer, settings: AppSettings, isEnabled: Bool) {
        self.container = container
        self.settings = settings
        self.isEnabled = isEnabled
        observers.forEach(NotificationCenter.default.removeObserver)
        observers = [Notification.Name.miagoCareDataChanged, .miagoNotificationSettingsChanged].map { name in
            NotificationCenter.default.addObserver(forName: name, object: nil, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.scheduleSoon() }
            }
        }
        scheduleSoon()
    }

    func scheduleSoon() {
        pending?.cancel()
        pending = Task { @MainActor [weak self] in
            try? await Task.sleep(for: .milliseconds(400))
            guard !Task.isCancelled else { return }
            await self?.reschedule()
        }
    }

    @discardableResult
    func refreshAuthorization() async -> UNAuthorizationStatus {
        let status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
        authorization = status
        return status
    }

    @discardableResult
    func requestAuthorization() async -> Bool {
        let granted = (try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])) ?? false
        settings?.notificationsAsked = true
        await refreshAuthorization()
        await reschedule()
        return granted
    }

    func reschedule(now: Date = .now) async {
        guard let container, let settings else { return }
        let status = await refreshAuthorization()
        let center = UNUserNotificationCenter.current()
        let existing = await center.pendingNotificationRequests().map(\.identifier).filter { $0.hasPrefix("miago.") }
        center.removePendingNotificationRequests(withIdentifiers: existing)
        guard isEnabled, status == .authorized || status == .provisional || status == .ephemeral else {
            lastScheduledCount = 0
            return
        }
        let pets = (try? container.mainContext.fetch(FetchDescriptor<Pet>())) ?? []
        let drafts = NotificationPlanner.drafts(pets: pets, settings: settings, now: now)
        for draft in drafts where draft.fireDate > now {
            let content = UNMutableNotificationContent()
            content.title = draft.title
            content.body = draft.body
            content.threadIdentifier = draft.petID.uuidString
            content.userInfo = ["petID": draft.petID.uuidString, "category": draft.category.rawValue]
            switch draft.level {
            case .timeSensitive:
                content.interruptionLevel = .timeSensitive
                content.sound = .default
            case .active:
                content.interruptionLevel = .active
                content.sound = .default
            case .passive:
                content.interruptionLevel = .passive
            }
            let components = Calendar.current.dateComponents([.year, .month, .day, .hour, .minute, .second], from: draft.fireDate)
            let trigger = UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
            try? await center.add(UNNotificationRequest(identifier: draft.id, content: content, trigger: trigger))
        }
        lastScheduledCount = drafts.count
    }
}
