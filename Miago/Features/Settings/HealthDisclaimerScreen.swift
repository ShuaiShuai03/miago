import MiagoKit
import SwiftData
import SwiftUI

struct HealthDisclaimerScreen: View {
    @Environment(AppRouter.self) private var router

    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            VStack(alignment: .leading, spacing: Space.s8) {
                Text("Guidance, not a diagnosis")
                    .font(.mTitle1)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Miago helps you notice changes and keep up with everyday care. It does not replace your vet.")
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }

            InfoCard(
                icon: "book.closed.fill",
                title: Text("Based on published guidelines"),
                message: Text("Health checks, schedules and ranges come from published veterinary guidelines. Each result names its source.")
            )
            InfoCard(
                icon: "stethoscope",
                title: Text("It can't examine your pet"),
                message: Text("Miago can't see, touch or test your pet. What it shows is general guidance and is never a diagnosis.")
            )
            InfoCard(
                icon: "pills.fill",
                title: Text("No medicines or doses"),
                message: Text("Miago does not recommend medicines or doses. It only reminds you about treatments your vet has prescribed or advised.")
            )
            InfoCard(
                icon: "list.clipboard.fill",
                title: Text("Only what you log"),
                message: Text("Results reflect only what has been logged in Miago. Anything that isn't logged can't be taken into account.")
            )

            BannerView(
                "When in doubt, contact a vet",
                message: "If you are worried, or you see any sign that looks urgent, contact your vet or an emergency clinic straight away. Don't wait for Miago.",
                tone: .caution,
                icon: "exclamationmark.triangle.fill"
            )

            RowGroup {
                Button {
                    router.push(.settingsReferences)
                } label: {
                    DetailRow(icon: "book.closed.fill", title: Text("References"), subtitle: Text("The sources behind every result"))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("healthDisclaimer.references")
            }
        }
        .navigationTitle("Health disclaimer")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }
}
