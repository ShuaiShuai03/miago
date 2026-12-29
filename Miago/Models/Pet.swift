import Foundation
import MiagoKit
import SwiftData

@Model
final class Pet {
    var id: UUID = UUID()
    var name: String = ""
    var speciesRaw: String = Species.cat.rawValue
    var breedIDs: [String] = []
    var breedSourceRaw: String = BreedSource.unknown.rawValue
    var isMixedBreed: Bool = false
    var sexRaw: String = Sex.unknown.rawValue
    var isNeutered: Bool = false
    var birthDate: Date?
    var birthDateIsEstimated: Bool = false
    var regionRaw: String = Region.other.rawValue
    var lifestyleRaw: String = Lifestyle.indoors.rawValue
    var microchip: String = ""
    var vetName: String = ""
    var vetClinic: String = ""
    var vetPhone: String = ""
    var insurance: String = ""
    @Attribute(.externalStorage) var photo: Data?
    var homeDate: Date?
    var statusRaw: String = PetStatus.active.rawValue
    var statusBeforeRemembranceRaw: String = PetStatus.active.rawValue
    var passedDate: Date?
    var createdAt: Date = Date.now
    var sortIndex: Int = 0
    var preparingDone: [String] = []
    var welcomeDone: [String] = []
    var welcomeFinished: Bool = false
    var lovedThings: [String] = []
    var foodNote: String = ""

    @Relationship(deleteRule: .cascade, inverse: \WeightEntry.pet) var weights: [WeightEntry]? = []
    @Relationship(deleteRule: .cascade, inverse: \BodyConditionEntry.pet) var bodyConditions: [BodyConditionEntry]? = []
    @Relationship(deleteRule: .cascade, inverse: \HealthEvent.pet) var healthEvents: [HealthEvent]? = []
    @Relationship(deleteRule: .cascade, inverse: \SymptomCheckRecord.pet) var symptomChecks: [SymptomCheckRecord]? = []
    @Relationship(deleteRule: .cascade, inverse: \AssessmentRecord.pet) var assessments: [AssessmentRecord]? = []
    @Relationship(deleteRule: .cascade, inverse: \Treatment.pet) var treatments: [Treatment]? = []
    @Relationship(deleteRule: .cascade, inverse: \SnackItem.pet) var snackItems: [SnackItem]? = []
    @Relationship(deleteRule: .cascade, inverse: \SnackLog.pet) var snackLogs: [SnackLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \SnackPlanItem.pet) var snackPlan: [SnackPlanItem]? = []
    @Relationship(deleteRule: .cascade, inverse: \RoutineReminder.pet) var routines: [RoutineReminder]? = []
    @Relationship(deleteRule: .cascade, inverse: \ActivityLog.pet) var activities: [ActivityLog]? = []
    @Relationship(deleteRule: .cascade, inverse: \Memory.pet) var memories: [Memory]? = []
    @Relationship(deleteRule: .cascade, inverse: \DayEntry.pet) var dayEntries: [DayEntry]? = []
    @Relationship(deleteRule: .cascade, inverse: \SeniorCheckIn.pet) var seniorCheckIns: [SeniorCheckIn]? = []
    @Relationship(deleteRule: .cascade, inverse: \PetDocument.pet) var documents: [PetDocument]? = []
    @Relationship(deleteRule: .cascade, inverse: \PetFigure.pet) var figures: [PetFigure]? = []

    init(name: String = "", species: Species = .cat, status: PetStatus = .active) {
        self.name = name
        self.speciesRaw = species.rawValue
        self.statusRaw = status.rawValue
    }

    var species: Species {
        get { Species(rawValue: speciesRaw) ?? .cat }
        set { speciesRaw = newValue.rawValue }
    }

    var sex: Sex {
        get { Sex(rawValue: sexRaw) ?? .unknown }
        set { sexRaw = newValue.rawValue }
    }

    var region: Region {
        get { Region(rawValue: regionRaw) ?? .other }
        set { regionRaw = newValue.rawValue }
    }

    var lifestyle: Lifestyle {
        get { Lifestyle(rawValue: lifestyleRaw) ?? .indoors }
        set { lifestyleRaw = newValue.rawValue }
    }

    var status: PetStatus {
        get { PetStatus(rawValue: statusRaw) ?? .active }
        set { statusRaw = newValue.rawValue }
    }

    var breedSource: BreedSource {
        get { BreedSource(rawValue: breedSourceRaw) ?? .unknown }
        set { breedSourceRaw = newValue.rawValue }
    }

    var sortedWeights: [WeightEntry] {
        (weights ?? []).sorted { $0.date > $1.date }
    }

    var latestWeight: WeightEntry? {
        (weights ?? []).max { $0.date < $1.date }
    }

