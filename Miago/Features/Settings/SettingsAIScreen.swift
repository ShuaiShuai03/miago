import MiagoKit
import SwiftData
import SwiftUI

struct SettingsAIScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model

    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            VStack(alignment: .leading, spacing: Space.s8) {
                Text("What Miago does, and where")
                    .font(.mTitle1)
                    .foregroundStyle(.mTextPrimary)
                    .accessibilityAddTraits(.isHeader)
                Text("Breed suggestions, health checks and reminders run on your iPhone. Wording, answers and drafts come from the AI model you choose. There is no Miago account and nothing is sold or used for ads.")
                    .font(.mBody)
                    .foregroundStyle(.mTextSecondary)
            }

            ScreenSection("AI model") {
                RowGroup {
                    Button {
                        router.push(.settingsModel)
                    } label: {
                        DetailRow(icon: "sparkles", title: Text("Model"), subtitle: Text(ModelStatusText.summary(model)), value: Text(verbatim: model.modelName))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.ai.model")
                }
                InfoCard(
                    icon: "wand.and.stars",
                    title: Text("Plain words, answers and drafts"),
                    message: Text("The model rewrites results in everyday language, answers your questions from your pet’s record and drafts notes for you to edit. It never decides a health result."),
                    chip: Chip("\(model.modelName)", tone: .accent, icon: "sparkles")
                )
            }

            ScreenSection("Always on this iPhone") {
                InfoCard(
                    icon: "camera.viewfinder",
                    title: Text("Breed suggestions"),
                    message: Text("An on-device model compares the photo with known breeds and shows its closest matches with a worded confidence. It is often wrong for mixed breeds. You can ask the AI model for a second opinion."),
                    chip: onDevice
                )
                InfoCard(
                    icon: "heart.text.square.fill",
                    title: Text("Health check"),
                    message: Text("Rules written from published veterinary guidelines compare your log with normal ranges. The rules decide every finding; the AI model only explains them."),
                    chip: onDevice
                )
                InfoCard(
                    icon: "bell.badge.fill",
                    title: Text("Smart reminders"),
                    message: Text("Timing comes from your pet's profile and what you log, and every reminder says why."),
                    chip: onDevice
                )
            }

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

enum ModelStatusText {
    static func siri(_ status: SiriAIStatus) -> String {
        switch status {
        case .available: String(localized: "Apple’s model. The default.")
        case .deviceNotEligible: String(localized: "Not available on this iPhone")
        case .turnedOff: String(localized: "Apple Intelligence is turned off in Settings")
        case .preparing: String(localized: "Still getting ready on this iPhone")
        case .languageNotSupported: String(localized: "Doesn’t support this language yet")
        }
    }

    static func summary(_ model: ModelService) -> String {
        if let provider = model.settings.selectedProvider {
            let host = (try? provider.endpoint().host) ?? provider.address
            return model.settings.hasConsent(provider) ? host : String(localized: "Waiting for your agreement")
        }
        return model.siriStatus == .available ? String(localized: "Apple’s model, on this iPhone") : siri(model.siriStatus)
    }

    static func detail(_ provider: ModelProvider) -> String {
        let host = (try? provider.endpoint().host) ?? provider.address
        return "\(host) · \(provider.trimmedModel)"
    }
}
