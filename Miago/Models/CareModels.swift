import Foundation
import MiagoKit
import SwiftData

@Model
final class Treatment {
    var id: UUID = UUID()
    var kindRaw: String = TreatmentKind.medicine.rawValue
    var vaccineTypeRaw: String = VaccineType.other.rawValue
    var name: String = ""
    var doseAmount: Double = 1
    var doseUnit: String = ""
    var form: String = ""
    var withFood: Bool = false
    var frequencyUnitRaw: String = FrequencyUnit.day.rawValue
    var frequencyInterval: Int = 1
    var timesPerDay: Int = 1
    var startDate: Date = Date.now
    var minutesOfDay: [Int] = [480]
    var endDate: Date?
    var isActive: Bool = true
    var isTimeSensitive: Bool = true
    var prescriber: String = ""
    var clinic: String = ""
    var note: String = ""
    var isComfortCare: Bool = false
    var createdAt: Date = Date.now
    var pet: Pet?
    @Relationship(deleteRule: .cascade, inverse: \DoseLog.treatment) var doses: [DoseLog]? = []

    init(kind: TreatmentKind, name: String, frequency: Frequency = .daily, startDate: Date = .now) {
        self.kindRaw = kind.rawValue
        self.name = name
        self.frequencyUnitRaw = frequency.unit.rawValue
        self.frequencyInterval = frequency.interval
        self.timesPerDay = frequency.timesPerDay
        self.startDate = startDate
    }

    var kind: TreatmentKind {
        get { TreatmentKind(rawValue: kindRaw) ?? .medicine }
        set { kindRaw = newValue.rawValue }
    }

    var vaccineType: VaccineType {
        get { VaccineType(rawValue: vaccineTypeRaw) ?? .other }
        set { vaccineTypeRaw = newValue.rawValue }
    }

    var frequency: Frequency {
        get {
            Frequency(unit: FrequencyUnit(rawValue: frequencyUnitRaw) ?? .day, interval: frequencyInterval, timesPerDay: timesPerDay)
        }
        set {
            frequencyUnitRaw = newValue.unit.rawValue
            frequencyInterval = newValue.interval
            timesPerDay = newValue.timesPerDay
        }
    }

    var sortedDoses: [DoseLog] {
        (doses ?? []).sorted { $0.scheduledDate > $1.scheduledDate }
    }
}

@Model
final class DoseLog {
    var id: UUID = UUID()
    var scheduledDate: Date = Date.now
    var loggedAt: Date = Date.now
    var givenAt: Date?
    var statusRaw: String = DoseStatus.given.rawValue
    var skipReasonRaw: String = ""
    var note: String = ""
    var wasEdited: Bool = false
    var treatment: Treatment?

    init(scheduledDate: Date, status: DoseStatus, givenAt: Date? = nil, loggedAt: Date = .now) {
        self.scheduledDate = scheduledDate
        self.statusRaw = status.rawValue
        self.givenAt = givenAt
        self.loggedAt = loggedAt
    }

    var status: DoseStatus {
        get { DoseStatus(rawValue: statusRaw) ?? .given }
        set { statusRaw = newValue.rawValue }
    }

    var skipReason: SkipReason? {
        get { SkipReason(rawValue: skipReasonRaw) }
        set { skipReasonRaw = newValue?.rawValue ?? "" }
    }
}

@Model
final class SnackItem {
    var id: UUID = UUID()
    var name: String = ""
    var kcalPerPiece: Double = 0
    var pieceName: String = ""
    var kcalSourceNote: String = ""
    var createdAt: Date = Date.now
    var pet: Pet?

    init(name: String, kcalPerPiece: Double, kcalSourceNote: String = "") {
        self.name = name
        self.kcalPerPiece = kcalPerPiece
        self.kcalSourceNote = kcalSourceNote
    }
}

@Model
final class SnackLog {
    var id: UUID = UUID()
    var date: Date = Date.now
    var name: String = ""
    var pieces: Double = 1
    var kcal: Double = 0
    var planItemID: UUID?
    var pet: Pet?

    init(date: Date = .now, name: String, pieces: Double, kcal: Double, planItemID: UUID? = nil) {
        self.date = date
        self.name = name
        self.pieces = pieces
        self.kcal = kcal
        self.planItemID = planItemID
    }
}

@Model
final class SnackPlanItem {
    var id: UUID = UUID()
    var title: String = ""
    var minuteOfDay: Int = 480
    var approxKcal: Double = 0
    var snackName: String = ""
    var isEnabled: Bool = true
    var notify: Bool = true
    var pet: Pet?

    init(title: String, minuteOfDay: Int, approxKcal: Double = 0, snackName: String = "") {
        self.title = title
        self.minuteOfDay = minuteOfDay
        self.approxKcal = approxKcal
        self.snackName = snackName
    }
}

