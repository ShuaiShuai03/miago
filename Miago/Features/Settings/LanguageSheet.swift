import SwiftUI

extension AppLanguage {
    var displayName: String {
        switch self {
        case .system: String(localized: "Follow iPhone language")
        case .english, .simplifiedChinese: nativeName
        }
    }

    static var systemLanguageName: String {
        let code = Locale.preferredLanguages.first ?? "en"
        let locale = Locale(identifier: code)
        return locale.localizedString(forLanguageCode: locale.language.languageCode?.identifier ?? code) ?? code
    }
}

struct LanguageButton: View {
    var showsName = false
    @Environment(AppRouter.self) private var router
    @Environment(AppSettings.self) private var settings

    var body: some View {
        Button {
            router.present(.language)
        } label: {
            HStack(spacing: Space.s4) {
                Image(systemName: "globe")
                    .font(.body.weight(.semibold))
                if showsName {
                    Text(verbatim: settings.language == .system ? AppLanguage.systemLanguageName : settings.language.nativeName)
                        .font(.mSubheadlineEmphasized)
                }
            }
            .padding(.horizontal, showsName ? Space.s12 : 0)
            .frame(minWidth: 36, minHeight: 36)
            .contentShape(Capsule().inset(by: -4))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Language"))
        .accessibilityIdentifier("language.button")
    }
}

struct LanguageSheet: View {
    @Environment(AppSettings.self) private var settings
    @Environment(AppRouter.self) private var router
    @Environment(\.dismiss) private var dismiss

    var body: some View {
        SheetScaffold(title: "Language") {
            Text("Choose the language Miago uses.")
                .font(.mSubheadline)
                .foregroundStyle(.mTextSecondary)
            RowGroup {
                ForEach(AppLanguage.allCases) { language in
                    Button {
                        choose(language)
                    } label: {
                        HStack(spacing: Space.s12) {
                            VStack(alignment: .leading, spacing: Space.s2) {
                                Text(verbatim: language.displayName)
                                    .font(.mBody)
                                    .foregroundStyle(.mTextPrimary)
                                if language == .system {
                                    Text(verbatim: AppLanguage.systemLanguageName)
                                        .font(.mFootnote)
                                        .foregroundStyle(.mTextSecondary)
                                }
                            }
                            Spacer(minLength: Space.s8)
                            if settings.language == language {
                                Image(systemName: "checkmark")
                                    .font(.body.weight(.semibold))
                                    .foregroundStyle(.mAccent)
                                    .accessibilityHidden(true)
                            }
                        }
                        .padding(.horizontal, Space.s16)
                        .frame(minHeight: 56)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(settings.language == language ? .isSelected : [])
                    .accessibilityIdentifier("language.option.\(language.rawValue)")
                }
            }
            Text("Miago switches straight away. A few system controls, such as date pickers, follow after you reopen the app.")
                .font(.mFootnote)
                .foregroundStyle(.mTextSecondary)
                .padding(.horizontal, Space.s4)
        }
    }

    private func choose(_ language: AppLanguage) {
        guard language != settings.language else {
            dismiss()
            return
        }
        router.closeSheet {
            settings.language = language
            NotificationCenter.default.post(name: .miagoNotificationSettingsChanged, object: nil)
        }
    }
}
