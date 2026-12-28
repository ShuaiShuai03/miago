import Foundation

public enum AgentCategory: String, CaseIterable, Sendable {
    case pets
    case healthLog = "health_log"
    case healthChecks = "health_checks"
    case treatments
    case snacks
    case routines
    case journey
    case app

    public var summary: String {
        switch self {
        case .pets: "add, edit, switch or delete a pet, its breed, photo and life status"
        case .healthLog: "weight, body condition, notes and activities"
        case .healthChecks: "symptoms, follow-up, health check and documents"
        case .treatments: "medicines, vaccines, deworming, vet visits and doses"
        case .snacks: "treats, what was eaten and planned snacks"
        case .routines: "walks, grooming and other care reminders"
        case .journey: "memories, letters, day ratings, senior check-ins and checklists"
        case .app: "open a screen, change a setting, export, import or delete all data"
        }
    }

    public var actions: [AgentActionKind] {
        AgentActionKind.allCases.filter { $0.category == self }
    }
}

public enum AgentValueKind: Hashable, Sendable {
    case text
    case number
    case flag
    case date
    case time
    case choice([String])
    case list

    var hint: String {
        switch self {
        case .text: "text"
        case .number: "number"
        case .flag: "true|false"
        case .date: "YYYY-MM-DD"
        case .time: "HH:MM"
        case .choice(let options): options.joined(separator: "|")
        case .list: "[text]"
        }
    }
}

public struct AgentParameter: Hashable, Sendable {
    public var name: String
    public var kind: AgentValueKind
    public var isRequired: Bool

    public init(_ name: String, _ kind: AgentValueKind, required: Bool = false) {
        self.name = name
        self.kind = kind
        self.isRequired = required
    }
}

public enum AgentActionKind: String, CaseIterable, Sendable {
    case answerQuestion = "answer_question"
    case addPet = "add_pet"
    case editPet = "edit_pet"
    case switchPet = "switch_pet"
    case deletePet = "delete_pet"
    case changeStatus = "change_status"
    case setPetPhoto = "set_pet_photo"
    case identifyBreed = "identify_breed"
    case addLovedThing = "add_loved_thing"
    case removeLovedThing = "remove_loved_thing"
    case logWeight = "log_weight"
    case editWeight = "edit_weight"
    case deleteWeight = "delete_weight"
    case logBodyCondition = "log_body_condition"
    case logNote = "log_note"
    case deleteNote = "delete_note"
    case logActivity = "log_activity"
    case deleteActivity = "delete_activity"
    case checkSymptoms = "check_symptoms"
    case setFollowUp = "set_follow_up"
    case deleteSymptomRecord = "delete_symptom_record"
    case runHealthCheck = "run_health_check"
    case addDocument = "add_document"
    case deleteDocument = "delete_document"
    case addTreatment = "add_treatment"
    case editTreatment = "edit_treatment"
    case deleteTreatment = "delete_treatment"
    case logDose = "log_dose"
    case editDose = "edit_dose"
    case deleteDose = "delete_dose"
    case addSnack = "add_snack"
    case editSnack = "edit_snack"
    case deleteSnack = "delete_snack"
    case logSnack = "log_snack"
    case deleteSnackLog = "delete_snack_log"
    case addPlannedSnack = "add_planned_snack"
    case editPlannedSnack = "edit_planned_snack"
    case deletePlannedSnack = "delete_planned_snack"
    case addRoutine = "add_routine"
    case editRoutine = "edit_routine"
    case deleteRoutine = "delete_routine"
    case markDone = "mark_done"
    case undoDone = "undo_done"
    case snoozeRoutine = "snooze_routine"
    case suggestRoutines = "suggest_routines"
    case addMemory = "add_memory"
    case editMemory = "edit_memory"
    case deleteMemory = "delete_memory"
    case saveDayEntry = "save_day_entry"
    case saveSeniorCheck = "save_senior_check"
    case setChecklistItem = "set_checklist_item"
    case finishWelcome = "finish_welcome"
    case changeSetting = "change_setting"
    case exportData = "export_data"
    case importData = "import_data"
    case deleteAllData = "delete_all_data"
    case shareDocument = "share_document"
    case openScreen = "open_screen"

    public static let settingNames = [
        "weight_unit", "appearance", "language", "medical_notifications", "time_sensitive_alerts", "repeat_if_not_logged",
        "snack_notifications", "routine_notifications", "check_in_notifications", "quiet_hours", "quiet_start", "quiet_end",
        "say_why", "icloud_sync", "preparing_species"
    ]

    public static let screenNames = [
        "today", "health", "care_medical", "care_snacks", "care_routine", "journey", "pet_switcher", "pet_profile", "weight",
        "body_condition", "symptom_check", "symptom_result", "health_check", "health_check_result", "records", "vet_summary",
        "health_log", "treatment", "vaccine_plan", "foods_to_avoid", "preparing", "welcome_home", "memories", "senior_check_in",
        "comfort_care", "saying_goodbye", "remembrance", "in_memory", "pet_loss_support", "quality_of_life", "settings",
        "ai_settings", "ai_model", "add_provider", "references", "notification_settings", "data_and_privacy",
        "health_disclaimer", "licences", "language", "quick_log", "log_weight", "log_dose", "add_treatment", "add_snack",
        "new_routine", "log_activity", "log_note", "add_memory", "add_letter", "day_entry", "add_document", "add_pet",
        "identify_breed", "finding_detail", "guide_juvenile", "guide_adult", "guide_senior"
    ]

