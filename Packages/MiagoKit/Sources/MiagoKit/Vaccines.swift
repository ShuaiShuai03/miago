import Foundation

public struct VaccineRecord: Codable, Hashable, Sendable {
    public var type: VaccineType
    public var date: Date

    public init(type: VaccineType, date: Date) {
        self.type = type
        self.date = date
    }
}

public enum VaccineStepKind: String, Codable, CaseIterable, Sendable {
    case coreSeriesDose
    case coreInitialDose
    case coreSecondDose
    case coreFirstBooster
    case coreAdultBooster
    case coreLoggedDose
    case rabiesFirstDose
    case rabiesBooster
    case rabiesLocalRule
    case leptospirosisDiscussion
    case felineLeukaemiaDiscussion
}

public enum VaccineStepState: String, Codable, CaseIterable, Sendable {
    case done
    case dueNow
    case upcoming
    case overdue
    case askVet
}

public enum VaccineBasis: Codable, Hashable, Sendable {
    case logged
    case coreSeries(notBeforeWeeks: Int, intervalWeeksLow: Int, intervalWeeksHigh: Int, finalDoseAtOrAfterWeeks: Int)
    case coreInitialAfterSixteenWeeks(atOrAfterWeeks: Int)
    case coreSecondDoseForAdultCats(intervalWeeksLow: Int, intervalWeeksHigh: Int)
    case coreFirstBooster(considerFromWeeks: Int)
    case coreAdultBooster(atAgeYears: Int, notMoreOftenThanYears: Int)
    case rabiesMainlandChinaDogs(firstDoseAtMonths: Int, boosterEveryYears: Int)
    case rabiesLocalLaw
    case leptospirosisWhereEndemic
    case felineLeukaemiaWhereEndemic(underOneYear: Bool, outdoorAccess: Bool)
}

public enum VaccineCaveat: String, Codable, CaseIterable, Sendable {
    case vetPlanComesFirst
    case localLawComesFirstForRabies
    case productLeafletMayDiffer
    case higherRiskCatsMayNeedAnnual
    case seriesMayContinueLongerAtHigherRisk
    case guidelinesDifferOnTiming
    case cityRulesVary
    case birthDateMissing
}

public struct VaccineStep: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var kind: VaccineStepKind
    public var vaccine: VaccineType
    public var doseNumber: Int?
    public var state: VaccineStepState
    public var dueWindow: DateWindow?
    public var discussFrom: Date?
    public var givenDate: Date?
    public var basis: VaccineBasis
    public var caveats: [VaccineCaveat]
    public var references: [ReferenceID]

    public init(
        id: String,
        kind: VaccineStepKind,
        vaccine: VaccineType,
        doseNumber: Int? = nil,
        state: VaccineStepState,
        dueWindow: DateWindow? = nil,
        discussFrom: Date? = nil,
        givenDate: Date? = nil,
        basis: VaccineBasis,
        caveats: [VaccineCaveat] = [],
        references: [ReferenceID]
    ) {
        self.id = id
        self.kind = kind
        self.vaccine = vaccine
        self.doseNumber = doseNumber
        self.state = state
        self.dueWindow = dueWindow
        self.discussFrom = discussFrom
        self.givenDate = givenDate
        self.basis = basis
        self.caveats = caveats
        self.references = references
    }

    public var sortDate: Date? {
        givenDate ?? dueWindow?.earliest ?? discussFrom
    }
}

public struct VaccinePlan: Codable, Hashable, Sendable {
    public var steps: [VaccineStep]
    public var caveats: [VaccineCaveat]
    public var needsBirthDate: Bool
    public var references: [ReferenceID]

    public init(steps: [VaccineStep], caveats: [VaccineCaveat], needsBirthDate: Bool, references: [ReferenceID]) {
        self.steps = steps
        self.caveats = caveats
        self.needsBirthDate = needsBirthDate
        self.references = references
    }

    public func steps(in state: VaccineStepState) -> [VaccineStep] {
        steps.filter { $0.state == state }
    }

    public func count(of state: VaccineStepState) -> Int {
        steps.filter { $0.state == state }.count
    }

    public var nextStep: VaccineStep? {
        steps.first { $0.state == .overdue } ?? steps.first { $0.state == .dueNow } ?? steps.first { $0.state == .upcoming }
    }

    public var hasLoggedDoses: Bool {
        steps.contains { $0.state == .done }
    }
}

