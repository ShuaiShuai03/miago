import Foundation
import MiagoKit

enum BodyConditionText {
    static func option(_ ribs: RibFeel) -> String {
        switch ribs {
        case .easyToFeel: String(localized: "Easy to feel under a thin layer")
        case .needPressure: String(localized: "I have to press to feel them")
        case .cannotFeel: String(localized: "I can’t feel them")
        }
    }

    static func option(_ waist: WaistView) -> String {
        switch waist {
        case .clear: String(localized: "Clear waist behind the ribs")
        case .slight: String(localized: "Slight waist")
        case .none: String(localized: "No waist, or wider than the ribs")
        }
    }

    static func option(_ tummy: TummyView) -> String {
        switch tummy {
        case .tucked: String(localized: "Tucks up")
        case .slightTuck: String(localized: "Slight tuck")
        case .levelOrHanging: String(localized: "Level or hanging")
        }
    }

    static func waistHint(petName: String, sex: Sex) -> String {
        switch sex {
        case .female: String(localized: "Look down at \(petName) while she stands.")
        case .male: String(localized: "Look down at \(petName) while he stands.")
        case .unknown: String(localized: "Look down at \(petName) while they stand.")
        }
    }

    static func scoreOfNine(_ score: Int) -> String {
        String(localized: "\(score) of \(BodyCondition.highestScore)")
    }

    static func range(low: Int, high: Int) -> String {
        low == high ? "\(low)" : String(localized: "\(low) to \(high)")
    }

    static func category(_ assessment: BodyConditionAssessment) -> String {
        switch assessment.category {
        case .underIdeal: String(localized: "Below ideal")
        case .lean: String(localized: "Lean, not a concern")
        case .ideal: String(localized: "In the ideal range")
        case .overIdeal: assessment.pointsAboveIdeal <= 1 ? String(localized: "Slightly above ideal") : String(localized: "Above ideal")
        }
    }

    static func idealSentence(_ assessment: BodyConditionAssessment) -> String {
        let ideal = range(low: assessment.idealLow, high: assessment.idealHigh)
        if assessment.acceptableLow < assessment.idealLow {
            return String(localized: "Ideal for a \(assessment.species.word) is \(ideal); \(assessment.acceptableLow) is lean and not a concern.")
        }
        return String(localized: "Ideal is \(ideal).")
    }

    static func resultSentence(_ assessment: BodyConditionAssessment) -> String {
        Fmt.sentences(Fmt.sentence(category(assessment)), idealSentence(assessment))
    }

    static func caveat(_ caveat: BodyConditionCaveat, petName: String) -> String {
        switch caveat {
        case .ownerEstimate:
            String(localized: "This is your own estimate. A vet can confirm the score hands-on.")
        case .ownerCheckCannotShowUnderIdeal:
            String(localized: "These three checks can’t show a pet that is under ideal. If \(petName) looks thin, ask your vet.")
        case .fourIsUnderIdealOnWsavaCatChart:
            String(localized: "One chart puts a cat’s ideal at 5 only; another accepts 4 to 5. Miago treats 4 as lean and fine.")
        case .sixMayBeAcceptableInSomeCats:
            String(localized: "Some cats are healthy at 6. Your vet can say whether that applies to \(petName).")
        }
    }

    static var sourceLine: String {
        String(localized: "9-point body condition scoring. WSAVA Global Nutrition Guidelines; AAHA 2021. Your vet can confirm the score.")
    }
}

enum WeightDirection: Equatable {
    case gaining
    case steady
    case losing
}

struct WeightTrendCopy: Equatable {
    var title: String
    var message: String
    var source: String
    var tone: Tone
    var symbol: String
}

enum WeightTrendText {
    static func direction(_ trend: WeightTrend, unit: WeightUnit) -> WeightDirection {
        let shown = (Fmt.weightValue(trend.deltaKg, unit: unit) * 10).rounded() / 10
        if shown > 0 { return .gaining }
        if shown < 0 { return .losing }
        return .steady
    }

    static func delta(_ trend: WeightTrend, unit: WeightUnit) -> String {
        Fmt.weight(abs(trend.deltaKg), unit: unit)
    }

    static func signedPercent(_ percent: Double, maxFraction: Int = 0) -> String {
        let magnitude = Fmt.number(abs(percent), maxFraction: maxFraction)
        if percent > 0 { return "+\(magnitude)%" }
        if percent < 0 { return "−\(magnitude)%" }
        return "\(magnitude)%"
    }

    static func chip(_ trend: WeightTrend, unit: WeightUnit) -> String {
        switch direction(trend, unit: unit) {
        case .steady: String(localized: "Steady over \(Count.days(trend.days))")
        case .gaining, .losing: String(localized: "\(signedPercent(trend.percentChange)) in \(Count.days(trend.days))")
        }
    }

    static func shortChange(_ trend: WeightTrend, unit: WeightUnit) -> String {
        switch direction(trend, unit: unit) {
        case .gaining: String(localized: "+\(delta(trend, unit: unit)) in \(Count.days(trend.days))")
        case .losing: String(localized: "−\(delta(trend, unit: unit)) in \(Count.days(trend.days))")
        case .steady: String(localized: "Steady over \(Count.days(trend.days))")
        }
    }

