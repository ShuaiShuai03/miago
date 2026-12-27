import Foundation
import MiagoKit

struct CareBadge: Hashable {
    var text: String
    var tone: Tone
}

enum CareText {
    static func badge(for state: DoseState, gentle: Bool = false) -> CareBadge {
        switch state {
        case .upcoming: CareBadge(text: String(localized: "Scheduled"), tone: .neutral)
        case .due: CareBadge(text: String(localized: "Due"), tone: .medical)
        case .given: CareBadge(text: String(localized: "Given"), tone: .ok)
        case .givenLate: CareBadge(text: String(localized: "Late"), tone: .caution)
        case .skipped: CareBadge(text: String(localized: "Skipped"), tone: .neutral)
        case .missed: CareBadge(text: gentle ? String(localized: "Not logged") : String(localized: "Missed"), tone: .caution)
        }
    }

    static func lateDetail(days: Int) -> String {
        days == 1 ? String(localized: "Logged 1 day late") : String(localized: "Logged \(days) days late")
    }

    static func overdueBadge(days: Int) -> String {
        days <= 1 ? String(localized: "Overdue since yesterday") : String(localized: "Overdue by \(days) days")
    }

    static func skipReason(_ reason: SkipReason, sex: Sex) -> String {
        switch reason {
        case .ranOut: String(localized: "Ran out")
        case .refused:
            switch sex {
            case .female: String(localized: "She refused it")
            case .male: String(localized: "He refused it")
            case .unknown: String(localized: "Refused it")
            }
        case .vetAdvised: String(localized: "Vet advised")
        case .other: String(localized: "Other")
        }
    }

    static func frequencyPhrase(_ frequency: Frequency) -> String {
        switch frequency.unit {
        case .once:
            return String(localized: "once")
        case .day:
            if frequency.interval == 1 {
                switch frequency.timesPerDay {
                case 1: return String(localized: "every day")
                case 2: return String(localized: "twice a day")
                default: return String(localized: "\(frequency.timesPerDay) times a day")
                }
            }
            return String(localized: "every \(frequency.interval) days")
        case .week:
            return frequency.interval == 1 ? String(localized: "every week") : String(localized: "every \(frequency.interval) weeks")
        case .month:
            return frequency.interval == 1 ? String(localized: "every month") : String(localized: "every \(frequency.interval) months")
        case .year:
            return frequency.interval == 1 ? String(localized: "every year") : String(localized: "every \(frequency.interval) years")
        }
    }

    static func doseText(amount: Double, unit: String) -> String {
        unit.isEmpty ? "" : "\(Fmt.number(amount, maxFraction: 2)) \(unit)"
    }

    static func treatmentSummary(_ treatment: Treatment) -> String {
        var parts: [String] = []
        switch treatment.kind {
        case .medicine, .parasite:
            if !treatment.doseSummary.isEmpty { parts.append(treatment.doseSummary) }
            if treatment.withFood { parts.append(String(localized: "with food")) }
        case .vaccine, .vetVisit:
            parts.append(treatment.kind.label)
            if !treatment.clinic.isEmpty { parts.append(treatment.clinic) }
        }
        return parts.joined(separator: " · ")
    }

    static func treatmentHeadline(_ treatment: Treatment) -> String {
        var parts: [String] = []
        let summary = treatmentSummary(treatment)
        if !summary.isEmpty { parts.append(summary) }
        if treatment.frequency.unit != .once { parts.append(frequencyPhrase(treatment.frequency)) }
        return parts.joined(separator: " · ")
    }

    static func upcomingSummary(_ course: CareCourse) -> String {
        var parts: [String] = []
        switch course.kind {
        case .medicine, .parasite:
            if !course.form.isEmpty {
                parts.append(course.form)
            } else if !course.summary.isEmpty {
                parts.append(course.summary)
            }
            if course.course.schedule.frequency.unit != .once {
                parts.append(frequencyPhrase(course.course.schedule.frequency))
            }
        case .vaccine, .vetVisit:
            parts.append(course.kind.label)
            if !course.clinic.isEmpty { parts.append(course.clinic) }
        }
        return parts.joined(separator: " · ")
    }

