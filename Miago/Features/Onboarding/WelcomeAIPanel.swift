import MiagoKit
import SwiftUI

struct WelcomeAIPanel: View {
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Namespace private var glass

    var body: some View {
        VStack(alignment: .leading, spacing: Space.s12) {
            statement
            GlassEffectContainer(spacing: Space.s8) {
                VStack(spacing: Space.s8) {
                    if model.settings.isAIEnabled {
                        choices
                    } else {
                        turnedOff
                    }
                }
            }
            if model.settings.isAIEnabled {
                Button("Skip AI for now") {
                    change { model.settings.skipAI() }
                }
                .buttonStyle(.miagoPlain)
                .accessibilityIdentifier("onboarding.skipAI")
            }
        }
    }

    private var statement: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Label {
                Text("Everything in Miago is powered by AI")
                    .fixedSize(horizontal: false, vertical: true)
            } icon: {
                Image(systemName: "sparkles")
                    .foregroundStyle(.mAccent)
            }
            .font(.mTitle3)
            .foregroundStyle(.mTextPrimary)
            .accessibilityAddTraits(.isHeader)
            .accessibilityIdentifier("onboarding.aiStatement")
            Text("Say what you need and AI carries it out in the app, judges health and gives advice. Urgent see-a-vet warnings and medicine dose limits come from fixed rules it can’t override.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }

    @ViewBuilder
    private var choices: some View {
        tile(
            id: "siri",
            icon: "sparkles",
            title: Text("Siri AI"),
            subtitle: Text(ModelStatusText.siri(model.siriStatus)),
            isSelected: model.settings.choice == .siri && model.siriStatus == .available
        ) {
            change { model.settings.select(.siri) }
        }
        .accessibilityIdentifier("onboarding.model.siri")
        ForEach(model.settings.providers) { provider in
            tile(
                id: provider.id.uuidString,
                icon: "globe",
                title: Text(verbatim: provider.trimmedName),
                subtitle: Text(verbatim: model.settings.hasConsent(provider) ? ModelStatusText.detail(provider) : String(localized: "Waiting for your agreement")),
                isSelected: model.settings.choice == .provider(provider.id)
            ) {
                choose(provider)
            }
            .accessibilityIdentifier("onboarding.model.provider")
        }
        tile(
            id: "add",
            icon: "plus",
            title: Text("Use another AI provider"),
            subtitle: Text("Any service that supports the OpenAI API protocol"),
            isSelected: false
        ) {
            model.settings.setupPromptShown = true
            router.present(.editProvider(nil))
        }
        .accessibilityIdentifier("onboarding.welcome.addProvider")
    }

    private var turnedOff: some View {
        VStack(alignment: .leading, spacing: Space.s8) {
            Text("AI is off for now")
                .font(.mHeadline)
                .foregroundStyle(.mTextPrimary)
            Text("You can still log, set reminders and run the rule-based health checks by hand. Turn AI on in Settings at any time.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Button("Turn AI on") {
                change { model.settings.turnOnAI() }
            }
            .buttonStyle(.miagoSmall)
            .accessibilityIdentifier("onboarding.useAI")
        }
        .padding(Space.s16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .modifier(WelcomeGlass(isSelected: false))
        .glassEffectID("off", in: glass)
        .glassEffectTransition(reduceMotion ? .identity : .matchedGeometry)
    }

    private func tile(id: String, icon: String, title: Text, subtitle: Text, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            HStack(spacing: Space.s12) {
                IconTile(systemName: icon, size: 34)
                VStack(alignment: .leading, spacing: Space.s2) {
                    title
                        .font(.mBodyEmphasized)
                        .foregroundStyle(.mTextPrimary)
                    subtitle
                        .font(.mFootnote)
                        .foregroundStyle(.mTextSecondary)
                }
                .multilineTextAlignment(.leading)
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: Space.s8)
                if isSelected {
                    Image(systemName: "checkmark")
                        .font(.body.weight(.semibold))
                        .foregroundStyle(.mAccent)
                        .accessibilityHidden(true)
                }
            }
            .padding(Space.s12)
            .frame(maxWidth: .infinity, minHeight: 56, alignment: .leading)
            .contentShape(RoundedRectangle(cornerRadius: Radius.r20, style: .continuous))
        }
        .buttonStyle(.plain)
        .modifier(WelcomeGlass(isSelected: isSelected))
        .glassEffectID(id, in: glass)
        .glassEffectTransition(reduceMotion ? .identity : .matchedGeometry)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func choose(_ provider: ModelProvider) {
        model.settings.setupPromptShown = true
        if model.settings.hasConsent(provider) {
            change { model.settings.select(.provider(provider.id)) }
        } else {
            router.present(.providerConsent(provider.id))
        }
    }

    private func change(_ update: () -> Void) {
        withAnimation(reduceMotion ? nil : .smooth, update)
    }
}

private struct WelcomeGlass: ViewModifier {
    let isSelected: Bool
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    private var shape: RoundedRectangle {
        RoundedRectangle(cornerRadius: Radius.r20, style: .continuous)
    }

    func body(content: Content) -> some View {
        if reduceTransparency {
            content
                .background(.mCard, in: shape)
                .overlay {
                    shape.strokeBorder(isSelected ? Color.mAccent : Color.mBorderStrong, lineWidth: isSelected ? 2 : 1)
                }
        } else {
            content
                .glassEffect(.regular.tint(isSelected ? Color.mAccentSubtle : nil).interactive(), in: shape)
        }
    }
}

struct WelcomeAmbience: View {
    @Environment(\.accessibilityReduceTransparency) private var reduceTransparency

    var body: some View {
        if !reduceTransparency {
            ZStack {
                Circle()
                    .fill(Color.mAccent.opacity(0.22))
                    .frame(width: 240, height: 240)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topTrailing)
                Circle()
                    .fill(Tone.medical.foreground.opacity(0.16))
                    .frame(width: 220, height: 220)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
                Circle()
                    .fill(Tone.caution.foreground.opacity(0.14))
                    .frame(width: 200, height: 200)
                    .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .bottomTrailing)
            }
            .blur(radius: 60)
            .accessibilityHidden(true)
            .allowsHitTesting(false)
        }
    }
}
