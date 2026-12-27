import Foundation

public enum VerificationStatus: String, Codable, CaseIterable, Sendable {
    case verified
    case conflictResolved
    case needsConfirmation
    case notInVerifiedSet
    case productDefault
}

public enum RuleID: String, Codable, CaseIterable, Sendable {
    case restingEnergy
    case energyFactors
    case individualEnergyVariation
    case treatAllowance
    case idealBodyConditionDog
    case idealBodyConditionCat
    case percentOverIdealPerPoint
    case ownerCheckScoreMapping
    case weeklyWeightLossRate
    case catLifeStages
    case dogLifeStages
    case dogSeniorShareOfLifespan
    case wellnessExamFrequency
    case coreVaccineSeries
    case coreVaccineFirstBooster
    case coreVaccineAdultBooster
    case rabiesMainlandChinaDogs
    case rabiesElsewhere
    case parasiteIntervals
    case urgentSigns
    case catNotEating
    case seizureThresholds
    case seniorSeizure
    case conservativeSameDayFloors
    case triageEscalationDefaults
    case waterIntake
    case toothBrushingDaily
    case litterBoxDaily
    case routineDefaults
    case assessmentWindows
}

public struct RuleEntry: Codable, Hashable, Sendable, Identifiable {
    public var id: RuleID
    public var values: [Double]
    public var references: [ReferenceID]
    public var status: VerificationStatus
    public var verifiedRows: [String]

    public init(id: RuleID, values: [Double], references: [ReferenceID], status: VerificationStatus, verifiedRows: [String] = []) {
        self.id = id
        self.values = values
        self.references = references
        self.status = status
        self.verifiedRows = verifiedRows
    }
}

