import Foundation
import MiagoKit

enum ChecklistAction: Hashable, Sendable {
    case foodsToAvoid
    case vaccinePlan
    case logWeight
    case suggestRoutines
}

struct ChecklistItem: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    var detail: String?
    var action: ChecklistAction?
}

struct ChecklistGroup: Identifiable, Hashable, Sendable {
    let id: String
    let title: String
    let items: [ChecklistItem]
}

struct ChecklistProgress: Equatable, Sendable {
    let done: Int
    let total: Int

    var fraction: Double { total == 0 ? 0 : Double(done) / Double(total) }
    var isComplete: Bool { total > 0 && done >= total }

    init(done: Int, total: Int) {
        self.done = done
        self.total = total
    }

    init(groups: [ChecklistGroup], done: [String]) {
        let ids = groups.flatMap(\.items).map(\.id)
        let ticked = Set(done)
        self.init(done: ids.filter(ticked.contains).count, total: ids.count)
    }
}

enum Checklist {
    static func toggled(_ id: String, in list: [String]) -> [String] {
        list.contains(id) ? list.filter { $0 != id } : list + [id]
    }
}

enum PreparingChecklist {
    static func groups(for species: Species) -> [ChecklistGroup] {
        [
            ChecklistGroup(id: "beforeYouChoose", title: String(localized: "Before you choose"), items: [
                ChecklistItem(id: "agreeRoles", title: String(localized: "Agree who does what at home")),
                ChecklistItem(
                    id: "budget",
                    title: String(localized: "Budget for food, vet care and emergencies"),
                    detail: String(localized: "Vet bills are the top worry owners report. Plan a buffer.")
                ),
                ChecklistItem(id: "findVet", title: String(localized: "Find a vet before you need one")),
                ChecklistItem(
                    id: "checkRules",
                    title: String(localized: "Check building and city rules"),
                    detail: String(localized: "Rules on registration and pets in housing vary by city.")
                )
            ]),
            ChecklistGroup(id: "choosingWell", title: String(localized: "Choosing well"), items: [
                ChecklistItem(
                    id: "healthRecords",
                    title: String(localized: "Ask for health and vaccine records"),
                    detail: String(localized: "From the shelter, breeder or seller, in writing.")
                ),
                ChecklistItem(
                    id: "bookVetCheck",
                    title: String(localized: "Book a vet check within 48 hours of arrival"),
                    detail: String(localized: "Illness in the first week is common with unvetted sellers.")
                )
            ]),
            ChecklistGroup(id: "gettingHomeReady", title: String(localized: "Getting home ready"), items: [
                homeSetup(for: species),
                ChecklistItem(
                    id: "removeToxic",
                    title: String(localized: "Remove toxic foods and plants"),
                    detail: String(localized: "See the list with sources."),
                    action: .foodsToAvoid
                ),
                ChecklistItem(id: "planFirstWeek", title: String(localized: "Plan the first week"))
            ])
        ]
    }

    private static func homeSetup(for species: Species) -> ChecklistItem {
        switch species {
        case .cat:
            ChecklistItem(
                id: "homeSetup",
                title: String(localized: "Set up a quiet room, bed, bowls and litter boxes"),
                detail: String(localized: "For one cat, two boxes in separate places.")
            )
        case .dog:
            ChecklistItem(
                id: "homeSetup",
                title: String(localized: "Set up a quiet corner, bed, bowls and a safe place to rest"),
                detail: String(localized: "A crate or pen gives a dog somewhere calm to settle.")
            )
        }
    }

    static func progress(done: [String], species: Species) -> ChecklistProgress {
        ChecklistProgress(groups: groups(for: species), done: done)
    }

    static func message(_ progress: ChecklistProgress) -> String {
        progress.isComplete
            ? String(localized: "Everything is ready for the day they arrive.")
            : String(localized: "No rush. Tick these off before they arrive.")
    }
}

enum WelcomeChecklist {
    static func vaccineItemID(isJuvenile: Bool) -> String {
        isJuvenile ? "finalVaccine" : "seriesVaccine"
    }