    static func routineSchedule(_ routine: RoutineReminder, calendar: Calendar = .current) -> String {
        var parts: [String] = [routine.frequency.label]
        let time = CareFmt.time(minuteOfDay: routine.minuteOfDay)
        if routine.frequency.unit == .week, let weekday = routine.weekday, (1...7).contains(weekday) {
            parts.append("\(CareFmt.weekday(weekday, calendar: calendar)) \(time)")
        } else {
            parts.append(time)
        }
        if routine.durationMinutes > 0 {
            parts.append(String(localized: "\(routine.durationMinutes) min"))
        }
        return parts.joined(separator: ", ")
    }

    static func capitalizedSentence(_ text: String) -> String {
        guard let first = text.first else { return text }
        return first.uppercased() + text.dropFirst()
    }

    static func vaccineTypeLabel(_ type: VaccineType) -> String {
        switch type {
        case .coreCombination: String(localized: "Core combination")
        case .rabies: String(localized: "Rabies")
        case .other: String(localized: "Other")
        }
    }

    static func defaultVaccineName(_ type: VaccineType) -> String {
        switch type {
        case .coreCombination: String(localized: "Core vaccine")
        case .rabies: String(localized: "Rabies vaccine")
        case .other: String(localized: "Vaccine")
        }
    }
}

enum CareVaccineText {
    static func title(_ step: VaccineStep, species: Species) -> String {
        if step.state == .askVet {
            switch step.kind {
            case .coreInitialDose: return String(localized: "Ask your vet when to start the core vaccines")
            case .coreSecondDose: return String(localized: "Ask your vet whether a second core dose is still needed")
            case .coreFirstBooster: return String(localized: "Ask your vet when the first booster is due")
            case .coreAdultBooster: return String(localized: "Ask your vet when the next core booster is due")
            case .rabiesFirstDose, .rabiesBooster, .rabiesLocalRule: return String(localized: "Ask your vet what the local rabies rule requires")
            case .leptospirosisDiscussion: return String(localized: "Ask your vet about leptospirosis")
            case .felineLeukaemiaDiscussion: return String(localized: "Ask your vet about feline leukaemia")
            case .coreSeriesDose, .coreLoggedDose: return String(localized: "Ask your vet about the next core dose")
            }
        }
        let base = ReminderText.vaccineStepTitle(step.kind, species: species)
        switch step.kind {
        case .coreSeriesDose, .coreLoggedDose:
            if let number = step.doseNumber { return String(localized: "\(base), dose \(number)") }
            return base
        case .coreInitialDose, .coreSecondDose, .coreFirstBooster, .coreAdultBooster, .rabiesFirstDose, .rabiesBooster, .rabiesLocalRule, .leptospirosisDiscussion, .felineLeukaemiaDiscussion:
            return base
        }
    }

    static func basis(_ basis: VaccineBasis) -> String {
        switch basis {
        case .logged:
            return String(localized: "From your records")
        case .coreSeries(_, let low, let high, let final):
            return String(localized: "Every \(low) to \(high) weeks, with the last dose at \(final) weeks of age or older")
        case .coreInitialAfterSixteenWeeks(let weeks):
            return String(localized: "One dose at \(weeks) weeks of age or older")
        case .coreSecondDoseForAdultCats(let low, let high):
            return String(localized: "\(low) to \(high) weeks after the first dose")
        case .coreFirstBooster(let weeks):
            return String(localized: "Considered from \(weeks) weeks of age; guidelines differ on the timing")
        case .coreAdultBooster(_, let years):
            return String(localized: "Core vaccines no more often than every \(years) years")
        case .rabiesMainlandChinaDogs:
            return String(localized: "Required for dogs by law. The timing is set where you live, so check your local rule")
        case .rabiesLocalLaw:
            return String(localized: "Set by local law. Check your local rule")
        case .leptospirosisWhereEndemic:
            return String(localized: "Recommended where leptospirosis is found")
        case .felineLeukaemiaWhereEndemic(let underOneYear, let outdoorAccess):
            if underOneYear, outdoorAccess {
                return String(localized: "Considered for cats under a year old and cats that go outdoors, where the disease is found")
            }
            if underOneYear {
                return String(localized: "Considered for cats under a year old, where the disease is found")
            }
            return String(localized: "Considered for cats that go outdoors, where the disease is found")
        }
    }

