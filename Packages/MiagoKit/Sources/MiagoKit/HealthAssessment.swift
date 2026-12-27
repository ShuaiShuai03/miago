import Foundation

public enum HealthAssessment {
    public static let schemaVersion = 1

    public static func run(input: AssessmentInput, options: AssessmentOptions = .standard, now: Date, calendar: Calendar) -> AssessmentReport {
        let profile = input.profile
        let latestWeight = latestWeight(input: input, now: now)
        let lifeStage = LifeStages.stage(for: profile, at: now, calendar: calendar)

        var findings: [Finding] = []
        if let symptoms = symptomFinding(input: input, options: options, now: now, calendar: calendar) { findings.append(symptoms) }
        findings.append(medicineFinding(input: input, options: options, now: now, calendar: calendar))
        findings.append(bodyConditionFinding(input: input, weight: latestWeight))
        findings.append(weightTrendFinding(input: input, options: options, now: now, calendar: calendar))
        findings.append(treatFinding(input: input, weight: latestWeight, options: options, now: now, calendar: calendar))
        findings.append(vaccineFinding(input: input, now: now, calendar: calendar))
        findings.append(parasiteFinding(input: input, options: options, now: now, calendar: calendar))
        findings.append(intakeFinding(id: .appetite, topic: .appetite, logs: input.appetiteLogs, source: .appetiteLogs, logAction: .logAppetite, isWater: false, windowDays: options.intakeWindowDays, now: now, calendar: calendar))
        findings.append(intakeFinding(id: .water, topic: .water, logs: input.waterLogs, source: .waterLogs, logAction: .logWater, isWater: true, windowDays: options.intakeWindowDays, now: now, calendar: calendar))
        findings.append(dentalFinding(input: input, options: options, now: now, calendar: calendar))

        let order = FindingID.allCases
        let sorted = findings.sorted { lhs, rhs in
            if lhs.status != rhs.status { return lhs.status < rhs.status }
            return (order.firstIndex(of: lhs.id) ?? 0) < (order.firstIndex(of: rhs.id) ?? 0)
        }

        let hasBreedData = profile.expectedLifespanYears != nil || profile.sizeClass != nil
        return AssessmentReport(
            date: now,
            species: profile.species,
            findings: sorted,
            dataSources: dataSources(input: input),
            lifeStage: lifeStage,
            breedDataUsed: lifeStage?.breedDataUsed ?? false,
            breedDataIgnoredAsUnverified: hasBreedData && !profile.breedIsVerified
        )
    }

    static func latestWeight(input: AssessmentInput, now: Date) -> WeightSample? {
        let logged = input.weights.filter { $0.kilograms.isFinite && $0.kilograms > 0 && $0.date <= now }.max { $0.date < $1.date }
        if let logged { return logged }
        if let weight = input.profile.weightKg, weight.isFinite, weight > 0 { return WeightSample(date: now, kilograms: weight) }
        return nil
    }

    static func dataSources(input: AssessmentInput) -> [DataSourceUse] {
        var result = [DataSourceUse(source: .profile, entries: 1)]
        func add(_ source: AssessmentDataSource, _ dates: [Date]) {
            guard !dates.isEmpty else { return }
            result.append(DataSourceUse(source: source, entries: dates.count, latestDate: dates.max()))
        }
        add(.weights, input.weights.map(\.date))
        add(.bodyCondition, input.bodyCondition.map { [$0.date] } ?? [])
        add(.snackLogs, input.snackDays.map(\.day))
        add(.treatmentSchedules, input.treatments.map(\.schedule.startDate))
        add(.doseLogs, input.treatments.flatMap { $0.logs.map(\.scheduledDate) })
        add(.vaccineRecords, input.vaccineRecords.map(\.date))
        add(.symptomChecks, input.symptomChecks.map(\.date))
        add(.appetiteLogs, input.appetiteLogs.map(\.date))
        add(.waterLogs, input.waterLogs.map(\.date))
        add(.toothBrushingLogs, input.toothBrushingDates)
        return result
    }

    static func chart(for species: Species) -> ReferenceID {
        species == .dog ? .wsavaBodyConditionDog : .wsavaBodyConditionCat
    }

