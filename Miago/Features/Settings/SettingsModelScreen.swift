import MiagoKit
import SwiftUI

struct SettingsModelScreen: View {
    @Environment(AppRouter.self) private var router
    @Environment(ModelService.self) private var model

    var body: some View {
        ScreenScroll(spacing: Space.s16) {
            Text("Miago uses one model for plain-language help, Ask Miago, breed second opinions and drafts.")
                .font(.mBody)
                .foregroundStyle(.mTextSecondary)

            ScreenSection("Use") {
                RowGroup {
                    choiceRow(icon: "sparkles", title: Text("Siri AI"), subtitle: Text(ModelStatusText.siri(model.siriStatus)), isSelected: model.settings.choice == .siri) {
                        model.settings.select(.siri)
                    }
                    .accessibilityIdentifier("model.use.siri")
                    ForEach(model.settings.providers) { provider in
                        choiceRow(icon: "globe", title: Text(verbatim: provider.trimmedName), subtitle: Text(verbatim: ModelStatusText.detail(provider)), isSelected: model.settings.choice == .provider(provider.id)) {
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