    static func basisNeedsLocalCheck(_ basis: VaccineBasis) -> Bool {
        switch basis {
        case .rabiesMainlandChinaDogs, .rabiesLocalLaw: true
        case .logged, .coreSeries, .coreInitialAfterSixteenWeeks, .coreSecondDoseForAdultCats, .coreFirstBooster, .coreAdultBooster, .leptospirosisWhereEndemic, .felineLeukaemiaWhereEndemic: false
        }
    }

    static func timing(_ step: VaccineStep, now: Date, calendar: Calendar = .current) -> String? {
        switch step.state {
        case .done:
            return step.givenDate.map { Fmt.day($0) }
        case .askVet:
            return nil
        case .dueNow:
            if basisNeedsLocalCheck(step.basis) { return String(localized: "May be due now") }
            guard let latest = step.dueWindow?.latest else { return String(localized: "Due now") }
            let days = CareFmt.daysBetween(now, latest, calendar: calendar)
            if days <= 0 { return String(localized: "Due today") }
            if days < 7 { return String(localized: "Due this week") }
            return String(localized: "Due by \(Fmt.day(latest))")
        case .overdue:
            guard let latest = step.dueWindow?.latest else { return String(localized: "Overdue") }
            return String(localized: "Was due by \(Fmt.day(latest))")
        case .upcoming:
            guard let window = step.dueWindow else {
                return step.discussFrom.map { String(localized: "From \(Fmt.day($0))") }
            }
            if basisNeedsLocalCheck(step.basis) { return String(localized: "Around \(Fmt.day(window.earliest))") }
            if let latest = window.latest, !calendar.isDate(latest, inSameDayAs: window.earliest) {
                return String(localized: "\(Fmt.day(window.earliest)) to \(Fmt.day(latest))")
            }
            return String(localized: "From \(Fmt.day(window.earliest))")
        }
    }

    static func detail(_ step: VaccineStep, now: Date, calendar: Calendar = .current) -> String {
        let basisText = basis(step.basis)
        guard let timing = timing(step, now: now, calendar: calendar) else { return basisText + "." }
        if step.state == .done { return timing }
        return "\(timing) · \(basisText)."
    }

    static func caveat(_ caveat: VaccineCaveat) -> String? {
        switch caveat {
        case .vetPlanComesFirst, .birthDateMissing: nil
        case .localLawComesFirstForRabies: String(localized: "For rabies, local law comes first.")
        case .productLeafletMayDiffer: String(localized: "The leaflet of the vaccine your vet uses may set different intervals.")
        case .higherRiskCatsMayNeedAnnual: String(localized: "Cats at higher risk may need some vaccines every year.")
        case .seriesMayContinueLongerAtHigherRisk: String(localized: "Where the risk is higher, the first series can run longer.")
        case .guidelinesDifferOnTiming: String(localized: "Guidelines differ on some of this timing.")
        case .cityRulesVary: String(localized: "Rabies rules vary from city to city.")
        }
    }

    static func sourceNote(_ id: ReferenceID) -> String? {
        if id == .wsava2024Vaccination {
            return String(localized: "core vaccines and timing")
        }
        if id == .chinaAnimalEpidemicPreventionLaw {
            return String(localized: "rabies vaccination for dogs; city rules vary, so check your local rule")
        }
        return nil
    }
}

enum CareParasiteText {
    static func source(_ source: ParasiteSource) -> String {
        switch source {
        case .esccap: "ESCCAP"
        case .capc: "CAPC"
        case .troccap: "TroCCAP"
        }
    }

