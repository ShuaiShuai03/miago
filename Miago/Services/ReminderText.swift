import Foundation
import MiagoKit

enum ReminderText {
    static func title(for item: ReminderItem, pet: Pet) -> String {
        title(kind: item.kind, sourceID: item.sourceID, pet: pet)
    }

    static func title(kind: ReminderKind, sourceID: UUID?, pet: Pet) -> String {
        switch kind {
        case .dose(let treatmentKind):
            if let treatment = (pet.treatments ?? []).first(where: { $0.id == sourceID }), !treatment.name.isEmpty {
                return treatment.name
            }
            return treatmentKind.label
        case .routine(let routineKind):
            if let routine = (pet.routines ?? []).first(where: { $0.id == sourceID }) {
                return routine.title
            }
            return routineKind.label
        case .snack:
            if let plan = (pet.snackPlan ?? []).first(where: { $0.id == sourceID }), !plan.title.isEmpty {
                return plan.title
            }
            return String(localized: "Planned snack")
        case .vaccine(let step):
            return vaccineStepTitle(step, species: pet.species)
        case .symptomFollowUp:
            return String(localized: "Check in on \(pet.name)")
        case .dayDiary:
            return String(localized: "How was \(pet.name)’s day?")
        }
    }

    static func symbol(for kind: ReminderKind) -> String {
        switch kind {
        case .dose(let treatmentKind): treatmentKind == .parasite ? "cross.case.fill" : treatmentKind.symbol
        case .routine(let routineKind): routineKind.symbol
        case .snack: "carrot.fill"
        case .vaccine: "syringe.fill"
        case .symptomFollowUp: "stethoscope"
        case .dayDiary: "heart.fill"
        }
    }

    static func vaccineStepTitle(_ step: VaccineStepKind, species: Species) -> String {
        switch step {
        case .coreSeriesDose: species == .dog ? String(localized: "Puppy vaccine") : String(localized: "Kitten vaccine")
        case .coreInitialDose: String(localized: "Core vaccine, first dose")
        case .coreSecondDose: String(localized: "Core vaccine, second dose")
        case .coreFirstBooster: String(localized: "First booster")
        case .coreAdultBooster: String(localized: "Core vaccine booster")
        case .coreLoggedDose: String(localized: "Core vaccine")
        case .rabiesFirstDose: String(localized: "Rabies vaccine")
        case .rabiesBooster: String(localized: "Rabies booster")
        case .rabiesLocalRule: String(localized: "Rabies vaccine, local rule")
        case .leptospirosisDiscussion: String(localized: "Ask your vet about leptospirosis")
        case .felineLeukaemiaDiscussion: String(localized: "Ask your vet about feline leukaemia")
        }
    }

    static func daysAgo(_ days: Int) -> String {
        switch days {
        case ..<1: String(localized: "today")
        case 1: String(localized: "yesterday")
        default: String(localized: "\(days) days ago")
        }
    }

    static func why(_ reason: ReminderReason, pet: Pet) -> String {
        String(localized: "Why: \(explanation(reason, pet: pet))")
    }

    static func explanation(_ reason: ReminderReason, pet: Pet) -> String {
        switch reason {
        case .scheduledDose(let lastGivenDaysAgo, let lastGivenDate):
            if let lastGivenDaysAgo, let lastGivenDate {
                return String(localized: "the last dose was logged \(daysAgo(lastGivenDaysAgo)), on \(Fmt.day(lastGivenDate)).")
            }
            return String(localized: "it is on the schedule you entered, and no dose has been logged yet.")
        case .overdueDose(let daysOverdue, _, let lastGivenDate):
            let overdue = daysOverdue < 1 ? String(localized: "it was due earlier today and hasn’t been logged.") : String(localized: "it was due \(daysAgo(daysOverdue)) and hasn’t been logged.")
            if let lastGivenDate {
                return Fmt.sentences(overdue, String(localized: "The last dose was on \(Fmt.day(lastGivenDate))."))
            }
            return overdue
        case .lastLogged(_, let days, let date):
            return String(localized: "last logged \(daysAgo(days)), on \(Fmt.day(date)).")
        case .neverLogged:
            return String(localized: "it is part of \(pet.name)’s routine and hasn’t been logged yet.")
        case .plannedSnack(let withinAllowance, _, _):
            switch withinAllowance {
            case .some(true): return String(localized: "planned snack, inside today’s allowance.")
            case .some(false): return String(localized: "planned snack. It would take today over the treat allowance.")
            case .none: return String(localized: "planned snack.")
            }
        case .vaccineSeries(_, _, let reference):
            let source = ReferenceLibrary.reference(reference)
            return String(localized: "it is the next step in the vaccine plan. Source: \(source.detail). Your vet’s plan comes first.")
        case .followUpSymptomCheck(let checkDate, _):
            return String(localized: "to ask how \(pet.name) is and repeat the check from \(Fmt.relativeDay(checkDate)).")
        case .comfortCareDiary:
            return String(localized: "a short daily note makes the pattern easier to see and to share with your vet.")
        }
    }

    static func originText(_ origin: RoutineSuggestionReason?, pet: Pet) -> String? {
        guard let origin else { return nil }
        switch origin {
        case .dentalGuideline: return String(localized: "Daily brushing is the ideal in the WSAVA dental guidelines.")
        case .litterBoxGuideline: return String(localized: "Cats use a clean box more reliably; scooping daily is the published guidance.")
        case .coat(let coat):
            switch coat {
            case .some(.long): return String(localized: "Set for a long coat.")
            case .some(.short): return String(localized: "Set for a short coat.")
            case .none: return String(localized: "Regular brushing suits most coats; adjust it to \(pet.name)’s.")
            }
        case .indoorCat: return String(localized: "Indoor cats rely on play for exercise.")
        case .dogExercise: return String(localized: "Dogs need daily walks; adjust the number to \(pet.name)’s age and energy.")
        case .nailCare: return String(localized: "Nails need a regular check.")
        case .weightTracking: return String(localized: "Regular weigh-ins show slow changes early.")
        case .seniorLifeStage: return String(localized: "Suggested because \(pet.name) is in the senior life stage.")
        case .regularHealthCheck: return String(localized: "A regular health check keeps the picture up to date.")
        }
    }
}
