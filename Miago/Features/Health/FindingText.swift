import Foundation
import MiagoKit

struct FindingContext {
    var petName: String
    var species: Species
    var sex: Sex
    var weightUnit: WeightUnit

    init(petName: String, species: Species, sex: Sex, weightUnit: WeightUnit) {
        self.petName = petName
        self.species = species
        self.sex = sex
        self.weightUnit = weightUnit
    }

    init(pet: Pet, settings: AppSettings) {
        self.init(petName: pet.name, species: pet.species, sex: pet.sex, weightUnit: settings.weightUnit)
    }
}

struct FindingCopy: Equatable {
    var title: String
    var summary: String
}

struct FindingDataRow: Equatable {
    var title: String
    var value: String
    var detail: String?
    var icon: String
}

struct FindingMethodLine: Equatable {
    var text: String
    var formula: String?
}

struct FindingActionCopy: Equatable {
    var title: String
    var detail: String
    var icon: String
    var tone: Tone
}

struct FindingRangeCopy: Equatable {
    var title: String
    var detail: String
}

private extension Finding {
    func number(_ kind: DataPointKind) -> Double? {
        for point in evidence where point.kind == kind {
            switch point.value {
            case .number(let value): return value
            case .count(let value): return Double(value)
            case .date, .code: continue
            }
        }
        return nil
    }

    func count(_ kind: DataPointKind) -> Int? {
        number(kind).map { Int($0.rounded()) }
    }

    func date(_ kind: DataPointKind) -> Date? {
        for point in evidence where point.kind == kind {
            if case .date(let value) = point.value { return value }
            if let date = point.date { return date }
        }
        return nil
    }

    func codes(_ kind: DataPointKind) -> [String] {
        evidence.compactMap { point in
            guard point.kind == kind, case .code(let value) = point.value else { return nil }
            return value
        }
    }

    func isMissing(_ source: AssessmentDataSource) -> Bool {
        method.contains(.missingData(source))
    }
}

enum FindingText {
    static func tone(_ status: FindingStatus) -> Tone {
        switch status {
        case .urgent: .urgent
        case .watch: .caution
        case .onTrack: .ok
        case .notEnoughData: .neutral
        }
    }

    static func symbol(_ status: FindingStatus) -> String {
        switch status {
        case .urgent: "exclamationmark.circle.fill"
        case .watch: "exclamationmark.triangle.fill"
        case .onTrack: "checkmark.circle.fill"
        case .notEnoughData: "info.circle.fill"
        }
    }

    static func statusLabel(_ status: FindingStatus) -> String {
        switch status {
        case .urgent: String(localized: "See a vet")
        case .watch: String(localized: "To watch")
        case .onTrack: String(localized: "On track")
        case .notEnoughData: String(localized: "Not enough data")
        }
    }

    static func countChip(_ status: FindingStatus, count: Int) -> String {
        switch status {
        case .urgent: String(localized: "\(count) urgent")
        case .watch: String(localized: "\(count) to watch")
        case .onTrack: String(localized: "\(count) on track")
        case .notEnoughData: String(localized: "\(count) not enough data")
        }
    }

    static func countsLine(watch: Int, onTrack: Int) -> String {
        String(localized: "\(watch) to watch, \(onTrack) on track")
    }

    static func title(_ finding: Finding, context: FindingContext) -> String {
        copy(finding, context: context).title
    }

    static func summary(_ finding: Finding, context: FindingContext) -> String {
        copy(finding, context: context).summary
    }

    static func copy(_ finding: Finding, context: FindingContext) -> FindingCopy {
        switch finding.id {
        case .symptoms: symptoms(finding, context)
        case .medicines: medicines(finding, context)
        case .bodyCondition: bodyCondition(finding, context)
        case .weightTrend: weightTrend(finding, context)
        case .treats: treats(finding, context)
        case .vaccines: vaccines(finding, context)
        case .parasites: parasites(finding, context)
        case .appetite: intake(finding, context, isWater: false)
        case .water: intake(finding, context, isWater: true)
        case .dental: dental(finding, context)
        }
    }

    static func source(_ finding: Finding) -> String {
        guard let first = finding.references.first else {
            return String(localized: "From the schedule you entered")
        }
        let line = WeightTrendText.source(first)
        let others = finding.references.count - 1
        if others == 1 { return String(localized: "\(line), and 1 more source") }
        if others > 1 { return String(localized: "\(line), and \(others) more sources") }
        return line
    }

    static func dataSources(_ sources: [DataSourceUse], context: FindingContext) -> String {
        let weights = sources.filter { $0.source == .weights }.reduce(0) { $0 + $1.entries }
        let others = sources.filter { $0.source != .weights && $0.source != .profile }.reduce(0) { $0 + $1.entries }
        var parts = [String(localized: "\(context.sex.possessive) profile")]
        if weights > 0 { parts.append(Count.weights(weights)) }
        if others > 0 { parts.append(Count.logEntries(others)) }
        if parts.count == 1 { return String(localized: "From \(context.sex.possessive) profile only") }
        return String(localized: "From \(Fmt.list(parts))")
    }

    static func headline(_ report: AssessmentReport, context: FindingContext) -> String {
        let flagged = report.findings.filter { $0.status == .urgent || $0.status == .watch }.prefix(2).map { clause($0) }
        if flagged.count == 2 {
            return String(localized: "\(flagged[0].capitalisedFirst) and \(flagged[1]).")
        }
        if let only = flagged.first {
            return String(localized: "\(only.capitalisedFirst).")
        }
        if report.counts.onTrack > 0 {
            return String(localized: "Everything \(context.petName) has enough data for looks on track.")
        }
        return String(localized: "Not enough has been logged yet to say much.")
    }

    private static func clause(_ finding: Finding) -> String {
        switch finding.id {
        case .symptoms:
            return finding.status == .urgent
                ? String(localized: "the last symptom check found an urgent sign")
                : String(localized: "a recent symptom needs watching")
        case .medicines:
            return String(localized: "a dose needs attention")
        case .bodyCondition:
            return isUnderIdeal(finding)
                ? String(localized: "body condition is below ideal")
                : String(localized: "weight is above ideal")
        case .weightTrend:
            return String(localized: "weight is dropping quickly")
        case .treats:
            if let compared = snackComparison(finding) {
                return String(localized: "treats were over the allowance on \(compared.daysOver) of the last \(Count.days(compared.windowDays))")
            }
            return String(localized: "treats are over the allowance")
        case .vaccines:
            return String(localized: "a vaccine step is due")
        case .parasites:
            return String(localized: "parasite treatment needs attention")
        case .appetite:
            return String(localized: "appetite has changed")
        case .water:
            return String(localized: "drinking has changed")
        case .dental:
            return String(localized: "teeth aren’t being brushed every day")
        }
    }

    private static func signList(_ finding: Finding, _ context: FindingContext) -> String {
        let names = finding.codes(.symptomReported).map { SymptomText.name(rawID: $0, species: context.species).lowercasedFirst }
        return names.isEmpty ? String(localized: "no signs") : Fmt.list(names)
    }

