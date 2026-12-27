import MiagoKit
import SwiftData
import SwiftUI

struct SettingsNotificationsScreen: View {
    @Environment(AppSettings.self) private var settings
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var permission = NotificationPermission()
    @State private var showsQuietHours = false

    var body: some View {
        @Bindable var settings = settings
        ScreenScroll(spacing: Space.s16) {
            permissionBanner

            section("Medical") {
                ToggleRow(icon: "cross.case.fill", title: Text("Medicines, vaccines and deworming"), isOn: $settings.medicalNotifications)
                    .accessibilityIdentifier("settings.notifications.medical")
                ToggleRow(
                    icon: "bell.badge.fill",
                    title: Text("Time-sensitive"),
                    subtitle: Text("Can break through Focus and quiet hours"),
                    isOn: $settings.medicalTimeSensitive
                )
                .disabled(!settings.medicalNotifications)
                .accessibilityIdentifier("settings.notifications.timeSensitive")
                ToggleRow(
                    icon: "repeat",
                    title: Text("Repeat if not logged"),
                    subtitle: Text("Once more after 30 minutes"),
                    isOn: $settings.medicalRepeatIfNotLogged
                )
                .disabled(!settings.medicalNotifications)
                .accessibilityIdentifier("settings.notifications.repeat")
            }

            section("Snacks") {
                ToggleRow(
                    icon: "carrot.fill",
                    title: Text("Snack plan"),
                    subtitle: Text("Quiet. Never time-sensitive."),
                    isOn: $settings.snackNotifications
                )
                .accessibilityIdentifier("settings.notifications.snacks")
            }

            section("Routine care") {
                ToggleRow(icon: "figure.walk", title: Text("Walks, grooming and play"), isOn: $settings.routineNotifications)
                    .accessibilityIdentifier("settings.notifications.routine")
                ToggleRow(
                    icon: "heart.text.square.fill",
                    title: Text("Health check-ins"),
                    subtitle: Text("Weigh-ins and monthly checks"),
                    isOn: $settings.checkInNotifications
                )
                .accessibilityIdentifier("settings.notifications.checkIns")
            }

            section("Timing") {
                Button {
                    showsQuietHours = true
                } label: {
                    DetailRow(icon: "moon.fill", title: Text("Quiet hours"), value: quietHoursValue)
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings.notifications.quietHours")
                ToggleRow(icon: "info.circle.fill", title: Text("Say why in the notification"), isOn: $settings.notificationsSayWhy)
                    .accessibilityIdentifier("settings.notifications.sayWhy")
            }

            Button("Open iOS notification settings") {
                if let url = SystemSettingsLink.notifications { openURL(url) }
            }
            .buttonStyle(.miagoPlain)
            .accessibilityIdentifier("settings.notifications.openSystem")
        }
        .navigationTitle("Notifications")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .sheet(isPresented: $showsQuietHours) {
            QuietHoursSheet().miagoSheet(detents: [.medium, .large])
        }
        .task { await permission.refresh() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await permission.refresh() }
        }
        .onChange(of: snapshot) { SettingsSignal.postNotificationSettingsChanged() }
        .onChange(of: permission.state) { old, _ in
            if old != .unknown { SettingsSignal.postNotificationSettingsChanged() }
        }
    }

    private var snapshot: [Int] {
        [
            settings.medicalNotifications, settings.medicalTimeSensitive, settings.medicalRepeatIfNotLogged,
            settings.snackNotifications, settings.routineNotifications, settings.checkInNotifications,
            settings.quietHoursEnabled, settings.notificationsSayWhy
        ].map { $0 ? 1 : 0 } + [settings.quietStartMinute, settings.quietEndMinute]
    }

