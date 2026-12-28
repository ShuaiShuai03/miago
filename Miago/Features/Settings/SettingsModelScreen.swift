import MiagoKit
import SwiftUI

struct SettingsModelScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model

    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            Text("Miago uses one AI model to carry out what you ask, judge health, give advice, give breed second opinions and write drafts.")
                .font(.mBody)
                .foregroundStyle(.mTextSecondary)

            RowGroup {
                AIEnabledRow()
            }

            ScreenSection("Use") {
                RowGroup {
                    choiceRow(icon: "sparkles", title: Text("Siri AI"), subtitle: Text(ModelStatusText.siri(model.siriStatus)), isSelected: isUsed(.siri)) {
                        model.settings.select(.siri)
                    }
                    .accessibilityIdentifier("model.use.siri")
                    ForEach(model.settings.providers) { provider in
                        choiceRow(icon: "globe", title: Text(verbatim: provider.trimmedName), subtitle: Text(verbatim: ModelStatusText.detail(provider)), isSelected: isUsed(.provider(provider.id))) {
                            choose(provider)
                        }
                        .accessibilityIdentifier("model.use.provider")
                    }
                }
            }

            ScreenSection("Your providers") {
                RowGroup {
                    ForEach(model.settings.providers) { provider in
                        Button {
                            router.present(.editProvider(provider.id))
                        } label: {
                            DetailRow(icon: "globe", title: Text(verbatim: provider.trimmedName), subtitle: Text(provider.readsPhotos ? "Reads text and photos" : "Reads text only"))
                        }
                        .buttonStyle(.plain)
                        .accessibilityIdentifier("model.provider.edit")
                    }
                    Button {
                        router.present(.editProvider(nil))
                    } label: {
                        DetailRow(icon: "plus", title: Text("Add a provider"))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("model.provider.add")
                }
            }

            BannerView(
                "Safety comes from fixed rules",
                message: "Urgent see-a-vet warnings and medicine dose limits come from fixed rules the AI model can’t override.",
                tone: .caution,
                icon: "cross.case.fill"
            )

            BannerView(
                "Your key stays in this iPhone’s Keychain",
                message: "Miago sends requests straight to the provider. There is no Miago server in between.",
                tone: .neutral,
                icon: "lock.fill"
            )
            Text("A provider must support the OpenAI API protocol. Your provider may charge you for use.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
        }
        .navigationTitle("AI model")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
    }

    private func isUsed(_ choice: ModelChoice) -> Bool {
        model.settings.isAIEnabled && model.settings.choice == choice
    }

    private func choose(_ provider: ModelProvider) {
        if model.settings.hasConsent(provider) {
            model.settings.select(.provider(provider.id))
        } else {
            router.present(.providerConsent(provider.id))
        }
    }

    private func choiceRow(icon: String, title: Text, subtitle: Text, isSelected: Bool, action: @escaping () -> Void) -> some View {
        Button(action: action) {
            DetailRow(icon: icon, title: title, subtitle: subtitle, showsChevron: false) {
                Image(systemName: "checkmark")
                    .font(.body.weight(.semibold))
                    .foregroundStyle(.mAccent)
                    .opacity(isSelected ? 1 : 0)
                    .accessibilityHidden(true)
            }
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }
}

struct AIEnabledRow: View {
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model

    var body: some View {
        ToggleRow(
            icon: "sparkles",
            title: Text("Use AI"),
            subtitle: Text(model.settings.isAIEnabled ? "AI carries out what you ask and gives advice" : "Off. Logging, reminders and rule-based checks still work."),
            isOn: Binding(get: { model.settings.isAIEnabled }, set: setEnabled)
        )
        .accessibilityIdentifier("model.aiEnabled")
    }

    private func setEnabled(_ isOn: Bool) {
        guard isOn else {
            model.settings.skipAI()
            return
        }
        model.settings.turnOnAI()
        if case .providerNeedsConsent(let provider) = model.readiness {
            router.present(.providerConsent(provider.id))
        }
    }
}