    var latestBodyCondition: BodyConditionEntry? {
        (bodyConditions ?? []).max { $0.date < $1.date }
    }

    var activeTreatments: [Treatment] {
        (treatments ?? []).filter { $0.isActive }
    }

    var isGone: Bool { isDeleted || modelContext == nil }

    var figure: PetFigure? {
        guard !isGone else { return nil }
        return (figures ?? []).filter { !$0.isDeleted }.max { ($0.createdAt, $0.id.uuidString) < ($1.createdAt, $1.id.uuidString) }
    }

    var receivesReminders: Bool {
        status == .active || status == .comfortCare
    }
}

@Model
final class WeightEntry {
    var id: UUID = UUID()
    var date: Date = Date.now
    var kilograms: Double = 0
    var note: String = ""
    var pet: Pet?

    init(date: Date = .now, kilograms: Double, note: String = "") {
        self.date = date
        self.kilograms = kilograms
        self.note = note
    }
}

@Model
final class BodyConditionEntry {
    var id: UUID = UUID()
    var date: Date = Date.now
    var ribsRaw: String = RibFeel.easyToFeel.rawValue
    var waistRaw: String = WaistView.clear.rawValue
    var tummyRaw: String = TummyView.tucked.rawValue
    var score: Int = 5
    var pet: Pet?

    init(date: Date = .now, ribs: RibFeel, waist: WaistView, tummy: TummyView, score: Int) {
        self.date = date
        self.ribsRaw = ribs.rawValue
        self.waistRaw = waist.rawValue
        self.tummyRaw = tummy.rawValue
        self.score = score
    }
}

enum HealthEventKind: String, Codable, CaseIterable, Sendable {
    case symptom
    case note
    case appetite
    case water
    case vetVisit
}

@Model
final class HealthEvent {
    var id: UUID = UUID()
    var date: Date = Date.now
    var kindRaw: String = HealthEventKind.note.rawValue
    var title: String = ""
    var detail: String = ""
    var symptomIDs: [String] = []
    var levelRaw: String = ""
    var amountMillilitres: Double?
    @Attribute(.externalStorage) var photo: Data?
    var pet: Pet?

    init(date: Date = .now, kind: HealthEventKind, title: String = "", detail: String = "") {
        self.date = date
        self.kindRaw = kind.rawValue
        self.title = title
        self.detail = detail
    }

    var kind: HealthEventKind {
        get { HealthEventKind(rawValue: kindRaw) ?? .note }
        set { kindRaw = newValue.rawValue }
    }

    var level: IntakeLevel? {
        get { IntakeLevel(rawValue: levelRaw) }
        set { levelRaw = newValue?.rawValue ?? "" }
    }
}

@Model
final class SymptomCheckRecord {
    var id: UUID = UUID()
    var date: Date = Date.now
    var symptomIDs: [String] = []
    var durationRaw: String = SymptomDuration.today.rawValue
    var urgencyRaw: String = Urgency.monitor.rawValue
    var followUpDate: Date?
    var followUpDone: Bool = false
    var pet: Pet?

    init(date: Date = .now, symptomIDs: [String], duration: SymptomDuration, urgency: Urgency) {
        self.date = date
        self.symptomIDs = symptomIDs
        self.durationRaw = duration.rawValue
        self.urgencyRaw = urgency.rawValue
    }

    var duration: SymptomDuration { SymptomDuration(rawValue: durationRaw) ?? .today }
    var urgency: Urgency { Urgency(rawValue: urgencyRaw) ?? .monitor }
}

@Model
final class AssessmentRecord {
    var id: UUID = UUID()
    var date: Date = Date.now
    var payload: Data = Data()
    var watchCount: Int = 0
    var onTrackCount: Int = 0
    var missingCount: Int = 0
    var pet: Pet?

    init(date: Date = .now, payload: Data, watchCount: Int, onTrackCount: Int, missingCount: Int) {
        self.date = date
        self.payload = payload
        self.watchCount = watchCount
        self.onTrackCount = onTrackCount
        self.missingCount = missingCount
    }
}

@Model
final class PetDocument {
    var id: UUID = UUID()
    var date: Date = Date.now
    var title: String = ""
    @Attribute(.externalStorage) var image: Data?
    var pet: Pet?

    init(date: Date = .now, title: String, image: Data?) {
        self.date = date
        self.title = title
        self.image = image
    }
}

@Model
final class PetFigure {
    var id: UUID = UUID()
    var createdAt: Date = Date.now
    var recipe: Data = Data()
    @Attribute(.externalStorage) var coat: Data?
    var photoMark: String = ""
    var pet: Pet?

    init(createdAt: Date = .now, recipe: Data, coat: Data?, photoMark: String = "") {
        self.createdAt = createdAt
        self.recipe = recipe
        self.coat = coat
        self.photoMark = photoMark
    }
}
