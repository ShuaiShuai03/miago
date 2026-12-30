import Foundation
import MiagoKit
import SwiftData

nonisolated protocol AgentRecord: Codable, Equatable {
    var id: UUID { get }
}

extension PetRecord: AgentRecord {}
extension WeightEntryRecord: AgentRecord {}
extension BodyConditionEntryRecord: AgentRecord {}
extension HealthEventRecord: AgentRecord {}
extension SymptomCheckRecordRecord: AgentRecord {}
extension AssessmentRecordRecord: AgentRecord {}
extension PetDocumentRecord: AgentRecord {}
extension TreatmentRecord: AgentRecord {}
extension DoseLogRecord: AgentRecord {}
extension SnackItemRecord: AgentRecord {}
extension SnackLogRecord: AgentRecord {}
extension SnackPlanItemRecord: AgentRecord {}
extension RoutineReminderRecord: AgentRecord {}
extension ActivityLogRecord: AgentRecord {}
extension MemoryRecord: AgentRecord {}
extension DayEntryRecord: AgentRecord {}
extension SeniorCheckInRecord: AgentRecord {}
extension PetFigureRecord: AgentRecord {}

enum AgentUndoFailure: Error {
    case changedSince
    case gone
    case addedToSince
    case parentGone
    case doseLoggedSince
}

struct AgentFieldChange: Codable {
    var kind: BackupKind
    var id: UUID
    var before: [String: Any]
    var after: [String: Any]

    private enum CodingKeys: String, CodingKey {
        case kind, id, before, after
    }

    init(kind: BackupKind, id: UUID, before: [String: Any], after: [String: Any]) {
        self.kind = kind
        self.id = id
        self.before = before
        self.after = after
    }

    init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        kind = try container.decode(BackupKind.self, forKey: .kind)
        id = try container.decode(UUID.self, forKey: .id)
        func values(_ key: CodingKeys) throws -> [String: Any] {
            let data = try container.decode(Data.self, forKey: key)
            return try JSONSerialization.jsonObject(with: data) as? [String: Any] ?? [:]
        }
        before = try values(.before)
        after = try values(.after)
    }

    func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(kind, forKey: .kind)
        try container.encode(id, forKey: .id)
        try container.encode(JSONSerialization.data(withJSONObject: before), forKey: .before)
        try container.encode(JSONSerialization.data(withJSONObject: after), forKey: .after)
    }
}

struct AgentTable {
    let kind: BackupKind
    let diff: @MainActor (BackupArchive, BackupArchive, inout AgentUndo) -> Void
    let ids: @MainActor (BackupArchive) -> Set<UUID>
    let check: @MainActor (AgentUndo, BackupArchive) throws -> Void
    let revert: @MainActor (AgentFieldChange, ModelContext) -> Void
    let delete: @MainActor (Set<UUID>, ModelContext) -> Void

