import Foundation
import MiagoKit
import SwiftData

nonisolated enum ImportMode: String, Sendable {
    case merge
    case replace
}

nonisolated enum BackupKind: String, Codable, CaseIterable, Sendable {
    case pet
    case weightEntry
    case bodyConditionEntry
    case healthEvent
    case symptomCheckRecord
    case assessmentRecord
    case petDocument
    case treatment
    case doseLog
    case snackItem
    case snackLog
    case snackPlanItem
    case routineReminder
    case activityLog
    case memory
    case dayEntry
    case seniorCheckIn
    case petFigure

    var archiveKey: String {
        switch self {
        case .pet: "pets"
        case .weightEntry: "weightEntries"
        case .bodyConditionEntry: "bodyConditionEntries"
        case .healthEvent: "healthEvents"
        case .symptomCheckRecord: "symptomCheckRecords"
        case .assessmentRecord: "assessmentRecords"
        case .petDocument: "petDocuments"
        case .treatment: "treatments"
        case .doseLog: "doseLogs"
        case .snackItem: "snackItems"
        case .snackLog: "snackLogs"
        case .snackPlanItem: "snackPlanItems"
        case .routineReminder: "routineReminders"
        case .activityLog: "activityLogs"
        case .memory: "memories"
        case .dayEntry: "dayEntries"
        case .seniorCheckIn: "seniorCheckIns"
        case .petFigure: "petFigures"
        }
    }

    var modelType: any PersistentModel.Type {
        switch self {
        case .pet: Pet.self
        case .weightEntry: WeightEntry.self
        case .bodyConditionEntry: BodyConditionEntry.self
        case .healthEvent: HealthEvent.self
        case .symptomCheckRecord: SymptomCheckRecord.self
        case .assessmentRecord: AssessmentRecord.self
        case .petDocument: PetDocument.self
        case .treatment: Treatment.self
        case .doseLog: DoseLog.self
        case .snackItem: SnackItem.self
        case .snackLog: SnackLog.self
        case .snackPlanItem: SnackPlanItem.self
        case .routineReminder: RoutineReminder.self
        case .activityLog: ActivityLog.self
        case .memory: Memory.self
        case .dayEntry: DayEntry.self
        case .seniorCheckIn: SeniorCheckIn.self
        case .petFigure: PetFigure.self
        }
    }
}

nonisolated struct ImportSummary: Equatable, Sendable {
    var mode: ImportMode
    var exportedAt: Date
    var added: [BackupKind: Int] = [:]
    var alreadyPresent: [BackupKind: Int] = [:]
    var removed: Int = 0
    var addedPetNames: [String] = []

    var petsAdded: Int { added[.pet] ?? 0 }
    var totalAdded: Int { added.values.reduce(0, +) }
    var recordsAdded: Int { totalAdded - petsAdded }
    var totalAlreadyPresent: Int { alreadyPresent.values.reduce(0, +) }
    var isEmpty: Bool { totalAdded == 0 }
}

nonisolated enum DataExportError: LocalizedError, Equatable {
    case unreadable
    case unsupportedFormat(found: Int)
    case newerFormat(found: Int, supported: Int)

    var errorDescription: String? {
        switch self {
        case .unreadable:
            String(localized: "This file isn't a Miago backup, or it is damaged.")
        case .unsupportedFormat:
            String(localized: "This backup uses a format Miago doesn't recognise.")
        case .newerFormat:
            String(localized: "This backup was made by a newer version of Miago. Update Miago, then import it again.")
        }
    }
}

nonisolated struct BackupAppInfo: Codable, Equatable, Sendable {
    var name: String
    var version: String
    var build: String

    static var current: BackupAppInfo {
        let info = Bundle.main.infoDictionary ?? [:]
        return BackupAppInfo(
            name: "Miago",
            version: info["CFBundleShortVersionString"] as? String ?? "",
            build: info["CFBundleVersion"] as? String ?? ""
        )
    }
}

nonisolated struct BackupArchive: Codable, Equatable, Sendable {
    var formatVersion: Int
    var exportedAt: Date
    var app: BackupAppInfo
    var pets: [PetRecord] = []
    var weightEntries: [WeightEntryRecord] = []
    var bodyConditionEntries: [BodyConditionEntryRecord] = []
    var healthEvents: [HealthEventRecord] = []
    var symptomCheckRecords: [SymptomCheckRecordRecord] = []
    var assessmentRecords: [AssessmentRecordRecord] = []
    var petDocuments: [PetDocumentRecord] = []
    var treatments: [TreatmentRecord] = []
    var doseLogs: [DoseLogRecord] = []
    var snackItems: [SnackItemRecord] = []
    var snackLogs: [SnackLogRecord] = []
    var snackPlanItems: [SnackPlanItemRecord] = []
    var routineReminders: [RoutineReminderRecord] = []
    var activityLogs: [ActivityLogRecord] = []
    var memories: [MemoryRecord] = []
    var dayEntries: [DayEntryRecord] = []
    var seniorCheckIns: [SeniorCheckInRecord] = []
    var petFigures: [PetFigureRecord] = []
}

