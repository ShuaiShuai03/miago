import Foundation

public enum SymptomGroup: String, Codable, CaseIterable, Sendable {
    case toilet
    case eatingAndDrinking
    case energyAndBehaviour
    case breathingAndCollapse
    case injuryAndToxins
}

public enum SymptomID: String, Codable, CaseIterable, Sendable {
    case strainingToUrinate
    case littleOrNoUrine
    case bloodInUrine
    case urinatingMoreOften
    case toiletingOutsideLitterBox
    case diarrhoea
    case constipation
    case bloodInStool
    case notEating
    case eatingLess
    case drinkingMore
    case drinkingLess
    case vomiting
    case unproductiveRetching
    case swollenBelly
    case drooling
    case lethargy
    case restless
    case hiding
    case limping
    case signsOfPain
    case itchingOrScratching
    case difficultyBreathing
    case openMouthBreathing
    case coughing
    case collapse
    case paleGums
    case seizureOverFiveMinutes
    case repeatedSeizures
    case seizureBrief
    case overheating
    case ateSomethingToxic
    case lilyContact
    case bleedingFromNoseOrMouth
    case coughingBlood
    case wound
}

public enum TriageReason: Codable, Hashable, Sendable {
    case possibleUrinaryBlockage(maleCatAtGreaterRisk: Bool)
    case possibleBloat
    case breathingDistress
    case catOpenMouthBreathing
    case possibleInternalBleeding
    case collapse
    case toxinExposure
    case lilyExposure
    case prolongedSeizure(overMinutes: Int)
    case clusterSeizures(atLeast: Int, withinHours: Int)
    case heatstroke
    case catNotEating(overHours: Int)
    case seizureInSeniorPet
    case conservativeFloor
    case persistsBeyondToday(duration: SymptomDuration)
    case severalSignsTogether(count: Int)
    case singleSignNoticedToday
}

public struct SymptomRule: Codable, Hashable, Sendable {
    public var species: Species?
    public var beyondToday: Bool
    public var urgency: Urgency
    public var reason: TriageReason
    public var references: [ReferenceID]
    public var seniorOnly: Bool

    public init(species: Species? = nil, beyondToday: Bool = false, urgency: Urgency, reason: TriageReason, references: [ReferenceID], seniorOnly: Bool = false) {
        self.species = species
        self.beyondToday = beyondToday
        self.urgency = urgency
        self.reason = reason
        self.references = references
        self.seniorOnly = seniorOnly
    }

    public func matches(species: Species, duration: SymptomDuration) -> Bool {
        matches(species: species, duration: duration, isSenior: false)
    }

    public func matches(species: Species, duration: SymptomDuration, isSenior: Bool) -> Bool {
        if let required = self.species, required != species { return false }
        if beyondToday, duration == .today { return false }
        if seniorOnly, !isSenior { return false }
        return true
    }
}

public struct Symptom: Codable, Hashable, Sendable, Identifiable {
    public var id: SymptomID
    public var group: SymptomGroup
    public var species: [Species]
    public var rules: [SymptomRule]

    public init(id: SymptomID, group: SymptomGroup, species: [Species] = Species.allCases, rules: [SymptomRule] = []) {
        self.id = id
        self.group = group
        self.species = species
        self.rules = rules
    }

    public func applies(to species: Species) -> Bool {
        self.species.contains(species)
    }

    public func isUrgentOnItsOwn(for species: Species) -> Bool {
        isUrgentOnItsOwn(for: species, isSenior: false)
    }

    public func isUrgentOnItsOwn(for species: Species, isSenior: Bool) -> Bool {
        guard applies(to: species) else { return false }
        return rules.contains { $0.urgency == .emergency && !$0.beyondToday && ($0.species == nil || $0.species == species) && (!$0.seniorOnly || isSenior) }
    }
}

public struct SymptomGroupList: Codable, Hashable, Sendable, Identifiable {
    public var group: SymptomGroup
    public var symptoms: [Symptom]

    public var id: SymptomGroup { group }

    public init(group: SymptomGroup, symptoms: [Symptom]) {
        self.group = group
        self.symptoms = symptoms
    }
}

public enum SymptomCatalog {
    public static let seizureEmergencyMinutes = 5
    public static let clusterSeizureCount = 2
    public static let clusterSeizureHours = 24
    public static let catNotEatingEmergencyHours = 24

    private static func emergency(_ reason: TriageReason, _ references: [ReferenceID], species: Species? = nil, beyondToday: Bool = false) -> SymptomRule {
        SymptomRule(species: species, beyondToday: beyondToday, urgency: .emergency, reason: reason, references: references)
    }

