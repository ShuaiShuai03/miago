import MiagoKit
import SwiftData
import SwiftUI

struct SettingsScreen: View {
    @Query(sort: \Pet.sortIndex) private var pets: [Pet]
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.openURL) private var openURL
    @Environment(\.scenePhase) private var scenePhase
    @State private var permission = NotificationPermission()

    var body: some View {
        @Bindable var settings = settings
        ScreenScroll {
            RowGroup {
                Button {
                    router.present(.petSwitcher)
                } label: {
                    DetailRow(icon: "pawprint.fill", title: Text("Your pets"), value: Text(verbatim: Fmt.number(Double(pets.count), maxFraction: 0)))
                }
                .buttonStyle(.plain)
                .accessibilityIdentifier("settings.pets")

                link(.settingsNotifications, "settings.notifications") {
                    DetailRow(icon: "bell.fill", title: Text("Notifications"), value: notificationsValue)
                }
            }

            ScreenSection("Preferences") {
                RowGroup {
                    Menu {
                        Picker(selection: $settings.weightUnit) {
                            ForEach(WeightUnit.allCases, id: \.self) { unit in
                                Self.unitsLabel(unit).tag(unit)
                            }
                        } label: {
                            Text("Units")
                        }
                    } label: {
                        DetailRow(icon: "ruler.fill", title: Text("Units"), value: Self.unitsLabel(settings.weightUnit))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.units")

                    Button {
                        if let url = SystemSettingsLink.app { openURL(url) }
                    } label: {
                        DetailRow(
                            icon: "globe",
                            title: Text("Language"),
                            subtitle: Text("English and 简体中文"),
                            value: Text(verbatim: Self.currentLanguageName)
                        )
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint(Text("Opens Miago in iOS Settings, where you choose the app language"))
                    .accessibilityIdentifier("settings.language")

                    Menu {
                        Picker(selection: $settings.appearance) {
                            ForEach(AppearanceChoice.allCases, id: \.self) { choice in
                                Self.appearanceLabel(choice).tag(choice)
                            }
                        } label: {
                            Text("Appearance")
                        }
                    } label: {
                        DetailRow(icon: "circle.lefthalf.filled", title: Text("Appearance"), value: Self.appearanceLabel(settings.appearance))
                    }
                    .buttonStyle(.plain)
                    .accessibilityIdentifier("settings.appearance")
                }
            }

            ScreenSection("Trust") {
                RowGroup {
                    link(.settingsAI, "settings.ai") {
                        DetailRow(icon: "lock.shield.fill", title: Text("AI and privacy"), subtitle: Text("What runs on this iPhone, and its limits"))
                    }
                    link(.settingsReferences, "settings.references") {
                        DetailRow(icon: "book.closed.fill", title: Text("References"), subtitle: Text("The sources behind every result"))
                    }
                    link(.settingsData, "settings.data") {
                        DetailRow(icon: "square.and.arrow.up.fill", title: Text("Data and export"), subtitle: Text("iCloud, export, delete"))
                    }
                }
            }

            ScreenSection("About") {
                RowGroup {
                    link(.healthDisclaimer, "settings.healthDisclaimer") {
                        DetailRow(icon: "exclamationmark.circle.fill", title: Text("Health disclaimer"))
                    }
                    link(.licences, "settings.licences") {
                        DetailRow(icon: "doc.text.fill", title: Text("Open-source licences"))
                    }
                    DetailRow(title: Text("Version"), value: Text(verbatim: Self.versionText), showsChevron: false)
                        .accessibilityElement(children: .combine)
                        .accessibilityIdentifier("settings.version")
                }
            }

            LogoLockup(markSize: 28, font: .mHeadline)
                .frame(maxWidth: .infinity)
                .padding(.top, Space.s8)

            Text("Miago is free, has no ads and needs no account.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
                .multilineTextAlignment(.center)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, Space.s16)
        }
        .navigationTitle("Settings")
        .navigationBarTitleDisplayMode(.inline)
        .toolbarVisibility(.hidden, for: .tabBar)
        .task { await permission.refresh() }
        .onChange(of: scenePhase) { _, phase in
            guard phase == .active else { return }
            Task { await permission.refresh() }
        }
    }

    private var notificationsValue: Text? {
        switch permission.state {
        case .unknown: nil
        case .allowed: Text("On")
        case .denied, .notAsked: Text("Off")
        }
    }

    private func link<Label: View>(_ route: Route, _ identifier: String, @ViewBuilder label: () -> Label) -> some View {
        Button {
            router.push(route)
        } label: {
            label()
        }
        .buttonStyle(.plain)
        .accessibilityIdentifier(identifier)
    }

    private static func unitsLabel(_ unit: WeightUnit) -> Text {
        switch unit {
        case .kilograms: Text("kg, kcal")
        case .pounds: Text("lb, kcal")
        }
    }

    private static func appearanceLabel(_ choice: AppearanceChoice) -> Text {
        switch choice {
        case .system: Text("System")
        case .light: Text("Light")
        case .dark: Text("Dark")
        }
    }

    private static var currentLanguageName: String {
        let code = Bundle.main.preferredLocalizations.first ?? "en"
        let locale = Locale(identifier: code)
        return locale.localizedString(forIdentifier: code)?.capitalized(with: locale) ?? code
    }

    private static var versionText: String {
        let info = BackupAppInfo.current
        return "\(info.version) (\(info.build))"
    }
}