extension BackupArchive {
    nonisolated init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            formatVersion: try container.decode(Int.self, forKey: .formatVersion),
            exportedAt: try container.decode(Date.self, forKey: .exportedAt),
            app: try container.decode(BackupAppInfo.self, forKey: .app)
        )
        pets = try container.decode([PetRecord].self, forKey: .pets)
        weightEntries = try container.decode([WeightEntryRecord].self, forKey: .weightEntries)
        bodyConditionEntries = try container.decode([BodyConditionEntryRecord].self, forKey: .bodyConditionEntries)
        healthEvents = try container.decode([HealthEventRecord].self, forKey: .healthEvents)
        symptomCheckRecords = try container.decode([SymptomCheckRecordRecord].self, forKey: .symptomCheckRecords)
        assessmentRecords = try container.decode([AssessmentRecordRecord].self, forKey: .assessmentRecords)
        petDocuments = try container.decode([PetDocumentRecord].self, forKey: .petDocuments)
        treatments = try container.decode([TreatmentRecord].self, forKey: .treatments)
        doseLogs = try container.decode([DoseLogRecord].self, forKey: .doseLogs)
        snackItems = try container.decode([SnackItemRecord].self, forKey: .snackItems)
        snackLogs = try container.decode([SnackLogRecord].self, forKey: .snackLogs)
        snackPlanItems = try container.decode([SnackPlanItemRecord].self, forKey: .snackPlanItems)
        routineReminders = try container.decode([RoutineReminderRecord].self, forKey: .routineReminders)
        activityLogs = try container.decode([ActivityLogRecord].self, forKey: .activityLogs)
        memories = try container.decode([MemoryRecord].self, forKey: .memories)
        dayEntries = try container.decode([DayEntryRecord].self, forKey: .dayEntries)
        seniorCheckIns = try container.decode([SeniorCheckInRecord].self, forKey: .seniorCheckIns)
        petFigures = formatVersion < 2 && !container.contains(.petFigures) ? [] : try container.decode([PetFigureRecord].self, forKey: .petFigures)
    }
}

nonisolated struct PetRecord: Codable, Equatable, Sendable {
    var id: UUID
    var name: String
    var speciesRaw: String
    var breedIDs: [String]
    var breedSourceRaw: String
    var isMixedBreed: Bool
    var sexRaw: String
    var isNeutered: Bool
    var birthDate: Date?
    var birthDateIsEstimated: Bool
    var regionRaw: String
    var lifestyleRaw: String
    var microchip: String
    var vetName: String
    var vetClinic: String
    var vetPhone: String
    var insurance: String
    var photo: Data?
    var homeDate: Date?
    var statusRaw: String
    var statusBeforeRemembranceRaw: String
    var passedDate: Date?
    var createdAt: Date
    var sortIndex: Int
    var preparingDone: [String]
    var welcomeDone: [String]
    var welcomeFinished: Bool
    var lovedThings: [String]
    var foodNote: String
}

nonisolated struct WeightEntryRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var kilograms: Double
    var note: String
    var pet: UUID?
}

nonisolated struct BodyConditionEntryRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var ribsRaw: String
    var waistRaw: String
    var tummyRaw: String
    var score: Int
    var pet: UUID?
}

nonisolated struct HealthEventRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var kindRaw: String
    var title: String
    var detail: String
    var symptomIDs: [String]
    var levelRaw: String
    var amountMillilitres: Double?
    var photo: Data?
    var pet: UUID?
}

nonisolated struct SymptomCheckRecordRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var symptomIDs: [String]
    var durationRaw: String
    var urgencyRaw: String
    var followUpDate: Date?
    var followUpDone: Bool
    var pet: UUID?
}

nonisolated struct AssessmentRecordRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var payload: Data
    var watchCount: Int
    var onTrackCount: Int
    var missingCount: Int
    var pet: UUID?
}

nonisolated struct PetDocumentRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var title: String
    var image: Data?
    var pet: UUID?
}

nonisolated struct TreatmentRecord: Codable, Equatable, Sendable {
    var id: UUID
    var kindRaw: String
    var vaccineTypeRaw: String
    var name: String
    var doseAmount: Double
    var doseUnit: String
    var form: String
    var withFood: Bool
    var frequencyUnitRaw: String
    var frequencyInterval: Int
    var timesPerDay: Int
    var startDate: Date
    var minutesOfDay: [Int]
    var endDate: Date?
    var isActive: Bool
    var isTimeSensitive: Bool
    var prescriber: String
    var clinic: String
    var note: String
    var isComfortCare: Bool
    var createdAt: Date
    var pet: UUID?
}

nonisolated struct DoseLogRecord: Codable, Equatable, Sendable {
    var id: UUID
    var scheduledDate: Date
    var loggedAt: Date
    var givenAt: Date?
    var statusRaw: String
    var skipReasonRaw: String
    var note: String
    var wasEdited: Bool
    var treatment: UUID?
}

nonisolated struct SnackItemRecord: Codable, Equatable, Sendable {
    var id: UUID
    var name: String
    var kcalPerPiece: Double
    var pieceName: String
    var kcalSourceNote: String
    var createdAt: Date
    var pet: UUID?
}

nonisolated struct SnackLogRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var name: String
    var pieces: Double
    var kcal: Double
    var planItemID: UUID?
    var pet: UUID?
}

nonisolated struct SnackPlanItemRecord: Codable, Equatable, Sendable {
    var id: UUID
    var title: String
    var minuteOfDay: Int
    var approxKcal: Double
    var snackName: String
    var isEnabled: Bool
    var notify: Bool
    var pet: UUID?
}

