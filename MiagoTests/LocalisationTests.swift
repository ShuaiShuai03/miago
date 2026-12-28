import Foundation
import MiagoKit
import Testing
@testable import Miago

private final class LocalisationBundleMarker {}

private struct CatalogueEntry {
    let key: String
    let english: [String]
    let chinese: [String]
    let chineseIsTranslated: Bool
}

private enum Catalogue {
    static let chineseCode = "zh-Hans"

    static let keptInOriginal: Set<String> = [
        "Association for Pet Loss and Bereavement",
        "CC BY-SA 4.0",
        "CC0 1.0",
        "Canine Brief Pain Inventory",
        "Feline Grimace Scale",
        "Glasgow Composite Measure Pain Scale, short form",
        "Grief and loss: Paws to Listen",
        "Gunter et al., 2018",
        "Siri AI",
        "Helsinki Chronic Pain Index",
        "How Will I Know?",
        "Pet Bereavement Toolkit",
        "Pet Loss Resources and Support",
        "Pet Loss Support Helpline",
        "Pet Loss Support and Online Resources",
        "Pet Quality-of-Life Scale",
        "Quality of Life Scale (the HHHHHMM Scale)",
        "University of Pennsylvania School of Veterinary Medicine",
        "Université de Montréal",
        "Voith et al., 2013"
    ]

    static let properNames: [String] = [
        "Cummings School of Veterinary Medicine at Tufts University",
        "Cornell University College of Veterinary Medicine",
        "The Ohio State University Veterinary Medical Center",
        "World Small Animal Veterinary Association",
        "WSAVA Global Nutrition Guidelines",
        "Veterinary Practice News",
        "Dr Alice Villalobos",
        "Honoring the Bond",
        "University of Glasgow",
        "University of Helsinki",
        "Oxford-IIIT Pet Dataset",
        "Omkar M. Parkhi",
        "C. V. Jawahar"
    ]

    static func load() throws -> [CatalogueEntry] {
        let bundle = Bundle(for: LocalisationBundleMarker.self)
        let url = try #require(bundle.url(forResource: "Localizable", withExtension: "xcstrings"))
        let root = try #require(try JSONSerialization.jsonObject(with: Data(contentsOf: url)) as? [String: Any])
        let strings = try #require(root["strings"] as? [String: Any])
        return strings.keys.sorted().map { key in
            let entry = strings[key] as? [String: Any] ?? [:]
            let localizations = entry["localizations"] as? [String: Any] ?? [:]
            let english = forms(localizations["en"] as? [String: Any])
            let chineseEntry = localizations[chineseCode] as? [String: Any]
            return CatalogueEntry(
                key: key,
                english: english.isEmpty ? [key] : english,
                chinese: forms(chineseEntry),
                chineseIsTranslated: states(chineseEntry).allSatisfy { $0 == "translated" }
            )
        }
    }

    private static func unit(_ value: Any?) -> (text: String, state: String)? {
        guard let unit = (value as? [String: Any])?["stringUnit"] as? [String: Any], let text = unit["value"] as? String else { return nil }
        return (text, unit["state"] as? String ?? "")
    }

    private static func plural(_ value: Any?) -> [(text: String, state: String)] {
        let variations = (value as? [String: Any])?["variations"] as? [String: Any]
        let cases = variations?["plural"] as? [String: Any] ?? [:]
        return cases.keys.sorted().compactMap { unit(cases[$0]) }
    }

    private static func units(_ localization: [String: Any]?) -> [(text: String, state: String)] {
        guard let localization else { return [] }
        var base = unit(localization).map { [$0] } ?? plural(localization)
        let substitutions = localization["substitutions"] as? [String: Any] ?? [:]
        for name in substitutions.keys.sorted() {
            guard let substitution = substitutions[name] as? [String: Any] else { continue }
            let argument = substitution["argNum"] as? Int ?? 1
            let specifier = substitution["formatSpecifier"] as? String ?? "lld"
            let variants = plural(substitution)
            base = base.flatMap { form in
                variants.map { variant in
                    let expanded = variant.text.replacingOccurrences(of: "%arg", with: "%\(argument)$\(specifier)")
                    return (form.text.replacingOccurrences(of: "%#@\(name)@", with: expanded), variant.state)
                }
            }
        }
        return base
    }

    private static func forms(_ localization: [String: Any]?) -> [String] {
        units(localization).map(\.text)
    }

    private static func states(_ localization: [String: Any]?) -> [String] {
        units(localization).map(\.state)
    }