public enum Vaccines {
    public static let coreSeriesNotBeforeWeeks = 6
    public static let coreSeriesStartByWeeks = 8
    public static let coreSeriesIntervalWeeksLow = 3
    public static let coreSeriesIntervalWeeksHigh = 4
    public static let coreSeriesFinalDoseAtOrAfterWeeks = 16
    public static let coreFirstBoosterConsiderFromWeeks = 26
    public static let coreFirstBoosterOlderPracticeLatestMonths = 16
    public static let coreAdultBoosterAtAgeYears = 3
    public static let coreAdultBoosterMinimumIntervalYears = 3
    public static let adultCatSecondDoseWeeksLow = 2
    public static let adultCatSecondDoseWeeksHigh = 4
    public static let felineLeukaemiaYoungCatMonths = 12
    public static let mainlandChinaDogRabiesFirstDoseMonthsNeedingVerification = 3
    public static let mainlandChinaDogRabiesBoosterYearsNeedingVerification = 1

    private static let seriesBasis = VaccineBasis.coreSeries(
        notBeforeWeeks: coreSeriesNotBeforeWeeks,
        intervalWeeksLow: coreSeriesIntervalWeeksLow,
        intervalWeeksHigh: coreSeriesIntervalWeeksHigh,
        finalDoseAtOrAfterWeeks: coreSeriesFinalDoseAtOrAfterWeeks
    )
    private static let adultBasis = VaccineBasis.coreAdultBooster(atAgeYears: coreAdultBoosterAtAgeYears, notMoreOftenThanYears: coreAdultBoosterMinimumIntervalYears)
    private static let wsava: [ReferenceID] = [.wsava2024Vaccination]

    public static func plan(profile: PetProfile, records: [VaccineRecord], now: Date, calendar: Calendar) -> VaccinePlan {
        let today = calendar.startOfDay(for: now)
        let birth = profile.birthDate.map { calendar.startOfDay(for: $0) }
        var steps = coreSteps(profile: profile, birth: birth, records: records, today: today, calendar: calendar)
        steps += rabiesSteps(profile: profile, birth: birth, records: records, today: today, calendar: calendar)
        steps += discussionSteps(profile: profile, birth: birth, today: today, calendar: calendar)
        let ordered = steps.enumerated().sorted { lhs, rhs in
            let left = lhs.element.sortDate ?? .distantFuture
            let right = rhs.element.sortDate ?? .distantFuture
            return left == right ? lhs.offset < rhs.offset : left < right
        }.map(\.element)
        var caveats: [VaccineCaveat] = [.vetPlanComesFirst, .localLawComesFirstForRabies, .productLeafletMayDiffer]
        if birth == nil { caveats.append(.birthDateMissing) }
        var references = wsava
        if profile.region == .mainlandChina, profile.species == .dog { references.append(.chinaAnimalEpidemicPreventionLaw) }
        return VaccinePlan(steps: ordered, caveats: caveats, needsBirthDate: birth == nil, references: references)
    }

    static func state(for window: DateWindow, today: Date, calendar: Calendar) -> VaccineStepState {
        if today < calendar.startOfDay(for: window.earliest) { return .upcoming }
        if let latest = window.latest, today > calendar.startOfDay(for: latest) { return .overdue }
        return .dueNow
    }