    static func bodyConditionFinding(input: AssessmentInput, weight: WeightSample?) -> Finding {
        let species = input.profile.species
        let references: [ReferenceID] = [.aaha2021Nutrition, chart(for: species), .wsavaNutrition]
        var evidence: [DataPoint] = []
        if let weight { evidence.append(DataPoint(kind: .latestWeight, value: .number(weight.kilograms), unit: .kilograms, date: weight.date)) }
        guard let sample = input.bodyCondition else {
            return Finding(id: .bodyCondition, topic: .weight, status: .notEnoughData, evidence: evidence, method: [.missingData(.bodyCondition)], references: references, actions: [.doBodyConditionCheck], caveats: [.guidanceNotDiagnosis])
        }
        let estimated = BodyCondition.estimatedScore(ribs: sample.ribs, waist: sample.waist, tummy: sample.tummy)
        let score = sample.score ?? estimated
        let assessment = BodyCondition.assess(score: score, species: species, weightKg: weight?.kilograms, isOwnerEstimate: true)
        evidence.append(DataPoint(kind: .bodyConditionScore, value: .count(assessment.score), unit: .scoreOutOfNine, date: sample.date))
        evidence.append(DataPoint(kind: .ribFeel, value: .code(sample.ribs.rawValue), date: sample.date))
        evidence.append(DataPoint(kind: .waistView, value: .code(sample.waist.rawValue), date: sample.date))
        evidence.append(DataPoint(kind: .tummyView, value: .code(sample.tummy.rawValue), date: sample.date))

        var method: [MethodStep] = []
        if sample.score == nil || sample.score == estimated {
            method.append(.ownerCheckMappedToScore(ribsPoints: BodyCondition.points(sample.ribs), waistPoints: BodyCondition.points(sample.waist), tummyPoints: BodyCondition.points(sample.tummy), score: assessment.score))
        } else {
            method.append(.recordedScoreUsed(score: assessment.score))
        }
        method.append(.scoreComparedToIdeal(score: assessment.score, idealLow: assessment.idealLow, idealHigh: assessment.idealHigh, overIdealFrom: BodyCondition.overIdealFromScore))
        if assessment.pointsAboveIdeal > 0 {
            method.append(.percentOverIdeal(pointsAboveIdeal: assessment.pointsAboveIdeal, percentPerPoint: BodyCondition.percentOverIdealPerPoint, percent: assessment.percentOverIdeal))
            evidence.append(DataPoint(kind: .percentOverIdeal, value: .number(assessment.percentOverIdeal), unit: .percent, date: sample.date))
            if let weight, let ideal = assessment.estimatedIdealWeightKg {
                method.append(.idealWeightEstimated(currentKg: weight.kilograms, percentOverIdeal: assessment.percentOverIdeal, idealKg: ideal))
                evidence.append(DataPoint(kind: .estimatedIdealWeight, value: .number(ideal), unit: .kilograms, date: sample.date))
            }
        }

        var caveats: [FindingCaveat] = [.guidanceNotDiagnosis, .ownerEstimate, .ownerCheckCannotShowUnderIdeal]
        if assessment.caveats.contains(.fourIsUnderIdealOnWsavaCatChart) { caveats.append(.catScoreFourIsLeanAndNotAProblem) }
        if assessment.caveats.contains(.sixMayBeAcceptableInSomeCats) { caveats.append(.catScoreSixMayBeAcceptable) }

        var alternatives: [AlternativeRange] = []
        if species == .cat {
            alternatives = [
                AlternativeRange(kind: .idealBodyConditionScore, low: 5, high: 5, unit: .scoreOutOfNine, reference: .wsavaBodyConditionCat),
                AlternativeRange(kind: .idealBodyConditionScore, low: 4, high: 5, unit: .scoreOutOfNine, reference: .aaha2021Nutrition)
            ]
        }

        let status: FindingStatus
        let actions: [SuggestedAction]
        switch assessment.category {
        case .overIdeal:
            status = .watch
            actions = [.talkToVetAboutWeight, .keepTreatsWithinAllowance, .logWeightRegularly]
        case .underIdeal:
            status = .watch
            actions = [.talkToVetAboutWeight, .logWeightRegularly]
        case .ideal, .lean:
            status = .onTrack
            actions = [.keepGoing, .logWeightRegularly]
        }
        return Finding(id: .bodyCondition, topic: .weight, status: status, evidence: evidence, method: method, references: references, actions: actions, alternativeRanges: alternatives, caveats: caveats)
    }