    private static func floor(_ references: [ReferenceID], species: Species? = nil) -> SymptomRule {
        SymptomRule(species: species, urgency: .sameDay, reason: .conservativeFloor, references: references)
    }

    private static let blockage = emergency(.possibleUrinaryBlockage(maleCatAtGreaterRisk: false), [.cornellFelineHealth, .internationalCatCareUrinary], species: .cat)
    private static let bloat = emergency(.possibleBloat, [.msdManual, .cornellCanineBloat, .aahaSeniorPetHandout], species: .dog)
    private static let bleeding = emergency(.possibleInternalBleeding, [.avmaFirstAid])
    private static let handout: [ReferenceID] = [.aahaSeniorPetHandout]

    public static let all: [Symptom] = [
        Symptom(id: .strainingToUrinate, group: .toilet, rules: [blockage, floor(handout, species: .dog)]),
        Symptom(id: .littleOrNoUrine, group: .toilet, rules: [blockage, floor(handout, species: .dog)]),
        Symptom(id: .bloodInUrine, group: .toilet, rules: [bleeding]),
        Symptom(id: .urinatingMoreOften, group: .toilet),
        Symptom(id: .toiletingOutsideLitterBox, group: .toilet, species: [.cat]),
        Symptom(id: .diarrhoea, group: .toilet),
        Symptom(id: .constipation, group: .toilet),
        Symptom(id: .bloodInStool, group: .toilet, rules: [bleeding]),
        Symptom(id: .notEating, group: .eatingAndDrinking, rules: [
            emergency(.catNotEating(overHours: catNotEatingEmergencyHours), handout, species: .cat, beyondToday: true)
        ]),
        Symptom(id: .eatingLess, group: .eatingAndDrinking),
        Symptom(id: .drinkingMore, group: .eatingAndDrinking),
        Symptom(id: .drinkingLess, group: .eatingAndDrinking),
        Symptom(id: .vomiting, group: .eatingAndDrinking),
        Symptom(id: .unproductiveRetching, group: .eatingAndDrinking, species: [.dog], rules: [bloat]),
        Symptom(id: .swollenBelly, group: .eatingAndDrinking, rules: [bloat, floor(handout, species: .cat)]),
        Symptom(id: .drooling, group: .eatingAndDrinking),
        Symptom(id: .lethargy, group: .energyAndBehaviour),
        Symptom(id: .restless, group: .energyAndBehaviour),
        Symptom(id: .hiding, group: .energyAndBehaviour, species: [.cat]),
        Symptom(id: .limping, group: .energyAndBehaviour),
        Symptom(id: .signsOfPain, group: .energyAndBehaviour, rules: [floor(handout)]),
        Symptom(id: .itchingOrScratching, group: .energyAndBehaviour),
        Symptom(id: .difficultyBreathing, group: .breathingAndCollapse, rules: [emergency(.breathingDistress, [.aahaRespiratoryDistress])]),
        Symptom(id: .openMouthBreathing, group: .breathingAndCollapse, species: [.cat], rules: [emergency(.catOpenMouthBreathing, [.aahaRespiratoryDistress], species: .cat)]),
        Symptom(id: .coughing, group: .breathingAndCollapse),
        Symptom(id: .collapse, group: .breathingAndCollapse, rules: [emergency(.collapse, [.avmaFirstAid])]),
        Symptom(id: .paleGums, group: .breathingAndCollapse, rules: [bleeding]),
        Symptom(id: .seizureOverFiveMinutes, group: .breathingAndCollapse, rules: [
            emergency(.prolongedSeizure(overMinutes: seizureEmergencyMinutes), [.avmaFirstAid, .acvimSeizures2024, .cornellSeizures])
        ]),
        Symptom(id: .repeatedSeizures, group: .breathingAndCollapse, rules: [
            emergency(.clusterSeizures(atLeast: clusterSeizureCount, withinHours: clusterSeizureHours), [.avmaFirstAid])
        ]),
        Symptom(id: .seizureBrief, group: .breathingAndCollapse, rules: [
            floor(handout),
            SymptomRule(urgency: .emergency, reason: .seizureInSeniorPet, references: handout, seniorOnly: true)
        ]),
        Symptom(id: .overheating, group: .breathingAndCollapse, rules: [emergency(.heatstroke, [.avmaFirstAid])]),
        Symptom(id: .ateSomethingToxic, group: .injuryAndToxins, rules: [emergency(.toxinExposure, [.avmaFirstAid, .aspcaPoison])]),
        Symptom(id: .lilyContact, group: .injuryAndToxins, species: [.cat], rules: [emergency(.lilyExposure, [.internationalCatCareLily], species: .cat)]),
        Symptom(id: .bleedingFromNoseOrMouth, group: .injuryAndToxins, rules: [bleeding]),
        Symptom(id: .coughingBlood, group: .injuryAndToxins, rules: [bleeding]),
        Symptom(id: .wound, group: .injuryAndToxins)
    ]