    private static func symptoms(_ finding: Finding, _ context: FindingContext) -> FindingCopy {
        let day = finding.date(.symptomCheckDate).map { Fmt.day($0) } ?? String(localized: "a recent day")
        let signs = signList(finding, context)
        let urgency = finding.codes(.symptomCheckUrgency).first.flatMap(Urgency.init(rawValue:))
        switch finding.status {
        case .urgent:
            return FindingCopy(
                title: String(localized: "Urgent sign in the last symptom check"),
                summary: String(localized: "On \(day) you ticked \(signs). That needs a vet now; if \(context.petName) hasn’t been seen, call a vet.")
            )
        case .watch:
            if urgency == .sameDay {
                return FindingCopy(
                    title: String(localized: "Symptom check suggested a vet visit"),
                    summary: String(localized: "On \(day) you ticked \(signs). The check suggested seeing a vet the same day.")
                )
            }
            return FindingCopy(
                title: String(localized: "A symptom to keep watching"),
                summary: String(localized: "On \(day) you ticked \(signs). Repeat the check to see whether it has passed.")
            )
        case .onTrack:
            return FindingCopy(
                title: String(localized: "Recent symptom followed up"),
                summary: String(localized: "You ticked \(signs) on \(day) and checked in again afterwards. Keep watching for changes.")
            )
        case .notEnoughData:
            return FindingCopy(
                title: String(localized: "No recent symptom check"),
                summary: String(localized: "Run a symptom check whenever something about \(context.petName) worries you.")
            )
        }
    }

    private struct DoseNumbers {
        var given = 0
        var late = 0
        var missed = 0
        var skipped = 0
        var overdue = 0
        var due = 0
        var window = 0
    }

    private static func doseNumbers(_ finding: Finding) -> DoseNumbers {
        var numbers = DoseNumbers()
        for step in finding.method {
            switch step {
            case .dosesCounted(let givenOnTime, let givenLate, let skipped, let missed, let overdueNow, let windowDays):
                numbers.given = givenOnTime + givenLate
                numbers.late = givenLate
                numbers.skipped = skipped
                numbers.missed = missed
                numbers.overdue = overdueNow
                numbers.window = windowDays
            case .dosesScheduled(_, _, _, _, let windowDays):
                numbers.window = windowDays
            case .missingData, .ownerCheckMappedToScore, .recordedScoreUsed, .scoreComparedToIdeal, .percentOverIdeal,
                 .idealWeightEstimated, .weightChange, .lossRateCompared, .spanTooShortForRate, .noThresholdApplied,
                 .restingEnergy, .dailyEnergy, .treatAllowance, .snackDaysCompared, .vaccinePlanBuilt,
                 .parasiteGuidanceListed, .latestSymptomCheck, .intakeLogsCounted, .brushingDaysCounted:
                continue
            }
        }
        numbers.due = numbers.given + numbers.missed + numbers.skipped
        return numbers
    }

    private static func doseSummary(_ numbers: DoseNumbers, window: String, advice: String) -> String {
        let tally = String(localized: "In the last \(window): \(numbers.given) given, \(numbers.missed) missed, \(numbers.skipped) skipped.")
        guard numbers.overdue > 0 else { return "\(tally) \(advice)" }
        let overdue = numbers.overdue == 1
            ? String(localized: "A scheduled dose is past due and hasn’t been logged.")
            : String(localized: "\(numbers.overdue) scheduled doses are past due and haven’t been logged.")
        return "\(overdue) " + String(localized: "Log it if it was given, or ask your vet what to do next.")
    }

    private static func medicines(_ finding: Finding, _ context: FindingContext) -> FindingCopy {
        let numbers = doseNumbers(finding)
        let window = Count.days(numbers.window)
        switch finding.status {
        case .urgent, .watch:
            let title: String
            if numbers.overdue > 0 {
                title = numbers.overdue == 1 ? String(localized: "A dose is overdue") : String(localized: "\(numbers.overdue) doses are overdue")
            } else if numbers.missed > 0 {
                title = numbers.missed == 1
                    ? String(localized: "1 dose missed in the last \(window)")
                    : String(localized: "\(numbers.missed) doses missed in the last \(window)")
            } else {
                title = numbers.skipped == 1
                    ? String(localized: "1 dose skipped in the last \(window)")
                    : String(localized: "\(numbers.skipped) doses skipped in the last \(window)")
            }
            return FindingCopy(title: title, summary: doseSummary(numbers, window: window, advice: String(localized: "Ask your vet before changing how doses are given.")))
        case .onTrack:
            var summary = numbers.given == 1
                ? String(localized: "The 1 dose due in the last \(window) was logged as given.")
                : String(localized: "All \(numbers.given) doses due in the last \(window) were logged as given.")
            if numbers.late > 0 {
                summary += " " + (numbers.late == 1 ? String(localized: "1 was late.") : String(localized: "\(numbers.late) were late."))
            }
            return FindingCopy(title: String(localized: "Medicines given on schedule"), summary: summary)
        case .notEnoughData:
            if finding.isMissing(.treatmentSchedules) {
                return FindingCopy(
                    title: String(localized: "No medicines on the schedule"),
                    summary: String(localized: "If \(context.petName) takes a medicine or a parasite treatment, add it to get reminders and a dose record.")
                )
            }
            return FindingCopy(
                title: String(localized: "No doses due yet"),
                summary: String(localized: "Nothing on the schedule you entered has come due and been logged yet.")
            )
        }
    }

    private struct ScoreComparison {
        var score: Int
        var idealLow: Int
        var idealHigh: Int
        var overIdealFrom: Int
    }

    private static func scoreComparison(_ finding: Finding) -> ScoreComparison? {
        for step in finding.method {
            if case .scoreComparedToIdeal(let score, let idealLow, let idealHigh, let overIdealFrom) = step {
                return ScoreComparison(score: score, idealLow: idealLow, idealHigh: idealHigh, overIdealFrom: overIdealFrom)
            }
        }
        return nil
    }

    private static func isUnderIdeal(_ finding: Finding) -> Bool {
        guard let comparison = scoreComparison(finding) else { return false }
        return comparison.score < comparison.overIdealFrom
    }