    static func placeholders(_ text: String) -> [Int: String] {
        let stripped = text.replacingOccurrences(of: "%%", with: "")
        var result: [Int: String] = [:]
        var next = 1
        for match in stripped.matches(of: /%(?:(\d+)\$)?(@|lld|ld|d|lf|f|s)/) {
            let position = match.output.1.flatMap { Int($0) } ?? next
            if match.output.1 == nil { next += 1 }
            result[position] = String(match.output.2)
        }
        return result
    }

    static func withoutPlaceholders(_ text: String) -> String {
        text.replacingOccurrences(of: "%%", with: "").replacing(/%(?:\d+\$)?(?:@|lld|ld|d|lf|f|s)/, with: "")
    }

    static func hasChinese(_ text: String) -> Bool {
        text.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) }
    }

    static func hasLatinLetters(_ text: String) -> Bool {
        text.unicodeScalars.contains { $0.isASCII && $0.properties.isAlphabetic }
    }

    static func leftoverEnglish(_ text: String) -> [String] {
        var remaining = withoutPlaceholders(text)
        for name in properNames {
            remaining = remaining.replacingOccurrences(of: name, with: "")
        }
        return remaining.matches(of: /[A-Za-z][A-Za-z.'’\-]*(?: [A-Za-z][A-Za-z.'’\-]*){2,}/).map { String($0.output) }
    }
}

struct LocalisationTests {
    @Test func everyStringHasAChineseTranslation() throws {
        let entries = try Catalogue.load()
        #expect(entries.count > 2000)
        for entry in entries {
            #expect(!entry.chinese.isEmpty, "No Chinese for \(entry.key)")
            #expect(entry.chineseIsTranslated, "Chinese is not marked translated for \(entry.key)")
            for text in entry.chinese {
                #expect(!text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, "Empty Chinese for \(entry.key)")
            }
        }
    }

    @Test func chineseKeepsTheSamePlaceholdersAsEnglish() throws {
        for entry in try Catalogue.load() {
            let expected = Set(entry.english.map { Catalogue.placeholders($0) })
            #expect(expected.count == 1, "English forms disagree on placeholders for \(entry.key)")
            for text in entry.chinese {
                #expect(expected.contains(Catalogue.placeholders(text)), "Placeholders differ for \(entry.key): \(text)")
            }
        }
    }

    @Test func chineseHasNoEnglishSentencesLeftOver() throws {
        for entry in try Catalogue.load() {
            for text in entry.chinese {
                let visible = Catalogue.withoutPlaceholders(text)
                if Catalogue.keptInOriginal.contains(entry.key) {
                    #expect(text == entry.english.first, "Name kept in its original language was changed: \(entry.key)")
                    continue
                }
                if Catalogue.hasLatinLetters(visible) {
                    #expect(Catalogue.hasChinese(visible), "Left in English: \(entry.key) → \(text)")
                }
                let leftovers = Catalogue.leftoverEnglish(text)
                #expect(leftovers.isEmpty, "English wording inside \(entry.key): \(leftovers)")
            }
        }
    }

    @Test func chineseUsesFullWidthPunctuationAndPlainAddress() throws {
        for entry in try Catalogue.load() where !Catalogue.keptInOriginal.contains(entry.key) {
            for text in entry.chinese where Catalogue.hasChinese(text) {
                #expect(!text.contains("您"), "Formal address in \(entry.key)")
                #expect(!text.contains("！"), "Exclamation mark in \(entry.key)")
                #expect(text.firstMatch(of: /[\x{4E00}-\x{9FFF}][,;:!?]/) == nil, "Half-width punctuation in \(entry.key): \(text)")
                #expect(text.firstMatch(of: /[\x{4E00}-\x{9FFF}]\.(?:\s|$)/) == nil, "Half-width full stop in \(entry.key): \(text)")
            }
        }
    }

    @Test func builtAppServesTheCatalogueInChinese() throws {
        let path = try #require(Bundle.main.path(forResource: Catalogue.chineseCode, ofType: "lproj"))
        let chinese = try #require(Bundle(path: path))
        let missing = "\u{1}missing"
        for entry in try Catalogue.load() {
            let served = chinese.localizedString(forKey: entry.key, value: missing, table: nil)
            #expect(served != missing, "The built app has no Chinese for \(entry.key)")
            if entry.chinese.count == 1 {
                #expect(served == entry.chinese[0], "The built app serves different Chinese for \(entry.key)")
            }
        }
        #expect(chinese.localizedString(forKey: "CFBundleDisplayName", value: missing, table: "InfoPlist") == "Miago")
        let camera = chinese.localizedString(forKey: "NSCameraUsageDescription", value: missing, table: "InfoPlist")
        #expect(Catalogue.hasChinese(camera))
        #expect(camera.contains("Miago"))
    }