    static func weightTrendFinding(input: AssessmentInput, options: AssessmentOptions, now: Date, calendar: Calendar) -> Finding {
        let references: [ReferenceID] = [.aaha2014WeightManagement, .aaha2021Nutrition]
        let caveats: [FindingCaveat] = [.guidanceNotDiagnosis, .lossRateNotConfirmedInFullGuideline]
        let usable = input.weights.filter { $0.kilograms.isFinite && $0.kilograms > 0 && $0.date <= now }
        guard let trend = BodyCondition.trend(weights: usable, windowDays: options.weightTrendWindowDays, now: now, calendar: calendar) else {
            let evidence = [DataPoint(kind: .weightsLogged, value: .count(usable.count), date: usable.map(\.date).max())]
            return Finding(id: .weightTrend, topic: .weight, status: .notEnoughData, evidence: evidence, method: [.missingData(.weights)], references: references, actions: [usable.isEmpty ? .logWeight : .logWeightRegularly], caveats: caveats)
        }
        var evidence = [
            DataPoint(kind: .earlierWeight, value: .number(trend.startKg), unit: .kilograms, date: trend.startDate),
            DataPoint(kind: .latestWeight, value: .number(trend.endKg), unit: .kilograms, date: trend.endDate),
            DataPoint(kind: .weightChange, value: .number(trend.percentChange), unit: .percent, date: trend.endDate)
        ]
        if let rate = trend.percentPerWeek {
            evidence.append(DataPoint(kind: .weightChangePerWeek, value: .number(rate), unit: .percentPerWeek, date: trend.endDate))
        }
        var method: [MethodStep] = [.weightChange(fromKg: trend.startKg, toKg: trend.endKg, days: trend.days, percent: trend.percentChange, percentPerWeek: trend.percentPerWeek)]
        let status: FindingStatus
        let actions: [SuggestedAction]
        switch BodyCondition.lossRateCheck(trend: trend, species: input.profile.species) {
        case let .fasterThanGuideline(rate, low, high):
            method.append(.lossRateCompared(percentPerWeek: rate, guidelineLow: low, guidelineHigh: high))
            status = .watch
            actions = [.talkToVetAboutWeight, .logWeightRegularly]
        case let .withinGuideline(rate, low, high), let .slowerThanGuideline(rate, low, high):
            method.append(.lossRateCompared(percentPerWeek: rate, guidelineLow: low, guidelineHigh: high))
            status = .onTrack
            actions = [.logWeightRegularly]
        case .notLosing, .noGuidelineAvailable:
            method.append(.noThresholdApplied(.noVerifiedThresholdForGainOrSlowChange))
            status = .onTrack
            actions = [.logWeightRegularly]
        case let .spanTooShort(days, minimumDays):
            method.append(.spanTooShortForRate(days: days, minimumDays: minimumDays))
            status = .notEnoughData
            actions = [.logWeightRegularly]
        case .notEnoughData:
            method.append(.missingData(.weights))
            status = .notEnoughData
            actions = [.logWeightRegularly]
        }
        return Finding(id: .weightTrend, topic: .weight, status: status, evidence: evidence, method: method, references: references, actions: actions, caveats: caveats)
    }