public enum RuleCatalog {
    public static let all: [RuleEntry] = [
        RuleEntry(id: .restingEnergy, values: [Nutrition.restingEnergyCoefficient, Nutrition.restingEnergyExponent], references: [.aaha2021Nutrition], status: .verified, verifiedRows: ["1.1", "1.2"]),
        RuleEntry(id: .energyFactors, values: [1.2, 1.4, 1.4, 1.6, 1.6, 1.8, 2.0, 2.5, 3.0], references: [.aaha2021Nutrition], status: .conflictResolved, verifiedRows: ["1.4", "1.5", "1.10", "1.22"]),
        RuleEntry(id: .individualEnergyVariation, values: [Nutrition.individualVariationPercent], references: [.petNutritionAlliance], status: .verified, verifiedRows: ["1.25"]),
        RuleEntry(id: .treatAllowance, values: [Nutrition.treatFractionOfDailyEnergy], references: [.aaha2021Nutrition, .wsavaNutrition], status: .verified, verifiedRows: ["2.1", "2.2", "2.5"]),
        RuleEntry(id: .idealBodyConditionDog, values: [4, 5], references: [.wsavaBodyConditionDog, .aaha2021Nutrition], status: .verified, verifiedRows: ["3.1", "3.4", "3.6"]),
        RuleEntry(id: .idealBodyConditionCat, values: [5, 5, 4, 5], references: [.wsavaBodyConditionCat, .aaha2021Nutrition], status: .conflictResolved, verifiedRows: ["3.2", "3.3", "3.7"]),
        RuleEntry(id: .percentOverIdealPerPoint, values: [BodyCondition.percentOverIdealPerPoint], references: [.aaha2021Nutrition], status: .conflictResolved, verifiedRows: ["3.9", "3.10"]),
        RuleEntry(id: .ownerCheckScoreMapping, values: BodyCondition.ownerCheckScoreTable.map(Double.init), references: [.wsavaBodyConditionDog, .wsavaBodyConditionCat], status: .productDefault),
        RuleEntry(id: .weeklyWeightLossRate, values: [1, 2, 0.5, 2, Double(BodyCondition.weeklyLossMonitoringIntervalDays)], references: [.aaha2014WeightManagement], status: .needsConfirmation, verifiedRows: ["10.1", "10.2", "10.5"]),
        RuleEntry(id: .catLifeStages, values: [12, 84, 120], references: [.aahaAafp2021FelineLifeStage], status: .verified, verifiedRows: ["4.10", "4.11", "4.12", "4.13"]),
        RuleEntry(id: .dogLifeStages, values: [6, 9, 36, 48], references: [.aaha2019CanineLifeStage], status: .verified, verifiedRows: ["4.1", "4.2", "4.3", "4.4"]),
        RuleEntry(id: .dogSeniorShareOfLifespan, values: [LifeStages.dogSeniorShareOfLifespan], references: [.aaha2019CanineLifeStage], status: .verified, verifiedRows: ["4.4", "4.6", "4.7"]),
        RuleEntry(id: .wellnessExamFrequency, values: [6, 12], references: [.aaha2019CanineLifeStage, .aahaAafp2021FelineLifeStage], status: .verified, verifiedRows: ["11.24", "11.25", "11.26", "11.27", "11.28"]),
        RuleEntry(id: .coreVaccineSeries, values: [6, 8, 3, 4, 16], references: [.wsava2024Vaccination], status: .conflictResolved, verifiedRows: ["5.16", "5.20", "5.22", "5.25", "5.28", "5.44"]),
        RuleEntry(id: .coreVaccineFirstBooster, values: [26], references: [.wsava2024Vaccination], status: .conflictResolved, verifiedRows: ["5.18", "5.37"]),
        RuleEntry(id: .coreVaccineAdultBooster, values: [3, 3, 16], references: [.wsava2024Vaccination], status: .verified, verifiedRows: ["5.18", "5.24", "5.29"]),
        RuleEntry(id: .rabiesMainlandChinaDogs, values: [3, 1], references: [.chinaAnimalEpidemicPreventionLaw], status: .notInVerifiedSet),
        RuleEntry(id: .rabiesElsewhere, values: [], references: [.wsava2024Vaccination], status: .conflictResolved, verifiedRows: ["5.26", "5.31", "5.15"]),
        RuleEntry(id: .parasiteIntervals, values: [], references: [.esccapGL1, .esccapGL3, .capc, .troccapCanine, .troccapFeline], status: .conflictResolved, verifiedRows: ["6.1", "6.2", "6.4", "6.5", "6.9", "6.10", "6.11", "6.16", "6.17", "6.18", "6.19", "6.20", "6.21", "6.27", "6.28", "6.29", "6.30", "6.31", "6.35", "6.36", "6.37"]),
        RuleEntry(id: .urgentSigns, values: [], references: [.cornellFelineHealth, .internationalCatCareUrinary, .msdManual, .cornellCanineBloat, .aahaRespiratoryDistress, .avmaFirstAid, .aspcaPoison, .internationalCatCareLily], status: .verified, verifiedRows: ["8.1", "8.3", "8.4", "8.5", "8.6", "8.7", "8.8", "8.9", "8.10", "8.11", "8.12", "8.14", "8.19", "8.20"]),
        RuleEntry(id: .catNotEating, values: [Double(SymptomCatalog.catNotEatingEmergencyHours)], references: [.aahaSeniorPetHandout], status: .verified, verifiedRows: ["8.21"]),
        RuleEntry(id: .seizureThresholds, values: [Double(SymptomCatalog.seizureEmergencyMinutes), Double(SymptomCatalog.clusterSeizureCount), Double(SymptomCatalog.clusterSeizureHours)], references: [.avmaFirstAid, .acvimSeizures2024, .cornellSeizures], status: .conflictResolved, verifiedRows: ["8.15", "8.16", "8.17", "8.18"]),
        RuleEntry(id: .seniorSeizure, values: [], references: [.aahaSeniorPetHandout], status: .notInVerifiedSet),
        RuleEntry(id: .conservativeSameDayFloors, values: [], references: [.aahaSeniorPetHandout], status: .notInVerifiedSet),
        RuleEntry(id: .triageEscalationDefaults, values: [Double(Triage.signsTogetherForSameDay), Double(Triage.monitorFollowUpHours)], references: [], status: .productDefault),
        RuleEntry(id: .waterIntake, values: [], references: [.aahaSeniorPetHandout], status: .conflictResolved, verifiedRows: ["9.5", "9.9", "9.10"]),
        RuleEntry(id: .toothBrushingDaily, values: [1], references: [.wsavaDental, .aaha2019Dental], status: .conflictResolved, verifiedRows: ["11.1", "11.2", "11.5", "11.9"]),
        RuleEntry(id: .litterBoxDaily, values: [1], references: [.aafpIsfmHouseSoiling], status: .conflictResolved, verifiedRows: ["11.18", "11.21"]),
        RuleEntry(id: .routineDefaults, values: [], references: [], status: .productDefault),
        RuleEntry(id: .assessmentWindows, values: [90, 7, 180, 7, 7, 7, 30], references: [], status: .productDefault)
    ]

    public static func entry(_ id: RuleID) -> RuleEntry? {
        all.first { $0.id == id }
    }

    public static func entries(with status: VerificationStatus) -> [RuleEntry] {
        all.filter { $0.status == status }
    }
}