@Model
final class RoutineReminder {
    var id: UUID = UUID()
    var kindRaw: String = RoutineKind.custom.rawValue
    var customTitle: String = ""
    var frequencyUnitRaw: String = FrequencyUnit.week.rawValue
    var frequencyInterval: Int = 1
    var timesPerDay: Int = 1
    var weekday: Int?
    var minuteOfDay: Int = 1140
    var durationMinutes: Int = 0
    var adaptsToLog: Bool = true
    var notify: Bool = true
    var isEnabled: Bool = true
    var snoozedUntil: Date?
    var wasSuggested: Bool = false
    var suggestionReasonRaw: String = ""
    var createdAt: Date = Date.now
    var pet: Pet?

    init(kind: RoutineKind, frequency: Frequency, minuteOfDay: Int, weekday: Int? = nil, durationMinutes: Int = 0) {
        self.kindRaw = kind.rawValue
        self.frequencyUnitRaw = frequency.unit.rawValue
        self.frequencyInterval = frequency.interval
        self.timesPerDay = frequency.timesPerDay
        self.minuteOfDay = minuteOfDay
        self.weekday = weekday
        self.durationMinutes = durationMinutes
    }

    var kind: RoutineKind {
        get { RoutineKind(rawValue: kindRaw) ?? .custom }
        set { kindRaw = newValue.rawValue }
    }

    var frequency: Frequency {
        get {
            Frequency(unit: FrequencyUnit(rawValue: frequencyUnitRaw) ?? .week, interval: frequencyInterval, timesPerDay: timesPerDay)
        }
        set {
            frequencyUnitRaw = newValue.unit.rawValue
            frequencyInterval = newValue.interval
            timesPerDay = newValue.timesPerDay
        }
    }
}

@Model
final class ActivityLog {
    var id: UUID = UUID()
    var date: Date = Date.now
    var kindRaw: String = RoutineKind.custom.rawValue
    var customTitle: String = ""
    var durationMinutes: Int = 0
    var note: String = ""
    var pet: Pet?

    init(date: Date = .now, kind: RoutineKind, durationMinutes: Int = 0, customTitle: String = "") {
        self.date = date
        self.kindRaw = kind.rawValue
        self.durationMinutes = durationMinutes
        self.customTitle = customTitle
    }

    var kind: RoutineKind {
        get { RoutineKind(rawValue: kindRaw) ?? .custom }
        set { kindRaw = newValue.rawValue }
    }
}

@Model
final class Memory {
    var id: UUID = UUID()
    var date: Date = Date.now
    var caption: String = ""
    @Attribute(.externalStorage) var photo: Data?
    var isMilestone: Bool = false
    var isLetter: Bool = false
    var moodRaw: String = ""
    var promptID: String = ""
    var pet: Pet?

    init(date: Date = .now, caption: String, photo: Data? = nil, isMilestone: Bool = false, isLetter: Bool = false) {
        self.date = date
        self.caption = caption
        self.photo = photo
        self.isMilestone = isMilestone
        self.isLetter = isLetter
    }

    var mood: DiaryMood? {
        get { DiaryMood(rawValue: moodRaw) }
        set { moodRaw = newValue?.rawValue ?? "" }
    }
}

@Model
final class DayEntry {
    var id: UUID = UUID()
    var date: Date = Date.now
    var ratingRaw: String = DayRating.good.rawValue
    var goodTags: [String] = []
    var hardTags: [String] = []
    var note: String = ""
    var pet: Pet?

    init(date: Date = .now, rating: DayRating, goodTags: [String] = [], hardTags: [String] = [], note: String = "") {
        self.date = date
        self.ratingRaw = rating.rawValue
        self.goodTags = goodTags
        self.hardTags = hardTags
        self.note = note
    }

    var rating: DayRating {
        get { DayRating(rawValue: ratingRaw) ?? .good }
        set { ratingRaw = newValue.rawValue }
    }
}

@Model
final class SeniorCheckIn {
    var id: UUID = UUID()
    var date: Date = Date.now
    var itemIDs: [String] = []
    var pet: Pet?

    init(date: Date = .now, itemIDs: [String]) {
        self.date = date
        self.itemIDs = itemIDs
    }
}

enum MiagoSchema {
    static let models: [any PersistentModel.Type] = [
        Pet.self, WeightEntry.self, BodyConditionEntry.self, HealthEvent.self, SymptomCheckRecord.self,
        AssessmentRecord.self, PetDocument.self, Treatment.self, DoseLog.self, SnackItem.self, SnackLog.self,
        SnackPlanItem.self, RoutineReminder.self, ActivityLog.self, Memory.self, DayEntry.self, SeniorCheckIn.self,
        PetFigure.self
    ]
}
