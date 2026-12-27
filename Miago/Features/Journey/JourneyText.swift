import Foundation
import MiagoKit

struct PetPronouns: Equatable, Sendable {
    let subject: String
    let object: String
    let possessive: String
    let reflexive: String

    init(sex: Sex) {
        switch sex {
        case .female:
            subject = String(localized: "she")
            object = String(localized: "pronoun.object.female", defaultValue: "her", comment: "Object pronoun for a female pet, as in Miago reminds her")
            possessive = String(localized: "her", comment: "Possessive pronoun for a female pet, as in her story")
            reflexive = String(localized: "herself")
        case .male:
            subject = String(localized: "he")
            object = String(localized: "him")
            possessive = String(localized: "his")
            reflexive = String(localized: "himself")
        case .unknown:
            subject = String(localized: "they")
            object = String(localized: "them")
            possessive = String(localized: "their")
            reflexive = String(localized: "themselves")
        }
    }

    var possessiveCapitalized: String { possessive.sentenceCased }
    var subjectCapitalized: String { subject.sentenceCased }
}

extension String {
    var sentenceCased: String {
        guard let first else { return self }
        return first.uppercased() + dropFirst()
    }
}

extension Pet {
    @MainActor var pronouns: PetPronouns { PetPronouns(sex: sex) }

    var hasName: Bool { !name.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty }

    var displayName: String {
        hasName ? name : String(localized: "your pet")
    }

    var storyTitle: String {
        hasName ? String(localized: "\(name)’s story") : String(localized: "Their story")
    }
}

enum JourneyText {
    static func spelled(_ value: Int, locale: Locale = .current) -> String {
        let formatter = NumberFormatter()
        formatter.numberStyle = .spellOut
        formatter.locale = locale
        return formatter.string(from: NSNumber(value: value)) ?? String(value)
    }

    static func timeTogether(from start: Date, to end: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
        let first = calendar.startOfDay(for: start)
        let last = max(calendar.startOfDay(for: end), first)
        let parts = calendar.dateComponents([.year, .month, .day], from: first, to: last)
        let years = parts.year ?? 0
        let months = parts.month ?? 0
        let days = calendar.dateComponents([.day], from: first, to: last).day ?? 0
        if years == 1 { return String(localized: "one year together") }
        if years == 2 { return String(localized: "two years together") }
        if years > 2 { return String(localized: "\(spelled(years, locale: locale)) years together") }
        if months == 1 { return String(localized: "one month together") }
        if months == 2 { return String(localized: "two months together") }
        if months > 2 { return String(localized: "\(spelled(months, locale: locale)) months together") }
        if days <= 0 { return String(localized: "the first day together") }
        if days == 1 { return String(localized: "one day together") }
        if days == 2 { return String(localized: "two days together") }
        return String(localized: "\(spelled(days, locale: locale)) days together")
    }

    static func yearsTogether(from start: Date, to end: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
        timeTogether(from: start, to: end, calendar: calendar, locale: locale).sentenceCased
    }

    static func yearRange(birthDate: Date?, homeDate: Date?, passedDate: Date, calendar: Calendar = .current) -> String {
        let endYear = calendar.component(.year, from: passedDate)
        guard let start = birthDate ?? homeDate else { return String(endYear) }
        let startYear = calendar.component(.year, from: start)
        if startYear >= endYear { return String(endYear) }
        return String(localized: "\(String(startYear)) – \(String(endYear))")
    }

    static func remembranceLine(birthDate: Date?, homeDate: Date?, passedDate: Date, calendar: Calendar = .current, locale: Locale = .current) -> String {
        let range = yearRange(birthDate: birthDate, homeDate: homeDate, passedDate: passedDate, calendar: calendar)
        guard let together = homeDate ?? birthDate else { return range }
        return String(localized: "\(range) · \(timeTogether(from: together, to: passedDate, calendar: calendar, locale: locale))")
    }

