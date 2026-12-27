import Foundation
import Testing
@testable import MiagoKit

@Suite struct AssessmentTests {
    let calendar = Fixture.utc
    let now = Fixture.now

    var catProfile: PetProfile {
        PetProfile(species: .cat, sex: .male, isNeutered: true, birthDate: Fixture.date(2023, 10, 3), region: .mainlandChina, lifestyle: .indoors)
    }

    func fullInput() -> AssessmentInput {
        let parasite = TreatmentSchedule(kind: .parasite, frequency: Frequency(unit: .month, interval: 3), startDate: Fixture.date(2026, 6, 20, 9), minutesOfDay: [540])
        let parasiteLogs = [
            DoseRecord(scheduledDate: Fixture.date(2026, 6, 20, 9), status: .given, givenAt: Fixture.date(2026, 6, 20, 9, 10)),
            DoseRecord(scheduledDate: Fixture.date(2026, 9, 20, 9), status: .given, givenAt: Fixture.date(2026, 9, 20, 10)),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 20, 9), status: .given, givenAt: Fixture.date(2026, 12, 20, 9))
        ]
        let snackKcal: [(Int, Double)] = [(0, 18), (1, 40), (2, 24), (3, 27), (4, 24), (5, 24), (6, 20)]
        return AssessmentInput(
            profile: catProfile,
            weights: [
                WeightSample(date: Fixture.date(2026, 10, 28, 9), kilograms: 4.4),
                WeightSample(date: Fixture.date(2026, 11, 27, 9), kilograms: 4.5),
                WeightSample(date: Fixture.date(2026, 12, 23, 9), kilograms: 4.6)
            ],
            bodyCondition: BodyConditionSample(date: Fixture.date(2026, 12, 20, 18), ribs: .needPressure, waist: .slight, tummy: .slightTuck, score: 6),
            snackDays: snackKcal.map { SnackDayTotal(day: Fixture.daysAgo($0.0, hour: 8), kcal: $0.1) },
            treatments: [TreatmentCourse(schedule: parasite, logs: parasiteLogs)],
            vaccineRecords: [
                VaccineRecord(type: .coreCombination, date: Fixture.date(2023, 11, 28)),
                VaccineRecord(type: .coreCombination, date: Fixture.date(2023, 12, 26)),
                VaccineRecord(type: .coreCombination, date: Fixture.date(2024, 1, 23)),
                VaccineRecord(type: .coreCombination, date: Fixture.date(2024, 4, 9)),
                VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 10, 10))
            ],
            symptomChecks: [SymptomCheckSample(date: Fixture.date(2026, 12, 24, 10), symptomIDs: ["vomiting"], duration: .today, urgency: .monitor, followUpDone: true)],
            appetiteLogs: (0...2).map { IntakeSample(date: Fixture.daysAgo($0, hour: 8), level: .normal) },
            waterLogs: (0...2).map { IntakeSample(date: Fixture.daysAgo($0, hour: 8), level: .normal) },
            toothBrushingDates: (1...7).map { Fixture.daysAgo($0, hour: 20) }
        )
    }

    @Test func fullDataCase() throws {
        let report = HealthAssessment.run(input: fullInput(), now: now, calendar: calendar)
        #expect(report.findings.map(\.id) == [.bodyCondition, .treats, .symptoms, .medicines, .weightTrend, .vaccines, .parasites, .appetite, .water, .dental])
        #expect(report.findings.map(\.status) == [.watch, .watch, .onTrack, .onTrack, .onTrack, .onTrack, .onTrack, .onTrack, .onTrack, .onTrack])
        #expect(report.counts == AssessmentCounts(urgent: 0, watch: 2, onTrack: 8, notEnoughData: 0))
        #expect(!report.isDiagnosis)
        #expect(report.schemaVersion == 1)
        #expect(report.lifeStage?.stage == .youngAdult)
        for finding in report.findings {
            #expect(!finding.evidence.isEmpty)
            #expect(!finding.method.isEmpty)
            #expect(finding.references.isEmpty == (finding.id == .medicines))
            #expect(!finding.actions.isEmpty)
            #expect(finding.caveats.contains(.guidanceNotDiagnosis))
        }
        let medicines = try #require(report.finding(.medicines))
        #expect(medicines.topic == .medicines)
        #expect(medicines.method == [
            .dosesScheduled(courses: 1, scheduled: 1, notYetDue: 0, skippedOnVetAdvice: 0, windowDays: 30),
            .dosesCounted(givenOnTime: 1, givenLate: 0, skipped: 0, missed: 0, overdueNow: 0, windowDays: 30)
        ])
        #expect(medicines.caveats == [.guidanceNotDiagnosis, .basedOnOwnerEnteredSchedule, .neverDoubleADose])
        #expect(medicines.actions == [.keepGoing])

        let body = try #require(report.finding(.bodyCondition))
        #expect(body.topic == .weight)
        #expect(body.evidence.contains(DataPoint(kind: .bodyConditionScore, value: .count(6), unit: .scoreOutOfNine, date: Fixture.date(2026, 12, 20, 18))))
        #expect(body.evidence.contains(DataPoint(kind: .latestWeight, value: .number(4.6), unit: .kilograms, date: Fixture.date(2026, 12, 23, 9))))
        #expect(body.method.contains(.ownerCheckMappedToScore(ribsPoints: 1, waistPoints: 1, tummyPoints: 1, score: 6)))
        #expect(body.method.contains(.scoreComparedToIdeal(score: 6, idealLow: 5, idealHigh: 5, overIdealFrom: 6)))
        #expect(body.method.contains(.percentOverIdeal(pointsAboveIdeal: 1, percentPerPoint: 10, percent: 10)))
        let ideal = body.evidence.first { $0.kind == .estimatedIdealWeight }
        guard case let .number(idealKg)? = ideal?.value else {
            Issue.record("ideal weight missing")
            return
        }
        #expect(Fixture.near(idealKg, 4.18, tolerance: 0.01))
        #expect(body.references == [.aaha2021Nutrition, .wsavaBodyConditionCat, .wsavaNutrition])
        #expect(body.actions.contains(.talkToVetAboutWeight))
        #expect(body.caveats.contains(.catScoreSixMayBeAcceptable))
        #expect(body.caveats.contains(.ownerEstimate))
        #expect(body.alternativeRanges.map(\.reference) == [.wsavaBodyConditionCat, .aaha2021Nutrition])

        let treats = try #require(report.finding(.treats))
        #expect(treats.method.contains(.snackDaysCompared(daysOver: 2, daysLogged: 7, windowDays: 7, allowanceKcal: Nutrition.restingEnergy(weightKg: 4.6)! * 1.2 * 0.1)))
        #expect(treats.evidence.contains(DataPoint(kind: .snackDaysOverAllowance, value: .count(2), unit: .days, date: Fixture.date(2026, 12, 26))))
        #expect(treats.evidence.contains(DataPoint(kind: .snackEnergyToday, value: .number(18), unit: .kilocalories, date: Fixture.date(2026, 12, 27))))
        #expect(treats.caveats.contains(.energyEstimateIsApproximate))
        #expect(!treats.caveats.contains(.lifeStageAssumedAdult))
        guard case let .dailyEnergy(rule, factorLow, factorHigh, _, _)? = treats.method.first(where: { if case .dailyEnergy = $0 { true } else { false } }) else {
            Issue.record("energy step missing")
            return
        }
        #expect(rule == .neuteredAdult)
        #expect(factorLow == 1.2)
        #expect(factorHigh == 1.4)

        let trend = try #require(report.finding(.weightTrend))
        #expect(trend.method.contains(.noThresholdApplied(.noVerifiedThresholdForGainOrSlowChange)))
        #expect(trend.caveats.contains(.lossRateNotConfirmedInFullGuideline))

        let vaccines = try #require(report.finding(.vaccines))
        #expect(vaccines.method == [.vaccinePlanBuilt(done: 5, dueNow: 0, overdue: 0, upcoming: 1, askVet: 1)])
        #expect(vaccines.references == [.wsava2024Vaccination])
        #expect(vaccines.caveats.contains(.vetPlanComesFirst))

        let parasites = try #require(report.finding(.parasites))
        #expect(parasites.method == [.dosesCounted(givenOnTime: 2, givenLate: 0, skipped: 0, missed: 0, overdueNow: 0, windowDays: 180)])
        #expect(parasites.references == [.troccapFeline])
        #expect(parasites.caveats.contains(.neverDoubleADose))

        #expect(report.finding(.dental)?.method == [.brushingDaysCounted(days: 7, windowDays: 7, idealDays: 7)])
        #expect(report.finding(.water)?.method.contains(.noThresholdApplied(.sourcesDisagreeOnWaterIntake)) == true)
        #expect(Set(report.dataSources.map(\.source)) == Set(AssessmentDataSource.allCases))
        #expect(report.dataSources.first { $0.source == .weights }?.entries == 3)
    }

    @Test func missingDataProducesNotEnoughDataFindings() {
        let report = HealthAssessment.run(input: AssessmentInput(profile: PetProfile(species: .cat)), now: now, calendar: calendar)
        #expect(report.findings.map(\.id) == [.medicines, .bodyCondition, .weightTrend, .treats, .vaccines, .parasites, .appetite, .water, .dental])
        #expect(report.findings.allSatisfy { $0.status == .notEnoughData })
        #expect(report.counts == AssessmentCounts(urgent: 0, watch: 0, onTrack: 0, notEnoughData: 9))
        #expect(report.lifeStage == nil)
        #expect(report.dataSources.map(\.source) == [.profile])
        for finding in report.findings {
            #expect(finding.method.contains { if case .missingData = $0 { true } else { false } })
            #expect(finding.references.isEmpty == (finding.id == .medicines))
            #expect(!finding.actions.isEmpty)
        }
        #expect(report.finding(.medicines)?.actions == [.enterMedicineScheduleIfAny])
        #expect(report.finding(.medicines)?.method == [.missingData(.treatmentSchedules)])
        #expect(report.finding(.medicines)?.caveats.contains(.basedOnOwnerEnteredSchedule) == true)
        #expect(report.finding(.bodyCondition)?.actions == [.doBodyConditionCheck])
        #expect(report.finding(.treats)?.actions == [.logWeight])
        #expect(report.finding(.vaccines)?.actions.contains(.addBirthDate) == true)
        #expect(report.finding(.parasites)?.actions == [.askVetAboutParasiteControl, .addParasiteSchedule])
    }

    @Test func partialDataIsReportedPerFinding() {
        var input = fullInput()
        input.snackDays = []
        input.weights = [WeightSample(date: Fixture.date(2026, 12, 23, 9), kilograms: 4.6)]
        input.toothBrushingDates = [Fixture.daysAgo(1), Fixture.daysAgo(3)]
        let report = HealthAssessment.run(input: input, now: now, calendar: calendar)
        #expect(report.finding(.treats)?.status == .notEnoughData)
        #expect(report.finding(.treats)?.actions == [.logSnacks])
        #expect(report.finding(.treats)?.evidence.contains { $0.kind == .treatAllowance } == true)
        #expect(report.finding(.weightTrend)?.status == .notEnoughData)
        #expect(report.finding(.weightTrend)?.actions == [.logWeightRegularly])
        #expect(report.finding(.dental)?.status == .watch)
        #expect(report.finding(.dental)?.method == [.brushingDaysCounted(days: 2, windowDays: 7, idealDays: 7)])
        #expect(report.finding(.dental)?.actions == [.brushTeethDaily])
        #expect(report.finding(.bodyCondition)?.status == .watch)
    }

    @Test func photoSuggestedBreedIsNotUsed() throws {
        let birth = Fixture.date(2018, 6, 1)
        let suggested = PetProfile(species: .dog, isNeutered: true, birthDate: birth, weightKg: 52, sizeClass: .giant, expectedLifespanYears: 8, breedIsVerified: false)
        var confirmed = suggested
        confirmed.breedIsVerified = true
        let fromPhoto = HealthAssessment.run(input: AssessmentInput(profile: suggested), now: now, calendar: calendar)
        let fromOwner = HealthAssessment.run(input: AssessmentInput(profile: confirmed), now: now, calendar: calendar)
        #expect(!fromPhoto.breedDataUsed)
        #expect(fromPhoto.breedDataIgnoredAsUnverified)
        #expect(fromPhoto.lifeStage?.stage == .matureAdult)
        #expect(fromPhoto.lifeStage?.seniorThresholdUnknown == true)
        #expect(fromOwner.breedDataUsed)
        #expect(!fromOwner.breedDataIgnoredAsUnverified)
        #expect(fromOwner.lifeStage?.stage == .senior)
        #expect(fromPhoto.findings == fromOwner.findings)
        var plain = suggested
        plain.sizeClass = nil
        plain.expectedLifespanYears = nil
        let withoutBreed = HealthAssessment.run(input: AssessmentInput(profile: plain), now: now, calendar: calendar)
        #expect(withoutBreed.findings == fromPhoto.findings)
        #expect(withoutBreed.lifeStage == fromPhoto.lifeStage)
        #expect(!withoutBreed.breedDataIgnoredAsUnverified)
    }

    @Test func orderingIsDeterministic() {
        let input = fullInput()
        let first = HealthAssessment.run(input: input, now: now, calendar: calendar)
        var shuffled = input
        shuffled.weights.shuffle()
        shuffled.snackDays.shuffle()
        shuffled.vaccineRecords.shuffle()
        shuffled.appetiteLogs.shuffle()
        shuffled.waterLogs.shuffle()
        shuffled.toothBrushingDates.shuffle()
        shuffled.treatments[0].logs.shuffle()
        let second = HealthAssessment.run(input: shuffled, now: now, calendar: calendar)
        #expect(first.findings == second.findings)
        #expect(first.counts == second.counts)
        let ranks = first.findings.map(\.status.sortRank)
        #expect(ranks == ranks.sorted())
        #expect(FindingStatus.urgent < FindingStatus.watch)
        #expect(FindingStatus.onTrack < FindingStatus.notEnoughData)
    }

    @Test func reportSurvivesACodableRoundTrip() throws {
        var input = fullInput()
        input.symptomChecks.append(SymptomCheckSample(date: Fixture.date(2026, 12, 27, 9), symptomIDs: ["strainingToUrinate", "vomiting"], duration: .today, urgency: .emergency))
        let report = HealthAssessment.run(input: input, now: now, calendar: calendar)
        let data = try report.encoded()
        let decoded = try AssessmentReport.decoded(from: data)
        #expect(decoded == report)
        let encodedAgain = try decoded.encoded()
        #expect(encodedAgain == data)
        #expect(decoded.finding(.symptoms)?.status == .urgent)
        let decodedInput = try JSONDecoder().decode(AssessmentInput.self, from: JSONEncoder().encode(input))
        #expect(decodedInput == input)
        let missing = HealthAssessment.run(input: AssessmentInput(profile: PetProfile(species: .dog)), now: now, calendar: calendar)
        let decodedMissing = try AssessmentReport.decoded(from: missing.encoded())
        #expect(decodedMissing == missing)
    }

    @Test func urgentSymptomComesFirstAndCannotBeDowngradedByTheStoredValue() throws {
        var input = fullInput()
        input.symptomChecks = [SymptomCheckSample(date: Fixture.date(2026, 12, 27, 9), symptomIDs: ["strainingToUrinate", "vomiting"], duration: .today, urgency: .monitor, followUpDone: true)]
        let report = HealthAssessment.run(input: input, now: now, calendar: calendar)
        let first = try #require(report.findings.first)
        #expect(first.id == .symptoms)
        #expect(first.status == .urgent)
        #expect(first.actions == [.seeVetNow])
        #expect(first.references.contains(.cornellFelineHealth))
        #expect(first.method == [.latestSymptomCheck(urgency: .emergency, daysAgo: 0, signs: 2)])
        #expect(report.counts.urgent == 1)
        input.symptomChecks = [SymptomCheckSample(date: Fixture.date(2026, 12, 10, 9), symptomIDs: ["collapse"], duration: .today, urgency: .emergency)]
        #expect(HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.symptoms) == nil)
        input.symptomChecks = [SymptomCheckSample(date: Fixture.date(2026, 12, 26, 9), symptomIDs: ["vomiting"], duration: .twoToThreeDays, urgency: .sameDay)]
        #expect(HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.symptoms)?.actions == [.seeVetSoon])
        input.symptomChecks = [SymptomCheckSample(date: Fixture.date(2026, 12, 26, 9), symptomIDs: ["vomiting"], duration: .today, urgency: .monitor)]
        let pending = HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.symptoms)
        #expect(pending?.status == .watch)
        #expect(pending?.actions.first == .completeFollowUpCheck)
    }

    @Test func drinkingMoreIsAnOwnerObservationNotANumericThreshold() throws {
        var input = fullInput()
        input.waterLogs.append(IntakeSample(date: Fixture.daysAgo(3, hour: 8), level: .more))
        input.appetiteLogs = [IntakeSample(date: Fixture.daysAgo(1, hour: 8), level: .less), IntakeSample(date: Fixture.daysAgo(1, hour: 19), level: .normal), IntakeSample(date: Fixture.daysAgo(9, hour: 8), level: .less)]
        let report = HealthAssessment.run(input: input, now: now, calendar: calendar)
        let water = try #require(report.finding(.water))
        #expect(water.status == .watch)
        #expect(water.method == [.intakeLogsCounted(lessDays: 0, normalDays: 3, moreDays: 1, windowDays: 7), .noThresholdApplied(.sourcesDisagreeOnWaterIntake)])
        #expect(water.caveats.contains(.noNumericThresholdUsed))
        #expect(water.actions == [.runSymptomCheck, .talkToVet])
        #expect(water.alternativeRanges.isEmpty)
        #expect(report.finding(.appetite)?.status == .onTrack)
        #expect(report.finding(.appetite)?.method.first == .intakeLogsCounted(lessDays: 0, normalDays: 1, moreDays: 0, windowDays: 7))
    }

    @Test func missedMedicineDosesAreAWatchFinding() throws {
        let medicine = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 20, 8), minutesOfDay: [480])
        let logs = [
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 20, 8), status: .given, givenAt: Fixture.date(2026, 12, 20, 8, 5)),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 21, 8), status: .given, givenAt: Fixture.date(2026, 12, 22, 7)),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 22, 8), status: .skipped, skipReason: .vetAdvised)
        ]
        var input = fullInput()
        input.treatments.append(TreatmentCourse(schedule: medicine, logs: logs))
        let report = HealthAssessment.run(input: input, now: now, calendar: calendar)
        let finding = try #require(report.finding(.medicines))
        #expect(finding.status == .watch)
        #expect(finding.references.isEmpty)
        #expect(finding.method == [
            .dosesScheduled(courses: 2, scheduled: 9, notYetDue: 1, skippedOnVetAdvice: 1, windowDays: 30),
            .dosesCounted(givenOnTime: 2, givenLate: 1, skipped: 0, missed: 4, overdueNow: 0, windowDays: 30)
        ])
        #expect(finding.evidence.contains(DataPoint(kind: .dosesScheduled, value: .count(9), unit: .doses)))
        #expect(finding.evidence.contains(DataPoint(kind: .dosesMissed, value: .count(4), unit: .doses)))
        #expect(finding.evidence.contains(DataPoint(kind: .dosesGivenLate, value: .count(1), unit: .doses)))
        #expect(finding.evidence.contains(DataPoint(kind: .dosesSkipped, value: .count(1), unit: .doses)))
        #expect(finding.evidence.contains(DataPoint(kind: .lastDoseGivenDate, value: .date(Fixture.date(2026, 12, 22, 7)), date: Fixture.date(2026, 12, 22, 7))))
        #expect(finding.actions == [.logDueDose, .askVetBeforeChangingDoses])
        #expect(finding.caveats.contains(.neverDoubleADose))
        #expect(finding.caveats.contains(.basedOnOwnerEnteredSchedule))
        #expect(report.findings.map(\.id).prefix(3) == [.medicines, .bodyCondition, .treats])
        #expect(report.counts.watch == 3)
        let decoded = try AssessmentReport.decoded(from: report.encoded())
        #expect(decoded == report)
    }

    @Test func medicineFindingStatesWithoutMisses() throws {
        let medicine = TreatmentSchedule(kind: .medicine, frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2), startDate: Fixture.date(2026, 12, 25), minutesOfDay: [480, 1200])
        let allGiven = [
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 25, 8), status: .given),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 25, 20), status: .given),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 26, 8), status: .given),
            DoseRecord(scheduledDate: Fixture.date(2026, 12, 26, 20), status: .given, givenAt: Fixture.date(2026, 12, 26, 20, 40))
        ]
        let profile = PetProfile(species: .dog, birthDate: Fixture.date(2020, 1, 1))
        let given = try #require(HealthAssessment.run(input: AssessmentInput(profile: profile, treatments: [TreatmentCourse(schedule: medicine, logs: allGiven)]), now: now, calendar: calendar).finding(.medicines))
        #expect(given.status == .onTrack)
        #expect(given.method.last == .dosesCounted(givenOnTime: 4, givenLate: 0, skipped: 0, missed: 0, overdueNow: 0, windowDays: 30))
        #expect(given.method.first == .dosesScheduled(courses: 1, scheduled: 5, notYetDue: 1, skippedOnVetAdvice: 0, windowDays: 30))

        let future = TreatmentSchedule(kind: .medicine, frequency: .daily, startDate: Fixture.date(2026, 12, 28, 8), minutesOfDay: [480])
        let notStarted = try #require(HealthAssessment.run(input: AssessmentInput(profile: profile, treatments: [TreatmentCourse(schedule: future)]), now: now, calendar: calendar).finding(.medicines))
        #expect(notStarted.status == .notEnoughData)
        #expect(notStarted.actions == [.logDueDose])

        let dewormer = TreatmentSchedule(kind: .parasite, frequency: .monthly, startDate: Fixture.date(2026, 11, 17, 9), minutesOfDay: [540])
        let dewormerLogs = [DoseRecord(scheduledDate: Fixture.date(2026, 11, 17, 9), status: .given)]
        let overdue = try #require(HealthAssessment.run(input: AssessmentInput(profile: profile, treatments: [TreatmentCourse(schedule: dewormer, logs: dewormerLogs)]), now: now, calendar: calendar).finding(.medicines))
        #expect(overdue.status == .watch)
        #expect(overdue.method.last == .dosesCounted(givenOnTime: 0, givenLate: 0, skipped: 0, missed: 0, overdueNow: 1, windowDays: 30))

        let visit = TreatmentSchedule(kind: .vetVisit, frequency: .once, startDate: Fixture.date(2026, 12, 10, 15), minutesOfDay: [900])
        let visitOnly = try #require(HealthAssessment.run(input: AssessmentInput(profile: profile, treatments: [TreatmentCourse(schedule: visit)]), now: now, calendar: calendar).finding(.medicines))
        #expect(visitOnly.status == .notEnoughData)
        #expect(visitOnly.actions == [.enterMedicineScheduleIfAny])

        var wider = AssessmentOptions.standard
        wider.medicineWindowDays = 60
        let widerFinding = try #require(HealthAssessment.run(input: AssessmentInput(profile: profile, treatments: [TreatmentCourse(schedule: dewormer, logs: dewormerLogs)]), options: wider, now: now, calendar: calendar).finding(.medicines))
        #expect(widerFinding.method.last == .dosesCounted(givenOnTime: 1, givenLate: 0, skipped: 0, missed: 0, overdueNow: 1, windowDays: 60))
        #expect(AssessmentOptions().medicineWindowDays == 30)
    }

    @Test func seniorSeizureIsUrgentInTheAssessment() throws {
        var input = fullInput()
        input.profile = PetProfile(species: .cat, birthDate: Fixture.date(2014, 5, 1))
        input.symptomChecks = [SymptomCheckSample(date: Fixture.date(2026, 12, 27, 9), symptomIDs: ["seizureBrief"], duration: .today, urgency: .sameDay)]
        let finding = try #require(HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.symptoms))
        #expect(finding.status == .urgent)
        #expect(finding.references == [.aahaSeniorPetHandout])
        #expect(finding.actions == [.seeVetNow])
    }

    @Test func leanCatIsOnTrackAndDogIdealRangeIsFourToFive() throws {
        var input = fullInput()
        input.bodyCondition = BodyConditionSample(date: Fixture.date(2026, 12, 20), ribs: .easyToFeel, waist: .clear, tummy: .tucked, score: 4)
        let lean = try #require(HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.bodyCondition))
        #expect(lean.status == .onTrack)
        #expect(lean.caveats.contains(.catScoreFourIsLeanAndNotAProblem))
        #expect(lean.method.first == .recordedScoreUsed(score: 4))
        #expect(lean.alternativeRanges.count == 2)
        input.profile = PetProfile(species: .dog, isNeutered: true, birthDate: Fixture.date(2021, 1, 1))
        let dog = try #require(HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.bodyCondition))
        #expect(dog.status == .onTrack)
        #expect(dog.method.contains(.scoreComparedToIdeal(score: 4, idealLow: 4, idealHigh: 5, overIdealFrom: 6)))
        #expect(dog.alternativeRanges.isEmpty)
        input.bodyCondition?.score = 3
        #expect(HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.bodyCondition)?.status == .watch)
    }

    @Test func rapidWeightLossIsFlaggedAndShortSpansAreNot() throws {
        var input = fullInput()
        input.weights = [WeightSample(date: Fixture.date(2026, 11, 29, 9), kilograms: 5.0), WeightSample(date: Fixture.date(2026, 12, 27, 9), kilograms: 4.4)]
        let fast = try #require(HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.weightTrend))
        #expect(fast.status == .watch)
        #expect(fast.actions.first == .talkToVetAboutWeight)
        #expect(fast.references == [.aaha2014WeightManagement, .aaha2021Nutrition])
        guard case let .lossRateCompared(rate, low, high)? = fast.method.last else {
            Issue.record("rate comparison missing")
            return
        }
        #expect(Fixture.near(rate, 3.0, tolerance: 0.001))
        #expect(low == 0.5)
        #expect(high == 2.0)
        input.weights = [WeightSample(date: Fixture.date(2026, 12, 22, 9), kilograms: 5.0), WeightSample(date: Fixture.date(2026, 12, 27, 9), kilograms: 4.7)]
        let short = try #require(HealthAssessment.run(input: input, now: now, calendar: calendar).finding(.weightTrend))
        #expect(short.status == .notEnoughData)
        #expect(short.method.last == .spanTooShortForRate(days: 5, minimumDays: 14))
    }

    @Test func overdueVaccineAndMissedParasiteDosesAreWatchItems() throws {
        let puppy = PetProfile(species: .dog, birthDate: Fixture.date(2026, 7, 27), weightKg: 8, region: .europe, lifestyle: .both)
        let monthly = TreatmentSchedule(kind: .parasite, frequency: .monthly, startDate: Fixture.date(2026, 9, 17, 9), minutesOfDay: [540])
        let input = AssessmentInput(
            profile: puppy,
            treatments: [TreatmentCourse(schedule: monthly, logs: [DoseRecord(scheduledDate: Fixture.date(2026, 9, 17, 9), status: .given)])],
            vaccineRecords: [VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 9, 21)), VaccineRecord(type: .coreCombination, date: Fixture.date(2026, 10, 19))]
        )
        let report = HealthAssessment.run(input: input, now: now, calendar: calendar)
        let vaccines = try #require(report.finding(.vaccines))
        #expect(vaccines.status == .watch)
        #expect(vaccines.actions == [.askVetAboutVaccines])
        let parasites = try #require(report.finding(.parasites))
        #expect(parasites.status == .watch)
        #expect(parasites.method == [.dosesCounted(givenOnTime: 1, givenLate: 0, skipped: 0, missed: 2, overdueNow: 1, windowDays: 180)])
        #expect(parasites.actions == [.logDueDose, .askVetAboutMissedDoses])
        #expect(parasites.references.first == .esccapGL1)
        let treats = try #require(report.finding(.treats))
        #expect(treats.method.contains { if case .dailyEnergy(.growthDogFourMonthsAndOver, 2.0, 2.0, _, _) = $0 { true } else { false } })
    }
}
