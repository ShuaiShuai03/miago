import Foundation
import MiagoKit
import Testing
@testable import Miago

@MainActor
@Suite(.serialized) struct LanguageSwitchTests {
    private let sampleDate = Date(timeIntervalSince1970: 1_798_000_000)

    @Test func chineseAppliesToStringsPluralsLabelsAndDates() {
        defer { LanguageSwitch.apply(.system) }
        LanguageSwitch.apply(.simplifiedChinese)
        #expect(String(localized: "Today") == "今天")
        #expect(String(localized: "\(3) days ago") == "3天前")
        #expect(Species.cat.label == "猫")
        #expect(LanguageSwitch.locale.language.languageCode?.identifier == "zh")
        let day = Fmt.fullDay(sampleDate)
        #expect(day.contains("年"))
        #expect(day.contains("月"))
    }

    @Test func englishAppliesAfterChinese() {
        defer { LanguageSwitch.apply(.system) }
        LanguageSwitch.apply(.simplifiedChinese)
        LanguageSwitch.apply(.english)
        #expect(String(localized: "Today") == "Today")
        #expect(String(localized: "\(3) days ago") == "3 days ago")
        #expect(Species.cat.label == "Cat")
        #expect(!Fmt.fullDay(sampleDate).contains("年"))
    }

    @Test func followingTheSystemRemovesTheOverride() {
        LanguageSwitch.apply(.simplifiedChinese)
        LanguageSwitch.apply(.system)
        #expect(LanguageSwitch.overrideBundle == nil)
        #expect(LanguageSwitch.overrideLocale == nil)
        #expect(LanguageSwitch.bundle === Bundle.main)
    }

    @Test func theChoiceIsStoredAndHandedToTheSystemForTheNextLaunch() throws {
        let suite = "miago.tests.language.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(LanguageSwitch.stored(in: defaults) == .system)
        LanguageSwitch.persist(.simplifiedChinese, in: defaults)
        #expect(LanguageSwitch.stored(in: defaults) == .simplifiedChinese)
        #expect(defaults.stringArray(forKey: "AppleLanguages") == ["zh-Hans"])
        LanguageSwitch.persist(.system, in: defaults)
        #expect(LanguageSwitch.stored(in: defaults) == .system)
        #expect(defaults.persistentDomain(forName: suite)?["AppleLanguages"] == nil)
    }

    @Test func breedNamesFollowTheChosenLanguage() {
        defer { LanguageSwitch.apply(.system) }
        let breed = Breed(id: "x", species: .dog, nameEn: "Golden Retriever", nameZhHans: "金毛寻回犬")
        LanguageSwitch.apply(.simplifiedChinese)
        #expect(breed.name == "金毛寻回犬")
        LanguageSwitch.apply(.english)
        #expect(breed.name == "Golden Retriever")
    }
}