    private static func bodyCondition(_ finding: Finding, _ context: FindingContext) -> FindingCopy {
        let comparison = scoreComparison(finding)
        let weight = finding.number(.latestWeight).map { Fmt.weight($0, unit: context.weightUnit) }
        let ideal = finding.number(.estimatedIdealWeight).map { Fmt.weight($0, unit: context.weightUnit) }
        let percent = finding.number(.percentOverIdeal).map { Fmt.number($0, maxFraction: 0) }
        switch finding.status {
        case .urgent, .watch:
            guard let comparison else {
                return FindingCopy(
                    title: String(localized: "Body condition to watch"),
                    summary: String(localized: "The body condition score is outside the ideal range. A vet can confirm it hands-on.")
                )
            }
            let score = BodyConditionText.scoreOfNine(comparison.score)
            let range = BodyConditionText.range(low: comparison.idealLow, high: comparison.idealHigh)
            if isUnderIdeal(finding) {
                return FindingCopy(
                    title: String(localized: "Body condition below ideal"),
                    summary: String(localized: "A score of \(score) is under the ideal of \(range). A vet can check why and what would help.")
                )
            }
            let title = percent.map { String(localized: "Weight about \($0)% above ideal") } ?? String(localized: "Body condition above ideal")
            if let weight, let ideal {
                return FindingCopy(title: title, summary: String(localized: "\(weight) at a body condition of \(score). Estimated ideal is about \(ideal)."))
            }
            return FindingCopy(title: title, summary: String(localized: "A body condition of \(score) is above the ideal of \(range). Log a weight to estimate the ideal weight."))
        case .onTrack:
            guard let comparison else {
                return FindingCopy(
                    title: String(localized: "Body condition in the ideal range"),
                    summary: String(localized: "The last body condition check came out in the ideal range.")
                )
            }
            let score = BodyConditionText.scoreOfNine(comparison.score)
            let range = BodyConditionText.range(low: comparison.idealLow, high: comparison.idealHigh)
            if comparison.score < comparison.idealLow {
                return FindingCopy(
                    title: String(localized: "Body condition lean and healthy"),
                    summary: String(localized: "A score of \(score) is lean and not a concern for a \(context.species.word). Ideal is \(range).")
                )
            }
            return FindingCopy(
                title: String(localized: "Body condition in the ideal range"),
                summary: String(localized: "A score of \(score). Ideal for a \(context.species.word) is \(range).")
            )
        case .notEnoughData:
            return FindingCopy(
                title: String(localized: "Body condition not checked yet"),
                summary: String(localized: "Three quick checks with your hands and eyes give a score to compare with the ideal.")
            )
        }
    }

    private struct ChangeNumbers {
        var fromKg: Double
        var toKg: Double
        var days: Int
        var percent: Double
    }

    private static func weightChange(_ finding: Finding) -> ChangeNumbers? {
        for step in finding.method {
            if case .weightChange(let fromKg, let toKg, let days, let percent, _) = step {
                return ChangeNumbers(fromKg: fromKg, toKg: toKg, days: days, percent: percent)
            }
        }
        return nil
    }

    private static func lossRate(_ finding: Finding) -> (rate: Double, low: Double, high: Double)? {
        for step in finding.method {
            if case .lossRateCompared(let percentPerWeek, let guidelineLow, let guidelineHigh) = step {
                return (percentPerWeek, guidelineLow, guidelineHigh)
            }
        }
        return nil
    }

    private static func weightTrend(_ finding: Finding, _ context: FindingContext) -> FindingCopy {
        let change = weightChange(finding)
        let rate = lossRate(finding)
        switch finding.status {
        case .urgent, .watch:
            guard let change, let rate else {
                return FindingCopy(
                    title: String(localized: "Weight change to watch"),
                    summary: String(localized: "The logged weights show a change worth raising with your vet.")
                )
            }
            let percent = Fmt.number(abs(change.percent), maxFraction: 1)
            return FindingCopy(
                title: String(localized: "Losing weight quickly"),
                summary: String(localized: "Down \(percent)% in \(Count.days(change.days)), about \(Fmt.number(rate.rate))% a week. Planned weight loss is usually \(Fmt.number(rate.low)) to \(Fmt.number(rate.high))% a week, so talk to your vet.")
            )
        case .onTrack:
            guard let change else {
                return FindingCopy(
                    title: String(localized: "Weight trend steady"),
                    summary: String(localized: "The logged weights show nothing that needs attention.")
                )
            }
            let trend = WeightTrend(startDate: .distantPast, endDate: .distantPast, startKg: change.fromKg, endKg: change.toKg, days: change.days, sampleCount: 2)
            let amount = WeightTrendText.delta(trend, unit: context.weightUnit)
            let percent = Fmt.number(abs(change.percent), maxFraction: 1)
            let days = Count.days(change.days)
            if let rate {
                return FindingCopy(
                    title: String(localized: "Losing weight gradually"),
                    summary: String(localized: "Down \(amount) (\(percent)%) in \(days), about \(Fmt.number(rate.rate))% a week. That is no faster than the \(Fmt.number(rate.low)) to \(Fmt.number(rate.high))% a week used for planned weight loss.")
                )
            }
            switch WeightTrendText.direction(trend, unit: context.weightUnit) {
            case .gaining:
                return FindingCopy(
                    title: String(localized: "Weight trending up"),
                    summary: String(localized: "Up \(amount) (\(percent)%) in \(days). There is no published threshold for weight gain, so read this alongside the body condition score.")
                )
            case .steady:
                return FindingCopy(
                    title: String(localized: "Weight steady"),
                    summary: String(localized: "\(Fmt.weight(change.toKg, unit: context.weightUnit)) now and \(Fmt.weight(change.fromKg, unit: context.weightUnit)) \(days) earlier.")
                )
            case .losing:
                return FindingCopy(
                    title: String(localized: "Weight trending down"),
                    summary: String(localized: "Down \(amount) (\(percent)%) in \(days). No weekly rate could be compared, so keep logging and mention it to your vet.")
                )
            }
        case .notEnoughData:
            for step in finding.method {
                if case .spanTooShortForRate(let days, let minimumDays) = step {
                    return FindingCopy(
                        title: String(localized: "Weigh-ins too close together"),
                        summary: String(localized: "The weights are \(Count.days(days)) apart. A weekly rate needs at least \(Count.days(minimumDays)) between them.")
                    )
                }
            }
            if (finding.count(.weightsLogged) ?? 0) == 0 {
                return FindingCopy(
                    title: String(localized: "No weights logged yet"),
                    summary: String(localized: "Log a weight to start the trend.")
                )
            }
            return FindingCopy(
                title: String(localized: "One more weight needed"),
                summary: String(localized: "A trend needs at least two recent weights. The next weigh-in will show the direction.")
            )
        }
    }

    private struct SnackComparison {
        var daysOver: Int
        var daysLogged: Int
        var windowDays: Int
        var allowanceKcal: Double
    }

    private static func snackComparison(_ finding: Finding) -> SnackComparison? {
        for step in finding.method {
            if case .snackDaysCompared(let daysOver, let daysLogged, let windowDays, let allowanceKcal) = step {
                return SnackComparison(daysOver: daysOver, daysLogged: daysLogged, windowDays: windowDays, allowanceKcal: allowanceKcal)
            }
        }
        return nil
    }