    private static let index: [SymptomID: Symptom] = Dictionary(uniqueKeysWithValues: all.map { ($0.id, $0) })

    public static func symptom(_ id: SymptomID) -> Symptom {
        index[id] ?? Symptom(id: id, group: .energyAndBehaviour)
    }

    public static func symptom(rawID: String) -> Symptom? {
        SymptomID(rawValue: rawID).map(symptom)
    }

    public static func symptoms(for species: Species) -> [Symptom] {
        all.filter { $0.applies(to: species) }
    }

    public static func grouped(for species: Species) -> [SymptomGroupList] {
        SymptomGroup.allCases.map { group in
            SymptomGroupList(group: group, symptoms: all.filter { $0.group == group && $0.applies(to: species) })
        }
    }

    public static func urgentSigns(for species: Species) -> [SymptomID] {
        all.filter { $0.isUrgentOnItsOwn(for: species) }.map(\.id)
    }

    public static func urgentSigns(for species: Species, isSenior: Bool) -> [SymptomID] {
        all.filter { $0.isUrgentOnItsOwn(for: species, isSenior: isSenior) }.map(\.id)
    }
}

public struct TriageDriver: Codable, Hashable, Sendable {
    public var symptom: SymptomID?
    public var urgency: Urgency
    public var reason: TriageReason
    public var references: [ReferenceID]

    public init(symptom: SymptomID?, urgency: Urgency, reason: TriageReason, references: [ReferenceID]) {
        self.symptom = symptom
        self.urgency = urgency
        self.reason = reason
        self.references = references
    }
}

public enum EscalationCondition: Codable, Hashable, Sendable {
    case anyEscalationSignAppears
    case anotherSignAppears
    case signStillPresentAtFollowUp(hours: Int)
    case catStopsEatingForMoreThan(hours: Int)
}

public struct TriageResult: Codable, Hashable, Sendable {
    public var urgency: Urgency
    public var drivers: [TriageDriver]
    public var symptoms: [SymptomID]
    public var ignoredSymptomIDs: [String]
    public var duration: SymptomDuration
    public var escalationSigns: [SymptomID]
    public var escalationConditions: [EscalationCondition]
    public var followUpAfterHours: Int?
    public var followUpDate: Date?
    public var references: [ReferenceID]
    public var isDiagnosis: Bool
    public var seniorRulesApplied: Bool

    public init(urgency: Urgency, drivers: [TriageDriver], symptoms: [SymptomID], ignoredSymptomIDs: [String], duration: SymptomDuration, escalationSigns: [SymptomID], escalationConditions: [EscalationCondition], followUpAfterHours: Int?, followUpDate: Date?, references: [ReferenceID], seniorRulesApplied: Bool = false) {
        self.urgency = urgency
        self.drivers = drivers
        self.symptoms = symptoms
        self.ignoredSymptomIDs = ignoredSymptomIDs
        self.duration = duration
        self.escalationSigns = escalationSigns
        self.escalationConditions = escalationConditions
        self.followUpAfterHours = followUpAfterHours
        self.followUpDate = followUpDate
        self.references = references
        self.isDiagnosis = false
        self.seniorRulesApplied = seniorRulesApplied
    }
}

public enum Triage {
    public static let monitorFollowUpHours = 24
    public static let signsTogetherForSameDay = 2