    static func treatFinding(input: AssessmentInput, weight: WeightSample?, options: AssessmentOptions, now: Date, calendar: Calendar) -> Finding {
        let references: [ReferenceID] = [.aaha2021Nutrition, .wsavaNutrition, input.profile.species == .dog ? .wsavaTreatGuideDog : .wsavaTreatGuideCat]
        guard let weight, let estimate = Nutrition.energyEstimate(profile: input.profile, weightKg: weight.kilograms, now: now, calendar: calendar) else {
            return Finding(id: .treats, topic: .treats, status: .notEnoughData, evidence: [], method: [.missingData(.weights)], references: references, actions: [.logWeight], caveats: [.guidanceNotDiagnosis])
        }
        let allowance = Nutrition.treatAllowance(for: estimate)
        let window = Nutrition.snackWindow(entries: input.snackDays, allowanceKcal: allowance.kcal, lastDays: options.snackWindowDays, now: now, calendar: calendar)
        let today = calendar.startOfDay(for: now)
        let todayKcal = Nutrition.dailyTotals(input.snackDays, calendar: calendar).first { $0.day == today }?.kcal ?? 0
        var evidence = [
            DataPoint(kind: .latestWeight, value: .number(weight.kilograms), unit: .kilograms, date: weight.date),
            DataPoint(kind: .restingEnergy, value: .number(estimate.restingKcal), unit: .kilocaloriesPerDay),
            DataPoint(kind: .dailyEnergyLow, value: .number(estimate.dailyKcalLow), unit: .kilocaloriesPerDay),
            DataPoint(kind: .dailyEnergyHigh, value: .number(estimate.dailyKcalHigh), unit: .kilocaloriesPerDay),
            DataPoint(kind: .treatAllowance, value: .number(allowance.kcal), unit: .kilocaloriesPerDay)
        ]
        var method: [MethodStep] = [
            .restingEnergy(weightKg: estimate.weightKg, coefficient: Nutrition.restingEnergyCoefficient, exponent: Nutrition.restingEnergyExponent, kcal: estimate.restingKcal),
            .dailyEnergy(rule: estimate.factor.rule, factorLow: estimate.factor.low, factorHigh: estimate.factor.high, kcalLow: estimate.dailyKcalLow, kcalHigh: estimate.dailyKcalHigh),
            .treatAllowance(fractionOfDailyEnergy: allowance.fractionOfDailyEnergy, kcal: allowance.kcal, upperKcal: allowance.upperKcal)
        ]
        var caveats: [FindingCaveat] = [.guidanceNotDiagnosis, .energyEstimateIsApproximate]
        if !estimate.ageWasKnown { caveats.append(.lifeStageAssumedAdult) }
        var alternatives = [AlternativeRange(kind: .treatAllowance, low: allowance.kcal, high: allowance.upperKcal, unit: .kilocaloriesPerDay, reference: .aaha2021Nutrition)]
        if input.profile.species == .dog, estimate.factor.rule == .neuteredAdult {
            alternatives.append(AlternativeRange(kind: .neuteredAdultEnergyFactor, low: 1.6, high: 1.6, reference: .petNutritionAlliance))
        }
        guard window.daysLogged > 0 else {
            method.append(.missingData(.snackLogs))
            return Finding(id: .treats, topic: .treats, status: .notEnoughData, evidence: evidence, method: method, references: references + [.petNutritionAlliance], actions: [.logSnacks], alternativeRanges: alternatives, caveats: caveats)
        }
        evidence.append(DataPoint(kind: .snackEnergyToday, value: .number(todayKcal), unit: .kilocalories, date: today))
        evidence.append(DataPoint(kind: .snackHighestDay, value: .number(window.highestDayKcal), unit: .kilocalories))
        evidence.append(DataPoint(kind: .snackDaysLogged, value: .count(window.daysLogged), unit: .days))
        evidence.append(DataPoint(kind: .snackDaysOverAllowance, value: .count(window.daysOver), unit: .days, date: window.overDays.max()))
        method.append(.snackDaysCompared(daysOver: window.daysOver, daysLogged: window.daysLogged, windowDays: window.windowDays, allowanceKcal: allowance.kcal))
        let isOver = window.daysOver > 0
        return Finding(
            id: .treats,
            topic: .treats,
            status: isOver ? .watch : .onTrack,
            evidence: evidence,
            method: method,
            references: references + [.petNutritionAlliance],
            actions: isOver ? [.keepTreatsWithinAllowance, .logSnacks] : [.keepGoing],
            alternativeRanges: alternatives,
            caveats: caveats
        )
    }