nonisolated struct RoutineReminderRecord: Codable, Equatable, Sendable {
    var id: UUID
    var kindRaw: String
    var customTitle: String
    var frequencyUnitRaw: String
    var frequencyInterval: Int
    var timesPerDay: Int
    var weekday: Int?
    var minuteOfDay: Int
    var durationMinutes: Int
    var adaptsToLog: Bool
    var notify: Bool
    var isEnabled: Bool
    var snoozedUntil: Date?
    var wasSuggested: Bool
    var suggestionReasonRaw: String
    var createdAt: Date
    var pet: UUID?
}

nonisolated struct ActivityLogRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var kindRaw: String
    var customTitle: String
    var durationMinutes: Int
    var note: String
    var pet: UUID?
}

nonisolated struct MemoryRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var caption: String
    var photo: Data?
    var isMilestone: Bool
    var isLetter: Bool
    var moodRaw: String = ""
    var promptID: String = ""
    var pet: UUID?
}

extension MemoryRecord {
    nonisolated init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        self.init(
            id: try container.decode(UUID.self, forKey: .id),
            date: try container.decode(Date.self, forKey: .date),
            caption: try container.decode(String.self, forKey: .caption),
            photo: try container.decodeIfPresent(Data.self, forKey: .photo),
            isMilestone: try container.decode(Bool.self, forKey: .isMilestone),
            isLetter: try container.decode(Bool.self, forKey: .isLetter),
            moodRaw: try container.decodeIfPresent(String.self, forKey: .moodRaw) ?? "",
            promptID: try container.decodeIfPresent(String.self, forKey: .promptID) ?? "",
            pet: try container.decodeIfPresent(UUID.self, forKey: .pet)
        )
    }
}

nonisolated struct PetFigureRecord: Codable, Equatable, Sendable {
    var id: UUID
    var createdAt: Date
    var recipe: Data
    var coat: Data?
    var photoMark: String
    var pet: UUID?
}

nonisolated struct DayEntryRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var ratingRaw: String
    var goodTags: [String]
    var hardTags: [String]
    var note: String
    var pet: UUID?
}

nonisolated struct SeniorCheckInRecord: Codable, Equatable, Sendable {
    var id: UUID
    var date: Date
    var itemIDs: [String]
    var pet: UUID?
}

nonisolated enum BackupCoding {
    static let formatVersion = 2

    static func encoder() -> JSONEncoder {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys]
        encoder.dataEncodingStrategy = .base64
        encoder.nonConformingFloatEncodingStrategy = .convertToString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan")
        encoder.dateEncodingStrategy = .custom { date, encoder in
            var container = encoder.singleValueContainer()
            try container.encode(date.formatted(Date.ISO8601FormatStyle(includingFractionalSeconds: true)))
        }
        return encoder
    }

    static func decoder() -> JSONDecoder {
        let decoder = JSONDecoder()
        decoder.dataDecodingStrategy = .base64
        decoder.nonConformingFloatDecodingStrategy = .convertFromString(positiveInfinity: "inf", negativeInfinity: "-inf", nan: "nan")
        decoder.dateDecodingStrategy = .custom { decoder in
            let container = try decoder.singleValueContainer()
            let text = try container.decode(String.self)
            if let date = try? Date.ISO8601FormatStyle(includingFractionalSeconds: true).parse(text) {
                return date
            }
            if let date = try? Date.ISO8601FormatStyle().parse(text) {
                return date
            }
            throw DecodingError.dataCorruptedError(in: container, debugDescription: "Not an ISO 8601 date")
        }
        return decoder
    }

    static func archive(from data: Data) throws -> BackupArchive {
        struct Header: Decodable {
            var formatVersion: Int
        }
        guard let header = try? decoder().decode(Header.self, from: data) else {
            throw DataExportError.unreadable
        }
        if header.formatVersion > formatVersion {
            throw DataExportError.newerFormat(found: header.formatVersion, supported: formatVersion)
        }
        if header.formatVersion < 1 {
            throw DataExportError.unsupportedFormat(found: header.formatVersion)
        }
        do {
            return try decoder().decode(BackupArchive.self, from: data)
        } catch {
            throw DataExportError.unreadable
        }
    }
}

extension Notification.Name {
    static let miagoDataErased = Notification.Name("MiagoDataErased")
}

enum DataExport {
    static func backupFilename(for date: Date = .now) -> String {
        let day = date.formatted(Date.ISO8601FormatStyle(timeZone: .current).year().month().day())
        return "Miago-backup-\(day).json"
    }

    static func makeBackup(context: ModelContext) throws -> Data {
        try makeBackup(context: context, now: .now)
    }

    static func makeBackup(context: ModelContext, now: Date) throws -> Data {
        try BackupCoding.encoder().encode(makeArchive(context: context, now: now))
    }

