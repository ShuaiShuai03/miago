import Foundation

public enum RoutineSuggestionReason: Codable, Hashable, Sendable {
    case dentalGuideline
    case litterBoxGuideline
    case coat(CoatLength?)
    case indoorCat
    case dogExercise
    case nailCare
    case weightTracking
    case seniorLifeStage
    case regularHealthCheck
}

public struct RoutineSuggestion: Codable, Hashable, Sendable, Identifiable {
    public var kind: RoutineKind
    public var frequency: Frequency
    public var minuteOfDay: Int
    public var weekday: Int?
    public var durationMinutes: Int
    public var adaptsToLog: Bool
    public var reason: RoutineSuggestionReason
    public var reference: ReferenceID?
    public var frequencyIsGuidelineBacked: Bool

    public var id: RoutineKind { kind }

    public init(kind: RoutineKind, frequency: Frequency, minuteOfDay: Int, weekday: Int? = nil, durationMinutes: Int = 0, adaptsToLog: Bool = true, reason: RoutineSuggestionReason, reference: ReferenceID? = nil, frequencyIsGuidelineBacked: Bool = false) {
        self.kind = kind
        self.frequency = frequency
        self.minuteOfDay = minuteOfDay
        self.weekday = weekday
        self.durationMinutes = durationMinutes
        self.adaptsToLog = adaptsToLog
        self.reason = reason
        self.reference = reference
        self.frequencyIsGuidelineBacked = frequencyIsGuidelineBacked
    }
}

public struct RoutineSchedule: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var kind: RoutineKind
    public var customTitle: String
    public var frequency: Frequency
    public var weekday: Int?
    public var minuteOfDay: Int
    public var adaptsToLog: Bool
    public var notify: Bool
    public var isEnabled: Bool
    public var snoozedUntil: Date?
    public var createdAt: Date
    public var suggestionReason: RoutineSuggestionReason?

    public init(
        id: UUID = UUID(),
        kind: RoutineKind,
        customTitle: String = "",
        frequency: Frequency,
        weekday: Int? = nil,
        minuteOfDay: Int,
        adaptsToLog: Bool = true,
        notify: Bool = true,
        isEnabled: Bool = true,
        snoozedUntil: Date? = nil,
        createdAt: Date,
        suggestionReason: RoutineSuggestionReason? = nil
    ) {
        self.id = id
        self.kind = kind
        self.customTitle = customTitle
        self.frequency = frequency
        self.weekday = weekday
        self.minuteOfDay = minuteOfDay
        self.adaptsToLog = adaptsToLog
        self.notify = notify
        self.isEnabled = isEnabled
        self.snoozedUntil = snoozedUntil
        self.createdAt = createdAt
        self.suggestionReason = suggestionReason
    }
}

public struct ActivityRecord: Codable, Hashable, Sendable {
    public var date: Date
    public var kind: RoutineKind
    public var routineID: UUID?
    public var customTitle: String

    public init(date: Date, kind: RoutineKind, routineID: UUID? = nil, customTitle: String = "") {
        self.date = date
        self.kind = kind
        self.routineID = routineID
        self.customTitle = customTitle
    }
}

public struct SnackPlanEntry: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var minuteOfDay: Int
    public var approxKcal: Double
    public var isEnabled: Bool
    public var notify: Bool

    public init(id: UUID = UUID(), minuteOfDay: Int, approxKcal: Double = 0, isEnabled: Bool = true, notify: Bool = true) {
        self.id = id
        self.minuteOfDay = minuteOfDay
        self.approxKcal = approxKcal
        self.isEnabled = isEnabled
        self.notify = notify
    }
}

public struct SnackRecord: Codable, Hashable, Sendable {
    public var date: Date
    public var kcal: Double
    public var planItemID: UUID?

    public init(date: Date, kcal: Double, planItemID: UUID? = nil) {
        self.date = date
        self.kcal = kcal
        self.planItemID = planItemID
    }
}

public struct SymptomFollowUp: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var checkDate: Date
    public var dueDate: Date
    public var urgency: Urgency
    public var isDone: Bool

    public init(id: UUID = UUID(), checkDate: Date, dueDate: Date, urgency: Urgency = .monitor, isDone: Bool = false) {
        self.id = id
        self.checkDate = checkDate
        self.dueDate = dueDate
        self.urgency = urgency
        self.isDone = isDone
    }
}