    static func doseFinding(id: FindingID, topic: FindingTopic, kind: TreatmentKind, input: AssessmentInput, windowDays: Int, now: Date, calendar: Calendar) -> Finding? {
        let courses = input.treatments.filter { $0.schedule.kind == kind }
        let from = calendar.adding(days: -max(1, windowDays), to: calendar.startOfDay(for: now))
        let relevant = courses.filter { $0.schedule.isActive || $0.logs.contains { $0.scheduledDate >= from } }
        guard !relevant.isEmpty else { return nil }
        var onTime = 0
        var late = 0
        var skipped = 0
        var missed = 0
        var overdueNow = 0
        for course in relevant {
            let summary = TreatmentScheduling.adherence(schedule: course.schedule, logs: course.logs, from: from, to: now, now: now, calendar: calendar)
            onTime += summary.givenOnTime
            late += summary.givenLate
            skipped += summary.skipped
            missed += summary.missed
            if let due = TreatmentScheduling.nextDue(schedule: course.schedule, logs: course.logs, now: now, calendar: calendar), due.state == .due, (due.daysOverdue ?? 0) >= 1 {
                overdueNow += 1
            }
        }
        let lastGiven = TreatmentScheduling.lastGivenDate(logs: relevant.flatMap(\.logs))
        var evidence = [
            DataPoint(kind: .activeSchedules, value: .count(relevant.filter(\.schedule.isActive).count)),
            DataPoint(kind: .dosesGivenOnTime, value: .count(onTime), unit: .doses),
            DataPoint(kind: .dosesGivenLate, value: .count(late), unit: .doses),
            DataPoint(kind: .dosesSkipped, value: .count(skipped), unit: .doses),
            DataPoint(kind: .dosesMissed, value: .count(missed), unit: .doses),
            DataPoint(kind: .dosesOverdueNow, value: .count(overdueNow), unit: .doses)
        ]
        if let lastGiven { evidence.append(DataPoint(kind: .lastDoseGivenDate, value: .date(lastGiven), date: lastGiven)) }
        let method: [MethodStep] = [.dosesCounted(givenOnTime: onTime, givenLate: late, skipped: skipped, missed: missed, overdueNow: overdueNow, windowDays: windowDays)]
        let references = parasiteReferences(profile: input.profile, now: now, calendar: calendar)
        let caveats: [FindingCaveat] = [.guidanceNotDiagnosis, .basedOnOwnerEnteredSchedule, .neverDoubleADose, .regionalGuidanceDiffers]
        let status: FindingStatus
        let actions: [SuggestedAction]
        if missed > 0 || overdueNow > 0 || skipped > 0 {
            status = .watch
            actions = overdueNow > 0 ? [.logDueDose, .askVetAboutMissedDoses] : [.askVetAboutMissedDoses]
        } else if onTime + late == 0 {
            status = .notEnoughData
            actions = [.logDueDose]
        } else {
            status = .onTrack
            actions = [.keepGoing]
        }
        return Finding(id: id, topic: topic, status: status, evidence: evidence, method: method, references: references, actions: actions, caveats: caveats)
    }

    struct DoseTally {
        var courses = 0
        var activeCourses = 0
        var onTime = 0
        var late = 0
        var skipped = 0
        var skippedOnVetAdvice = 0
        var missed = 0
        var notYetDue = 0
        var overdueNow = 0
        var lastGiven: Date?

        var scheduled: Int { onTime + late + skipped + skippedOnVetAdvice + missed + notYetDue }
    }

    static func doseTally(kinds: [TreatmentKind], input: AssessmentInput, windowDays: Int, now: Date, calendar: Calendar) -> DoseTally {
        let from = calendar.adding(days: -max(1, windowDays), to: calendar.startOfDay(for: now))
        let relevant = input.treatments.filter { course in
            kinds.contains(course.schedule.kind) && (course.schedule.isActive || course.logs.contains { $0.scheduledDate >= from })
        }
        var tally = DoseTally()
        tally.courses = relevant.count
        tally.activeCourses = relevant.filter(\.schedule.isActive).count
        for course in relevant {
            let summary = TreatmentScheduling.adherence(schedule: course.schedule, logs: course.logs, from: from, to: now, now: now, calendar: calendar)
            tally.onTime += summary.givenOnTime
            tally.late += summary.givenLate
            tally.skipped += summary.skipped
            tally.skippedOnVetAdvice += summary.skippedOnVetAdvice
            tally.missed += summary.missed
            tally.notYetDue += summary.pending
            if let due = TreatmentScheduling.nextDue(schedule: course.schedule, logs: course.logs, now: now, calendar: calendar), due.state == .due, (due.daysOverdue ?? 0) >= 1 {
                tally.overdueNow += 1
            }
        }
        tally.lastGiven = TreatmentScheduling.lastGivenDate(logs: relevant.flatMap(\.logs))
        return tally
    }