    private static func treats(_ finding: Finding, _ context: FindingContext) -> FindingCopy {
        let allowance = finding.number(.treatAllowance).map { Fmt.kcal($0) }
        let compared = snackComparison(finding)
        switch finding.status {
        case .urgent, .watch:
            guard let compared, let allowance else {
                return FindingCopy(
                    title: String(localized: "Treats over the allowance"),
                    summary: String(localized: "Logged treats were above the daily treat allowance.")
                )
            }
            let highest = finding.number(.snackHighestDay).map { Fmt.kcal($0) } ?? allowance
            return FindingCopy(
                title: String(localized: "Treats over the allowance on \(compared.daysOver) of \(Count.days(compared.windowDays))"),
                summary: String(localized: "The highest day was \(highest) against an allowance of about \(allowance) a day.")
            )
        case .onTrack:
            guard let compared, let allowance else {
                return FindingCopy(
                    title: String(localized: "Treats within the allowance"),
                    summary: String(localized: "Logged treats stayed within the daily treat allowance.")
                )
            }
            return FindingCopy(
                title: String(localized: "Treats within the allowance"),
                summary: String(localized: "Logged on \(compared.daysLogged) of the last \(Count.days(compared.windowDays)), each within about \(allowance) a day.")
            )
        case .notEnoughData:
            guard let allowance else {
                return FindingCopy(
                    title: String(localized: "Treat allowance needs a weight"),
                    summary: String(localized: "Log a weight so Miago can estimate daily energy and the treat allowance.")
                )
            }
            return FindingCopy(
                title: String(localized: "No treats logged this week"),
                summary: String(localized: "The allowance is about \(allowance) a day. Log treats for a few days to compare.")
            )
        }
    }

    private static func vaccines(_ finding: Finding, _ context: FindingContext) -> FindingCopy {
        let overdue = finding.count(.vaccineStepsOverdue) ?? 0
        let last = finding.date(.lastVaccineDate).map { Fmt.fullDay($0) }
        switch finding.status {
        case .urgent, .watch:
            if overdue > 0 {
                return FindingCopy(
                    title: String(localized: "A vaccine step is overdue"),
                    summary: String(localized: "The plan shows a dose past its suggested window. Check the date with your vet; their plan comes first.")
                )
            }
            return FindingCopy(
                title: String(localized: "A vaccine is due now"),
                summary: String(localized: "The plan shows a dose inside its suggested window. Book it with your vet; their plan comes first.")
            )
        case .onTrack:
            let summary = last.map { String(localized: "Last vaccine \($0). Nothing in the plan is due now.") }
                ?? String(localized: "Nothing in the plan is due now.")
            return FindingCopy(title: String(localized: "Vaccines up to date"), summary: summary)
        case .notEnoughData:
            let summary = finding.caveats.contains(.birthDateMissing)
                ? String(localized: "Add the dates from the vaccination booklet and \(context.petName)’s birthday to see what comes next.")
                : String(localized: "Add the dates from the vaccination booklet to see what comes next.")
            return FindingCopy(title: String(localized: "No vaccine records yet"), summary: summary)
        }
    }

    private static func parasites(_ finding: Finding, _ context: FindingContext) -> FindingCopy {
        let numbers = doseNumbers(finding)
        let window = Count.days(numbers.window)
        let last = finding.date(.lastDoseGivenDate).map { Fmt.day($0) }
        switch finding.status {
        case .urgent, .watch:
            let title: String
            if numbers.overdue > 0 {
                title = String(localized: "Parasite treatment overdue")
            } else if numbers.missed > 0 {
                title = String(localized: "Parasite doses missed")
            } else {
                title = String(localized: "Parasite doses skipped")
            }
            return FindingCopy(title: title, summary: doseSummary(numbers, window: window, advice: String(localized: "Ask your vet how to get back on schedule.")))
        case .onTrack:
            let summary = last.map { String(localized: "\(Count.doses(numbers.given)) logged in the last \(window), the latest on \($0).") }
                ?? String(localized: "\(Count.doses(numbers.given)) logged in the last \(window).")
            return FindingCopy(title: String(localized: "Parasite control on schedule"), summary: summary)
        case .notEnoughData:
            if finding.isMissing(.treatmentSchedules) {
                return FindingCopy(
                    title: String(localized: "No parasite control on record"),
                    summary: String(localized: "What is needed depends on where you live and how \(context.petName) lives. Ask your vet, then add the schedule.")
                )
            }
            return FindingCopy(
                title: String(localized: "No parasite doses logged yet"),
                summary: String(localized: "The schedule is set. The record starts with the first dose you log.")
            )
        }
    }

    private static func intake(_ finding: Finding, _ context: FindingContext, isWater: Bool) -> FindingCopy {
        let less = finding.count(.intakeLessDays) ?? 0
        let normal = finding.count(.intakeNormalDays) ?? 0
        let more = finding.count(.intakeMoreDays) ?? 0
        var window = AssessmentOptions.standard.intakeWindowDays
        for step in finding.method {
            if case .intakeLogsCounted(_, _, _, let windowDays) = step { window = windowDays }
        }
        switch finding.status {
        case .urgent, .watch:
            var parts: [String] = []
            if less > 0 { parts.append(String(localized: "less than usual on \(Count.days(less))")) }
            if more > 0 { parts.append(String(localized: "more than usual on \(Count.days(more))")) }
            let detail = parts.isEmpty ? String(localized: "different from usual") : Fmt.list(parts)
            return FindingCopy(
                title: isWater ? String(localized: "Drinking has changed") : String(localized: "Appetite has changed"),
                summary: String(localized: "Logged as \(detail) in the last \(Count.days(window)). A change that lasts is worth a symptom check or a call to your vet.")
            )
        case .onTrack:
            return FindingCopy(
                title: isWater ? String(localized: "Drinking as usual") : String(localized: "Appetite as usual"),
                summary: String(localized: "Logged as normal on \(Count.days(normal)) in the last \(Count.days(window)).")
            )
        case .notEnoughData:
            return FindingCopy(
                title: isWater ? String(localized: "Water not logged") : String(localized: "Appetite not logged"),
                summary: isWater
                    ? String(localized: "Log how much \(context.petName) drinks for a few days so a change stands out.")
                    : String(localized: "Log appetite for a few days so a change stands out.")
            )
        }
    }

    private static func dental(_ finding: Finding, _ context: FindingContext) -> FindingCopy {
        var counted: (days: Int, window: Int)?
        for step in finding.method {
            if case .brushingDaysCounted(let days, let windowDays, _) = step { counted = (days, windowDays) }
        }
        switch finding.status {
        case .urgent, .watch:
            let title = counted.map { String(localized: "Teeth brushed on \($0.days) of the last \(Count.days($0.window))") }
                ?? String(localized: "Teeth not brushed every day")
            return FindingCopy(title: title, summary: String(localized: "Daily brushing is the ideal in the dental guidelines. Every extra day helps."))
        case .onTrack:
            let summary = counted.map { String(localized: "Brushed on all of the last \(Count.days($0.window)).") }
                ?? String(localized: "Brushing is logged every day.")
            return FindingCopy(title: String(localized: "Teeth brushed every day"), summary: summary)
        case .notEnoughData:
            return FindingCopy(
                title: String(localized: "No tooth brushing logged"),
                summary: String(localized: "Daily brushing is the ideal. Start with a few seconds and build up.")
            )
        }
    }

    static func quantity(_ point: DataPoint, context: FindingContext) -> String {
        switch point.value {
        case .date(let date):
            return Fmt.day(date)
        case .code:
            return String(localized: "Recorded")
        case .count(let count):
            return quantity(Double(count), whole: count, point: point, context: context)
        case .number(let number):
            return quantity(number, whole: nil, point: point, context: context)
        }
    }