    static func groups(species: Species, isJuvenile: Bool, petName: String, clinic: String = "", vaccineDetail: String? = nil) -> [ChecklistGroup] {
        let trimmedClinic = clinic.trimmingCharacters(in: .whitespacesAndNewlines)
        let vaccine: ChecklistItem
        if isJuvenile {
            vaccine = ChecklistItem(
                id: vaccineItemID(isJuvenile: true),
                title: species == .dog ? String(localized: "Final puppy vaccine") : String(localized: "Final kitten vaccine"),
                detail: vaccineDetail ?? String(localized: "The vaccine plan shows when it is due."),
                action: .vaccinePlan
            )
        } else {
            vaccine = ChecklistItem(
                id: vaccineItemID(isJuvenile: false),
                title: String(localized: "Check vaccines are up to date"),
                detail: vaccineDetail ?? String(localized: "Ask your vet what \(petName) still needs."),
                action: .vaccinePlan
            )
        }
        return [
            ChecklistGroup(id: "firstThreeDays", title: String(localized: "First three days"), items: [
                ChecklistItem(id: "quietSpace", title: String(localized: "Quiet space and a steady routine")),
                ChecklistItem(
                    id: "vetCheck",
                    title: String(localized: "Vet check within 48 hours"),
                    detail: trimmedClinic.isEmpty ? String(localized: "A first look-over, and a chance to ask questions.") : String(localized: "At \(trimmedClinic).")
                ),
                ChecklistItem(
                    id: "keepFood",
                    title: String(localized: "Keep the food they came with"),
                    detail: String(localized: "Change slowly over a week.")
                )
            ]),
            ChecklistGroup(id: "firstTwoWeeks", title: String(localized: "First two weeks"), items: [
                ChecklistItem(id: "startVaccines", title: String(localized: "Start the vaccine plan"), action: .vaccinePlan),
                ChecklistItem(
                    id: "firstDeworming",
                    title: String(localized: "First deworming"),
                    detail: String(localized: "Your vet will say which product and when.")
                ),
                ChecklistItem(
                    id: "register",
                    title: String(localized: "Register and microchip"),
                    detail: String(localized: "If your city requires it.")
                ),
                ChecklistItem(id: "firstWeighIn", title: String(localized: "First weigh-in"), action: .logWeight)
            ]),
            ChecklistGroup(id: "byDay30", title: String(localized: "By day \(LifeStages.welcomeHomeDays)"), items: [
                vaccine,
                ChecklistItem(
                    id: "dailyRoutine",
                    title: String(localized: "Set the daily care routine"),
                    detail: species == .dog
                        ? String(localized: "Walks, teeth, grooming. Miago will suggest reminders.")
                        : String(localized: "Play, teeth, litter box. Miago will suggest reminders."),
                    action: .suggestRoutines
                )
            ])
        ]
    }

    static func progress(done: [String], species: Species, isJuvenile: Bool) -> ChecklistProgress {
        ChecklistProgress(groups: groups(species: species, isJuvenile: isJuvenile, petName: ""), done: done)
    }

    static func message(_ progress: ChecklistProgress) -> String {
        if progress.isComplete { return String(localized: "All settled in.") }
        if progress.done == 0 { return String(localized: "One step at a time.") }
        if progress.done * 3 >= progress.total * 2 { return String(localized: "Nearly settled in.") }
        return String(localized: "Settling in.")
    }
}

enum GoodbyeChecklist {
    static let prefix = "goodbye."

    static var items: [ChecklistItem] {
        [
            ChecklistItem(id: prefix + "homeVisit", title: String(localized: "Ask about a home visit or a quiet time at the clinic")),
            ChecklistItem(id: prefix + "whoWillBeThere", title: String(localized: "Decide who will be there")),
            ChecklistItem(
                id: prefix + "aftercare",
                title: String(localized: "Ask about aftercare and its cost in advance"),
                detail: String(localized: "Cremation and burial options differ by city.")
            )
        ]
    }
}
