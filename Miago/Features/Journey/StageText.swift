import Foundation
import MiagoKit

extension JourneyStepKind {
    init(_ step: JourneyStep) {
        switch step {
        case .preparing: self = .preparing
        case .welcomeHome: self = .welcomeHome
        case .juvenile: self = .juvenile
        case .adult: self = .adult
        case .senior: self = .senior
        case .comfortCare: self = .comfortCare
        case .remembrance: self = .remembrance
        }
    }

    var lifeStages: [LifeStage] {
        switch self {
        case .juvenile: [.juvenile]
        case .adult: [.youngAdult, .matureAdult]
        case .senior: [.senior]
        case .preparing, .welcomeHome, .comfortCare, .remembrance: []
        }
    }

    func title(for species: Species) -> String {
        switch self {
        case .preparing: String(localized: "Preparing")
        case .welcomeHome: String(localized: "Welcome home")
        case .juvenile: species.juvenileLabel
        case .adult: String(localized: "Adult")
        case .senior: String(localized: "Senior")
        case .comfortCare: String(localized: "Comfort care")
        case .remembrance: String(localized: "Remembrance")
        }
    }
}

extension LifeStage {
    var journeyStep: JourneyStepKind {
        switch self {
        case .juvenile: .juvenile
        case .youngAdult, .matureAdult: .adult
        case .senior: .senior
        }
    }
}

enum StageText {
    static func band(_ species: Species, _ subStage: LifeSubStage) -> LifeStageBand? {
        LifeStages.bands.first { $0.species == species && $0.subStage == subStage }
    }

    static func years(_ value: Int) -> String {
        value == 1 ? String(localized: "1 year") : String(localized: "\(value) years")
    }

    static func age(months: Int) -> String {
        if months >= 12, months % 12 == 0 { return years(months / 12) }
        return months == 1 ? String(localized: "1 month") : String(localized: "\(months) months")
    }

    static func ageRange(monthsLow: Int, monthsHigh: Int) -> String {
        if monthsLow == monthsHigh { return age(months: monthsLow) }
        if monthsLow % 12 == 0, monthsHigh % 12 == 0, monthsLow >= 12 {
            return String(localized: "\(monthsLow / 12)–\(monthsHigh / 12) years")
        }
        return String(localized: "\(monthsLow)–\(monthsHigh) months")
    }

    static func bandStart(_ species: Species, _ subStage: LifeSubStage) -> String? {
        guard let band = band(species, subStage), let low = band.startsAtMonthsLow, let high = band.startsAtMonthsHigh else { return nil }
        return ageRange(monthsLow: low, monthsHigh: high)
    }

    static func approximateYears(_ value: Double) -> String {
        let rounded = (value * 2).rounded() / 2
        let number = rounded.formatted(.number.precision(.fractionLength(0...1)))
        return rounded == 1 ? String(localized: "1 year") : String(localized: "\(number) years")
    }

    static func lifespanShare(_ share: Double) -> String {
        let remaining = 1 - share
        if abs(remaining - 0.25) < 0.001 { return String(localized: "the last quarter of their expected lifespan") }
        if abs(remaining - 1.0 / 3.0) < 0.001 { return String(localized: "the last third of their expected lifespan") }
        return String(localized: "the last \(Fmt.percent(remaining)) of their expected lifespan")
    }

    static var dogSeniorShare: Double {
        band(.dog, .senior)?.startsAtShareOfLifespan ?? LifeStages.dogSeniorShareOfLifespan
    }

    static func seniorTimingUnknown(petName: String) -> String {
        String(localized: "Senior timing depends on breed and size. Confirm \(petName)’s breed in the profile, or ask your vet.")
    }