    static func storySubtitle(for pet: Pet, now: Date = .now, calendar: Calendar = .current) -> String? {
        if pet.status == .remembered {
            return remembranceLine(birthDate: pet.birthDate, homeDate: pet.homeDate, passedDate: pet.passedDate ?? now, calendar: calendar)
        }
        guard let start = pet.homeDate ?? pet.birthDate else { return nil }
        return yearsTogether(from: start, to: now, calendar: calendar)
    }

    static func nameAndAge(for pet: Pet, now: Date = .now, calendar: Calendar = .current) -> String {
        guard let birthDate = pet.birthDate else { return pet.displayName }
        let years = calendar.dateComponents([.year], from: birthDate, to: max(pet.passedDate ?? now, birthDate)).year ?? 0
        guard years >= 1 else { return pet.displayName }
        return String(localized: "\(pet.displayName), \(years)", comment: "Pet name and age in years, as in Sunny, 13")
    }

    static func ageOld(for pet: Pet, now: Date = .now) -> String? {
        pet.ageText(now: now).map { String(localized: "\($0) old", comment: "Age, as in 13 years old") }
    }

    static func storySection(_ pronouns: PetPronouns) -> String {
        String(localized: "\(pronouns.possessiveCapitalized) story", comment: "Section title, as in Her story")
    }

    static func storyKept(_ pronouns: PetPronouns) -> String {
        String(localized: "\(pronouns.possessiveCapitalized) story, kept", comment: "As in Her story, kept")
    }

    static func recordsKept(_ pronouns: PetPronouns) -> String {
        String(localized: "\(pronouns.possessiveCapitalized) records, photos and diary are kept for as long as you want them.")
    }

    static func passedAwayMessage(_ pronouns: PetPronouns) -> String {
        String(localized: "\(pronouns.possessiveCapitalized) reminders will stop. \(pronouns.possessiveCapitalized) records and photos stay, and you can undo this in \(pronouns.possessive) profile.")
    }

    static func mostlySelf(_ pronouns: PetPronouns) -> String {
        String(localized: "Mostly \(pronouns.reflexive)", comment: "A good day, as in Mostly herself")
    }

    static func groomedSelf(_ pronouns: PetPronouns) -> String {
        String(localized: "Groomed \(pronouns.reflexive)", comment: "As in Groomed herself")
    }
}

enum DiaryText {
    static func counts(_ summary: DayDiarySummary) -> String {
        var parts: [String] = []
        if summary.goodDays > 0 { parts.append(String(localized: "\(summary.goodDays) good")) }
        if summary.mixedDays > 0 { parts.append(String(localized: "\(summary.mixedDays) mixed")) }
        if summary.hardDays > 0 { parts.append(String(localized: "\(summary.hardDays) hard")) }
        switch parts.count {
        case 3: return String(localized: "\(parts[0]), \(parts[1]) and \(parts[2])", comment: "Three diary counts, as in 9 good, 3 mixed and 2 hard")
        case 2: return String(localized: "\(parts[0]) and \(parts[1])", comment: "Two diary counts, as in 4 good and 2 mixed")
        default: return parts.first ?? ""
        }
    }

    static func hardDaysLine(_ summary: DayDiarySummary) -> String? {
        guard summary.hardDays > 0, summary.hardDaysClusterInLastSeven else { return nil }
        if summary.hardDaysInLastSeven >= summary.hardDays {
            switch summary.hardDays {
            case 1: return String(localized: "The hard day was this week.")
            case 2: return String(localized: "The hard days were both this week.")
            default: return String(localized: "The hard days were all this week.")
            }
        }
        return String(localized: "\(summary.hardDaysInLastSeven) of the \(summary.hardDays) hard days were this week.")
    }

    static func sentence(_ summary: DayDiarySummary) -> String {
        guard summary.loggedDays > 0 else {
            return String(localized: "No days are logged in the last \(summary.windowDays) days.")
        }
        let text = String(localized: "In the last \(summary.windowDays) days: \(counts(summary)).")
        if let hard = hardDaysLine(summary) {
            return Fmt.sentences(text, hard)
        }
        return text
    }