    static func make<Record: AgentRecord, Model: PersistentModel>(
        _ kind: BackupKind,
        _ path: WritableKeyPath<BackupArchive, [Record]>,
        coupled: [[String]] = [],
        id: @escaping @MainActor (Model) -> UUID,
        record: @escaping @MainActor (Model) -> Record,
        apply: @escaping @MainActor (Record, Model) -> Void
    ) -> AgentTable {
        AgentTable(
            kind: kind,
            diff: { before, after, undo in
                let old = Dictionary(before[keyPath: path].map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                let new = Dictionary(after[keyPath: path].map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                undo.created[keyPath: path] = after[keyPath: path].filter { old[$0.id] == nil }
                undo.deleted[keyPath: path] = before[keyPath: path].filter { new[$0.id] == nil }
                for (key, value) in old {
                    guard let current = new[key], current != value, let previous = fields(value), let next = fields(current) else { continue }
                    var names = Set(previous.keys).union(next.keys).filter { !same(previous[$0], next[$0]) }
                    guard !names.isEmpty else { continue }
                    for group in coupled where !names.isDisjoint(with: group) {
                        names.formUnion(group)
                    }
                    undo.updated.append(AgentFieldChange(
                        kind: kind,
                        id: key,
                        before: Dictionary(uniqueKeysWithValues: names.map { ($0, previous[$0] ?? NSNull()) }),
                        after: Dictionary(uniqueKeysWithValues: names.map { ($0, next[$0] ?? NSNull()) })
                    ))
                }
            },
            ids: { archive in Set(archive[keyPath: path].map(\.id)) },
            check: { undo, archive in
                let current = Dictionary(archive[keyPath: path].map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
                for added in undo.created[keyPath: path] {
                    guard let now = current[added.id] else { throw AgentUndoFailure.gone }
                    guard let first = fields(added), let second = fields(now),
                          Set(first.keys).union(second.keys).allSatisfy({ same(first[$0], second[$0]) }) else { throw AgentUndoFailure.changedSince }
                }
                for change in undo.updated where change.kind == kind {
                    guard let now = current[change.id], let values = fields(now) else { throw AgentUndoFailure.gone }
                    for name in change.before.keys where !AgentTable.mergedFields.contains(name) && !same(values[name], change.after[name]) {
                        throw AgentUndoFailure.changedSince
                    }
                }
            },
            revert: { change, context in
                guard let model = (try? context.fetch(FetchDescriptor<Model>()))?.first(where: { id($0) == change.id }),
                      var values = fields(record(model)) else { return }
                for (name, value) in change.before {
                    if AgentTable.mergedFields.contains(name), let previous = value as? [String], let next = change.after[name] as? [String], let current = values[name] as? [String] {
                        values[name] = merged(previous: previous, next: next, current: current)
                    } else {
                        values[name] = value is NSNull ? nil : value
                    }
                }
                guard let data = try? JSONSerialization.data(withJSONObject: values),
                      let restored = try? JSONDecoder().decode(Record.self, from: data) else { return }
                apply(restored, model)
            },
            delete: { ids, context in
                for model in (try? context.fetch(FetchDescriptor<Model>())) ?? [] where ids.contains(id(model)) && !model.isDeleted {
                    context.delete(model)
                }
            }
        )
    }

    private static func fields<Record: Encodable>(_ record: Record) -> [String: Any]? {
        guard let data = try? JSONEncoder().encode(record) else { return nil }
        return try? JSONSerialization.jsonObject(with: data) as? [String: Any]
    }

    private static func same(_ first: Any?, _ second: Any?) -> Bool {
        if let one = first as? NSNumber, let other = second as? NSNumber {
            return abs(one.doubleValue - other.doubleValue) < 1e-6
        }
        let left = (first ?? NSNull()) as? NSObject
        let right = (second ?? NSNull()) as? NSObject
        return left == right
    }

    static func merged(previous: [String], next: [String], current: [String]) -> [String] {
        if current == next { return previous }
        let added = Set(next).subtracting(previous)
        let removed = previous.filter { !next.contains($0) && !current.contains($0) }
        return current.filter { !added.contains($0) } + removed
    }

    static let mergedFields: Set<String> = ["preparingDone", "welcomeDone", "lovedThings"]

    static let all: [AgentTable] = [
        .make(.doseLog, \.doseLogs, coupled: [["statusRaw", "givenAt", "skipReasonRaw", "scheduledDate"]], id: { (model: DoseLog) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.scheduledDate = r.scheduledDate; m.loggedAt = r.loggedAt; m.givenAt = r.givenAt; m.statusRaw = r.statusRaw
            m.skipReasonRaw = r.skipReasonRaw; m.note = r.note; m.wasEdited = r.wasEdited
        }),
        .make(.weightEntry, \.weightEntries, id: { (model: WeightEntry) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.kilograms = r.kilograms; m.note = r.note
        }),
        .make(.bodyConditionEntry, \.bodyConditionEntries, id: { (model: BodyConditionEntry) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.ribsRaw = r.ribsRaw; m.waistRaw = r.waistRaw; m.tummyRaw = r.tummyRaw; m.score = r.score
        }),
        .make(.healthEvent, \.healthEvents, id: { (model: HealthEvent) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.kindRaw = r.kindRaw; m.title = r.title; m.detail = r.detail; m.symptomIDs = r.symptomIDs
            m.levelRaw = r.levelRaw; m.amountMillilitres = r.amountMillilitres; m.photo = r.photo
        }),
        .make(.symptomCheckRecord, \.symptomCheckRecords, id: { (model: SymptomCheckRecord) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.followUpDate = r.followUpDate; m.followUpDone = r.followUpDone
        }),
        .make(.assessmentRecord, \.assessmentRecords, id: { (model: AssessmentRecord) in model.id }, record: { DataExport.record($0) }, apply: { _, _ in }),
        .make(.petDocument, \.petDocuments, id: { (model: PetDocument) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.title = r.title; m.image = r.image
        }),
        .make(.snackItem, \.snackItems, coupled: [["kcalPerPiece", "pieceName"]], id: { (model: SnackItem) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.name = r.name; m.kcalPerPiece = r.kcalPerPiece; m.pieceName = r.pieceName; m.kcalSourceNote = r.kcalSourceNote
        }),
        .make(.snackLog, \.snackLogs, coupled: [["pieces", "kcal", "name"]], id: { (model: SnackLog) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.name = r.name; m.pieces = r.pieces; m.kcal = r.kcal; m.planItemID = r.planItemID
        }),
        .make(.snackPlanItem, \.snackPlanItems, id: { (model: SnackPlanItem) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.title = r.title; m.minuteOfDay = r.minuteOfDay; m.approxKcal = r.approxKcal; m.snackName = r.snackName
            m.isEnabled = r.isEnabled; m.notify = r.notify
        }),
        .make(.routineReminder, \.routineReminders, coupled: [["frequencyUnitRaw", "frequencyInterval", "timesPerDay", "weekday", "minuteOfDay"]], id: { (model: RoutineReminder) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.kindRaw = r.kindRaw; m.customTitle = r.customTitle; m.frequencyUnitRaw = r.frequencyUnitRaw
            m.frequencyInterval = r.frequencyInterval; m.timesPerDay = r.timesPerDay; m.weekday = r.weekday
            m.minuteOfDay = r.minuteOfDay; m.durationMinutes = r.durationMinutes; m.adaptsToLog = r.adaptsToLog
            m.notify = r.notify; m.isEnabled = r.isEnabled; m.snoozedUntil = r.snoozedUntil
        }),
        .make(.activityLog, \.activityLogs, id: { (model: ActivityLog) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.kindRaw = r.kindRaw; m.customTitle = r.customTitle; m.durationMinutes = r.durationMinutes; m.note = r.note
        }),
        .make(.memory, \.memories, id: { (model: Memory) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.caption = r.caption; m.photo = r.photo; m.isMilestone = r.isMilestone; m.isLetter = r.isLetter
            m.moodRaw = r.moodRaw; m.promptID = r.promptID
        }),
        .make(.dayEntry, \.dayEntries, id: { (model: DayEntry) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.ratingRaw = r.ratingRaw; m.goodTags = r.goodTags; m.hardTags = r.hardTags; m.note = r.note
        }),
        .make(.seniorCheckIn, \.seniorCheckIns, id: { (model: SeniorCheckIn) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.date = r.date; m.itemIDs = r.itemIDs
        }),
        .make(.petFigure, \.petFigures, id: { (model: PetFigure) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.createdAt = r.createdAt; m.recipe = r.recipe; m.coat = r.coat; m.photoMark = r.photoMark
        }),
        .make(.treatment, \.treatments, coupled: [["doseAmount", "doseUnit", "form", "name"], ["frequencyUnitRaw", "frequencyInterval", "timesPerDay", "minutesOfDay"]], id: { (model: Treatment) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.kindRaw = r.kindRaw; m.vaccineTypeRaw = r.vaccineTypeRaw; m.name = r.name; m.doseAmount = r.doseAmount
            m.doseUnit = r.doseUnit; m.form = r.form; m.withFood = r.withFood; m.frequencyUnitRaw = r.frequencyUnitRaw
            m.frequencyInterval = r.frequencyInterval; m.timesPerDay = r.timesPerDay; m.startDate = r.startDate
            m.minutesOfDay = r.minutesOfDay; m.endDate = r.endDate; m.isActive = r.isActive
            m.isTimeSensitive = r.isTimeSensitive; m.prescriber = r.prescriber; m.clinic = r.clinic; m.note = r.note
            m.isComfortCare = r.isComfortCare
        }),
        .make(.pet, \.pets, coupled: [["statusRaw", "statusBeforeRemembranceRaw", "passedDate"], ["speciesRaw", "breedIDs", "isMixedBreed", "breedSourceRaw"]], id: { (model: Pet) in model.id }, record: { DataExport.record($0) }, apply: { r, m in
            m.name = r.name; m.speciesRaw = r.speciesRaw; m.breedIDs = r.breedIDs; m.breedSourceRaw = r.breedSourceRaw
            m.isMixedBreed = r.isMixedBreed; m.sexRaw = r.sexRaw; m.isNeutered = r.isNeutered; m.birthDate = r.birthDate
            m.birthDateIsEstimated = r.birthDateIsEstimated; m.regionRaw = r.regionRaw; m.lifestyleRaw = r.lifestyleRaw
            m.microchip = r.microchip; m.vetName = r.vetName; m.vetClinic = r.vetClinic; m.vetPhone = r.vetPhone
            m.insurance = r.insurance; m.photo = r.photo; m.homeDate = r.homeDate; m.statusRaw = r.statusRaw
            m.statusBeforeRemembranceRaw = r.statusBeforeRemembranceRaw; m.passedDate = r.passedDate
            m.sortIndex = r.sortIndex; m.preparingDone = r.preparingDone; m.welcomeDone = r.welcomeDone
            m.welcomeFinished = r.welcomeFinished; m.lovedThings = r.lovedThings; m.foodNote = r.foodNote
        })
    ]
}

struct AgentUndo: Codable {
    var created: BackupArchive
    var deleted: BackupArchive
    var updated: [AgentFieldChange] = []
    var settingsBefore: [String: String] = [:]
    var settingsAfter: [String: String] = [:]

    struct Snapshot {
        var archive: BackupArchive
        var settings: [String: String]
    }

    static func snapshot(context: ModelContext, settings: AppSettings, includingPhoto: (UUID) -> Bool = { _ in false }) throws -> Snapshot {
        Snapshot(archive: try DataExport.makeArchive(context: context, includingPhoto: includingPhoto), settings: AgentSettings.values(settings))
    }

    init(before: Snapshot, after: Snapshot) {
        deleted = BackupArchive(formatVersion: before.archive.formatVersion, exportedAt: before.archive.exportedAt, app: before.archive.app)
        created = deleted
        for table in AgentTable.all {
            table.diff(before.archive, after.archive, &self)
        }
        for (name, value) in before.settings where after.settings[name] != value {
            settingsBefore[name] = value
            settingsAfter[name] = after.settings[name]
        }
    }

    var isDestructive: Bool {
        AgentTable.all.contains { !$0.ids(deleted).isEmpty }
    }

    var isEmpty: Bool {
        updated.isEmpty && settingsBefore.isEmpty && !isDestructive && AgentTable.all.allSatisfy { $0.ids(created).isEmpty }
    }

    func revert(context: ModelContext, settings: AppSettings) throws {
        try context.save()
        let touched = AgentTable.all.reduce(into: Set(updated.map(\.id))) { $0.formUnion($1.ids(created)) }
        let current = try DataExport.makeArchive(context: context, includingPhoto: touched.contains)
        try checkCreatedAreUntouched(current)
        try checkDeletedCanReturn(current)
        for table in AgentTable.all {
            try table.check(self, current)
        }
        try checkSettings(settings)
        _ = try DataExport.restore(deleted, into: context, mode: .merge)
        for change in updated {
            AgentTable.all.first { $0.kind == change.kind }?.revert(change, context)
        }
        for table in AgentTable.all {
            let ids = table.ids(created)
            if !ids.isEmpty { table.delete(ids, context) }
        }
        CareActions.saved(context)
        let values = AgentSettings.values(settings)
        for (name, value) in settingsBefore {
            if name == AgentSettings.preparingDone {
                func items(_ text: String?) -> [String] { (text ?? "").split(separator: ",").map(String.init) }
                let merged = AgentTable.merged(previous: items(value), next: items(settingsAfter[name]), current: items(values[name]))
                AgentSettings.set(name, to: merged.joined(separator: ","), in: settings)
            } else if values[name] == settingsAfter[name] {
                AgentSettings.set(name, to: value, in: settings)
            }
        }
    }

    private func checkSettings(_ settings: AppSettings) throws {
        let values = AgentSettings.values(settings)
        let hasRecords = !updated.isEmpty || isDestructive || AgentTable.all.contains { !$0.ids(created).isEmpty }
        for name in settingsBefore.keys where name != AgentSettings.preparingDone && !(name == "selected_pet" && (hasRecords || settingsBefore.count > 1)) {
            if values[name] != settingsAfter[name] { throw AgentUndoFailure.changedSince }
        }
    }

    private func ids(_ kind: BackupKind) -> Set<UUID> {
        AgentTable.all.first { $0.kind == kind }?.ids(created) ?? []
    }

    private func checkCreatedAreUntouched(_ current: BackupArchive) throws {
        let pets = ids(.pet)
        let treatments = ids(.treatment)
        func contains(_ kind: BackupKind, _ children: [(id: UUID, parent: UUID?)], in parents: Set<UUID>) -> Bool {
            let own = ids(kind)
            return children.contains { child in child.parent.map(parents.contains) == true && !own.contains(child.id) }
        }
        let added = contains(.doseLog, current.doseLogs.map { ($0.id, $0.treatment) }, in: treatments)
            || contains(.treatment, current.treatments.map { ($0.id, $0.pet) }, in: pets)
            || contains(.weightEntry, current.weightEntries.map { ($0.id, $0.pet) }, in: pets)
            || contains(.bodyConditionEntry, current.bodyConditionEntries.map { ($0.id, $0.pet) }, in: pets)
            || contains(.healthEvent, current.healthEvents.map { ($0.id, $0.pet) }, in: pets)
            || contains(.symptomCheckRecord, current.symptomCheckRecords.map { ($0.id, $0.pet) }, in: pets)
            || contains(.assessmentRecord, current.assessmentRecords.map { ($0.id, $0.pet) }, in: pets)
            || contains(.petDocument, current.petDocuments.map { ($0.id, $0.pet) }, in: pets)
            || contains(.snackItem, current.snackItems.map { ($0.id, $0.pet) }, in: pets)
            || contains(.snackLog, current.snackLogs.map { ($0.id, $0.pet) }, in: pets)
            || contains(.snackPlanItem, current.snackPlanItems.map { ($0.id, $0.pet) }, in: pets)
            || contains(.routineReminder, current.routineReminders.map { ($0.id, $0.pet) }, in: pets)
            || contains(.activityLog, current.activityLogs.map { ($0.id, $0.pet) }, in: pets)
            || contains(.memory, current.memories.map { ($0.id, $0.pet) }, in: pets)
            || contains(.dayEntry, current.dayEntries.map { ($0.id, $0.pet) }, in: pets)
            || contains(.seniorCheckIn, current.seniorCheckIns.map { ($0.id, $0.pet) }, in: pets)
            || contains(.petFigure, current.petFigures.map { ($0.id, $0.pet) }, in: pets)
        if added { throw AgentUndoFailure.addedToSince }
    }

    private func checkDeletedCanReturn(_ current: BackupArchive) throws {
        let pets = Set(current.pets.map(\.id)).union(deleted.pets.map(\.id))
        let treatments = Set(current.treatments.map(\.id)).union(deleted.treatments.map(\.id))
        var owners: [UUID?] = []
        owners += deleted.treatments.map(\.pet)
        owners += deleted.weightEntries.map(\.pet)
        owners += deleted.bodyConditionEntries.map(\.pet)
        owners += deleted.healthEvents.map(\.pet)
        owners += deleted.symptomCheckRecords.map(\.pet)
        owners += deleted.assessmentRecords.map(\.pet)
        owners += deleted.petDocuments.map(\.pet)
        owners += deleted.snackItems.map(\.pet)
        owners += deleted.snackLogs.map(\.pet)
        owners += deleted.snackPlanItems.map(\.pet)
        owners += deleted.routineReminders.map(\.pet)
        owners += deleted.activityLogs.map(\.pet)
        owners += deleted.memories.map(\.pet)
        owners += deleted.dayEntries.map(\.pet)
        owners += deleted.seniorCheckIns.map(\.pet)
        owners += deleted.petFigures.map(\.pet)
        if owners.compactMap({ $0 }).contains(where: { !pets.contains($0) }) { throw AgentUndoFailure.parentGone }
        for dose in deleted.doseLogs {
            if let treatment = dose.treatment, !treatments.contains(treatment) { throw AgentUndoFailure.parentGone }
            let taken = current.doseLogs.contains { $0.treatment == dose.treatment && abs($0.scheduledDate.timeIntervalSince(dose.scheduledDate)) < 60 }
            if taken { throw AgentUndoFailure.doseLoggedSince }
        }
    }
}

enum AgentSettings {
    static let preparingDone = "preparing_done"
    static let preparingDoneKey = "journey.preparing.done"
    static let preparingSpeciesKey = "journey.preparing.species"

    static func values(_ settings: AppSettings) -> [String: String] {
        [
            "selected_pet": settings.selectedPetID?.uuidString ?? "",
            "weight_unit": settings.weightUnit.rawValue,
            "appearance": settings.appearance.rawValue,
            "language": settings.language.rawValue,
            "medical_notifications": String(settings.medicalNotifications),
            "time_sensitive_alerts": String(settings.medicalTimeSensitive),
            "repeat_if_not_logged": String(settings.medicalRepeatIfNotLogged),
            "snack_notifications": String(settings.snackNotifications),
            "routine_notifications": String(settings.routineNotifications),
            "check_in_notifications": String(settings.checkInNotifications),
            "quiet_hours": String(settings.quietHoursEnabled),
            "quiet_start": String(settings.quietStartMinute),
            "quiet_end": String(settings.quietEndMinute),
            "say_why": String(settings.notificationsSayWhy),
            "icloud_sync": String(settings.iCloudSyncEnabled),
            "preparing_species": JourneyDefaults.store.string(forKey: preparingSpeciesKey) ?? Species.cat.rawValue,
            preparingDone: JourneyDefaults.store.string(forKey: preparingDoneKey) ?? ""
        ]
    }

    @discardableResult
    static func set(_ name: String, to value: String, in settings: AppSettings) -> Bool {
        let lowered = value.lowercased().trimmingCharacters(in: .whitespaces)
        let flag: Bool? = ["true", "on", "yes"].contains(lowered) ? true : ["false", "off", "no"].contains(lowered) ? false : nil
        func toggle(_ path: ReferenceWritableKeyPath<AppSettings, Bool>) -> Bool {
            guard let flag else { return false }
            settings[keyPath: path] = flag
            return true
        }
        func minute(_ path: ReferenceWritableKeyPath<AppSettings, Int>) -> Bool {
            let parts = lowered.split(separator: ":").compactMap { Int($0) }
            let total = parts.count == 2 ? ((0...23).contains(parts[0]) && (0...59).contains(parts[1]) ? parts[0] * 60 + parts[1] : nil) : Int(lowered)
            guard let total, (0..<1440).contains(total) else { return false }
            settings[keyPath: path] = total
            return true
        }
        switch name {
        case preparingDone:
            JourneyDefaults.store.set(value, forKey: preparingDoneKey)
        case "preparing_species":
            guard let species = Species(rawValue: lowered) else { return false }
            JourneyDefaults.store.set(species.rawValue, forKey: preparingSpeciesKey)
        case "selected_pet":
            settings.selectedPetID = UUID(uuidString: value)
        case "weight_unit":
            let unit: WeightUnit? = ["kg", "kilograms"].contains(lowered) ? .kilograms : ["lb", "lbs", "pounds"].contains(lowered) ? .pounds : nil
            guard let unit else { return false }
            settings.weightUnit = unit
        case "appearance":
            guard let choice = AppearanceChoice(rawValue: lowered) else { return false }
            settings.appearance = choice
        case "language":
            let language: AppLanguage? = switch lowered {
            case "system": .system
            case "en", "english": .english
            case "zh", "zh-hans", "chinese", "中文", "简体中文": .simplifiedChinese
            default: nil
            }
            guard let language else { return false }
            if settings.language != language { settings.language = language }
        case "medical_notifications": return toggle(\.medicalNotifications)
        case "time_sensitive_alerts": return toggle(\.medicalTimeSensitive)
        case "repeat_if_not_logged": return toggle(\.medicalRepeatIfNotLogged)
        case "snack_notifications": return toggle(\.snackNotifications)
        case "routine_notifications": return toggle(\.routineNotifications)
        case "check_in_notifications": return toggle(\.checkInNotifications)
        case "quiet_hours": return toggle(\.quietHoursEnabled)
        case "quiet_start": return minute(\.quietStartMinute)
        case "quiet_end": return minute(\.quietEndMinute)
        case "say_why": return toggle(\.notificationsSayWhy)
        case "icloud_sync": return toggle(\.iCloudSyncEnabled)
        default: return false
        }
        return true
    }
}

final class AgentSubject {
    var petID: UUID?
}

final class AgentBlobs {
    private(set) var before: [UUID: Data?] = [:]

    func keep(_ id: UUID, _ data: Data?) {
        if before[id] == nil { before[id] = data }
    }

    func restore(into archive: inout BackupArchive) {
        for index in archive.pets.indices { if let data = before[archive.pets[index].id] { archive.pets[index].photo = data } }
        for index in archive.healthEvents.indices { if let data = before[archive.healthEvents[index].id] { archive.healthEvents[index].photo = data } }
        for index in archive.petDocuments.indices { if let data = before[archive.petDocuments[index].id] { archive.petDocuments[index].image = data } }
        for index in archive.memories.indices { if let data = before[archive.memories[index].id] { archive.memories[index].photo = data } }
        for index in archive.petFigures.indices { if let data = before[archive.petFigures[index].id] { archive.petFigures[index].coat = data } }
    }
}

extension BackupArchive {
    var photoOwnerIDs: Set<UUID> {
        Set(pets.map(\.id) + healthEvents.map(\.id) + petDocuments.map(\.id) + memories.map(\.id) + petFigures.map(\.id))
    }
}
