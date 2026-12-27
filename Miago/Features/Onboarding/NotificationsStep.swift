import SwiftUI
import UserNotifications

struct NotificationsStep: View {
    let petName: String
    var saveFailed: Bool = false
    let onFinish: (_ asked: Bool) -> Void

    @Environment(\.scenePhase) private var scenePhase
    @Environment(\.openURL) private var openURL
    @State private var status: UNAuthorizationStatus = .notDetermined
    @State private var isRequesting = false

    var body: some View {
        OnboardingStepLayout {
            Image(systemName: "bell.badge.fill")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.mAccent)
                .frame(width: 72, height: 72)
                .background(.mAccentSubtle, in: Circle())
                .accessibilityHidden(true)
                .padding(.top, Space.s8)
            StepHeader(
                title: Text("Reminders that explain themselves"),
                message: Text("Each one says why it appeared, and you can edit, snooze or turn off any of them.")
            )
        } aside: {
            GuidanceCard {
                GuidanceRow(
                    icon: "cross.case.fill",
                    tone: .medical,
                    title: Text("Medicines, vaccines and deworming"),
                    detail: Text("Marked time-sensitive so they aren’t missed.")
                )
                GuidanceRow(
                    icon: "carrot.fill",
                    tone: .caution,
                    title: Text("Snack plan"),
                    detail: Text("Quiet. Never urgent.")
                )
                GuidanceRow(
                    icon: "figure.walk",
                    title: Text("Walks, grooming and play"),
                    detail: Text("Tuned to \(petName)’s age and what you log.")
                )
            }
            if status == .denied {
                BannerView(
                    "Reminders can’t alert you",
                    message: "Notifications are off for Miago, so a missed dose won’t be flagged. Tasks still appear on Today and in Care.",
                    tone: .caution,
                    icon: "bell.slash.fill"
                )
                .accessibilityIdentifier("onboarding.notificationsDenied")
            }
            if saveFailed {
                SaveFailedBanner()
            }
        } actions: {
            if status == .denied {
                Button {
                    if let url = AppSettingsLink.url { openURL(url) }
                } label: {
                    Label("Open Settings", systemImage: "gearshape.fill")
                }
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("onboarding.openNotificationSettings")
            } else {
                Button {
                    turnOn()
                } label: {
                    HStack(spacing: Space.s8) {
                        if isRequesting {
                            ProgressView().tint(.mOnAccent)
                        }
                        Label("Turn on reminders", systemImage: "bell.fill")
                    }
                }
                .buttonStyle(.miagoPrimary)
                .disabled(isRequesting)
                .accessibilityIdentifier("onboarding.turnOnReminders")
            }
            Button("Not now") {
                onFinish(false)
            }
            .buttonStyle(.miagoPlain)
            .disabled(isRequesting)
            .accessibilityIdentifier("onboarding.notNow")
        }
        .navigationBarTitleDisplayMode(.inline)
        .task {
            await refresh()
        }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await refresh() }
        }
    }

    private func refresh() async {
        if let forced = OnboardingDebug.notificationStatus {
            status = forced
            return
        }
        status = await UNUserNotificationCenter.current().notificationSettings().authorizationStatus
    }

    private func turnOn() {
        isRequesting = true
        Task {
            _ = try? await UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge])
            isRequesting = false
            onFinish(true)
        }
    }
}
