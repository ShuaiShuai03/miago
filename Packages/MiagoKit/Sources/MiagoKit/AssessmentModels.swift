import Foundation

public enum FindingID: String, Codable, CaseIterable, Sendable {
    case symptoms
    case medicines
    case bodyCondition
    case weightTrend
    case treats
    case vaccines
    case parasites
    case appetite
    case water
    case dental
}

public enum FindingTopic: String, Codable, CaseIterable, Sendable {
    case symptoms
    case medicines
    case weight
    case treats
    case vaccines
    case parasites
    case appetite
    case water
    case dental
}

public enum FindingStatus: String, Codable, CaseIterable, Sendable, Comparable {
    case urgent
    case watch
    case onTrack
    case notEnoughData

    public var sortRank: Int {
        switch self {
        case .urgent: 0
        case .watch: 1
        case .onTrack: 2
        case .notEnoughData: 3
        }
    }

    public static func < (lhs: FindingStatus, rhs: FindingStatus) -> Bool {
        lhs.sortRank < rhs.sortRank
    }
}

public enum AssessmentDataSource: String, Codable, CaseIterable, Sendable {
    case profile
    case weights
    case bodyCondition
    case snackLogs
    case treatmentSchedules
    case doseLogs
    case vaccineRecords
    case symptomChecks
    case appetiteLogs
    case waterLogs
    case toothBrushingLogs
}

public enum DataPointKind: String, Codable, CaseIterable, Sendable {
    case latestWeight
    case earlierWeight
    case weightsLogged
    case bodyConditionScore
    case ribFeel
    case waistView
    case tummyView
    case percentOverIdeal
    case estimatedIdealWeight
    case weightChange
    case weightChangePerWeek
    case restingEnergy
    case dailyEnergyLow
    case dailyEnergyHigh
    case treatAllowance
    case snackEnergyToday
    case snackHighestDay
    case snackDaysLogged
    case snackDaysOverAllowance
    case vaccineDosesLogged
    case lastVaccineDate
    case vaccineStepsDueNow
    case vaccineStepsOverdue
    case dosesScheduled
    case dosesGivenOnTime
    case dosesGivenLate
    case dosesSkipped
    case dosesMissed
    case dosesOverdueNow
    case lastDoseGivenDate
    case activeSchedules
    case symptomCheckDate
    case symptomCheckUrgency
    case symptomReported
    case intakeLessDays
    case intakeNormalDays
    case intakeMoreDays
    case toothBrushingDays
    case lastToothBrushingDate
}

public enum DataValue: Codable, Hashable, Sendable {
    case number(Double)
    case count(Int)
    case date(Date)
    case code(String)
}

public enum DataUnit: String, Codable, CaseIterable, Sendable {
    case kilograms
    case kilocalories
    case kilocaloriesPerDay
    case percent
    case percentPerWeek
    case days
    case doses
    case scoreOutOfNine
}

public struct DataPoint: Codable, Hashable, Sendable {
    public var kind: DataPointKind
    public var value: DataValue
    public var unit: DataUnit?
    public var date: Date?

    public init(kind: DataPointKind, value: DataValue, unit: DataUnit? = nil, date: Date? = nil) {
        self.kind = kind
        self.value = value
        self.unit = unit
        self.date = date
    }
}

public enum NoThresholdReason: String, Codable, CaseIterable, Sendable {
    case noVerifiedThresholdForGainOrSlowChange
    case sourcesDisagreeOnWaterIntake
    case ownerObservationOnly
}

public enum MethodStep: Codable, Hashable, Sendable {
    case missingData(AssessmentDataSource)
    case ownerCheckMappedToScore(ribsPoints: Int, waistPoints: Int, tummyPoints: Int, score: Int)
    case recordedScoreUsed(score: Int)
    case scoreComparedToIdeal(score: Int, idealLow: Int, idealHigh: Int, overIdealFrom: Int)
    case percentOverIdeal(pointsAboveIdeal: Int, percentPerPoint: Double, percent: Double)
    case idealWeightEstimated(currentKg: Double, percentOverIdeal: Double, idealKg: Double)
    case weightChange(fromKg: Double, toKg: Double, days: Int, percent: Double, percentPerWeek: Double?)
    case lossRateCompared(percentPerWeek: Double, guidelineLow: Double, guidelineHigh: Double)
    case spanTooShortForRate(days: Int, minimumDays: Int)
    case noThresholdApplied(NoThresholdReason)
    case restingEnergy(weightKg: Double, coefficient: Double, exponent: Double, kcal: Double)
    case dailyEnergy(rule: EnergyFactorRule, factorLow: Double, factorHigh: Double, kcalLow: Double, kcalHigh: Double)
    case treatAllowance(fractionOfDailyEnergy: Double, kcal: Double, upperKcal: Double)
    case snackDaysCompared(daysOver: Int, daysLogged: Int, windowDays: Int, allowanceKcal: Double)
    case vaccinePlanBuilt(done: Int, dueNow: Int, overdue: Int, upcoming: Int, askVet: Int)
    case parasiteGuidanceListed(source: ParasiteSource?, facts: Int)
    case dosesCounted(givenOnTime: Int, givenLate: Int, skipped: Int, missed: Int, overdueNow: Int, windowDays: Int)
    case dosesScheduled(courses: Int, scheduled: Int, notYetDue: Int, skippedOnVetAdvice: Int, windowDays: Int)
    case latestSymptomCheck(urgency: Urgency, daysAgo: Int, signs: Int)
    case intakeLogsCounted(lessDays: Int, normalDays: Int, moreDays: Int, windowDays: Int)
    case brushingDaysCounted(days: Int, windowDays: Int, idealDays: Int)
}