    private static func quantity(_ number: Double, whole: Int?, point: DataPoint, context: FindingContext) -> String {
        guard let unit = point.unit else {
            return whole.map { "\($0)" } ?? Fmt.number(number)
        }
        switch unit {
        case .kilograms:
            return Fmt.weight(number, unit: context.weightUnit)
        case .kilocalories:
            return Fmt.kcal(number)
        case .kilocaloriesPerDay:
            return String(localized: "\(Fmt.kcal(number)) a day")
        case .percent:
            return point.kind == .weightChange ? WeightTrendText.signedPercent(number, maxFraction: 1) : "\(Fmt.number(number, maxFraction: 0))%"
        case .percentPerWeek:
            return String(localized: "\(WeightTrendText.signedPercent(number, maxFraction: 1)) a week")
        case .days:
            return Count.days(whole ?? Int(number.rounded()))
        case .doses:
            return Count.doses(whole ?? Int(number.rounded()))
        case .scoreOutOfNine:
            return BodyConditionText.scoreOfNine(whole ?? Int(number.rounded()))
        }
    }

    static func dataRow(_ point: DataPoint, context: FindingContext) -> FindingDataRow {
        let day = point.date.map { Fmt.day($0) }
        let code: String? = if case .code(let value) = point.value { value } else { nil }
        func row(_ title: String, _ icon: String, value: String? = nil, detail: String? = nil, dated: Bool = true) -> FindingDataRow {
            FindingDataRow(title: title, value: value ?? quantity(point, context: context), detail: detail ?? (dated ? day : nil), icon: icon)
        }
        switch point.kind {
        case .latestWeight:
            return row(String(localized: "Weight"), "scalemass.fill", detail: day.map { String(localized: "Logged \($0)") })
        case .earlierWeight:
            return row(String(localized: "Earlier weight"), "scalemass.fill", detail: day.map { String(localized: "Logged \($0)") })
        case .weightsLogged:
            return row(String(localized: "Weights logged"), "scalemass.fill", detail: day.map { String(localized: "Latest \($0)") })
        case .bodyConditionScore:
            return row(String(localized: "Body condition"), "ruler.fill", detail: day.map { String(localized: "From your answers, \($0)") })
        case .ribFeel:
            return row(String(localized: "Ribs"), "hand.raised.fill", value: code.flatMap(RibFeel.init(rawValue:)).map { BodyConditionText.option($0) }, dated: false)
        case .waistView:
            return row(String(localized: "Waist, from above"), "arrow.down.to.line", value: code.flatMap(WaistView.init(rawValue:)).map { BodyConditionText.option($0) }, dated: false)
        case .tummyView:
            return row(String(localized: "Tummy, from the side"), "arrow.right.to.line", value: code.flatMap(TummyView.init(rawValue:)).map { BodyConditionText.option($0) }, dated: false)
        case .percentOverIdeal:
            return row(String(localized: "Above ideal weight"), "percent", value: String(localized: "About \(quantity(point, context: context))"), dated: false)
        case .estimatedIdealWeight:
            return row(String(localized: "Estimated ideal weight"), "target", value: String(localized: "About \(quantity(point, context: context))"), dated: false)
        case .weightChange:
            return row(String(localized: "Change"), "chart.line.uptrend.xyaxis", dated: false)
        case .weightChangePerWeek:
            return row(String(localized: "Change per week"), "chart.line.uptrend.xyaxis", dated: false)
        case .restingEnergy:
            return row(String(localized: "Resting energy"), "flame.fill", value: String(localized: "About \(quantity(point, context: context))"))
        case .dailyEnergyLow:
            return row(String(localized: "Daily energy, lower estimate"), "flame.fill", value: String(localized: "About \(quantity(point, context: context))"))
        case .dailyEnergyHigh:
            return row(String(localized: "Daily energy, upper estimate"), "flame.fill", value: String(localized: "About \(quantity(point, context: context))"))
        case .treatAllowance:
            return row(String(localized: "Treat allowance"), "carrot.fill", value: String(localized: "About \(quantity(point, context: context))"))
        case .snackEnergyToday:
            return row(String(localized: "Treats today"), "carrot.fill", dated: false)
        case .snackHighestDay:
            return row(String(localized: "Highest treat day"), "carrot.fill")
        case .snackDaysLogged:
            return row(String(localized: "Days with treats logged"), "calendar")
        case .snackDaysOverAllowance:
            return row(String(localized: "Days over the allowance"), "calendar.badge.exclamationmark", detail: day.map { String(localized: "Most recently \($0)") })
        case .vaccineDosesLogged:
            return row(String(localized: "Vaccine doses logged"), "syringe.fill", dated: false)
        case .lastVaccineDate:
            return row(String(localized: "Last vaccine"), "syringe.fill", value: point.date.map { Fmt.fullDay($0) }, dated: false)
        case .vaccineStepsDueNow:
            return row(String(localized: "Plan steps due now"), "calendar.badge.clock", dated: false)
        case .vaccineStepsOverdue:
            return row(String(localized: "Plan steps overdue"), "calendar.badge.exclamationmark", dated: false)
        case .dosesScheduled:
            return row(String(localized: "Doses on the schedule"), "pills.fill")
        case .dosesGivenOnTime:
            return row(String(localized: "Given on time"), "checkmark.circle.fill")
        case .dosesGivenLate:
            return row(String(localized: "Given late"), "clock.fill")
        case .dosesSkipped:
            return row(String(localized: "Skipped"), "forward.fill")
        case .dosesMissed:
            return row(String(localized: "Missed"), "xmark.circle.fill")
        case .dosesOverdueNow:
            return row(String(localized: "Overdue now"), "exclamationmark.circle.fill")
        case .lastDoseGivenDate:
            return row(String(localized: "Last dose given"), "pills.fill", dated: false)
        case .activeSchedules:
            return row(String(localized: "Active schedules"), "calendar")
        case .symptomCheckDate:
            return row(String(localized: "Symptom check"), "stethoscope", dated: false)
        case .symptomCheckUrgency:
            return row(String(localized: "Result"), "exclamationmark.bubble.fill", value: code.flatMap(Urgency.init(rawValue:)).map(\.label), dated: false)
        case .symptomReported:
            return row(String(localized: "Sign ticked"), "checkmark.square.fill", value: code.map { SymptomText.name(rawID: $0, species: context.species) }, dated: false)
        case .intakeLessDays:
            return row(String(localized: "Less than usual"), "arrow.down.circle.fill", detail: day.map { String(localized: "Most recently \($0)") })
        case .intakeNormalDays:
            return row(String(localized: "Normal"), "equal.circle.fill", detail: day.map { String(localized: "Most recently \($0)") })
        case .intakeMoreDays:
            return row(String(localized: "More than usual"), "arrow.up.circle.fill", detail: day.map { String(localized: "Most recently \($0)") })
        case .toothBrushingDays:
            return row(String(localized: "Days brushed"), "mouth.fill", detail: day.map { String(localized: "Counted up to \($0)") })
        case .lastToothBrushingDate:
            return row(String(localized: "Last brushed"), "mouth.fill", dated: false)
        }
    }