    static func makeArchive(context: ModelContext, now: Date = .now, includingPhoto: (UUID) -> Bool = { _ in true }) throws -> BackupArchive {
        var archive = BackupArchive(formatVersion: BackupCoding.formatVersion, exportedAt: now, app: .current)
        archive.pets = try all(Pet.self, context)
            .sorted { ($0.sortIndex, $0.createdAt, $0.id.uuidString) < ($1.sortIndex, $1.createdAt, $1.id.uuidString) }
            .map { record($0, includingPhoto: includingPhoto($0.id)) }
        archive.weightEntries = try all(WeightEntry.self, context).map(record).sorted(by: \.date, \.id)
        archive.bodyConditionEntries = try all(BodyConditionEntry.self, context).map(record).sorted(by: \.date, \.id)
        archive.healthEvents = try all(HealthEvent.self, context).map { record($0, includingPhoto: includingPhoto($0.id)) }.sorted(by: \.date, \.id)
        archive.symptomCheckRecords = try all(SymptomCheckRecord.self, context).map(record).sorted(by: \.date, \.id)
        archive.assessmentRecords = try all(AssessmentRecord.self, context).map(record).sorted(by: \.date, \.id)
        archive.petDocuments = try all(PetDocument.self, context).map { record($0, includingPhoto: includingPhoto($0.id)) }.sorted(by: \.date, \.id)
        archive.treatments = try all(Treatment.self, context).map(record).sorted(by: \.createdAt, \.id)
        archive.doseLogs = try all(DoseLog.self, context).map(record).sorted(by: \.scheduledDate, \.id)
        archive.snackItems = try all(SnackItem.self, context).map(record).sorted(by: \.createdAt, \.id)
        archive.snackLogs = try all(SnackLog.self, context).map(record).sorted(by: \.date, \.id)
        archive.snackPlanItems = try all(SnackPlanItem.self, context).map(record).sorted { ($0.minuteOfDay, $0.id.uuidString) < ($1.minuteOfDay, $1.id.uuidString) }
        archive.routineReminders = try all(RoutineReminder.self, context).map(record).sorted(by: \.createdAt, \.id)
        archive.activityLogs = try all(ActivityLog.self, context).map(record).sorted(by: \.date, \.id)
        archive.memories = try all(Memory.self, context).map { record($0, includingPhoto: includingPhoto($0.id)) }.sorted(by: \.date, \.id)
        archive.dayEntries = try all(DayEntry.self, context).map(record).sorted(by: \.date, \.id)
        archive.seniorCheckIns = try all(SeniorCheckIn.self, context).map(record).sorted(by: \.date, \.id)
        archive.petFigures = try all(PetFigure.self, context).map { record($0, includingPhoto: includingPhoto($0.id)) }.sorted(by: \.createdAt, \.id)
        return archive
    }

    static func preview(of data: Data, in context: ModelContext, mode: ImportMode) throws -> ImportSummary {
        let archive = try BackupCoding.archive(from: data)
        return try plan(archive, context: context, mode: mode).summary
    }

    @discardableResult
    static func restore(from data: Data, into context: ModelContext, mode: ImportMode) throws -> ImportSummary {
        try restore(BackupCoding.archive(from: data), into: context, mode: mode)
    }