    static func timelineSubtitle(
        step: JourneyStepKind,
        state: JourneyStepState,
        species: Species,
        petName: String,
        pronouns: PetPronouns,
        result: LifeStageResult?,
        seniorThresholdUnknown: Bool,
        homeDate: Date?,
        welcomeDaysTotal: Int
    ) -> String {
        switch step {
        case .preparing:
            return String(localized: "Getting home and family ready")
        case .welcomeHome:
            let period = String(localized: "the first \(welcomeDaysTotal) days")
            guard let homeDate else { return period.sentenceCased }
            return String(localized: "\(homeDate.formatted(.dateTime.month(.abbreviated).year())) · \(period)")
        case .juvenile:
            let end = bandStart(species, .youngAdult) ?? ""
            return String(localized: "Birth to \(end)")
        case .adult:
            switch species {
            case .cat:
                let start = LifeStages.catKittenEndsMonths / 12
                return String(localized: "\(start) to \(LifeStages.catSeniorAfterYears) years · young, then mature")
            case .dog:
                let start = bandStart(.dog, .youngAdult) ?? ""
                let mature = bandStart(.dog, .matureAdult) ?? ""
                return String(localized: "From \(start) · mature from \(mature)")
            }
        case .senior:
            switch species {
            case .cat:
                return String(localized: "Over \(LifeStages.catSeniorAfterYears) years")
            case .dog:
                if let starts = result?.seniorStartsAtYears, !seniorThresholdUnknown {
                    return String(localized: "From about \(approximateYears(starts)) · \(lifespanShare(dogSeniorShare))")
                }
                return seniorTimingUnknown(petName: petName)
            }
        case .comfortCare:
            return state == .now ? String(localized: "Taking each day as it comes") : String(localized: "When the time comes")
        case .remembrance:
            return JourneyText.storyKept(pronouns)
        }
    }

    static func examPhrase(_ exam: WellnessExamGuidance) -> String {
        switch (exam.everyMonthsLow, exam.everyMonthsHigh) {
        case (.some(let low), .some(let high)):
            return String(localized: "a check-up every \(low) to \(high) months")
        case (.none, .some(let high)):
            return high == 12 ? String(localized: "a check-up at least once a year") : String(localized: "a check-up at least every \(high) months")
        case (.some(let low), .none):
            return String(localized: "a check-up every \(low) months or so")
        case (.none, .none):
            return String(localized: "vet visits that follow the vaccine series")
        }
    }

    static func bandSentence(species: Species, result: LifeStageResult) -> String {
        switch (species, result.subStage) {
        case (.cat, .kitten), (.dog, .kitten):
            let end = bandStart(species, .youngAdult) ?? ""
            return String(localized: "Kitten, birth to \(end).")
        case (.cat, .puppy), (.dog, .puppy):
            let end = bandStart(species, .youngAdult) ?? ""
            return String(localized: "Puppy, birth to \(end).")
        case (.cat, .youngAdult):
            let start = LifeStages.catKittenEndsMonths / 12
            let end = LifeStages.catMatureStartsMonths / 12 - 1
            return String(localized: "Young adult, \(start) to \(end) years.")
        case (.cat, .matureAdult):
            let start = LifeStages.catMatureStartsMonths / 12
            return String(localized: "Mature adult, \(start) to \(LifeStages.catSeniorAfterYears) years.")
        case (.cat, .senior):
            return String(localized: "Senior, over \(LifeStages.catSeniorAfterYears) years.")
        case (.dog, .youngAdult):
            let start = bandStart(.dog, .youngAdult) ?? ""
            let end = bandStart(.dog, .matureAdult) ?? ""
            return String(localized: "Young adult, from \(start) until \(end).")
        case (.dog, .matureAdult):
            let start = bandStart(.dog, .matureAdult) ?? ""
            return String(localized: "Mature adult, from \(start).")
        case (.dog, .senior):
            return String(localized: "Senior, \(lifespanShare(dogSeniorShare)).")
        }
    }

    static func mattersSentence(species: Species, stage: LifeStage) -> String {
        let exam = examPhrase(LifeStages.wellnessExam(species: species, stage: stage))
        switch stage {
        case .juvenile:
            return String(localized: "The vaccine series, gentle new experiences and steady growth matter most.")
        case .youngAdult, .matureAdult:
            return String(localized: "Steady routines, a healthy weight and \(exam) matter most.")
        case .senior:
            return String(localized: "Comfort, regular weigh-ins and \(exam) matter most.")
        }
    }

    static func currentDescription(species: Species, result: LifeStageResult) -> String {
        "\(bandSentence(species: species, result: result)) \(mattersSentence(species: species, stage: result.stage))"
    }

    static func sourceLine(for species: Species) -> String {
        let reference = ReferenceLibrary.reference(species == .cat ? .aahaAafp2021FelineLifeStage : .aaha2019CanineLifeStage)
        switch species {
        case .cat: return String(localized: "Cat life stages follow the \(reference.title).")
        case .dog: return String(localized: "Dog life stages follow the \(reference.title).")
        }
    }

    static func citation(_ ids: [ReferenceID]) -> String {
        let references = ReferenceLibrary.references(ids)
        guard let first = references.first else { return "" }
        var parts = [first.title]
        for extra in references.dropFirst() {
            parts.append(String(localized: "breed lifespan from \(extra.detail)"))
        }
        return parts.joined(separator: "; ")
    }
}