    static func medicineFinding(input: AssessmentInput, options: AssessmentOptions, now: Date, calendar: Calendar) -> Finding {
        let caveats: [FindingCaveat] = [.guidanceNotDiagnosis, .basedOnOwnerEnteredSchedule, .neverDoubleADose]
        let window = max(1, options.medicineWindowDays)
        let tally = doseTally(kinds: [.medicine, .parasite], input: input, windowDays: window, now: now, calendar: calendar)
        guard tally.courses > 0 else {
            return Finding(id: .medicines, topic: .medicines, status: .notEnoughData, evidence: [DataPoint(kind: .activeSchedules, value: .count(0))], method: [.missingData(.treatmentSchedules)], references: [], actions: [.enterMedicineScheduleIfAny], caveats: caveats)
        }
        var evidence = [
            DataPoint(kind: .activeSchedules, value: .count(tally.activeCourses)),
            DataPoint(kind: .dosesScheduled, value: .count(tally.scheduled), unit: .doses),
            DataPoint(kind: .dosesGivenOnTime, value: .count(tally.onTime), unit: .doses),
            DataPoint(kind: .dosesGivenLate, value: .count(tally.late), unit: .doses),
            DataPoint(kind: .dosesMissed, value: .count(tally.missed), unit: .doses),
            DataPoint(kind: .dosesSkipped, value: .count(tally.skipped + tally.skippedOnVetAdvice), unit: .doses),
            DataPoint(kind: .dosesOverdueNow, value: .count(tally.overdueNow), unit: .doses)
        ]
        if let lastGiven = tally.lastGiven { evidence.append(DataPoint(kind: .lastDoseGivenDate, value: .date(lastGiven), date: lastGiven)) }
        let method: [MethodStep] = [
            .dosesScheduled(courses: tally.courses, scheduled: tally.scheduled, notYetDue: tally.notYetDue, skippedOnVetAdvice: tally.skippedOnVetAdvice, windowDays: window),
            .dosesCounted(givenOnTime: tally.onTime, givenLate: tally.late, skipped: tally.skipped, missed: tally.missed, overdueNow: tally.overdueNow, windowDays: window)
        ]
        let status: FindingStatus
        let actions: [SuggestedAction]
        if tally.missed > 0 || tally.overdueNow > 0 || tally.skipped > 0 {
            status = .watch
            actions = [.logDueDose, .askVetBeforeChangingDoses]
        } else if tally.onTime + tally.late > 0 {
            status = .onTrack
            actions = [.keepGoing]
        } else {
            status = .notEnoughData
            actions = [.logDueDose]
        }
        return Finding(id: .medicines, topic: .medicines, status: status, evidence: evidence, method: method, references: [], actions: actions, caveats: caveats)
    }

    static func parasiteReferences(profile: PetProfile, now: Date, calendar: Calendar) -> [ReferenceID] {
        let guidance = ParasiteGuidance.guidance(for: profile, now: now, calendar: calendar)
        var references: [ReferenceID] = []
        let facts = guidance.facts.isEmpty ? guidance.otherSourceFacts : guidance.facts
        for fact in facts where !references.contains(fact.reference) {
            references.append(fact.reference)
        }
        return references
    }

    static func parasiteFinding(input: AssessmentInput, options: AssessmentOptions, now: Date, calendar: Calendar) -> Finding {
        if let finding = doseFinding(id: .parasites, topic: .parasites, kind: .parasite, input: input, windowDays: options.parasiteWindowDays, now: now, calendar: calendar) {
            return finding
        }
        let guidance = ParasiteGuidance.guidance(for: input.profile, now: now, calendar: calendar)
        return Finding(
            id: .parasites,
            topic: .parasites,
            status: .notEnoughData,
            evidence: [DataPoint(kind: .activeSchedules, value: .count(0))],
            method: [.missingData(.treatmentSchedules), .parasiteGuidanceListed(source: guidance.regionalSource, facts: guidance.facts.count)],
            references: parasiteReferences(profile: input.profile, now: now, calendar: calendar),
            actions: [.askVetAboutParasiteControl, .addParasiteSchedule],
            caveats: [.guidanceNotDiagnosis, .regionalGuidanceDiffers]
        )
    }