    static func target(_ target: ParasiteTarget) -> String {
        switch target {
        case .intestinalWorms: String(localized: "Intestinal worms")
        case .tapeworms: String(localized: "Tapeworms")
        case .heartworm: String(localized: "Heartworm")
        case .fleas: String(localized: "Fleas")
        case .ticks: String(localized: "Ticks")
        case .broadSpectrum: String(localized: "Broad-spectrum parasite control")
        }
    }

    static func schedule(_ schedule: ParasiteSchedule) -> String {
        switch schedule {
        case .everyWeeks(let weeks): String(localized: "every \(weeks) weeks")
        case .monthly: String(localized: "monthly")
        case .timesPerYear(let low, let high):
            low == high ? String(localized: "\(low) times a year") : String(localized: "\(low) to \(high) times a year")
        case .atLeastTimesPerYear(let times): String(localized: "at least \(times) times a year")
        case .regularlyWithoutStatedInterval: String(localized: "regularly, with no interval stated")
        case .accordingToProductLabel: String(localized: "as the product label says")
        case .yearRound: String(localized: "all year round")
        case .yearRoundMayBeNeeded: String(localized: "all year round may be needed")
        case .monthlyThroughMosquitoSeason(let days): String(localized: "monthly through the mosquito season and for \(days) days after it")
        case .throughTickActivePeriod: String(localized: "through the months when ticks are active")
        }
    }

    static func condition(_ condition: ParasiteCondition) -> String? {
        switch condition {
        case .always: nil
        case .indoorOnly: String(localized: "for pets that stay indoors")
        case .outdoorAccess: String(localized: "for pets that go outdoors")
        case .outdoorAccessEatsSlugsSnailsOrGrass: String(localized: "for pets that go outdoors and eat slugs, snails or grass")
        case .outdoorAccessHuntsOrEatsRawMeat: String(localized: "for pets that go outdoors and hunt or eat raw meat")
        case .freeRoaming: String(localized: "for free-roaming pets")
        case .riskContinues: String(localized: "while the risk continues")
        case .riskUnknown: String(localized: "when the risk isn’t known")
        case .whereHeartwormIsEndemic: String(localized: "where heartworm is found")
        case .whenYearRoundControlIsNotKept: String(localized: "when year-round control isn’t kept up")
        case .outdoorOrContaminatedSetting: String(localized: "for outdoor or contaminated settings")
        }
    }

    static func end(_ end: ParasiteEndPoint) -> String {
        switch end {
        case .ageInWeeks(let weeks): String(localized: "until \(weeks) weeks of age")
        case .ageInMonths(let months): String(localized: "until \(months) months of age")
        case .twoWeeksAfterWeaning: String(localized: "until two weeks after weaning")
        case .regularControlBegins: String(localized: "until regular control begins")
        }
    }

    static func sentence(_ fact: ParasiteFact) -> String {
        var parts: [String] = [schedule(fact.schedule)]
        if let start = fact.startsAtWeeks { parts.append(String(localized: "from \(start) weeks of age")) }
        if let endPoint = fact.endsAt { parts.append(end(endPoint)) }
        if let conditionText = condition(fact.condition) { parts.append(conditionText) }
        return String(localized: "\(target(fact.target)): \(parts.joined(separator: ", ")). (\(source(fact.source)))")
    }

    static func intro(_ result: ParasiteGuidanceResult, region: Region) -> String {
        switch result.recommendation {
        case .askVet:
            return String(localized: "Published parasite guidelines differ by region, and none is matched to where you live. Ask your vet what applies locally.")
        case .discussRegionalGuidanceWithVet:
            if result.regionalSourceIsApproximateFit {
                return String(localized: "No guideline is written for \(region.label). The closest published one is shown here as background to talk through with your vet.")
            }
            return String(localized: "This is what the guideline for \(region.label) says, as background to talk through with your vet.")
        }
    }
}