    static func missing(_ source: AssessmentDataSource) -> String {
        switch source {
        case .profile: String(localized: "The profile is missing a detail this check needs.")
        case .weights: String(localized: "There aren’t enough weights logged to compare.")
        case .bodyCondition: String(localized: "No body condition check has been saved.")
        case .snackLogs: String(localized: "No treats were logged in the last week.")
        case .treatmentSchedules: String(localized: "No medicine or parasite schedule has been entered.")
        case .doseLogs: String(localized: "No doses have been logged.")
        case .vaccineRecords: String(localized: "No vaccine doses have been recorded.")
        case .symptomChecks: String(localized: "No symptom check has been run recently.")
        case .appetiteLogs: String(localized: "Appetite hasn’t been logged in the last week.")
        case .waterLogs: String(localized: "Water hasn’t been logged in the last week.")
        case .toothBrushingLogs: String(localized: "No tooth brushing has been logged.")
        }
    }

    static func missingItem(_ source: AssessmentDataSource) -> FindingCopy {
        switch source {
        case .profile:
            FindingCopy(title: String(localized: "A complete profile"), summary: String(localized: "Needed for age-based guidance."))
        case .weights:
            FindingCopy(title: String(localized: "A recent weight"), summary: String(localized: "Needed for body condition and calories."))
        case .bodyCondition:
            FindingCopy(title: String(localized: "A body condition check"), summary: String(localized: "Needed to compare weight with ideal."))
        case .snackLogs:
            FindingCopy(title: String(localized: "A few days of treat entries"), summary: String(localized: "Needed to compare with the treat allowance."))
        case .treatmentSchedules:
            FindingCopy(title: String(localized: "Medicine and parasite schedules, if any"), summary: String(localized: "Needed to check doses against the plan."))
        case .doseLogs:
            FindingCopy(title: String(localized: "Logged doses"), summary: String(localized: "Needed to see whether doses are on time."))
        case .vaccineRecords:
            FindingCopy(title: String(localized: "Vaccine dates"), summary: String(localized: "Needed to place the next step on the plan."))
        case .symptomChecks:
            FindingCopy(title: String(localized: "A symptom check"), summary: String(localized: "Only needed when something worries you."))
        case .appetiteLogs:
            FindingCopy(title: String(localized: "A few days of appetite notes"), summary: String(localized: "Needed to notice a change."))
        case .waterLogs:
            FindingCopy(title: String(localized: "A few days of water notes"), summary: String(localized: "Needed to notice a change."))
        case .toothBrushingLogs:
            FindingCopy(title: String(localized: "Tooth brushing entries"), summary: String(localized: "Needed to compare with daily brushing."))
        }
    }

    static func energyRule(_ rule: EnergyFactorRule) -> String {
        switch rule {
        case .neuteredAdult: String(localized: "a neutered adult")
        case .intactAdult: String(localized: "an adult that isn’t neutered")
        case .growthDogUnderFourMonths: String(localized: "a puppy under \(Nutrition.dogGrowthFactorChangeMonths) months")
        case .growthDogFourMonthsAndOver: String(localized: "a puppy from \(Nutrition.dogGrowthFactorChangeMonths) months")
        case .growthCat: String(localized: "a growing kitten")
        }
    }

    static func parasiteSource(_ source: ParasiteSource) -> String {
        switch source {
        case .esccap: "ESCCAP"
        case .capc: "CAPC"
        case .troccap: "TroCCAP"
        }
    }