public struct ReminderInput: Codable, Hashable, Sendable {
    public var profile: PetProfile
    public var status: PetStatus
    public var treatments: [TreatmentCourse]
    public var routines: [RoutineSchedule]
    public var activities: [ActivityRecord]
    public var snackPlan: [SnackPlanEntry]
    public var snackLogs: [SnackRecord]
    public var vaccineRecords: [VaccineRecord]
    public var symptomFollowUps: [SymptomFollowUp]
    public var weights: [WeightSample]
    public var dayDiaryDates: [Date]
    public var dayDiaryMinuteOfDay: Int
    public var vaccineRemindersEnabled: Bool
    public var vaccineRemindersSnoozedUntil: Date?

    public init(
        profile: PetProfile,
        status: PetStatus = .active,
        treatments: [TreatmentCourse] = [],
        routines: [RoutineSchedule] = [],
        activities: [ActivityRecord] = [],
        snackPlan: [SnackPlanEntry] = [],
        snackLogs: [SnackRecord] = [],
        vaccineRecords: [VaccineRecord] = [],
        symptomFollowUps: [SymptomFollowUp] = [],
        weights: [WeightSample] = [],
        dayDiaryDates: [Date] = [],
        dayDiaryMinuteOfDay: Int = ReminderEngine.defaultDayDiaryMinuteOfDay,
        vaccineRemindersEnabled: Bool = true,
        vaccineRemindersSnoozedUntil: Date? = nil
    ) {
        self.profile = profile
        self.status = status
        self.treatments = treatments
        self.routines = routines
        self.activities = activities
        self.snackPlan = snackPlan
        self.snackLogs = snackLogs
        self.vaccineRecords = vaccineRecords
        self.symptomFollowUps = symptomFollowUps
        self.weights = weights
        self.dayDiaryDates = dayDiaryDates
        self.dayDiaryMinuteOfDay = dayDiaryMinuteOfDay
        self.vaccineRemindersEnabled = vaccineRemindersEnabled
        self.vaccineRemindersSnoozedUntil = vaccineRemindersSnoozedUntil
    }
}

public enum ReminderKind: Codable, Hashable, Sendable {
    case dose(TreatmentKind)
    case routine(RoutineKind)
    case snack
    case vaccine(VaccineStepKind)
    case symptomFollowUp
    case dayDiary
}

public enum ReminderReason: Codable, Hashable, Sendable {
    case scheduledDose(lastGivenDaysAgo: Int?, lastGivenDate: Date?)
    case overdueDose(daysOverdue: Int, lastGivenDaysAgo: Int?, lastGivenDate: Date?)
    case lastLogged(kind: RoutineKind, daysAgo: Int, date: Date)
    case neverLogged(kind: RoutineKind)
    case plannedSnack(withinAllowance: Bool?, plannedKcal: Double, remainingKcal: Double?)
    case vaccineSeries(step: VaccineStepKind, doseNumber: Int?, reference: ReferenceID)
    case followUpSymptomCheck(checkDate: Date, urgency: Urgency)
    case comfortCareDiary(lastEntryDaysAgo: Int?)
}

public struct ReminderItem: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var category: ReminderCategory
    public var kind: ReminderKind
    public var sourceID: UUID?
    public var dueDate: Date
    public var originalDueDate: Date
    public var isDone: Bool
    public var isOverdue: Bool
    public var doseState: DoseState?
    public var timesDone: Int
    public var timesPlanned: Int
    public var isTimeSensitive: Bool
    public var reason: ReminderReason
    public var origin: RoutineSuggestionReason?

    public init(
        id: String,
        category: ReminderCategory,
        kind: ReminderKind,
        sourceID: UUID?,
        dueDate: Date,
        originalDueDate: Date? = nil,
        isDone: Bool,
        isOverdue: Bool = false,
        doseState: DoseState? = nil,
        timesDone: Int = 0,
        timesPlanned: Int = 1,
        isTimeSensitive: Bool = false,
        reason: ReminderReason,
        origin: RoutineSuggestionReason? = nil
    ) {
        self.id = id
        self.category = category
        self.kind = kind
        self.sourceID = sourceID
        self.dueDate = dueDate
        self.originalDueDate = originalDueDate ?? dueDate
        self.isDone = isDone
        self.isOverdue = isOverdue
        self.doseState = doseState
        self.timesDone = timesDone
        self.timesPlanned = timesPlanned
        self.isTimeSensitive = isTimeSensitive
        self.reason = reason
        self.origin = origin
    }
}

public struct TodayPlan: Codable, Hashable, Sendable {
    public var date: Date
    public var needsAttention: [ReminderItem]
    public var todaysCare: [ReminderItem]
    public var completed: [ReminderItem]
    public var allowedCategories: [ReminderCategory]

    public init(date: Date, needsAttention: [ReminderItem], todaysCare: [ReminderItem], completed: [ReminderItem], allowedCategories: [ReminderCategory]) {
        self.date = date
        self.needsAttention = needsAttention
        self.todaysCare = todaysCare
        self.completed = completed
        self.allowedCategories = allowedCategories
    }