    @ViewBuilder private var permissionBanner: some View {
        switch permission.state {
        case .notAsked:
            Banner.View(
                tone: .caution,
                icon: "bell.slash.fill",
                title: "Reminders can't alert you yet",
                message: "Notifications aren't turned on, so a missed dose won't be flagged. Tasks still appear on Today and in Care."
            ) {
                Button("Turn on notifications") {
                    Task { await permission.request(settings: settings) }
                }
                .buttonStyle(BannerActionButtonStyle())
            }
            .accessibilityIdentifier("settings.notifications.banner")
        case .denied:
            Banner.View(
                tone: .caution,
                icon: "bell.slash.fill",
                title: "Reminders can't alert you",
                message: "Notifications are off, so a missed dose won't be flagged. Tasks still appear on Today and in Care."
            ) {
                Button("Turn on in Settings") {
                    if let url = SystemSettingsLink.notifications { openURL(url) }
                }
                .buttonStyle(BannerActionButtonStyle())
            }
            .accessibilityIdentifier("settings.notifications.banner")
        case .unknown, .allowed:
            EmptyView()
        }
    }

    private var quietHoursValue: Text {
        guard settings.quietHoursEnabled else { return Text("Off") }
        return Text("\(QuietHoursText.hour(settings.quietStartMinute)) to \(QuietHoursText.hour(settings.quietEndMinute))")
    }

    private func section<Rows: View>(_ title: LocalizedStringKey, @ViewBuilder rows: @escaping () -> Rows) -> some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            GroupLabel(title)
            RowGroup(content: rows)
        }
    }
}

enum QuietHoursText {
    static func hour(_ minuteOfDay: Int) -> String {
        let date = Fmt.date(on: .now, minuteOfDay: minuteOfDay)
        let hourOnly = date.formatted(Date.FormatStyle().hour().locale(LanguageSwitch.locale))
        if minuteOfDay % 60 == 0, hourOnly.contains(where: \.isLetter) {
            return hourOnly.lowercased()
        }
        return date.formatted(Date.FormatStyle().hour().minute().locale(LanguageSwitch.locale)).lowercased()
    }
}

private struct QuietHoursSheet: View {
    @Environment(AppSettings.self) private var settings

    var body: some View {
        @Bindable var settings = settings
        SheetScaffold(title: "Quiet hours") {
            RowGroup {
                ToggleRow(
                    icon: "moon.fill",
                    title: Text("Quiet hours"),
                    subtitle: Text("Snack and routine reminders stay silent during these hours."),
                    isOn: $settings.quietHoursEnabled
                )
                .accessibilityIdentifier("settings.quietHours.enabled")
                if settings.quietHoursEnabled {
                    timeRow(Text("From"), minute: $settings.quietStartMinute)
                        .accessibilityIdentifier("settings.quietHours.start")
                    timeRow(Text("Until"), minute: $settings.quietEndMinute)
                        .accessibilityIdentifier("settings.quietHours.end")
                }
            }
            BannerView(
                "Medical reminders still come through",
                message: "Medicine, vaccine and deworming reminders marked time-sensitive are delivered during quiet hours.",
                tone: .medical,
                icon: "cross.case.fill"
            )
        }
    }

    private func timeRow(_ title: Text, minute: Binding<Int>) -> some View {
        let date = Binding<Date>(
            get: { Fmt.date(on: .now, minuteOfDay: minute.wrappedValue) },
            set: { minute.wrappedValue = Fmt.minuteOfDay($0) }
        )
        return ViewThatFits(in: .horizontal) {
            HStack(spacing: Space.s12) {
                title.font(.mBody).foregroundStyle(.mTextPrimary)
                Spacer(minLength: Space.s8)
                DatePicker(selection: date, displayedComponents: .hourAndMinute) { title }
                    .labelsHidden()
            }
            VStack(alignment: .leading, spacing: Space.s8) {
                title.font(.mBody).foregroundStyle(.mTextPrimary)
                DatePicker(selection: date, displayedComponents: .hourAndMinute) { title }
                    .labelsHidden()
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .padding(.vertical, Space.s8)
        .padding(.horizontal, Space.s16)
        .frame(minHeight: 56)
    }
}