    static func vaccineFinding(input: AssessmentInput, now: Date, calendar: Calendar) -> Finding {
        let plan = Vaccines.plan(profile: input.profile, records: input.vaccineRecords, now: now, calendar: calendar)
        let done = plan.count(of: .done)
        let dueNow = plan.count(of: .dueNow)
        let overdue = plan.count(of: .overdue)
        let method: [MethodStep] = [.vaccinePlanBuilt(done: done, dueNow: dueNow, overdue: overdue, upcoming: plan.count(of: .upcoming), askVet: plan.count(of: .askVet))]
        var caveats: [FindingCaveat] = [.guidanceNotDiagnosis, .vetPlanComesFirst]
        if plan.needsBirthDate { caveats.append(.birthDateMissing) }
        var evidence = [DataPoint(kind: .vaccineDosesLogged, value: .count(done), unit: .doses, date: input.vaccineRecords.map(\.date).max())]
        if let last = input.vaccineRecords.map(\.date).max() { evidence.append(DataPoint(kind: .lastVaccineDate, value: .date(last), date: last)) }
        evidence.append(DataPoint(kind: .vaccineStepsDueNow, value: .count(dueNow)))
        evidence.append(DataPoint(kind: .vaccineStepsOverdue, value: .count(overdue)))
        guard done > 0 else {
            var actions: [SuggestedAction] = [.addVaccineRecords, .askVetAboutVaccines]
            if plan.needsBirthDate { actions.append(.addBirthDate) }
            return Finding(id: .vaccines, topic: .vaccines, status: .notEnoughData, evidence: evidence, method: [.missingData(.vaccineRecords)] + method, references: plan.references, actions: actions, caveats: caveats)
        }
        let isDue = dueNow + overdue > 0
        return Finding(
            id: .vaccines,
            topic: .vaccines,
            status: isDue ? .watch : .onTrack,
            evidence: evidence,
            method: method,
            references: plan.references,
            actions: isDue ? [.askVetAboutVaccines] : (plan.count(of: .askVet) > 0 ? [.keepGoing, .askVetAboutVaccines] : [.keepGoing]),
            caveats: caveats
        )
    }

    static func symptomFinding(input: AssessmentInput, options: AssessmentOptions, now: Date, calendar: Calendar) -> Finding? {
        let from = calendar.adding(days: -max(1, options.symptomWindowDays), to: calendar.startOfDay(for: now))
        guard let latest = input.symptomChecks.filter({ $0.date >= from && $0.date <= now }).max(by: { $0.date < $1.date }) else { return nil }
        let triage = Triage.evaluate(symptomIDs: latest.symptomIDs, duration: latest.duration, profile: input.profile, now: latest.date, calendar: calendar)
        let urgency = max(latest.urgency, triage.urgency)
        var evidence = [
            DataPoint(kind: .symptomCheckDate, value: .date(latest.date), date: latest.date),
            DataPoint(kind: .symptomCheckUrgency, value: .code(urgency.rawValue), date: latest.date)
        ]
        for id in latest.symptomIDs {
            evidence.append(DataPoint(kind: .symptomReported, value: .code(id), date: latest.date))
        }
        let method: [MethodStep] = [.latestSymptomCheck(urgency: urgency, daysAgo: max(0, calendar.dayCount(from: latest.date, to: now)), signs: latest.symptomIDs.count)]
        let status: FindingStatus
        let actions: [SuggestedAction]
        switch urgency {
        case .emergency:
            status = .urgent
            actions = [.seeVetNow]
        case .sameDay:
            status = .watch
            actions = [.seeVetSoon]
        case .monitor:
            status = latest.followUpDone ? .onTrack : .watch
            actions = latest.followUpDone ? [.keepWatching] : [.completeFollowUpCheck, .keepWatching]
        }
        let references = triage.references.isEmpty ? [ReferenceID.aahaSeniorPetHandout] : triage.references
        return Finding(id: .symptoms, topic: .symptoms, status: status, evidence: evidence, method: method, references: references, actions: actions, caveats: [.guidanceNotDiagnosis])
    }