    @MainActor
    @Test func englishPluralsStayCorrect() {
        #expect(Count.days(1) == "1 day")
        #expect(Count.days(2) == "2 days")
        #expect(Count.days(0) == "0 days")
        #expect(Count.doses(1) == "1 dose")
        #expect(Count.doses(3) == "3 doses")
        #expect(Count.weights(1) == "1 weight")
        #expect(Count.logEntries(1) == "1 log entry")
        #expect(Count.logEntries(4) == "4 log entries")
        #expect(Count.entries(1) == "1 entry")
        #expect(Count.signs(1) == "1 sign")
        #expect(Count.signs(2) == "2 signs")
        #expect(StageText.years(1) == "1 year")
        #expect(StageText.years(7) == "7 years")
        #expect(StageText.age(months: 1) == "1 month")
        #expect(StageText.age(months: 6) == "6 months")
        #expect(CareText.lateDetail(days: 1) == "Logged 1 day late")
        #expect(CareText.lateDetail(days: 3) == "Logged 3 days late")
        #expect(CareDoseStrip.mark(for: .givenLate(daysLate: 1)).label == "given 1 day late")
        #expect(CareDoseStrip.mark(for: .givenLate(daysLate: 2)).label == "given 2 days late")
    }

    @Test func englishPluralSentencesWithSeveralValuesStayCorrect() {
        func english(_ key: String, _ arguments: CVarArg...) -> String {
            String(format: Bundle.main.localizedString(forKey: key, value: nil, table: nil), locale: Locale(identifier: "en"), arguments: arguments)
        }
        #expect(english("%@, and %lld more sources", "AAHA 2021", 1) == "AAHA 2021, and 1 more source")
        #expect(english("%@, and %lld more sources", "AAHA 2021", 2) == "AAHA 2021, and 2 more sources")
        #expect(english("%lld doses missed in the last %@", 1, "90 days") == "1 dose missed in the last 90 days")
        #expect(english("%lld doses missed in the last %@", 4, "90 days") == "4 doses missed in the last 90 days")
        #expect(english("%lld doses skipped in the last %@", 1, "90 days") == "1 dose skipped in the last 90 days")
        #expect(english("%lld schedules put %@ in the last %@.", 1, "3 doses", "90 days") == "1 schedule puts 3 doses in the last 90 days.")
        #expect(english("%lld schedules put %@ in the last %@.", 2, "3 doses", "90 days") == "2 schedules put 3 doses in the last 90 days.")
        #expect(english("%lld were late.", 1) == "1 was late.")
        #expect(english("%lld were late.", 2) == "2 were late.")
        #expect(english("%lld things noticed", 1) == "1 thing noticed")
        #expect(english("%lld treatments due today", 1) == "1 treatment due today")
        #expect(english("%lld treatments overdue", 3) == "3 treatments overdue")
        #expect(english("%lld comfort medicines are waiting", 1) == "1 comfort medicine is waiting")
        #expect(english("%lld comfort medicines due today", 2) == "2 comfort medicines due today")
    }

    @MainActor
    @Test func restructuredEnglishSentencesReadAsBefore() {
        #expect(PetPronouns(sex: .female).object == "her")
        #expect(PetPronouns(sex: .female).possessive == "her")
        #expect(BodyConditionText.waistHint(petName: "Mochi", sex: .female) == "Look down at Mochi while she stands.")
        #expect(BodyConditionText.waistHint(petName: "Koda", sex: .male) == "Look down at Koda while he stands.")
        #expect(BodyConditionText.waistHint(petName: "Sunny", sex: .unknown) == "Look down at Sunny while they stand.")
        #expect(LifeStage.youngAdult.labelWithSpecies(.cat) == "Adult cat")
        #expect(LifeStage.senior.labelWithSpecies(.dog) == "Senior dog")
        #expect(SymptomText.sexAndSpecies(sex: .female, species: .cat) == "female cat")
        #expect(SymptomText.sexAndSpecies(sex: .unknown, species: .dog) == "dog")
        #expect(Fmt.sentences("One.", "Two.", "Three.") == "One. Two. Three.")
        #expect(Fmt.phrases(["a", "b", "c"]) == "a, b, c")
        #expect(Fmt.alternatives(["a", "b"]) == "a; b")
        #expect(Fmt.sentence("Weekly") == "Weekly.")
        #expect(Fmt.dayAndTime(day: "Today", time: "08:30") == "Today, 08:30")
        #expect(IntakeLevel.more.label == "More")
        #expect(Fmt.unitSymbol(.kilograms) == "kg")
        #expect(Fmt.unitSymbol(.pounds) == "lb")
    }
}
