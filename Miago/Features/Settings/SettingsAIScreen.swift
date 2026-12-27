import MiagoKit
import SwiftData
import SwiftUI

struct SettingsAIScreen: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            VStack(alignment: .leading, spacing: Space.s8) {
                Text("What Miago does, and where")
                    .font(.mTitle1)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Everything below runs on your iPhone. There is no account and nothing is sold or used for ads.")
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }

            InfoCard(
                icon: "camera.viewfinder",
                title: Text("Breed suggestions"),
                message: Text("An on-device model compares the photo with known breeds and shows its closest matches with a worded confidence. It is often wrong for mixed breeds."),
                chip: onDevice
            )
            InfoCard(
                icon: "heart.text.square.fill",
                title: Text("Health check"),
                message: Text("Rules written from published veterinary guidelines compare your log with normal ranges. It is not a chatbot and doesn't guess."),
                chip: onDevice
            )
            InfoCard(
                icon: "bell.badge.fill",
                title: Text("Smart reminders"),
                message: Text("Timing comes from your pet's profile and what you log, and every reminder says why."),
                chip: onDevice
            )

            BannerView(
                "What Miago can't do",
                message: "It can't examine your pet, diagnose illness or recommend medicines. When in doubt, see a vet.",
                tone: .caution,
                icon: "exclamationmark.triangle.fill"
            )

            RowGroup {
                ICloudSyncRow(showsStatus: false)
                Button {
                    router.push(.settingsData)
                } label: {
                    DetailRow(icon: "square.and.arrow.up.fill", title: Text("Data and export"))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings.ai.data")
            }
            SyncRestartNote()
        }
        .navigationTitle("AI and privacy")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }

    private var onDevice: Chip {
        Chip("On this iPhone", tone: .ok, icon: "iphone")
    }
}