    @discardableResult
    static func restore(_ archive: BackupArchive, into context: ModelContext, mode: ImportMode) throws -> ImportSummary {
        if context.hasChanges {
            try context.save()
        }
        let plan = try plan(archive, context: context, mode: mode)
        do {
            for object in plan.deletions {
                context.delete(object)
            }
            for object in plan.insertions {
                context.insert(object)
            }
            for link in plan.links {
                link()
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        return plan.summary
    }

    static func eraseAll(in context: ModelContext, forgettingHistory: Bool = true) throws {
        if context.hasChanges {
            try context.save()
        }
        do {
            for object in try everyObject(in: context) {
                context.delete(object)
            }
            try context.save()
        } catch {
            context.rollback()
            throw error
        }
        if forgettingHistory {
            NotificationCenter.default.post(name: .miagoDataErased, object: nil)
        }
    }

    static func objectCount(in context: ModelContext) throws -> Int {
        try everyObject(in: context).count
    }

    private struct Plan {
        var deletions: [any PersistentModel] = []
        var insertions: [any PersistentModel] = []
        var links: [() -> Void] = []
        var summary: ImportSummary
    }

    private static func all<Model: PersistentModel>(_ type: Model.Type, _ context: ModelContext) throws -> [Model] {
        try context.fetch(FetchDescriptor<Model>())
    }

    private static func everyObject(in context: ModelContext) throws -> [any PersistentModel] {
        var objects: [any PersistentModel] = []
        objects += try all(Pet.self, context)
        objects += try all(WeightEntry.self, context)
        objects += try all(BodyConditionEntry.self, context)
        objects += try all(HealthEvent.self, context)
        objects += try all(SymptomCheckRecord.self, context)
        objects += try all(AssessmentRecord.self, context)
        objects += try all(PetDocument.self, context)
        objects += try all(Treatment.self, context)
        objects += try all(DoseLog.self, context)
        objects += try all(SnackItem.self, context)
        objects += try all(SnackLog.self, context)
        objects += try all(SnackPlanItem.self, context)
        objects += try all(RoutineReminder.self, context)
        objects += try all(ActivityLog.self, context)
        objects += try all(Memory.self, context)
        objects += try all(DayEntry.self, context)
        objects += try all(SeniorCheckIn.self, context)
        objects += try all(PetFigure.self, context)
        return objects
    }

    private static func fresh<Record>(
        _ records: [Record],
        id: (Record) -> UUID,
        known: Set<UUID>,
        kind: BackupKind,
        summary: inout ImportSummary
    ) -> [Record] {
        var seen = known
        var result: [Record] = []
        var present = 0
        for record in records {
            if seen.insert(id(record)).inserted {
                result.append(record)
            } else {
                present += 1
            }
        }
        summary.added[kind] = result.count
        summary.alreadyPresent[kind] = present
        return result
    }

    private static func plan(_ archive: BackupArchive, context: ModelContext, mode: ImportMode) throws -> Plan {
        var plan = Plan(summary: ImportSummary(mode: mode, exportedAt: archive.exportedAt))
        let keep = mode == .merge

        let existingPets = try all(Pet.self, context)
        let existingTreatments = try all(Treatment.self, context)
        if mode == .replace {
            plan.deletions = try everyObject(in: context)
            plan.summary.removed = plan.deletions.count
        }

        var pets: [UUID: Pet] = [:]
        var treatments: [UUID: Treatment] = [:]
        if keep {
            for pet in existingPets where pets[pet.id] == nil { pets[pet.id] = pet }
            for treatment in existingTreatments where treatments[treatment.id] == nil { treatments[treatment.id] = treatment }
        }

        func known<Model: PersistentModel>(_ type: Model.Type, _ id: (Model) -> UUID) throws -> Set<UUID> {
            keep ? Set(try all(type, context).map(id)) : []
        }

        for record in fresh(archive.pets, id: \.id, known: Set(pets.keys), kind: .pet, summary: &plan.summary) {
            let pet = model(record)
            pets[record.id] = pet
            plan.insertions.append(pet)
            plan.summary.addedPetNames.append(record.name)
        }

        for record in fresh(archive.treatments, id: \.id, known: Set(treatments.keys), kind: .treatment, summary: &plan.summary) {
            let treatment = model(record)
            treatments[record.id] = treatment
            plan.insertions.append(treatment)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { treatment.pet = owner }
        }

        for record in fresh(archive.doseLogs, id: \.id, known: try known(DoseLog.self) { $0.id }, kind: .doseLog, summary: &plan.summary) {
            let dose = model(record)
            plan.insertions.append(dose)
            let owner = record.treatment.flatMap { treatments[$0] }
            plan.links.append { dose.treatment = owner }
        }

        for record in fresh(archive.weightEntries, id: \.id, known: try known(WeightEntry.self) { $0.id }, kind: .weightEntry, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.bodyConditionEntries, id: \.id, known: try known(BodyConditionEntry.self) { $0.id }, kind: .bodyConditionEntry, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.healthEvents, id: \.id, known: try known(HealthEvent.self) { $0.id }, kind: .healthEvent, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.symptomCheckRecords, id: \.id, known: try known(SymptomCheckRecord.self) { $0.id }, kind: .symptomCheckRecord, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.assessmentRecords, id: \.id, known: try known(AssessmentRecord.self) { $0.id }, kind: .assessmentRecord, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.petDocuments, id: \.id, known: try known(PetDocument.self) { $0.id }, kind: .petDocument, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.snackItems, id: \.id, known: try known(SnackItem.self) { $0.id }, kind: .snackItem, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.snackLogs, id: \.id, known: try known(SnackLog.self) { $0.id }, kind: .snackLog, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.snackPlanItems, id: \.id, known: try known(SnackPlanItem.self) { $0.id }, kind: .snackPlanItem, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.routineReminders, id: \.id, known: try known(RoutineReminder.self) { $0.id }, kind: .routineReminder, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.activityLogs, id: \.id, known: try known(ActivityLog.self) { $0.id }, kind: .activityLog, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.memories, id: \.id, known: try known(Memory.self) { $0.id }, kind: .memory, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.dayEntries, id: \.id, known: try known(DayEntry.self) { $0.id }, kind: .dayEntry, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.seniorCheckIns, id: \.id, known: try known(SeniorCheckIn.self) { $0.id }, kind: .seniorCheckIn, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        for record in fresh(archive.petFigures, id: \.id, known: try known(PetFigure.self) { $0.id }, kind: .petFigure, summary: &plan.summary) {
            let object = model(record)
            plan.insertions.append(object)
            let owner = record.pet.flatMap { pets[$0] }
            plan.links.append { object.pet = owner }
        }

        return plan
    }
}

private extension Array {
    nonisolated func sorted(by date: KeyPath<Element, Date>, _ id: KeyPath<Element, UUID>) -> [Element] {
        sorted { ($0[keyPath: date], $0[keyPath: id].uuidString) < ($1[keyPath: date], $1[keyPath: id].uuidString) }
    }
}

extension DataExport {
    static func record(_ pet: Pet, includingPhoto: Bool = true) -> PetRecord {
        PetRecord(
            id: pet.id,
            name: pet.name,
            speciesRaw: pet.speciesRaw,
            breedIDs: pet.breedIDs,
            breedSourceRaw: pet.breedSourceRaw,
            isMixedBreed: pet.isMixedBreed,
            sexRaw: pet.sexRaw,
            isNeutered: pet.isNeutered,
            birthDate: pet.birthDate,
            birthDateIsEstimated: pet.birthDateIsEstimated,
            regionRaw: pet.regionRaw,
            lifestyleRaw: pet.lifestyleRaw,
            microchip: pet.microchip,
            vetName: pet.vetName,
            vetClinic: pet.vetClinic,
            vetPhone: pet.vetPhone,
            insurance: pet.insurance,
            photo: includingPhoto ? pet.photo : nil,
            homeDate: pet.homeDate,
            statusRaw: pet.statusRaw,
            statusBeforeRemembranceRaw: pet.statusBeforeRemembranceRaw,
            passedDate: pet.passedDate,
            createdAt: pet.createdAt,
            sortIndex: pet.sortIndex,
            preparingDone: pet.preparingDone,
            welcomeDone: pet.welcomeDone,
            welcomeFinished: pet.welcomeFinished,
            lovedThings: pet.lovedThings,
            foodNote: pet.foodNote
        )
    }

    static func model(_ record: PetRecord) -> Pet {
        let pet = Pet()
        pet.id = record.id
        pet.name = record.name
        pet.speciesRaw = record.speciesRaw
        pet.breedIDs = record.breedIDs
        pet.breedSourceRaw = record.breedSourceRaw
        pet.isMixedBreed = record.isMixedBreed
        pet.sexRaw = record.sexRaw
        pet.isNeutered = record.isNeutered
        pet.birthDate = record.birthDate
        pet.birthDateIsEstimated = record.birthDateIsEstimated
        pet.regionRaw = record.regionRaw
        pet.lifestyleRaw = record.lifestyleRaw
        pet.microchip = record.microchip
        pet.vetName = record.vetName
        pet.vetClinic = record.vetClinic
        pet.vetPhone = record.vetPhone
        pet.insurance = record.insurance
        pet.photo = record.photo
        pet.homeDate = record.homeDate
        pet.statusRaw = record.statusRaw
        pet.statusBeforeRemembranceRaw = record.statusBeforeRemembranceRaw
        pet.passedDate = record.passedDate
        pet.createdAt = record.createdAt
        pet.sortIndex = record.sortIndex
        pet.preparingDone = record.preparingDone
        pet.welcomeDone = record.welcomeDone
        pet.welcomeFinished = record.welcomeFinished
        pet.lovedThings = record.lovedThings
        pet.foodNote = record.foodNote
        return pet
    }

    static func record(_ entry: WeightEntry) -> WeightEntryRecord {
        WeightEntryRecord(id: entry.id, date: entry.date, kilograms: entry.kilograms, note: entry.note, pet: entry.pet?.id)
    }

    static func model(_ record: WeightEntryRecord) -> WeightEntry {
        let entry = WeightEntry(date: record.date, kilograms: record.kilograms, note: record.note)
        entry.id = record.id
        return entry
    }

    static func record(_ entry: BodyConditionEntry) -> BodyConditionEntryRecord {
        BodyConditionEntryRecord(
            id: entry.id, date: entry.date, ribsRaw: entry.ribsRaw, waistRaw: entry.waistRaw,
            tummyRaw: entry.tummyRaw, score: entry.score, pet: entry.pet?.id
        )
    }

    static func model(_ record: BodyConditionEntryRecord) -> BodyConditionEntry {
        let entry = BodyConditionEntry(date: record.date, ribs: .easyToFeel, waist: .clear, tummy: .tucked, score: record.score)
        entry.id = record.id
        entry.ribsRaw = record.ribsRaw
        entry.waistRaw = record.waistRaw
        entry.tummyRaw = record.tummyRaw
        return entry
    }

    static func record(_ event: HealthEvent, includingPhoto: Bool = true) -> HealthEventRecord {
        HealthEventRecord(
            id: event.id, date: event.date, kindRaw: event.kindRaw, title: event.title, detail: event.detail,
            symptomIDs: event.symptomIDs, levelRaw: event.levelRaw, amountMillilitres: event.amountMillilitres,
            photo: includingPhoto ? event.photo : nil, pet: event.pet?.id
        )
    }

    static func model(_ record: HealthEventRecord) -> HealthEvent {
        let event = HealthEvent(date: record.date, kind: .note, title: record.title, detail: record.detail)
        event.id = record.id
        event.kindRaw = record.kindRaw
        event.symptomIDs = record.symptomIDs
        event.levelRaw = record.levelRaw
        event.amountMillilitres = record.amountMillilitres
        event.photo = record.photo
        return event
    }

    static func record(_ check: SymptomCheckRecord) -> SymptomCheckRecordRecord {
        SymptomCheckRecordRecord(
            id: check.id, date: check.date, symptomIDs: check.symptomIDs, durationRaw: check.durationRaw,
            urgencyRaw: check.urgencyRaw, followUpDate: check.followUpDate, followUpDone: check.followUpDone,
            pet: check.pet?.id
        )
    }

    static func model(_ record: SymptomCheckRecordRecord) -> SymptomCheckRecord {
        let check = SymptomCheckRecord(date: record.date, symptomIDs: record.symptomIDs, duration: .today, urgency: .monitor)
        check.id = record.id
        check.durationRaw = record.durationRaw
        check.urgencyRaw = record.urgencyRaw
        check.followUpDate = record.followUpDate
        check.followUpDone = record.followUpDone
        return check
    }

    static func record(_ assessment: AssessmentRecord) -> AssessmentRecordRecord {
        AssessmentRecordRecord(
            id: assessment.id, date: assessment.date, payload: assessment.payload, watchCount: assessment.watchCount,
            onTrackCount: assessment.onTrackCount, missingCount: assessment.missingCount, pet: assessment.pet?.id
        )
    }

    static func model(_ record: AssessmentRecordRecord) -> AssessmentRecord {
        let assessment = AssessmentRecord(
            date: record.date, payload: record.payload, watchCount: record.watchCount,
            onTrackCount: record.onTrackCount, missingCount: record.missingCount
        )
        assessment.id = record.id
        return assessment
    }

    static func record(_ document: PetDocument, includingPhoto: Bool = true) -> PetDocumentRecord {
        PetDocumentRecord(id: document.id, date: document.date, title: document.title, image: includingPhoto ? document.image : nil, pet: document.pet?.id)
    }

    static func model(_ record: PetDocumentRecord) -> PetDocument {
        let document = PetDocument(date: record.date, title: record.title, image: record.image)
        document.id = record.id
        return document
    }

    static func record(_ treatment: Treatment) -> TreatmentRecord {
        TreatmentRecord(
            id: treatment.id,
            kindRaw: treatment.kindRaw,
            vaccineTypeRaw: treatment.vaccineTypeRaw,
            name: treatment.name,
            doseAmount: treatment.doseAmount,
            doseUnit: treatment.doseUnit,
            form: treatment.form,
            withFood: treatment.withFood,
            frequencyUnitRaw: treatment.frequencyUnitRaw,
            frequencyInterval: treatment.frequencyInterval,
            timesPerDay: treatment.timesPerDay,
            startDate: treatment.startDate,
            minutesOfDay: treatment.minutesOfDay,
            endDate: treatment.endDate,
            isActive: treatment.isActive,
            isTimeSensitive: treatment.isTimeSensitive,
            prescriber: treatment.prescriber,
            clinic: treatment.clinic,
            note: treatment.note,
            isComfortCare: treatment.isComfortCare,
            createdAt: treatment.createdAt,
            pet: treatment.pet?.id
        )
    }

    static func model(_ record: TreatmentRecord) -> Treatment {
        let treatment = Treatment(kind: .medicine, name: record.name, startDate: record.startDate)
        treatment.id = record.id
        treatment.kindRaw = record.kindRaw
        treatment.vaccineTypeRaw = record.vaccineTypeRaw
        treatment.doseAmount = record.doseAmount
        treatment.doseUnit = record.doseUnit
        treatment.form = record.form
        treatment.withFood = record.withFood
        treatment.frequencyUnitRaw = record.frequencyUnitRaw
        treatment.frequencyInterval = record.frequencyInterval
        treatment.timesPerDay = record.timesPerDay
        treatment.minutesOfDay = record.minutesOfDay
        treatment.endDate = record.endDate
        treatment.isActive = record.isActive
        treatment.isTimeSensitive = record.isTimeSensitive
        treatment.prescriber = record.prescriber
        treatment.clinic = record.clinic
        treatment.note = record.note
        treatment.isComfortCare = record.isComfortCare
        treatment.createdAt = record.createdAt
        return treatment
    }

    static func record(_ dose: DoseLog) -> DoseLogRecord {
        DoseLogRecord(
            id: dose.id, scheduledDate: dose.scheduledDate, loggedAt: dose.loggedAt, givenAt: dose.givenAt,
            statusRaw: dose.statusRaw, skipReasonRaw: dose.skipReasonRaw, note: dose.note, wasEdited: dose.wasEdited,
            treatment: dose.treatment?.id
        )
    }

    static func model(_ record: DoseLogRecord) -> DoseLog {
        let dose = DoseLog(scheduledDate: record.scheduledDate, status: .given, givenAt: record.givenAt, loggedAt: record.loggedAt)
        dose.id = record.id
        dose.statusRaw = record.statusRaw
        dose.skipReasonRaw = record.skipReasonRaw
        dose.note = record.note
        dose.wasEdited = record.wasEdited
        return dose
    }

    static func record(_ item: SnackItem) -> SnackItemRecord {
        SnackItemRecord(
            id: item.id, name: item.name, kcalPerPiece: item.kcalPerPiece, pieceName: item.pieceName,
            kcalSourceNote: item.kcalSourceNote, createdAt: item.createdAt, pet: item.pet?.id
        )
    }

    static func model(_ record: SnackItemRecord) -> SnackItem {
        let item = SnackItem(name: record.name, kcalPerPiece: record.kcalPerPiece, kcalSourceNote: record.kcalSourceNote)
        item.id = record.id
        item.pieceName = record.pieceName
        item.createdAt = record.createdAt
        return item
    }

    static func record(_ log: SnackLog) -> SnackLogRecord {
        SnackLogRecord(
            id: log.id, date: log.date, name: log.name, pieces: log.pieces, kcal: log.kcal,
            planItemID: log.planItemID, pet: log.pet?.id
        )
    }

    static func model(_ record: SnackLogRecord) -> SnackLog {
        let log = SnackLog(date: record.date, name: record.name, pieces: record.pieces, kcal: record.kcal, planItemID: record.planItemID)
        log.id = record.id
        return log
    }

    static func record(_ item: SnackPlanItem) -> SnackPlanItemRecord {
        SnackPlanItemRecord(
            id: item.id, title: item.title, minuteOfDay: item.minuteOfDay, approxKcal: item.approxKcal,
            snackName: item.snackName, isEnabled: item.isEnabled, notify: item.notify, pet: item.pet?.id
        )
    }

    static func model(_ record: SnackPlanItemRecord) -> SnackPlanItem {
        let item = SnackPlanItem(title: record.title, minuteOfDay: record.minuteOfDay, approxKcal: record.approxKcal, snackName: record.snackName)
        item.id = record.id
        item.isEnabled = record.isEnabled
        item.notify = record.notify
        return item
    }

    static func record(_ routine: RoutineReminder) -> RoutineReminderRecord {
        RoutineReminderRecord(
            id: routine.id,
            kindRaw: routine.kindRaw,
            customTitle: routine.customTitle,
            frequencyUnitRaw: routine.frequencyUnitRaw,
            frequencyInterval: routine.frequencyInterval,
            timesPerDay: routine.timesPerDay,
            weekday: routine.weekday,
            minuteOfDay: routine.minuteOfDay,
            durationMinutes: routine.durationMinutes,
            adaptsToLog: routine.adaptsToLog,
            notify: routine.notify,
            isEnabled: routine.isEnabled,
            snoozedUntil: routine.snoozedUntil,
            wasSuggested: routine.wasSuggested,
            suggestionReasonRaw: routine.suggestionReasonRaw,
            createdAt: routine.createdAt,
            pet: routine.pet?.id
        )
    }

    static func model(_ record: RoutineReminderRecord) -> RoutineReminder {
        let routine = RoutineReminder(kind: .custom, frequency: .weekly, minuteOfDay: record.minuteOfDay, weekday: record.weekday, durationMinutes: record.durationMinutes)
        routine.id = record.id
        routine.kindRaw = record.kindRaw
        routine.customTitle = record.customTitle
        routine.frequencyUnitRaw = record.frequencyUnitRaw
        routine.frequencyInterval = record.frequencyInterval
        routine.timesPerDay = record.timesPerDay
        routine.adaptsToLog = record.adaptsToLog
        routine.notify = record.notify
        routine.isEnabled = record.isEnabled
        routine.snoozedUntil = record.snoozedUntil
        routine.wasSuggested = record.wasSuggested
        routine.suggestionReasonRaw = record.suggestionReasonRaw
        routine.createdAt = record.createdAt
        return routine
    }

    static func record(_ log: ActivityLog) -> ActivityLogRecord {
        ActivityLogRecord(
            id: log.id, date: log.date, kindRaw: log.kindRaw, customTitle: log.customTitle,
            durationMinutes: log.durationMinutes, note: log.note, pet: log.pet?.id
        )
    }

    static func model(_ record: ActivityLogRecord) -> ActivityLog {
        let log = ActivityLog(date: record.date, kind: .custom, durationMinutes: record.durationMinutes, customTitle: record.customTitle)
        log.id = record.id
        log.kindRaw = record.kindRaw
        log.note = record.note
        return log
    }

    static func record(_ memory: Memory, includingPhoto: Bool = true) -> MemoryRecord {
        MemoryRecord(
            id: memory.id, date: memory.date, caption: memory.caption, photo: includingPhoto ? memory.photo : nil,
            isMilestone: memory.isMilestone, isLetter: memory.isLetter, moodRaw: memory.moodRaw, promptID: memory.promptID, pet: memory.pet?.id
        )
    }

    static func model(_ record: MemoryRecord) -> Memory {
        let memory = Memory(date: record.date, caption: record.caption, photo: record.photo, isMilestone: record.isMilestone, isLetter: record.isLetter)
        memory.id = record.id
        memory.moodRaw = record.moodRaw
        memory.promptID = record.promptID
        return memory
    }

    static func record(_ entry: DayEntry) -> DayEntryRecord {
        DayEntryRecord(
            id: entry.id, date: entry.date, ratingRaw: entry.ratingRaw, goodTags: entry.goodTags,
            hardTags: entry.hardTags, note: entry.note, pet: entry.pet?.id
        )
    }

    static func model(_ record: DayEntryRecord) -> DayEntry {
        let entry = DayEntry(date: record.date, rating: .good, goodTags: record.goodTags, hardTags: record.hardTags, note: record.note)
        entry.id = record.id
        entry.ratingRaw = record.ratingRaw
        return entry
    }

    static func record(_ checkIn: SeniorCheckIn) -> SeniorCheckInRecord {
        SeniorCheckInRecord(id: checkIn.id, date: checkIn.date, itemIDs: checkIn.itemIDs, pet: checkIn.pet?.id)
    }

    static func model(_ record: SeniorCheckInRecord) -> SeniorCheckIn {
        let checkIn = SeniorCheckIn(date: record.date, itemIDs: record.itemIDs)
        checkIn.id = record.id
        return checkIn
    }

    static func record(_ figure: PetFigure, includingPhoto: Bool = true) -> PetFigureRecord {
        PetFigureRecord(id: figure.id, createdAt: figure.createdAt, recipe: figure.recipe, coat: includingPhoto ? figure.coat : nil, photoMark: figure.photoMark, pet: figure.pet?.id)
    }

    static func model(_ record: PetFigureRecord) -> PetFigure {
        let figure = PetFigure(createdAt: record.createdAt, recipe: record.recipe, coat: record.coat, photoMark: record.photoMark)
        figure.id = record.id
        return figure
    }
}
