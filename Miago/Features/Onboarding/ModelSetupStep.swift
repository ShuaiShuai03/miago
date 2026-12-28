import SwiftUI

struct ModelSetupStep: View {
    let status: SiriAIStatus
    var saveFailed: Bool = false
    let onAddProvider: () -> Void
    let onSkip: () -> Void

    var body: some View {
        OnboardingStepLayout {
            Image(systemName: "sparkles")
                .font(.system(size: 28, weight: .semibold))
                .foregroundStyle(.mAccent)
                .frame(width: 72, height: 72)
                .background(.mAccentSubtle, in: Circle())
                .accessibilityHidden(true)
                .padding(.top, Space.s8)
            StepHeader(
                title: title,
                message: Text("Miago still tracks health, checks it against guidelines and reminds you. For plain-language explanations, answers and drafts, you can add your own AI provider.")
            )
        } aside: {
            GuidanceCard {
                GuidanceRow(
                    icon: "heart.text.square.fill",
                    title: Text("Everything rules-based still works"),
                    detail: Text("Health checks, reminders and breed suggestions don’t need a model.")
                )
                GuidanceRow(
                    icon: "globe",
                    title: Text("Add your own provider"),
                    detail: Text("An address, a model name and your key. It must support the OpenAI API protocol.")
                )
                GuidanceRow(
                    icon: "lock.fill",
                    title: Text("Your key stays on this iPhone"),
                    detail: Text("It is kept in the Keychain and never leaves it except to reach your provider.")
                )
            }
            if saveFailed {
                SaveFailedBanner()
            }
        } actions: {
            Button("Add a provider", action: onAddProvider)
                .buttonStyle(.miagoPrimary)
                .accessibilityIdentifier("onboarding.addProvider")
            Button("Not now", action: onSkip)
                .buttonStyle(.miagoPlain)
                .accessibilityIdentifier("onboarding.modelNotNow")
        }
        .navigationBarTitleDisplayMode(.inline)
    }

    private var title: Text {
        switch status {
        case .turnedOff: Text("Apple Intelligence is turned off")
        case .preparing: Text("Siri AI isn’t ready on this iPhone yet")
        case .languageNotSupported: Text("Siri AI doesn’t support this language yet")
        default: Text("Siri AI isn’t available on this iPhone")
        }
    }
}