    static func intakeFinding(id: FindingID, topic: FindingTopic, logs: [IntakeSample], source: AssessmentDataSource, logAction: SuggestedAction, isWater: Bool, windowDays: Int, now: Date, calendar: Calendar) -> Finding {
        let references: [ReferenceID] = [.aahaSeniorPetHandout]
        var caveats: [FindingCaveat] = [.guidanceNotDiagnosis]
        if isWater { caveats.append(.noNumericThresholdUsed) }
        let today = calendar.startOfDay(for: now)
        let first = calendar.adding(days: -(max(1, windowDays) - 1), to: today)
        var byDay: [Date: IntakeSample] = [:]
        for log in logs where log.date <= now && calendar.startOfDay(for: log.date) >= first {
            let day = calendar.startOfDay(for: log.date)
            if let existing = byDay[day], existing.date > log.date { continue }
            byDay[day] = log
        }
        guard !byDay.isEmpty else {
            return Finding(id: id, topic: topic, status: .notEnoughData, evidence: [], method: [.missingData(source)], references: references, actions: [logAction], caveats: caveats)
        }
        let less = byDay.values.filter { $0.level == .less }
        let more = byDay.values.filter { $0.level == .more }
        let normal = byDay.values.filter { $0.level == .normal }
        let evidence = [
            DataPoint(kind: .intakeLessDays, value: .count(less.count), unit: .days, date: less.map(\.date).max()),
            DataPoint(kind: .intakeNormalDays, value: .count(normal.count), unit: .days, date: normal.map(\.date).max()),
            DataPoint(kind: .intakeMoreDays, value: .count(more.count), unit: .days, date: more.map(\.date).max())
        ]
        var method: [MethodStep] = [.intakeLogsCounted(lessDays: less.count, normalDays: normal.count, moreDays: more.count, windowDays: windowDays)]
        method.append(.noThresholdApplied(isWater ? .sourcesDisagreeOnWaterIntake : .ownerObservationOnly))
        let changed = !less.isEmpty || !more.isEmpty
        return Finding(id: id, topic: topic, status: changed ? .watch : .onTrack, evidence: evidence, method: method, references: references, actions: changed ? [.runSymptomCheck, .talkToVet] : [.keepGoing], caveats: caveats)
    }

    static func dentalFinding(input: AssessmentInput, options: AssessmentOptions, now: Date, calendar: Calendar) -> Finding {
        let references: [ReferenceID] = [.wsavaDental, .aaha2019Dental]
        let caveats: [FindingCaveat] = [.guidanceNotDiagnosis]
        let dates = input.toothBrushingDates.filter { $0 <= now }
        guard let last = dates.max() else {
            return Finding(id: .dental, topic: .dental, status: .notEnoughData, evidence: [], method: [.missingData(.toothBrushingLogs)], references: references, actions: [.startToothBrushing], caveats: caveats)
        }
        let window = max(1, options.dentalWindowDays)
        let today = calendar.startOfDay(for: now)
        let brushedToday = dates.contains { calendar.startOfDay(for: $0) == today }
        let lastDay = brushedToday ? today : calendar.adding(days: -1, to: today)
        let firstDay = calendar.adding(days: -(window - 1), to: lastDay)
        let days = Set(dates.map { calendar.startOfDay(for: $0) }.filter { $0 >= firstDay && $0 <= lastDay }).count
        let evidence = [
            DataPoint(kind: .toothBrushingDays, value: .count(days), unit: .days, date: lastDay),
            DataPoint(kind: .lastToothBrushingDate, value: .date(last), date: last)
        ]
        let method: [MethodStep] = [.brushingDaysCounted(days: days, windowDays: window, idealDays: window)]
        let onTrack = days >= window
        return Finding(id: .dental, topic: .dental, status: onTrack ? .onTrack : .watch, evidence: evidence, method: method, references: references, actions: onTrack ? [.keepGoing] : [.brushTeethDaily], caveats: caveats)
    }
}
