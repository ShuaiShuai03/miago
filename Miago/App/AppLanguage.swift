import Foundation

nonisolated enum AppLanguage: String, CaseIterable, Identifiable, Sendable {
    case system
    case english = "en"
    case simplifiedChinese = "zh-Hans"

    var id: String { rawValue }

    var nativeName: String {
        switch self {
        case .system: ""
        case .english: "English"
        case .simplifiedChinese: "简体中文"
        }
    }

    var localizationCode: String? {
        self == .system ? nil : rawValue
    }
}

nonisolated enum LanguageSwitch {
    static let defaultsKey = "MiagoLanguage"
    nonisolated(unsafe) private(set) static var overrideBundle: Bundle?
    nonisolated(unsafe) private(set) static var overrideLocale: Locale?
    nonisolated(unsafe) private(set) static var current: AppLanguage = .system

    static var locale: Locale {
        overrideLocale ?? .autoupdatingCurrent
    }

    static func locale(for language: AppLanguage) -> Locale {
        guard let code = language.localizationCode else { return .autoupdatingCurrent }
        let region = Locale.autoupdatingCurrent.region?.identifier
        return Locale(identifier: region.map { "\(code)_\($0)" } ?? code)
    }

    static var bundle: Bundle {
        overrideBundle ?? .main
    }

    static func stored(in defaults: UserDefaults = .standard) -> AppLanguage {
        AppLanguage(rawValue: defaults.string(forKey: defaultsKey) ?? "") ?? .system
    }

    static func apply(_ language: AppLanguage, bundle: Bundle = .main) {
        current = language
        guard let code = language.localizationCode,
              let path = bundle.path(forResource: code, ofType: "lproj"),
              let localized = Bundle(path: path) else {
            overrideBundle = nil
            overrideLocale = nil
            return
        }
        overrideBundle = localized
        let region = Locale.autoupdatingCurrent.region?.identifier
        overrideLocale = Locale(identifier: region.map { "\(code)_\($0)" } ?? code)
    }

    static func persist(_ language: AppLanguage, in defaults: UserDefaults = .standard) {
        defaults.set(language.rawValue, forKey: defaultsKey)
        if let code = language.localizationCode {
            defaults.set([code], forKey: "AppleLanguages")
        } else {
            defaults.removeObject(forKey: "AppleLanguages")
        }
    }
}

extension String {
    nonisolated init(localized value: String.LocalizationValue) {
        self = String(localized: value, table: nil, bundle: LanguageSwitch.bundle, locale: LanguageSwitch.locale, comment: nil)
    }

    nonisolated init(localized value: String.LocalizationValue, comment: StaticString?) {
        self = String(localized: value, table: nil, bundle: LanguageSwitch.bundle, locale: LanguageSwitch.locale, comment: comment)
    }

    nonisolated init(localized key: StaticString, defaultValue: String.LocalizationValue, comment: StaticString?) {
        self = String(localized: key, defaultValue: defaultValue, table: nil, bundle: LanguageSwitch.bundle, locale: LanguageSwitch.locale, comment: comment)
    }

    nonisolated init(localized key: StaticString, defaultValue: String.LocalizationValue) {
        self = String(localized: key, defaultValue: defaultValue, table: nil, bundle: LanguageSwitch.bundle, locale: LanguageSwitch.locale, comment: nil)
    }
}