    private static func coreSteps(profile: PetProfile, birth: Date?, records: [VaccineRecord], today: Date, calendar: Calendar) -> [VaccineStep] {
        let dates = records.filter { $0.type == .coreCombination }.map(\.date).sorted()
        let adultCaveats: [VaccineCaveat] = profile.species == .cat ? [.higherRiskCatsMayNeedAnnual, .productLeafletMayDiffer] : [.productLeafletMayDiffer]
        var steps: [VaccineStep] = []
        guard let birth else {
            for (index, date) in dates.enumerated() {
                steps.append(VaccineStep(id: "core.logged.\(index + 1)", kind: .coreLoggedDose, vaccine: .coreCombination, doseNumber: index + 1, state: .done, givenDate: date, basis: .logged, references: wsava))
            }
            if let last = dates.last {
                let earliest = calendar.adding(.year, coreAdultBoosterMinimumIntervalYears, to: calendar.startOfDay(for: last))
                steps.append(VaccineStep(id: "core.adultBooster.1", kind: .coreAdultBooster, vaccine: .coreCombination, doseNumber: 1, state: today < earliest ? .upcoming : .dueNow, dueWindow: DateWindow(earliest: earliest), basis: adultBasis, caveats: adultCaveats + [.birthDateMissing], references: wsava))
            } else {
                steps.append(VaccineStep(id: "core.initial", kind: .coreInitialDose, vaccine: .coreCombination, doseNumber: 1, state: .askVet, basis: .coreInitialAfterSixteenWeeks(atOrAfterWeeks: coreSeriesFinalDoseAtOrAfterWeeks), caveats: [.birthDateMissing], references: wsava))
            }
            return steps
        }

        let finalAge = calendar.adding(days: coreSeriesFinalDoseAtOrAfterWeeks * 7, to: birth)
        let boosterAge = calendar.adding(days: coreFirstBoosterConsiderFromWeeks * 7, to: birth)
        var seriesCount = 0
        var seriesComplete = false
        var initialWasFirstEver = false
        var finalDay: Date?
        var secondDoseDone = false
        var firstBoosterDone = false
        var boosterCount = 0

        for date in dates {
            let day = calendar.startOfDay(for: date)
            if !seriesComplete {
                seriesCount += 1
                if day < finalAge {
                    steps.append(VaccineStep(id: "core.series.\(seriesCount)", kind: .coreSeriesDose, vaccine: .coreCombination, doseNumber: seriesCount, state: .done, givenDate: date, basis: seriesBasis, references: wsava))
                } else {
                    seriesComplete = true
                    finalDay = day
                    if seriesCount == 1 {
                        initialWasFirstEver = true
                        steps.append(VaccineStep(id: "core.initial", kind: .coreInitialDose, vaccine: .coreCombination, doseNumber: 1, state: .done, givenDate: date, basis: .coreInitialAfterSixteenWeeks(atOrAfterWeeks: coreSeriesFinalDoseAtOrAfterWeeks), references: wsava))
                    } else {
                        steps.append(VaccineStep(id: "core.series.\(seriesCount)", kind: .coreSeriesDose, vaccine: .coreCombination, doseNumber: seriesCount, state: .done, givenDate: date, basis: seriesBasis, references: wsava))
                    }
                }
            } else if profile.species == .cat, initialWasFirstEver, !secondDoseDone {
                secondDoseDone = true
                steps.append(VaccineStep(id: "core.second", kind: .coreSecondDose, vaccine: .coreCombination, doseNumber: 2, state: .done, givenDate: date, basis: .coreSecondDoseForAdultCats(intervalWeeksLow: adultCatSecondDoseWeeksLow, intervalWeeksHigh: adultCatSecondDoseWeeksHigh), references: wsava))
            } else if let finalDay, finalDay < boosterAge, !firstBoosterDone {
                firstBoosterDone = true
                steps.append(VaccineStep(id: "core.firstBooster", kind: .coreFirstBooster, vaccine: .coreCombination, state: .done, givenDate: date, basis: .coreFirstBooster(considerFromWeeks: coreFirstBoosterConsiderFromWeeks), references: wsava))
            } else {
                boosterCount += 1
                steps.append(VaccineStep(id: "core.adultBooster.\(boosterCount)", kind: .coreAdultBooster, vaccine: .coreCombination, doseNumber: boosterCount, state: .done, givenDate: date, basis: adultBasis, references: wsava))
            }
        }

        let lastDay = dates.last.map { calendar.startOfDay(for: $0) }
        var adultEarliest: Date?
        if let lastDay {
            let ageAtLastMonths = calendar.monthCount(from: birth, to: lastDay)
            adultEarliest = ageAtLastMonths <= coreFirstBoosterOlderPracticeLatestMonths
                ? calendar.adding(.year, coreAdultBoosterAtAgeYears, to: birth)
                : calendar.adding(.year, coreAdultBoosterMinimumIntervalYears, to: lastDay)
        } else if today < finalAge {
            adultEarliest = calendar.adding(.year, coreAdultBoosterAtAgeYears, to: birth)
        }

        if !seriesComplete {
            if dates.isEmpty, today >= finalAge {
                steps.append(VaccineStep(id: "core.initial", kind: .coreInitialDose, vaccine: .coreCombination, doseNumber: 1, state: .dueNow, dueWindow: DateWindow(earliest: finalAge), basis: .coreInitialAfterSixteenWeeks(atOrAfterWeeks: coreSeriesFinalDoseAtOrAfterWeeks), caveats: [.productLeafletMayDiffer], references: wsava))
                if profile.species == .cat {
                    steps.append(VaccineStep(id: "core.second", kind: .coreSecondDose, vaccine: .coreCombination, doseNumber: 2, state: .upcoming, basis: .coreSecondDoseForAdultCats(intervalWeeksLow: adultCatSecondDoseWeeksLow, intervalWeeksHigh: adultCatSecondDoseWeeksHigh), caveats: [.productLeafletMayDiffer], references: wsava))
                }
            } else {
                var number = seriesCount + 1
                var earliest: Date
                var latest: Date
                if let lastDay {
                    earliest = calendar.adding(days: coreSeriesIntervalWeeksLow * 7, to: lastDay)
                    latest = calendar.adding(days: coreSeriesIntervalWeeksHigh * 7, to: lastDay)
                } else {
                    earliest = calendar.adding(days: coreSeriesNotBeforeWeeks * 7, to: birth)
                    latest = calendar.adding(days: coreSeriesStartByWeeks * 7, to: birth)
                }
                var isFirstPending = true
                var guardCount = 0
                while guardCount < 8 {
                    guardCount += 1
                    let isFinal = latest >= finalAge || (isFirstPending && today >= finalAge)
                    if isFinal {
                        earliest = max(earliest, finalAge)
                        latest = max(latest, finalAge)
                    }
                    let window = DateWindow(earliest: earliest, latest: latest)
                    steps.append(VaccineStep(
                        id: "core.series.\(number)",
                        kind: .coreSeriesDose,
                        vaccine: .coreCombination,
                        doseNumber: number,
                        state: isFirstPending ? state(for: window, today: today, calendar: calendar) : .upcoming,
                        dueWindow: window,
                        basis: seriesBasis,
                        caveats: isFinal ? [.seriesMayContinueLongerAtHigherRisk, .guidelinesDifferOnTiming] : [.guidelinesDifferOnTiming],
                        references: wsava
                    ))
                    if isFinal { break }
                    let nominal = isFirstPending ? max(latest, today) : latest
                    earliest = calendar.adding(days: coreSeriesIntervalWeeksLow * 7, to: nominal)
                    latest = calendar.adding(days: coreSeriesIntervalWeeksHigh * 7, to: nominal)
                    number += 1
                    isFirstPending = false
                }
            }
        } else if profile.species == .cat, initialWasFirstEver, !secondDoseDone, let finalDay {
            let window = DateWindow(
                earliest: calendar.adding(days: adultCatSecondDoseWeeksLow * 7, to: finalDay),
                latest: calendar.adding(days: adultCatSecondDoseWeeksHigh * 7, to: finalDay)
            )
            let dated = state(for: window, today: today, calendar: calendar)
            steps.append(VaccineStep(id: "core.second", kind: .coreSecondDose, vaccine: .coreCombination, doseNumber: 2, state: dated == .overdue ? .askVet : dated, dueWindow: window, basis: .coreSecondDoseForAdultCats(intervalWeeksLow: adultCatSecondDoseWeeksLow, intervalWeeksHigh: adultCatSecondDoseWeeksHigh), caveats: [.productLeafletMayDiffer], references: wsava))
        }

        let adultIsDue = adultEarliest.map { today >= $0 } ?? false
        let firstBoosterApplies: Bool
        if seriesComplete {
            firstBoosterApplies = (finalDay.map { $0 < boosterAge } ?? false) && !firstBoosterDone && boosterCount == 0
        } else {
            firstBoosterApplies = today < boosterAge
        }
        if firstBoosterApplies, !adultIsDue {
            steps.append(VaccineStep(
                id: "core.firstBooster",
                kind: .coreFirstBooster,
                vaccine: .coreCombination,
                state: today < boosterAge ? .upcoming : .askVet,
                discussFrom: boosterAge,
                basis: .coreFirstBooster(considerFromWeeks: coreFirstBoosterConsiderFromWeeks),
                caveats: [.guidelinesDifferOnTiming],
                references: wsava
            ))
        }

        if let adultEarliest, seriesComplete || !adultIsDue {
            steps.append(VaccineStep(
                id: "core.adultBooster.\(boosterCount + 1)",
                kind: .coreAdultBooster,
                vaccine: .coreCombination,
                doseNumber: boosterCount + 1,
                state: adultIsDue ? .dueNow : .upcoming,
                dueWindow: DateWindow(earliest: adultEarliest),
                basis: adultBasis,
                caveats: adultCaveats,
                references: wsava
            ))
        }
        return steps
    }