public enum SuggestedAction: String, Codable, CaseIterable, Sendable {
    case seeVetNow
    case seeVetSoon
    case talkToVet
    case talkToVetAboutWeight
    case doBodyConditionCheck
    case logWeight
    case logWeightRegularly
    case logSnacks
    case keepTreatsWithinAllowance
    case addVaccineRecords
    case askVetAboutVaccines
    case askVetAboutParasiteControl
    case addParasiteSchedule
    case logDueDose
    case askVetAboutMissedDoses
    case askVetBeforeChangingDoses
    case enterMedicineScheduleIfAny
    case runSymptomCheck
    case completeFollowUpCheck
    case keepWatching
    case logAppetite
    case logWater
    case startToothBrushing
    case brushTeethDaily
    case addBirthDate
    case keepGoing
}

public enum FindingCaveat: String, Codable, CaseIterable, Sendable {
    case guidanceNotDiagnosis
    case ownerEstimate
    case ownerCheckCannotShowUnderIdeal
    case catScoreFourIsLeanAndNotAProblem
    case catScoreSixMayBeAcceptable
    case energyEstimateIsApproximate
    case lifeStageAssumedAdult
    case lossRateNotConfirmedInFullGuideline
    case noNumericThresholdUsed
    case vetPlanComesFirst
    case basedOnOwnerEnteredSchedule
    case neverDoubleADose
    case regionalGuidanceDiffers
    case birthDateMissing
}

public enum AlternativeRangeKind: String, Codable, CaseIterable, Sendable {
    case idealBodyConditionScore
    case treatAllowance
    case neuteredAdultEnergyFactor
}

public struct AlternativeRange: Codable, Hashable, Sendable {
    public var kind: AlternativeRangeKind
    public var low: Double
    public var high: Double
    public var unit: DataUnit?
    public var reference: ReferenceID

    public init(kind: AlternativeRangeKind, low: Double, high: Double, unit: DataUnit? = nil, reference: ReferenceID) {
        self.kind = kind
        self.low = low
        self.high = high
        self.unit = unit
        self.reference = reference
    }
}

public struct Finding: Codable, Hashable, Sendable, Identifiable {
    public var id: FindingID
    public var topic: FindingTopic
    public var status: FindingStatus
    public var evidence: [DataPoint]
    public var method: [MethodStep]
    public var references: [ReferenceID]
    public var actions: [SuggestedAction]
    public var alternativeRanges: [AlternativeRange]
    public var caveats: [FindingCaveat]

    public init(
        id: FindingID,
        topic: FindingTopic,
        status: FindingStatus,
        evidence: [DataPoint],
        method: [MethodStep],
        references: [ReferenceID],
        actions: [SuggestedAction],
        alternativeRanges: [AlternativeRange] = [],
        caveats: [FindingCaveat] = []
    ) {
        self.id = id
        self.topic = topic
        self.status = status
        self.evidence = evidence
        self.method = method
        self.references = references
        self.actions = actions
        self.alternativeRanges = alternativeRanges
        self.caveats = caveats
    }
}

public struct BodyConditionSample: Codable, Hashable, Sendable {
    public var date: Date
    public var ribs: RibFeel
    public var waist: WaistView
    public var tummy: TummyView
    public var score: Int?

    public init(date: Date, ribs: RibFeel, waist: WaistView, tummy: TummyView, score: Int? = nil) {
        self.date = date
        self.ribs = ribs
        self.waist = waist
        self.tummy = tummy
        self.score = score
    }
}

public struct IntakeSample: Codable, Hashable, Sendable {
    public var date: Date
    public var level: IntakeLevel

    public init(date: Date, level: IntakeLevel) {
        self.date = date
        self.level = level
    }
}

public struct SymptomCheckSample: Codable, Hashable, Sendable {
    public var date: Date
    public var symptomIDs: [String]
    public var duration: SymptomDuration
    public var urgency: Urgency
    public var followUpDone: Bool

    public init(date: Date, symptomIDs: [String], duration: SymptomDuration, urgency: Urgency, followUpDone: Bool = false) {
        self.date = date
        self.symptomIDs = symptomIDs
        self.duration = duration
        self.urgency = urgency
        self.followUpDone = followUpDone
    }
}