    static func method(_ step: MethodStep, context: FindingContext) -> FindingMethodLine {
        switch step {
        case .missingData(let source):
            return FindingMethodLine(text: missing(source))
        case .ownerCheckMappedToScore(let ribsPoints, let waistPoints, let tummyPoints, let score):
            let total = ribsPoints + waistPoints + tummyPoints
            return FindingMethodLine(
                text: String(localized: "Each of your three answers scores 0, 1 or 2 points. The total maps to a place on the 9-point scale."),
                formula: String(localized: "\(ribsPoints) + \(waistPoints) + \(tummyPoints) = \(total) → about \(BodyConditionText.scoreOfNine(score))")
            )
        case .recordedScoreUsed(let score):
            return FindingMethodLine(text: String(localized: "The score you saved, \(BodyConditionText.scoreOfNine(score)), was used as it is."))
        case .scoreComparedToIdeal(_, let idealLow, let idealHigh, let overIdealFrom):
            let range = BodyConditionText.range(low: idealLow, high: idealHigh)
            return FindingMethodLine(text: String(localized: "Ideal for a \(context.species.word) is \(range) of \(BodyCondition.highestScore). Scores from \(overIdealFrom) up are above ideal."))
        case .percentOverIdeal(let pointsAboveIdeal, let percentPerPoint, let percent):
            let base = BodyCondition.scoreUsedAsIdealForPercent
            return FindingMethodLine(
                text: String(localized: "Each point above \(base) on the 9-point scale is about \(Fmt.number(percentPerPoint, maxFraction: 0))% over ideal weight."),
                formula: String(localized: "\(BodyConditionText.scoreOfNine(base + pointsAboveIdeal)) → about \(Fmt.number(percent, maxFraction: 0))% over")
            )
        case .idealWeightEstimated(let currentKg, let percentOverIdeal, let idealKg):
            let divisor = (1 + percentOverIdeal / 100).formatted(.number.precision(.fractionLength(2)))
            return FindingMethodLine(
                text: String(localized: "Dividing the current weight by that share gives an estimated ideal weight."),
                formula: String(localized: "\(Fmt.weight(currentKg, unit: context.weightUnit)) ÷ \(divisor) = about \(Fmt.weight(idealKg, unit: context.weightUnit)) ideal")
            )
        case .weightChange(let fromKg, let toKg, let days, let percent, let percentPerWeek):
            var formula = String(localized: "\(Fmt.weight(fromKg, unit: context.weightUnit)) → \(Fmt.weight(toKg, unit: context.weightUnit)) in \(Count.days(days)) = \(WeightTrendText.signedPercent(percent, maxFraction: 1))")
            if let percentPerWeek {
                formula += "\n" + String(localized: "About \(WeightTrendText.signedPercent(percentPerWeek, maxFraction: 1)) a week")
            }
            return FindingMethodLine(text: String(localized: "The earliest and latest weights in the window are compared."), formula: formula)
        case .lossRateCompared(let percentPerWeek, let guidelineLow, let guidelineHigh):
            return FindingMethodLine(
                text: String(localized: "The weekly loss is compared with the range used for planned weight loss."),
                formula: String(localized: "\(Fmt.number(percentPerWeek))% a week against \(Fmt.number(guidelineLow)) to \(Fmt.number(guidelineHigh))% a week")
            )
        case .spanTooShortForRate(let days, let minimumDays):
            return FindingMethodLine(text: String(localized: "The weights are \(Count.days(days)) apart. A weekly rate needs at least \(Count.days(minimumDays)), so none was worked out."))
        case .noThresholdApplied(let reason):
            switch reason {
            case .noVerifiedThresholdForGainOrSlowChange:
                return FindingMethodLine(text: String(localized: "There is no published threshold for weight gain or slow change, so none is applied."))
            case .sourcesDisagreeOnWaterIntake:
                return FindingMethodLine(text: String(localized: "Published sources disagree on how much water is too much, so no volume threshold is applied. What you notice is what counts."))
            case .ownerObservationOnly:
                return FindingMethodLine(text: String(localized: "This compares your own notes from day to day. No numeric threshold is applied."))
            }
        case .restingEnergy(let weightKg, let coefficient, let exponent, let kcal):
            let kilograms = Fmt.weight(weightKg, unit: .kilograms)
            return FindingMethodLine(
                text: String(localized: "Resting energy is estimated from weight in kilograms."),
                formula: String(localized: "\(Fmt.number(coefficient, maxFraction: 0)) × (\(kilograms))^\(Fmt.number(exponent, maxFraction: 2)) = about \(Fmt.kcal(kcal)) a day")
            )
        case .dailyEnergy(let rule, let factorLow, let factorHigh, let kcalLow, let kcalHigh):
            let factor = factorLow == factorHigh ? Fmt.number(factorLow) : String(localized: "\(Fmt.number(factorLow)) to \(Fmt.number(factorHigh))")
            let energy = factorLow == factorHigh ? Fmt.kcal(kcalLow) : String(localized: "\(Int(kcalLow.rounded())) to \(Fmt.kcal(kcalHigh))")
            return FindingMethodLine(
                text: String(localized: "Daily energy multiplies that by the factor for \(energyRule(rule))."),
                formula: String(localized: "× \(factor) = about \(energy) a day")
            )
        case .treatAllowance(let fractionOfDailyEnergy, let kcal, let upperKcal):
            let range = Int(kcal.rounded()) == Int(upperKcal.rounded()) ? Fmt.kcal(kcal) : String(localized: "\(Int(kcal.rounded())) to \(Fmt.kcal(upperKcal))")
            return FindingMethodLine(
                text: String(localized: "Treats should stay within \(Fmt.percent(fractionOfDailyEnergy)) of daily energy. Miago uses the lower figure."),
                formula: String(localized: "\(Fmt.percent(fractionOfDailyEnergy)) = about \(range) a day")
            )
        case .snackDaysCompared(let daysOver, let daysLogged, let windowDays, let allowanceKcal):
            return FindingMethodLine(
                text: String(localized: "Each day’s logged treats are compared with the allowance of about \(Fmt.kcal(allowanceKcal))."),
                formula: String(localized: "\(daysOver) of \(daysLogged) logged days over, in the last \(Count.days(windowDays))")
            )
        case .vaccinePlanBuilt(let done, let dueNow, let overdue, let upcoming, let askVet):
            return FindingMethodLine(
                text: String(localized: "The doses you recorded are placed on the published vaccine plan for \(context.petName)’s age."),
                formula: String(localized: "\(done) done · \(dueNow) due now · \(overdue) overdue · \(upcoming) upcoming · \(askVet) to ask your vet")
            )
        case .parasiteGuidanceListed(let source, _):
            if let source {
                return FindingMethodLine(text: String(localized: "Guidance from \(parasiteSource(source)) is shown for your region. It is information to read beside the product label, not a schedule."))
            }
            return FindingMethodLine(text: String(localized: "No single guideline fits your region, so the main sources are listed and your vet’s advice comes first."))
        case .dosesCounted(let givenOnTime, let givenLate, let skipped, let missed, let overdueNow, let windowDays):
            return FindingMethodLine(
                text: String(localized: "Each dose due in the last \(Count.days(windowDays)) is matched with the dose log."),
                formula: String(localized: "\(givenOnTime) on time · \(givenLate) late · \(skipped) skipped · \(missed) missed · \(overdueNow) overdue now")
            )
        case .dosesScheduled(let courses, let scheduled, let notYetDue, let skippedOnVetAdvice, let windowDays):
            var text = courses == 1
                ? String(localized: "1 schedule puts \(Count.doses(scheduled)) in the last \(Count.days(windowDays)).")
                : String(localized: "\(courses) schedules put \(Count.doses(scheduled)) in the last \(Count.days(windowDays)).")
            if notYetDue > 0 { text += " " + String(localized: "\(notYetDue) not due yet.") }
            if skippedOnVetAdvice > 0 { text += " " + String(localized: "\(skippedOnVetAdvice) skipped on your vet’s advice, which doesn’t count against the record.") }
            return FindingMethodLine(text: text)
        case .latestSymptomCheck(let urgency, let daysAgo, let signs):
            return FindingMethodLine(text: String(localized: "The most recent symptom check, \(ReminderText.daysAgo(daysAgo)), had \(Count.signs(signs)) ticked and came out as “\(urgency.label)”."))
        case .intakeLogsCounted(let lessDays, let normalDays, let moreDays, let windowDays):
            return FindingMethodLine(
                text: String(localized: "Your daily notes from the last \(Count.days(windowDays)) are counted."),
                formula: String(localized: "\(lessDays) less · \(normalDays) normal · \(moreDays) more")
            )
        case .brushingDaysCounted(let days, let windowDays, let idealDays):
            return FindingMethodLine(
                text: String(localized: "Days with brushing logged are counted over the last \(Count.days(windowDays))."),
                formula: String(localized: "\(days) of \(Count.days(idealDays))")
            )
        }
    }