    public static let statuses = ["arrived_home", "start_comfort_care", "end_comfort_care", "passed_away", "restore"]

    public var category: AgentCategory? {
        switch self {
        case .answerQuestion: nil
        case .addPet, .editPet, .switchPet, .deletePet, .changeStatus, .setPetPhoto, .identifyBreed, .addLovedThing, .removeLovedThing: .pets
        case .logWeight, .editWeight, .deleteWeight, .logBodyCondition, .logNote, .deleteNote, .logActivity, .deleteActivity: .healthLog
        case .checkSymptoms, .setFollowUp, .deleteSymptomRecord, .runHealthCheck, .addDocument, .deleteDocument: .healthChecks
        case .addTreatment, .editTreatment, .deleteTreatment, .logDose, .editDose, .deleteDose: .treatments
        case .addSnack, .editSnack, .deleteSnack, .logSnack, .deleteSnackLog, .addPlannedSnack, .editPlannedSnack, .deletePlannedSnack: .snacks
        case .addRoutine, .editRoutine, .deleteRoutine, .markDone, .undoDone, .snoozeRoutine, .suggestRoutines: .routines
        case .addMemory, .editMemory, .deleteMemory, .saveDayEntry, .saveSeniorCheck, .setChecklistItem, .finishWelcome: .journey
        case .changeSetting, .exportData, .importData, .deleteAllData, .shareDocument, .openScreen: .app
        }
    }