    public static let defaultCalendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        return calendar
    }()

    public static func isSenior(profile: PetProfile, now: Date, calendar: Calendar) -> Bool {
        LifeStages.stage(for: profile, at: now, calendar: calendar)?.stage == .senior
    }

    public static func evaluate(symptomIDs: [String], duration: SymptomDuration, profile: PetProfile, now: Date) -> TriageResult {
        evaluate(symptomIDs: symptomIDs, duration: duration, profile: profile, now: now, calendar: defaultCalendar)
    }

    public static func evaluate(symptoms: [SymptomID], duration: SymptomDuration, profile: PetProfile, now: Date) -> TriageResult {
        evaluate(symptoms: symptoms, duration: duration, profile: profile, now: now, calendar: defaultCalendar)
    }

    public static func evaluate(symptomIDs: [String], duration: SymptomDuration, profile: PetProfile, now: Date, calendar: Calendar) -> TriageResult {
        var known: [SymptomID] = []
        var ignored: [String] = []
        for raw in symptomIDs {
            if let id = SymptomID(rawValue: raw) { known.append(id) } else { ignored.append(raw) }
        }
        var result = evaluate(symptoms: known, duration: duration, profile: profile, now: now, calendar: calendar)
        result.ignoredSymptomIDs = ignored + result.ignoredSymptomIDs
        return result
    }

    public static func evaluate(symptoms: [SymptomID], duration: SymptomDuration, profile: PetProfile, now: Date, calendar: Calendar) -> TriageResult {
        let isSenior = isSenior(profile: profile, now: now, calendar: calendar)
        var selected: [Symptom] = []
        var ignored: [String] = []
        for id in symptoms where !selected.contains(where: { $0.id == id }) {
            let symptom = SymptomCatalog.symptom(id)
            if symptom.applies(to: profile.species) { selected.append(symptom) } else { ignored.append(id.rawValue) }
        }

        var drivers: [TriageDriver] = []
        for symptom in selected {
            let matching = symptom.rules.filter { $0.matches(species: profile.species, duration: duration, isSenior: isSenior) }
            if let top = matching.max(by: { $0.urgency < $1.urgency }) {
                drivers.append(TriageDriver(symptom: symptom.id, urgency: top.urgency, reason: resolved(top.reason, profile: profile), references: top.references))
            }
        }
        if duration != .today {
            for symptom in selected where !drivers.contains(where: { $0.symptom == symptom.id }) {
                drivers.append(TriageDriver(symptom: symptom.id, urgency: .sameDay, reason: .persistsBeyondToday(duration: duration), references: []))
            }
        }
        if selected.count >= signsTogetherForSameDay {
            drivers.append(TriageDriver(symptom: nil, urgency: .sameDay, reason: .severalSignsTogether(count: selected.count), references: []))
        }
        for symptom in selected where !drivers.contains(where: { $0.symptom == symptom.id }) {
            drivers.append(TriageDriver(symptom: symptom.id, urgency: .monitor, reason: .singleSignNoticedToday, references: []))
        }

        let urgency = drivers.map(\.urgency).max() ?? .monitor
        let ordered = drivers.enumerated().sorted { lhs, rhs in
            lhs.element.urgency == rhs.element.urgency ? lhs.offset < rhs.offset : lhs.element.urgency > rhs.element.urgency
        }.map(\.element)

        let selectedIDs = selected.map(\.id)
        let selectedGroups = Set(selected.map(\.group))
        let urgent = SymptomCatalog.all.filter { $0.isUrgentOnItsOwn(for: profile.species, isSenior: isSenior) && !selectedIDs.contains($0.id) }
        let escalationSigns = urgency == .emergency ? [] : (urgent.filter { selectedGroups.contains($0.group) } + urgent.filter { !selectedGroups.contains($0.group) }).map(\.id)

        var conditions: [EscalationCondition] = []
        var followUpHours: Int?
        if urgency != .emergency {
            conditions.append(.anyEscalationSignAppears)
            if urgency == .monitor {
                followUpHours = monitorFollowUpHours
                conditions.append(.anotherSignAppears)
                conditions.append(.signStillPresentAtFollowUp(hours: monitorFollowUpHours))
            }
            if profile.species == .cat, duration == .today, selectedIDs.contains(.notEating) || selectedIDs.contains(.eatingLess) {
                conditions.append(.catStopsEatingForMoreThan(hours: SymptomCatalog.catNotEatingEmergencyHours))
            }
        }

        var references: [ReferenceID] = []
        for reference in ordered.flatMap(\.references) where !references.contains(reference) {
            references.append(reference)
        }
        if urgency != .emergency {
            let escalationReferences = SymptomCatalog.all
                .filter { escalationSigns.contains($0.id) }
                .flatMap { $0.rules.filter { $0.urgency == .emergency && (!$0.seniorOnly || isSenior) }.flatMap(\.references) }
            for reference in escalationReferences where !references.contains(reference) {
                references.append(reference)
            }
        }

        return TriageResult(
            urgency: urgency,
            drivers: ordered,
            symptoms: selectedIDs,
            ignoredSymptomIDs: ignored,
            duration: duration,
            escalationSigns: escalationSigns,
            escalationConditions: conditions,
            followUpAfterHours: followUpHours,
            followUpDate: followUpHours.map { now.addingTimeInterval(Double($0) * 3600) },
            references: references,
            seniorRulesApplied: isSenior
        )
    }

    private static func resolved(_ reason: TriageReason, profile: PetProfile) -> TriageReason {
        if case .possibleUrinaryBlockage = reason {
            return .possibleUrinaryBlockage(maleCatAtGreaterRisk: profile.species == .cat && profile.sex == .male)
        }
        return reason
    }
}