    static func headlineDetail(_ trend: WeightTrend, latestDate: Date, unit: WeightUnit) -> String {
        let from = Fmt.weight(trend.startKg, unit: unit)
        switch direction(trend, unit: unit) {
        case .gaining: return String(localized: "\(Fmt.day(latestDate)) · up from \(from)")
        case .losing: return String(localized: "\(Fmt.day(latestDate)) · down from \(from)")
        case .steady: return String(localized: "\(Fmt.day(latestDate)) · steady")
        }
    }

    static func bodyConditionSentence(_ assessment: BodyConditionAssessment?, petName: String, sex: Sex) -> String {
        guard let assessment else {
            return String(localized: "Add a body condition check to see how this compares with ideal.")
        }
        let score = BodyConditionText.scoreOfNine(assessment.score)
        switch assessment.category {
        case .overIdeal:
            let percent = Fmt.number(assessment.percentOverIdeal, maxFraction: 0)
            return String(localized: "With a body condition of \(score), \(petName) is about \(percent)% above \(sex.possessive) estimated ideal weight.")
        case .ideal:
            return String(localized: "With a body condition of \(score), \(petName) is in the ideal range.")
        case .lean:
            return String(localized: "With a body condition of \(score), \(petName) is lean, which is not a concern.")
        case .underIdeal:
            return String(localized: "With a body condition of \(score), \(petName) is below ideal. A vet can check why.")
        }
    }

    static func source(_ id: ReferenceID) -> String {
        let reference = ReferenceLibrary.reference(id)
        guard let year = reference.year else {
            return "\(reference.title), \(reference.publisher)"
        }
        let shownYear = year.formatted(.number.grouping(.never).locale(LanguageSwitch.locale))
        return reference.title.contains(shownYear) ? reference.title : "\(reference.title), \(shownYear)"
    }

    static func finding(
        trend: WeightTrend?,
        lossCheck: WeightLossRateCheck,
        assessment: BodyConditionAssessment?,
        entryCount: Int,
        petName: String,
        sex: Sex,
        unit: WeightUnit
    ) -> WeightTrendCopy {
        let nutrition = source(.aaha2021Nutrition)
        let body = bodyConditionSentence(assessment, petName: petName, sex: sex)
        guard let trend else {
            let message = entryCount == 0
                ? String(localized: "Log a weight to start the trend.")
                : String(localized: "One weight in this range so far. A second weigh-in shows the direction.")
            return WeightTrendCopy(title: String(localized: "Not enough weights yet"), message: Fmt.sentences(message, body), source: nutrition, tone: .neutral, symbol: "info.circle.fill")
        }
        let amount = delta(trend, unit: unit)
        let days = Count.days(trend.days)
        let concern = assessment?.isConcern ?? false
        switch lossCheck {
        case .fasterThanGuideline(let rate, let low, let high):
            let message = String(localized: "Down \(amount) in \(days), about \(Fmt.number(rate))% a week. That is faster than the \(Fmt.number(low)) to \(Fmt.number(high))% a week used for planned weight loss, so talk to your vet.")
            return WeightTrendCopy(title: String(localized: "Losing weight quickly"), message: Fmt.sentences(message, body), source: source(.aaha2014WeightManagement), tone: .caution, symbol: "exclamationmark.triangle.fill")
        case .withinGuideline(let rate, let low, let high), .slowerThanGuideline(let rate, let low, let high):
            let message = String(localized: "Down \(amount) in \(days), about \(Fmt.number(rate))% a week. Planned weight loss is usually \(Fmt.number(low)) to \(Fmt.number(high))% a week.")
            return WeightTrendCopy(title: String(localized: "Losing gradually"), message: Fmt.sentences(message, body), source: source(.aaha2014WeightManagement), tone: concern ? .caution : .ok, symbol: concern ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
        case .notLosing, .noGuidelineAvailable, .spanTooShort, .notEnoughData:
            switch direction(trend, unit: unit) {
            case .gaining:
                let message = String(localized: "Up \(amount) in \(days).")
                return WeightTrendCopy(title: String(localized: "Gaining steadily"), message: Fmt.sentences(message, body), source: nutrition, tone: concern ? .caution : .ok, symbol: concern ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
            case .steady:
                let message = String(localized: "No change to speak of in \(days).")
                return WeightTrendCopy(title: String(localized: "Holding steady"), message: Fmt.sentences(message, body), source: nutrition, tone: concern ? .caution : .ok, symbol: concern ? "exclamationmark.triangle.fill" : "checkmark.circle.fill")
            case .losing:
                var message = String(localized: "Down \(amount) in \(days).")
                if case .spanTooShort(_, let minimumDays) = lossCheck {
                    message = Fmt.sentences(message, String(localized: "A weekly rate needs weights at least \(minimumDays) days apart."))
                }
                return WeightTrendCopy(title: String(localized: "Losing weight"), message: Fmt.sentences(message, body), source: nutrition, tone: concern ? .caution : .neutral, symbol: concern ? "exclamationmark.triangle.fill" : "info.circle.fill")
            }
        }
    }
}