    public var parameters: [AgentParameter] {
        let species = AgentValueKind.choice(Species.allCases.map(\.rawValue))
        let item = AgentParameter("item", .text, required: true)
        let pet = AgentParameter("pet", .text)
        let frequency = [AgentParameter("every", .choice(FrequencyUnit.allCases.map(\.rawValue))), AgentParameter("interval", .number), AgentParameter("times_per_day", .number)]
        let treatmentFields = [AgentParameter("name", .text), AgentParameter("amount", .number), AgentParameter("unit", .text), AgentParameter("form", .text), AgentParameter("with_food", .flag), AgentParameter("time", .time), AgentParameter("second_time", .time), AgentParameter("start", .date), AgentParameter("end", .date), AgentParameter("note", .text), AgentParameter("prescriber", .text), AgentParameter("clinic", .text), AgentParameter("time_sensitive", .flag)]
        let routineFields = [AgentParameter("title", .text), AgentParameter("weekday", .number), AgentParameter("time", .time), AgentParameter("minutes", .number), AgentParameter("notify", .flag), AgentParameter("adapts_to_log", .flag)]
        switch self {
        case .answerQuestion: return []
        case .addPet: return [AgentParameter("name", .text, required: true), AgentParameter("species", species, required: true), AgentParameter("sex", .choice(Sex.allCases.map(\.rawValue))), AgentParameter("neutered", .flag), AgentParameter("birth_date", .date), AgentParameter("weight_kg", .number), AgentParameter("preparing", .flag)]
        case .editPet: return [pet, AgentParameter("name", .text), AgentParameter("species", species), AgentParameter("breed", .list), AgentParameter("mixed", .flag), AgentParameter("sex", .choice(Sex.allCases.map(\.rawValue))), AgentParameter("neutered", .flag), AgentParameter("birth_date", .date), AgentParameter("birth_date_estimated", .flag), AgentParameter("region", .choice(Region.allCases.map(\.rawValue))), AgentParameter("lifestyle", .choice(Lifestyle.allCases.map(\.rawValue))), AgentParameter("microchip", .text), AgentParameter("vet_name", .text), AgentParameter("vet_clinic", .text), AgentParameter("vet_phone", .text), AgentParameter("insurance", .text), AgentParameter("home_date", .date), AgentParameter("food_note", .text)]
        case .switchPet, .deletePet: return [AgentParameter("pet", .text, required: true)]
        case .changeStatus: return [pet, AgentParameter("to", .choice(Self.statuses), required: true), AgentParameter("date", .date)]
        case .setPetPhoto, .identifyBreed, .suggestRoutines, .finishWelcome, .runHealthCheck: return [pet]
        case .addLovedThing, .removeLovedThing: return [pet, AgentParameter("text", .text, required: true)]
        case .logWeight: return [pet, AgentParameter("weight", .number, required: true), AgentParameter("unit", .choice(["kg", "lb"])), AgentParameter("date", .date), AgentParameter("note", .text)]
        case .editWeight: return [item, AgentParameter("weight", .number), AgentParameter("unit", .choice(["kg", "lb"])), AgentParameter("date", .date), AgentParameter("note", .text)]
        case .deleteWeight, .deleteNote, .deleteActivity, .deleteSymptomRecord, .deleteDocument, .deleteTreatment, .deleteDose, .deleteSnack, .deleteSnackLog, .deletePlannedSnack, .deleteRoutine, .deleteMemory: return [item]
        case .logBodyCondition: return [pet, AgentParameter("ribs", .choice(RibFeel.allCases.map(\.rawValue)), required: true), AgentParameter("waist", .choice(WaistView.allCases.map(\.rawValue)), required: true), AgentParameter("tummy", .choice(TummyView.allCases.map(\.rawValue)), required: true)]
        case .logNote: return [pet, AgentParameter("text", .text, required: true), AgentParameter("date", .date), AgentParameter("add_to_story", .flag)]
        case .logActivity: return [pet, AgentParameter("kind", .choice(RoutineKind.allCases.map(\.rawValue)), required: true), AgentParameter("title", .text), AgentParameter("minutes", .number), AgentParameter("date", .date), AgentParameter("note", .text)]
        case .checkSymptoms: return [pet, AgentParameter("signs", .list, required: true), AgentParameter("duration", .choice(SymptomDuration.allCases.map(\.rawValue)))]
        case .setFollowUp: return [item, AgentParameter("on", .flag, required: true)]
        case .addDocument: return [pet, AgentParameter("title", .text, required: true), AgentParameter("date", .date)]
        case .addTreatment: return [pet, AgentParameter("kind", .choice(TreatmentKind.allCases.map(\.rawValue)), required: true), AgentParameter("vaccine", .choice(VaccineType.allCases.map(\.rawValue)))] + treatmentFields + frequency
        case .editTreatment: return [item] + treatmentFields + frequency + [AgentParameter("active", .flag)]
        case .logDose: return [item, AgentParameter("status", .choice(DoseStatus.allCases.map(\.rawValue))), AgentParameter("date", .date), AgentParameter("skip_reason", .choice(SkipReason.allCases.map(\.rawValue))), AgentParameter("note", .text)]
        case .editDose: return [item, AgentParameter("status", .choice(DoseStatus.allCases.map(\.rawValue))), AgentParameter("date", .date), AgentParameter("time", .time), AgentParameter("skip_reason", .choice(SkipReason.allCases.map(\.rawValue))), AgentParameter("note", .text)]
        case .shareDocument: return [pet, AgentParameter("document", .choice(["vet_summary", "keepsake_book"]), required: true), AgentParameter("reason", .text)]
        case .addSnack: return [pet, AgentParameter("name", .text, required: true), AgentParameter("kcal", .number), AgentParameter("piece", .text)]
        case .editSnack: return [item, AgentParameter("name", .text), AgentParameter("kcal", .number), AgentParameter("piece", .text)]
        case .logSnack: return [pet, AgentParameter("item", .text), AgentParameter("name", .text), AgentParameter("pieces", .number), AgentParameter("kcal", .number)]
        case .addPlannedSnack: return [pet, AgentParameter("title", .text, required: true), AgentParameter("time", .time, required: true), AgentParameter("kcal", .number), AgentParameter("snack", .text)]
        case .editPlannedSnack: return [item, AgentParameter("title", .text), AgentParameter("time", .time), AgentParameter("kcal", .number), AgentParameter("snack", .text), AgentParameter("enabled", .flag), AgentParameter("notify", .flag)]
        case .addRoutine: return [pet, AgentParameter("kind", .choice(RoutineKind.allCases.map(\.rawValue)), required: true)] + routineFields + frequency
        case .editRoutine: return [item] + routineFields + frequency + [AgentParameter("enabled", .flag)]
        case .markDone, .undoDone: return [item]
        case .snoozeRoutine: return [item, AgentParameter("until_date", .date), AgentParameter("until_time", .time)]
        case .addMemory: return [pet, AgentParameter("caption", .text, required: true), AgentParameter("date", .date), AgentParameter("milestone", .flag), AgentParameter("letter", .flag)]
        case .editMemory: return [item, AgentParameter("caption", .text), AgentParameter("date", .date), AgentParameter("milestone", .flag)]
        case .saveDayEntry: return [pet, AgentParameter("rating", .choice(DayRating.allCases.map(\.rawValue)), required: true), AgentParameter("good", .list), AgentParameter("hard", .list), AgentParameter("note", .text)]
        case .saveSeniorCheck: return [pet, AgentParameter("items", .list, required: true)]
        case .setChecklistItem: return [pet, AgentParameter("list", .choice(["preparing", "welcome", "stage_guide"]), required: true), AgentParameter("item", .text, required: true), AgentParameter("done", .flag)]
        case .changeSetting: return [AgentParameter("setting", .choice(Self.settingNames), required: true), AgentParameter("value", .text, required: true)]
        case .exportData, .importData, .deleteAllData: return []
        case .openScreen: return [AgentParameter("screen", .choice(Self.screenNames), required: true), AgentParameter("item", .text)]
        }
    }

    public var signature: String {
        let fields = parameters.map { "\($0.name)\($0.isRequired ? "" : "?"):\($0.kind.hint)" }.joined(separator: ", ")
        return "\(rawValue)(\(fields))"
    }
}
