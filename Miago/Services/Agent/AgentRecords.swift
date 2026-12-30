import Foundation
import MiagoKit
import SwiftData

struct AgentReference {
    var model: any PersistentModel
    var petID: UUID?
}

struct AgentRecords {
    private(set) var references: [String: AgentReference] = [:]
    private var numbers: [String: Int] = [:]
    static let recent = 8

    private mutating func add(_ prefix: String, _ model: any PersistentModel, pet: Pet, _ text: String, owner: String) -> String {
        let number = (numbers[prefix] ?? 0) + 1
        numbers[prefix] = number
        let key = "\(prefix)\(number)"
        references[key] = AgentReference(model: model, petID: pet.id)
        return "\(key): \(owner)\(text)"
    }

    static func day(_ date: Date, calendar: Calendar = .current) -> String {
        let parts = calendar.dateComponents([.year, .month, .day], from: date)
        return String(format: "%04d-%02d-%02d", parts.year ?? 0, parts.month ?? 0, parts.day ?? 0)
    }

    static func time(_ minute: Int) -> String {
        String(format: "%02d:%02d", minute / 60, minute % 60)
    }

    static func now(_ date: Date, calendar: Calendar = .current) -> String {
        let weekday = date.formatted(.dateTime.weekday(.wide).locale(Locale(identifier: "en_US")))
        return "\(day(date, calendar: calendar)) \(time(Fmt.minuteOfDay(date, calendar: calendar))) \(weekday)"
    }

    static func describe(_ frequency: Frequency) -> String {
        frequency.unit == .once ? "once" : "every \(frequency.interval) \(frequency.unit.rawValue) x\(frequency.timesPerDay)"
    }

    mutating func lines(categories: [AgentCategory], pets: [Pet], focus: [Pet], settings: AppSettings) -> [String] {
        var result = pets.sorted { $0.sortIndex < $1.sortIndex }.map { pet in
            "PET \(pet.name): \(pet.species.rawValue), \(pet.status.rawValue)"
        }
        for pet in focus {
            let owner = focus.count > 1 ? "(\(pet.name)) " : ""
            for category in categories {
                result += lines(category, pet: pet, owner: owner, settings: settings)
            }
        }
        if categories.contains(.app) {
            let values = AgentSettings.values(settings).filter { $0.key != "selected_pet" }.sorted { $0.key < $1.key }
            result.append("SETTINGS: " + values.map { "\($0.key)=\($0.value)" }.joined(separator: ", "))
        }
        if categories.contains(.healthChecks) {
            var signs: [String] = []
            for species in Set(focus.map(\.species)) {
                signs += SymptomCatalog.symptoms(for: species).map(\.id.rawValue).filter { !signs.contains($0) }
            }
            result.insert("SIGNS: " + signs.joined(separator: ", "), at: 0)
        }
        if categories.contains(.journey) {
            result.insert("SENIOR_ITEMS: " + SeniorCheckInItemID.allCases.map(\.rawValue).joined(separator: ", "), at: 0)
            result.insert("GOOD_TAGS: " + ComfortCare.goodDayTags.joined(separator: ", "), at: 0)
            result.insert("HARD_TAGS: " + ComfortCare.hardDayTags.joined(separator: ", "), at: 0)
        }
        return result
    }