    static func action(_ action: SuggestedAction, context: FindingContext) -> FindingActionCopy {
        switch action {
        case .seeVetNow:
            FindingActionCopy(title: String(localized: "See a vet now"), detail: String(localized: "The last symptom check found an urgent sign."), icon: "cross.case.fill", tone: .urgent)
        case .seeVetSoon:
            FindingActionCopy(title: String(localized: "See a vet today"), detail: String(localized: "The last symptom check suggested a same-day visit."), icon: "stethoscope", tone: .accent)
        case .talkToVet:
            FindingActionCopy(title: String(localized: "Talk to your vet if it continues"), detail: String(localized: "A change that lasts more than a day or two is worth a call."), icon: "stethoscope", tone: .accent)
        case .talkToVetAboutWeight:
            FindingActionCopy(title: String(localized: "Ask your vet to confirm"), detail: String(localized: "A hands-on check is more reliable than a home estimate."), icon: "stethoscope", tone: .accent)
        case .doBodyConditionCheck:
            FindingActionCopy(title: String(localized: "Do the body condition check"), detail: String(localized: "Three quick checks with your hands and eyes."), icon: "ruler.fill", tone: .accent)
        case .logWeight:
            FindingActionCopy(title: String(localized: "Log a weight"), detail: String(localized: "One weight unlocks the energy and treat estimates."), icon: "scalemass.fill", tone: .accent)
        case .logWeightRegularly:
            FindingActionCopy(title: String(localized: "Keep weighing regularly"), detail: String(localized: "Regular weigh-ins show slow changes early."), icon: "scalemass.fill", tone: .accent)
        case .logSnacks:
            FindingActionCopy(title: String(localized: "Log treats as you give them"), detail: String(localized: "A few days of entries is enough to compare."), icon: "carrot.fill", tone: .caution)
        case .keepTreatsWithinAllowance:
            FindingActionCopy(title: String(localized: "Keep treats inside the allowance"), detail: String(localized: "See today’s allowance in Care."), icon: "carrot.fill", tone: .caution)
        case .addVaccineRecords:
            FindingActionCopy(title: String(localized: "Add vaccine records"), detail: String(localized: "Copy the dates from the vaccination booklet."), icon: "syringe.fill", tone: .medical)
        case .askVetAboutVaccines:
            FindingActionCopy(title: String(localized: "Ask your vet about the vaccine plan"), detail: String(localized: "Their plan comes first. See the suggested steps."), icon: "syringe.fill", tone: .medical)
        case .askVetAboutParasiteControl:
            FindingActionCopy(title: String(localized: "Ask your vet about parasite control"), detail: String(localized: "What is needed depends on region and lifestyle."), icon: "stethoscope", tone: .medical)
        case .addParasiteSchedule:
            FindingActionCopy(title: String(localized: "Add a parasite treatment"), detail: String(localized: "Enter the schedule from your vet or the product label."), icon: "cross.case.fill", tone: .medical)
        case .logDueDose:
            FindingActionCopy(title: String(localized: "Log the dose that is due"), detail: String(localized: "Mark it given or skipped so the record is complete."), icon: "pills.fill", tone: .medical)
        case .askVetAboutMissedDoses:
            FindingActionCopy(title: String(localized: "Ask your vet about missed doses"), detail: String(localized: "Don’t double the next dose to catch up."), icon: "stethoscope", tone: .medical)
        case .askVetBeforeChangingDoses:
            FindingActionCopy(title: String(localized: "Ask your vet before changing doses"), detail: String(localized: "Don’t double a dose to catch up."), icon: "stethoscope", tone: .medical)
        case .enterMedicineScheduleIfAny:
            FindingActionCopy(title: String(localized: "Add a medicine, if \(context.petName) takes one"), detail: String(localized: "You get time-sensitive reminders and a dose record."), icon: "pills.fill", tone: .medical)
        case .runSymptomCheck:
            FindingActionCopy(title: String(localized: "Run a symptom check"), detail: String(localized: "It tells you how soon to see a vet."), icon: "stethoscope", tone: .accent)
        case .completeFollowUpCheck:
            FindingActionCopy(title: String(localized: "Repeat the symptom check"), detail: String(localized: "See whether the sign has passed or changed."), icon: "arrow.clockwise", tone: .accent)
        case .keepWatching:
            FindingActionCopy(title: String(localized: "Keep watching"), detail: String(localized: "Check again if anything changes."), icon: "eye.fill", tone: .accent)
        case .logAppetite:
            FindingActionCopy(title: String(localized: "Log today’s appetite"), detail: String(localized: "Less, normal or more."), icon: "fork.knife", tone: .accent)
        case .logWater:
            FindingActionCopy(title: String(localized: "Log today’s drinking"), detail: String(localized: "Less, normal or more."), icon: "drop.fill", tone: .accent)
        case .startToothBrushing:
            FindingActionCopy(title: String(localized: "Start tooth brushing"), detail: String(localized: "A few seconds a day builds the habit."), icon: "mouth.fill", tone: .accent)
        case .brushTeethDaily:
            FindingActionCopy(title: String(localized: "Brush every day"), detail: String(localized: "Log it so the pattern stays visible."), icon: "mouth.fill", tone: .accent)
        case .addBirthDate:
            FindingActionCopy(title: String(localized: "Add \(context.petName)’s birthday"), detail: String(localized: "Age sets the vaccine timing."), icon: "birthday.cake.fill", tone: .accent)
        case .keepGoing:
            FindingActionCopy(title: String(localized: "Keep going"), detail: String(localized: "Nothing to change."), icon: "hand.thumbsup.fill", tone: .ok)
        }
    }

    static func caveat(_ caveat: FindingCaveat, context: FindingContext) -> String {
        switch caveat {
        case .guidanceNotDiagnosis:
            String(localized: "This is guidance from what you’ve logged, not a diagnosis.")
        case .ownerEstimate:
            String(localized: "The score is your own estimate. A vet can confirm it hands-on.")
        case .ownerCheckCannotShowUnderIdeal:
            String(localized: "The three checks can’t show a pet that is under ideal. If \(context.petName) looks thin, ask your vet.")
        case .catScoreFourIsLeanAndNotAProblem:
            String(localized: "For cats, 4 is lean and not a concern. One chart puts the ideal at 5; another accepts 4 to 5.")
        case .catScoreSixMayBeAcceptable:
            String(localized: "Some cats are healthy at 6. Your vet can say whether that applies to \(context.petName).")
        case .energyEstimateIsApproximate:
            String(localized: "Energy needs are an estimate. Individual pets can differ by up to \(Fmt.number(Nutrition.individualVariationPercent, maxFraction: 0))%.")
        case .lifeStageAssumedAdult:
            String(localized: "No birthday is set, so adult figures were used.")
        case .lossRateNotConfirmedInFullGuideline:
            String(localized: "The weekly loss range is taken from a summary of the 2014 guideline and still has to be confirmed against the full text.")
        case .noNumericThresholdUsed:
            String(localized: "No volume threshold is used for water. Sources disagree, so what you notice counts.")
        case .vetPlanComesFirst:
            String(localized: "Your vet’s plan comes first; local rules and products differ.")
        case .basedOnOwnerEnteredSchedule:
            String(localized: "This compares doses with the schedule you entered. It can’t tell whether the schedule itself is right.")
        case .neverDoubleADose:
            String(localized: "Never double a dose to make up for a missed one. Ask your vet what to do.")
        case .regionalGuidanceDiffers:
            String(localized: "Parasite guidance differs by region. Follow the product label and your vet.")
        case .birthDateMissing:
            String(localized: "Without a birthday, dates in the vaccine plan can’t be worked out.")
        }
    }

    static func alternative(_ range: AlternativeRange, context: FindingContext) -> FindingRangeCopy {
        let reference = ReferenceLibrary.reference(range.reference)
        let detail: String
        switch range.kind {
        case .idealBodyConditionScore:
            let ideal = BodyConditionText.range(low: Int(range.low.rounded()), high: Int(range.high.rounded()))
            detail = String(localized: "\(reference.detail) · ideal score \(ideal) of \(BodyCondition.highestScore)")
        case .treatAllowance:
            let amount = Int(range.low.rounded()) == Int(range.high.rounded())
                ? Fmt.kcal(range.low)
                : String(localized: "\(Int(range.low.rounded())) to \(Fmt.kcal(range.high))")
            detail = String(localized: "\(reference.detail) · treats up to about \(amount) a day")
        case .neuteredAdultEnergyFactor:
            let factor = range.low == range.high ? Fmt.number(range.low) : String(localized: "\(Fmt.number(range.low)) to \(Fmt.number(range.high))")
            detail = String(localized: "\(reference.detail) · energy factor \(factor) for neutered adult dogs")
        }
        return FindingRangeCopy(title: String(localized: "Another published range"), detail: detail)
    }
}