    public var all: [ReminderItem] {
        needsAttention + todaysCare + completed
    }

    public var isEmpty: Bool {
        needsAttention.isEmpty && todaysCare.isEmpty && completed.isEmpty
    }
}

public struct RoutineDue: Codable, Hashable, Sendable {
    public var routineID: UUID
    public var kind: RoutineKind
    public var dueDate: Date
    public var originalDueDate: Date
    public var nextAlertDate: Date?
    public var isOverdue: Bool
    public var daysOverdue: Int
    public var isDoneToday: Bool
    public var timesDoneToday: Int
    public var timesPlanned: Int
    public var lastLogged: Date?
    public var isSnoozed: Bool
    public var reason: ReminderReason

    public init(routineID: UUID, kind: RoutineKind, dueDate: Date, originalDueDate: Date, nextAlertDate: Date?, isOverdue: Bool, daysOverdue: Int, isDoneToday: Bool, timesDoneToday: Int, timesPlanned: Int, lastLogged: Date?, isSnoozed: Bool, reason: ReminderReason) {
        self.routineID = routineID
        self.kind = kind
        self.dueDate = dueDate
        self.originalDueDate = originalDueDate
        self.nextAlertDate = nextAlertDate
        self.isOverdue = isOverdue
        self.daysOverdue = daysOverdue
        self.isDoneToday = isDoneToday
        self.timesDoneToday = timesDoneToday
        self.timesPlanned = timesPlanned
        self.lastLogged = lastLogged
        self.isSnoozed = isSnoozed
        self.reason = reason
    }
}

public struct NotificationPreferences: Codable, Hashable, Sendable {
    public var medicalEnabled: Bool
    public var snackEnabled: Bool
    public var routineEnabled: Bool
    public var checkInEnabled: Bool
    public var quietHoursEnabled: Bool
    public var quietStartMinute: Int
    public var quietEndMinute: Int
    public var timeSensitiveEnabled: Bool
    public var followUpRepeatEnabled: Bool

    public init(
        medicalEnabled: Bool = true,
        snackEnabled: Bool = true,
        routineEnabled: Bool = true,
        checkInEnabled: Bool = true,
        quietHoursEnabled: Bool = true,
        quietStartMinute: Int = 1320,
        quietEndMinute: Int = 420,
        timeSensitiveEnabled: Bool = true,
        followUpRepeatEnabled: Bool = true
    ) {
        self.medicalEnabled = medicalEnabled
        self.snackEnabled = snackEnabled
        self.routineEnabled = routineEnabled
        self.checkInEnabled = checkInEnabled
        self.quietHoursEnabled = quietHoursEnabled
        self.quietStartMinute = quietStartMinute
        self.quietEndMinute = quietEndMinute
        self.timeSensitiveEnabled = timeSensitiveEnabled
        self.followUpRepeatEnabled = followUpRepeatEnabled
    }

    public func isEnabled(_ category: ReminderCategory) -> Bool {
        switch category {
        case .medical: medicalEnabled
        case .snack: snackEnabled
        case .routine: routineEnabled
        case .checkIn: checkInEnabled
        }
    }

    public func isQuiet(minuteOfDay: Int) -> Bool {
        guard quietHoursEnabled, quietStartMinute != quietEndMinute else { return false }
        if quietStartMinute < quietEndMinute {
            return minuteOfDay >= quietStartMinute && minuteOfDay < quietEndMinute
        }
        return minuteOfDay >= quietStartMinute || minuteOfDay < quietEndMinute
    }
}

public struct PlannedNotification: Codable, Hashable, Sendable, Identifiable {
    public var id: String
    public var fireDate: Date
    public var originalFireDate: Date
    public var category: ReminderCategory
    public var kind: ReminderKind
    public var sourceID: UUID?
    public var isTimeSensitive: Bool
    public var isFollowUp: Bool
    public var wasMovedOutOfQuietHours: Bool
    public var reason: ReminderReason

    public init(id: String, fireDate: Date, originalFireDate: Date, category: ReminderCategory, kind: ReminderKind, sourceID: UUID?, isTimeSensitive: Bool, isFollowUp: Bool, wasMovedOutOfQuietHours: Bool, reason: ReminderReason) {
        self.id = id
        self.fireDate = fireDate
        self.originalFireDate = originalFireDate
        self.category = category
        self.kind = kind
        self.sourceID = sourceID
        self.isTimeSensitive = isTimeSensitive
        self.isFollowUp = isFollowUp
        self.wasMovedOutOfQuietHours = wasMovedOutOfQuietHours
        self.reason = reason
    }
}