    private static func rabiesSteps(profile: PetProfile, birth: Date?, records: [VaccineRecord], today: Date, calendar: Calendar) -> [VaccineStep] {
        let dates = records.filter { $0.type == .rabies }.map(\.date).sorted()
        let isMainlandChinaDog = profile.region == .mainlandChina && profile.species == .dog
        let chinaBasis = VaccineBasis.rabiesMainlandChinaDogs(
            firstDoseAtMonths: mainlandChinaDogRabiesFirstDoseMonthsNeedingVerification,
            boosterEveryYears: mainlandChinaDogRabiesBoosterYearsNeedingVerification
        )
        let references: [ReferenceID] = isMainlandChinaDog ? [.chinaAnimalEpidemicPreventionLaw, .wsava2024Vaccination] : wsava
        let doneBasis: VaccineBasis = isMainlandChinaDog ? chinaBasis : .rabiesLocalLaw
        var steps: [VaccineStep] = []
        for (index, date) in dates.enumerated() {
            if index == 0 {
                steps.append(VaccineStep(id: "rabies.first", kind: .rabiesFirstDose, vaccine: .rabies, doseNumber: 1, state: .done, givenDate: date, basis: doneBasis, references: references))
            } else {
                steps.append(VaccineStep(id: "rabies.booster.\(index)", kind: .rabiesBooster, vaccine: .rabies, doseNumber: index, state: .done, givenDate: date, basis: doneBasis, references: references))
            }
        }
        guard isMainlandChinaDog else {
            steps.append(VaccineStep(id: "rabies.localRule", kind: .rabiesLocalRule, vaccine: .rabies, state: .askVet, basis: .rabiesLocalLaw, caveats: [.localLawComesFirstForRabies, .productLeafletMayDiffer], references: references))
            return steps
        }
        let caveats: [VaccineCaveat] = [.localLawComesFirstForRabies, .cityRulesVary, .productLeafletMayDiffer]
        if let last = dates.last {
            let due = calendar.adding(.year, mainlandChinaDogRabiesBoosterYearsNeedingVerification, to: calendar.startOfDay(for: last))
            let window = DateWindow(earliest: due, latest: calendar.endOfDay(due))
            steps.append(VaccineStep(id: "rabies.booster.\(dates.count)", kind: .rabiesBooster, vaccine: .rabies, doseNumber: dates.count, state: state(for: window, today: today, calendar: calendar), dueWindow: window, basis: chinaBasis, caveats: caveats, references: references))
        } else if let birth {
            let earliest = calendar.adding(.month, mainlandChinaDogRabiesFirstDoseMonthsNeedingVerification, to: birth)
            steps.append(VaccineStep(id: "rabies.first", kind: .rabiesFirstDose, vaccine: .rabies, doseNumber: 1, state: today < earliest ? .upcoming : .dueNow, dueWindow: DateWindow(earliest: earliest), basis: chinaBasis, caveats: caveats, references: references))
        } else {
            steps.append(VaccineStep(id: "rabies.first", kind: .rabiesFirstDose, vaccine: .rabies, doseNumber: 1, state: .askVet, basis: chinaBasis, caveats: caveats + [.birthDateMissing], references: references))
        }
        return steps
    }

    private static func discussionSteps(profile: PetProfile, birth: Date?, today: Date, calendar: Calendar) -> [VaccineStep] {
        switch profile.species {
        case .dog:
            return [VaccineStep(id: "leptospirosis", kind: .leptospirosisDiscussion, vaccine: .other, state: .askVet, basis: .leptospirosisWhereEndemic, caveats: [.guidelinesDifferOnTiming], references: wsava)]
        case .cat:
            let underOneYear = birth.map { calendar.monthCount(from: $0, to: today) < felineLeukaemiaYoungCatMonths } ?? false
            let outdoorAccess = profile.lifestyle != .indoors
            guard underOneYear || outdoorAccess else { return [] }
            return [VaccineStep(id: "felineLeukaemia", kind: .felineLeukaemiaDiscussion, vaccine: .other, state: .askVet, basis: .felineLeukaemiaWhereEndemic(underOneYear: underOneYear, outdoorAccess: outdoorAccess), caveats: [.guidelinesDifferOnTiming], references: wsava)]
        }
    }
}