    private mutating func lines(_ category: AgentCategory, pet: Pet, owner: String, settings: AppSettings) -> [String] {
        var result: [String] = []
        switch category {
        case .pets:
            let breeds = pet.breedIDs.map { BreedCatalog.shared.name($0) }.joined(separator: ", ")
            result.append("\(owner)PROFILE: breed \(breeds.isEmpty ? "-" : breeds), \(pet.sex.rawValue), neutered \(pet.isNeutered), born \(pet.birthDate.map { Self.day($0) } ?? "-"), loves \(pet.lovedThings.joined(separator: ", "))")
        case .healthLog:
            for entry in pet.sortedWeights.prefix(Self.recent) {
                result.append(add("W", entry, pet: pet, "weight \(Fmt.number(entry.kilograms, maxFraction: 2)) kg \(Self.day(entry.date)) \(entry.note)", owner: owner))
            }
            for event in (pet.healthEvents ?? []).filter({ $0.kind == .note }).sorted(by: { $0.date > $1.date }).prefix(Self.recent) {
                result.append(add("H", event, pet: pet, "note \(Self.day(event.date)) \(event.title) \(event.detail)", owner: owner))
            }
            for log in (pet.activities ?? []).sorted(by: { $0.date > $1.date }).prefix(Self.recent) {
                result.append(add("A", log, pet: pet, "activity \(log.kindRaw) \(log.customTitle) \(Self.day(log.date))", owner: owner))
            }
        case .healthChecks:
            for check in (pet.symptomChecks ?? []).sorted(by: { $0.date > $1.date }).prefix(Self.recent) {
                result.append(add("S", check, pet: pet, "symptom check \(Self.day(check.date)) \(check.symptomIDs.joined(separator: ",")) \(check.urgencyRaw)\(check.followUpDate == nil ? "" : " follow-up on")", owner: owner))
            }
            for document in (pet.documents ?? []).sorted(by: { $0.date > $1.date }).prefix(Self.recent) {
                result.append(add("F", document, pet: pet, "document \(Self.day(document.date)) \(document.title)", owner: owner))
            }
        case .treatments:
            for treatment in (pet.treatments ?? []).sorted(by: { ($0.isActive ? 0 : 1, $0.createdAt) < ($1.isActive ? 0 : 1, $1.createdAt) }).prefix(Self.recent * 2) {
                let dose = treatment.doseUnit.isEmpty ? "" : " \(Fmt.number(treatment.doseAmount, maxFraction: 2)) \(treatment.doseUnit)"
                let times = treatment.minutesOfDay.map(Self.time).joined(separator: " ")
                result.append(add("T", treatment, pet: pet, "\(treatment.kindRaw) \(treatment.name)\(dose), \(Self.describe(treatment.frequency)) at \(times)\(treatment.isActive ? "" : ", stopped")", owner: owner))
            }
            let doses = (pet.treatments ?? []).flatMap { $0.doses ?? [] }.sorted { $0.scheduledDate > $1.scheduledDate }.prefix(Self.recent)
            for dose in doses {
                result.append(add("D", dose, pet: pet, "dose log \(dose.treatment?.name ?? "") \(Self.day(dose.scheduledDate)) \(Self.time(Fmt.minuteOfDay(dose.scheduledDate))) \(dose.statusRaw)", owner: owner))
            }
        case .snacks:
            for item in pet.sortedSnackItems.prefix(Self.recent * 2) {
                result.append(add("I", item, pet: pet, "snack \(item.name) \(Fmt.number(item.kcalPerPiece)) kcal each", owner: owner))
            }
            for item in pet.sortedSnackPlan {
                result.append(add("N", item, pet: pet, "planned \(item.title) \(Self.time(item.minuteOfDay)) \(item.snackName)", owner: owner))
            }
            for log in (pet.snackLogs ?? []).sorted(by: { $0.date > $1.date }).prefix(Self.recent) {
                result.append(add("L", log, pet: pet, "eaten \(log.name) x\(Fmt.number(log.pieces)) \(Self.day(log.date))", owner: owner))
            }
        case .routines:
            for routine in (pet.routines ?? []).sorted(by: { $0.createdAt < $1.createdAt }) {
                result.append(add("R", routine, pet: pet, "reminder \(routine.kindRaw) \(routine.customTitle), \(Self.describe(routine.frequency)) at \(Self.time(routine.minuteOfDay))\(routine.isEnabled ? "" : ", off")", owner: owner))
            }
        case .journey:
            if let step = pet.lifeStageResult().map({ $0.stage == .juvenile ? JourneyStepKind.juvenile : $0.stage == .senior ? .senior : .adult }),
               let guide = StageGuide.make(step: step, species: pet.species, currentStage: pet.lifeStageResult()?.stage, petName: pet.displayName) {
                result.append("\(owner)STAGE_GUIDE: " + guide.actions.filter { $0.kind == .manual }.map { "\($0.id) = \($0.title)" }.joined(separator: "; "))
            }
            for memory in pet.sortedMemories.prefix(Self.recent) {
                result.append(add("M", memory, pet: pet, "\(memory.isLetter ? "letter" : "memory") \(Self.day(memory.date)) \(String(memory.caption.prefix(60)))", owner: owner))
            }
            let welcome = WelcomeChecklist.groups(species: pet.species, isJuvenile: pet.lifeStageResult()?.stage == .juvenile, petName: pet.name).flatMap(\.items)
            let checklist = pet.status == .preparing ? PreparingChecklist.groups(for: pet.species).flatMap(\.items) : pet.welcomeFinished ? [] : welcome
            if !checklist.isEmpty {
                result.append("\(owner)CHECKLIST: " + checklist.map { "\($0.id) = \($0.title)" }.joined(separator: "; "))
            }
        case .app:
            if let record = pet.assessments?.max(by: { $0.date < $1.date }), let report = try? AssessmentReport.decoded(from: record.payload) {
                result.append("\(owner)FINDINGS: " + report.findings.map(\.id.rawValue).joined(separator: ", "))
            }
        }
        return result
    }

    func referenced(_ item: String) -> (any PersistentModel)? {
        let wanted = item.trimmingCharacters(in: .whitespacesAndNewlines)
        return references[String(wanted.prefix { $0 != ":" && $0 != " " }).uppercased()]?.model
    }

    func find<Model: PersistentModel>(_ item: String, among candidates: [Model], exactOnly: Bool = false, names: (Model) -> [String]) -> Model? {
        let wanted = item.trimmingCharacters(in: .whitespacesAndNewlines)
        if let referenced = referenced(wanted) as? Model, candidates.contains(where: { $0.persistentModelID == referenced.persistentModelID }) {
            return referenced
        }
        let lowered = wanted.lowercased()
        guard !lowered.isEmpty else { return nil }
        let exact = candidates.filter { candidate in names(candidate).contains { $0.lowercased() == lowered } }
        if !exact.isEmpty { return exact.count == 1 ? exact.first : nil }
        if exactOnly { return nil }
        let partial = candidates.filter { candidate in
            names(candidate).contains { name in
                let value = name.lowercased()
                return value.count > 1 && (value.contains(lowered) || lowered.contains(value))
            }
        }
        return partial.count == 1 ? partial.first : nil
    }
}