public struct AssessmentInput: Codable, Hashable, Sendable {
    public var profile: PetProfile
    public var weights: [WeightSample]
    public var bodyCondition: BodyConditionSample?
    public var snackDays: [SnackDayTotal]
    public var treatments: [TreatmentCourse]
    public var vaccineRecords: [VaccineRecord]
    public var symptomChecks: [SymptomCheckSample]
    public var appetiteLogs: [IntakeSample]
    public var waterLogs: [IntakeSample]
    public var toothBrushingDates: [Date]

    public init(
        profile: PetProfile,
        weights: [WeightSample] = [],
        bodyCondition: BodyConditionSample? = nil,
        snackDays: [SnackDayTotal] = [],
        treatments: [TreatmentCourse] = [],
        vaccineRecords: [VaccineRecord] = [],
        symptomChecks: [SymptomCheckSample] = [],
        appetiteLogs: [IntakeSample] = [],
        waterLogs: [IntakeSample] = [],
        toothBrushingDates: [Date] = []
    ) {
        self.profile = profile
        self.weights = weights
        self.bodyCondition = bodyCondition
        self.snackDays = snackDays
        self.treatments = treatments
        self.vaccineRecords = vaccineRecords
        self.symptomChecks = symptomChecks
        self.appetiteLogs = appetiteLogs
        self.waterLogs = waterLogs
        self.toothBrushingDates = toothBrushingDates
    }
}

public struct AssessmentOptions: Codable, Hashable, Sendable {
    public var weightTrendWindowDays: Int
    public var snackWindowDays: Int
    public var parasiteWindowDays: Int
    public var medicineWindowDays: Int
    public var symptomWindowDays: Int
    public var intakeWindowDays: Int
    public var dentalWindowDays: Int

    public init(
        weightTrendWindowDays: Int = 90,
        snackWindowDays: Int = 7,
        parasiteWindowDays: Int = 180,
        symptomWindowDays: Int = 7,
        intakeWindowDays: Int = 7,
        dentalWindowDays: Int = 7,
        medicineWindowDays: Int = 30
    ) {
        self.weightTrendWindowDays = weightTrendWindowDays
        self.snackWindowDays = snackWindowDays
        self.parasiteWindowDays = parasiteWindowDays
        self.symptomWindowDays = symptomWindowDays
        self.intakeWindowDays = intakeWindowDays
        self.dentalWindowDays = dentalWindowDays
        self.medicineWindowDays = medicineWindowDays
    }

    public static let standard = AssessmentOptions()
}

public struct AssessmentCounts: Codable, Hashable, Sendable {
    public var urgent: Int
    public var watch: Int
    public var onTrack: Int
    public var notEnoughData: Int

    public init(urgent: Int, watch: Int, onTrack: Int, notEnoughData: Int) {
        self.urgent = urgent
        self.watch = watch
        self.onTrack = onTrack
        self.notEnoughData = notEnoughData
    }
}

public struct DataSourceUse: Codable, Hashable, Sendable {
    public var source: AssessmentDataSource
    public var entries: Int
    public var latestDate: Date?

    public init(source: AssessmentDataSource, entries: Int, latestDate: Date? = nil) {
        self.source = source
        self.entries = entries
        self.latestDate = latestDate
    }
}

public struct AssessmentReport: Codable, Hashable, Sendable {
    public var schemaVersion: Int
    public var date: Date
    public var species: Species
    public var findings: [Finding]
    public var counts: AssessmentCounts
    public var dataSources: [DataSourceUse]
    public var lifeStage: LifeStageResult?
    public var breedDataUsed: Bool
    public var breedDataIgnoredAsUnverified: Bool
    public var isDiagnosis: Bool

    public init(date: Date, species: Species, findings: [Finding], dataSources: [DataSourceUse], lifeStage: LifeStageResult?, breedDataUsed: Bool, breedDataIgnoredAsUnverified: Bool) {
        self.schemaVersion = HealthAssessment.schemaVersion
        self.date = date
        self.species = species
        self.findings = findings
        self.counts = AssessmentCounts(
            urgent: findings.filter { $0.status == .urgent }.count,
            watch: findings.filter { $0.status == .watch }.count,
            onTrack: findings.filter { $0.status == .onTrack }.count,
            notEnoughData: findings.filter { $0.status == .notEnoughData }.count
        )
        self.dataSources = dataSources
        self.lifeStage = lifeStage
        self.breedDataUsed = breedDataUsed
        self.breedDataIgnoredAsUnverified = breedDataIgnoredAsUnverified
        self.isDiagnosis = false
    }

    public func finding(_ id: FindingID) -> Finding? {
        findings.first { $0.id == id }
    }

    public func encoded() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys]
        return try encoder.encode(self)
    }

    public static func decoded(from data: Data) throws -> AssessmentReport {
        try JSONDecoder().decode(AssessmentReport.self, from: data)
    }
}