    static func dayTag(_ id: String, pronouns: PetPronouns) -> String {
        switch id {
        case "ateWell": String(localized: "Ate well")
        case "enjoyedCompany": String(localized: "Enjoyed company")
        case "movedComfortably": String(localized: "Moved comfortably")
        case "sleptWell": String(localized: "Slept soundly")
        case "playedOrExplored": String(localized: "Played or explored")
        case "groomedSelf": JourneyText.groomedSelf(pronouns)
        case "troubleGettingUp": String(localized: "Trouble getting up")
        case "ateLittle": String(localized: "Ate little")
        case "restless": String(localized: "Restless")
        case "hidAway": String(localized: "Hid away")
        case "accident": String(localized: "Accident indoors")
        case "seemedUncomfortable": String(localized: "Seemed uncomfortable")
        default: id
        }
    }

    static func ratingDetail(_ rating: DayRating, pronouns: PetPronouns) -> String {
        switch rating {
        case .good: JourneyText.mostlySelf(pronouns)
        case .mixed: String(localized: "Some of each")
        case .hard: String(localized: "Struggled")
        }
    }

    static func shareText(petName: String, summary: DayDiarySummary, days: [DiaryDay], pronouns: PetPronouns) -> String {
        var lines = [String(localized: "\(petName)’s day diary"), sentence(summary), ""]
        for day in days {
            guard let entry = day.entry else { continue }
            var line = String(localized: "\(Fmt.fullDay(day.date)): \(entry.rating.label)", comment: "A date and how that day went, as in 12 Dec 2026: Good")
            let tags = (entry.goodTags + entry.hardTags).map { dayTag($0, pronouns: pronouns) }
            if !tags.isEmpty { line = String(localized: "\(line) (\(Fmt.list(tags)))", comment: "A line of text followed by a detail in brackets") }
            if !entry.note.isEmpty { line += " \(entry.note)" }
            lines.append(line)
        }
        lines.append("")
        lines.append(String(localized: "These are the owner’s own notes and plain counts, not a clinical score."))
        return lines.joined(separator: "\n")
    }
}

struct DiaryDay: Identifiable {
    struct Entry {
        let rating: DayRating
        let goodTags: [String]
        let hardTags: [String]
        let note: String
    }

    let date: Date
    let entry: Entry?

    var id: Date { date }
}

extension Pet {
    var diarySamples: [DayRatingSample] {
        (dayEntries ?? []).map { DayRatingSample(date: $0.date, rating: $0.rating, goodTags: $0.goodTags, hardTags: $0.hardTags) }
    }

    func diarySummary(windowDays: Int, now: Date = .now, calendar: Calendar = .current) -> DayDiarySummary {
        ComfortCare.diarySummary(entries: diarySamples, windowDays: windowDays, now: now, calendar: calendar)
    }

    func dayEntry(on day: Date, calendar: Calendar = .current) -> DayEntry? {
        (dayEntries ?? [])
            .filter { calendar.isDate($0.date, inSameDayAs: day) }
            .max { $0.date < $1.date }
    }

    @MainActor
    func diaryDays(windowDays: Int, now: Date = .now, calendar: Calendar = .current) -> [DiaryDay] {
        let today = calendar.startOfDay(for: now)
        return (0..<max(1, windowDays)).reversed().compactMap { offset in
            guard let day = calendar.date(byAdding: .day, value: -offset, to: today) else { return nil }
            let entry = dayEntry(on: day, calendar: calendar).map {
                DiaryDay.Entry(rating: $0.rating, goodTags: $0.goodTags, hardTags: $0.hardTags, note: $0.note)
            }
            return DiaryDay(date: day, entry: entry)
        }
    }
}

enum JourneyDiary {
    static let windowDays = 14
}
