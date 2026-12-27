import Foundation
import MiagoKit
import SwiftData

enum HealthLogFilter: String, CaseIterable, Identifiable, Sendable {
    case all
    case weight
    case symptoms
    case food
    case medical

    var id: String { rawValue }

    var label: String {
        switch self {
        case .all: String(localized: "All")
        case .weight: String(localized: "Weight")
        case .symptoms: String(localized: "Symptoms")
        case .food: String(localized: "Food")
        case .medical: String(localized: "Medical")
        }
    }

    func includes(_ category: HealthLogCategory) -> Bool {
        switch self {
        case .all: true
        case .weight: category == .weight
        case .symptoms: category == .symptoms
        case .food: category == .food
        case .medical: category == .medical
        }
    }
}

enum HealthLogCategory: Sendable {
    case weight
    case symptoms
    case food
    case medical
    case other
}

enum HealthLogSource: Hashable, Sendable {
    case weight(UUID)
    case bodyCondition(UUID)
    case event(UUID)
    case symptomCheck(UUID)
    case snack(UUID)
    case dose(UUID, treatment: UUID)
    case treatment(UUID)
    case activity(UUID)
    case assessment(UUID)
}

struct HealthLogEntry: Identifiable, Equatable {
    var source: HealthLogSource
    var date: Date
    var category: HealthLogCategory
    var title: String
    var detail: String
    var icon: String
    var tone: Tone
    var canDelete: Bool

    var id: HealthLogSource { source }
}

struct HealthLogDay: Identifiable, Equatable {
    var day: Date
    var title: String
    var entries: [HealthLogEntry]

    var id: Date { day }
}

enum HealthLog {
    private static func joined(_ parts: [String?]) -> String {
        parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    static func entries(for pet: Pet, unit: WeightUnit) -> [HealthLogEntry] {
        var result: [HealthLogEntry] = []

        for weight in pet.weights ?? [] {
            result.append(HealthLogEntry(
                source: .weight(weight.id), date: weight.date, category: .weight,
                title: Fmt.weight(weight.kilograms, unit: unit),
                detail: joined([String(localized: "Weight"), weight.note]),
                icon: "scalemass.fill", tone: .accent, canDelete: true
            ))
        }

        for entry in pet.bodyConditions ?? [] {
            result.append(HealthLogEntry(
                source: .bodyCondition(entry.id), date: entry.date, category: .weight,
                title: String(localized: "Body condition \(BodyConditionText.scoreOfNine(entry.score))"),
                detail: String(localized: "Owner check"),
                icon: "ruler.fill", tone: .accent, canDelete: false
            ))
        }

        let checks = pet.symptomChecks ?? []
        for check in checks {
            result.append(HealthLogEntry(
                source: .symptomCheck(check.id), date: check.date, category: .symptoms,
                title: SymptomText.phrase(rawIDs: check.symptomIDs, species: pet.species),
                detail: joined([String(localized: "Symptom check"), check.urgency.label]),
                icon: "stethoscope", tone: .urgent, canDelete: false
            ))
        }

        for event in pet.healthEvents ?? [] {
            switch event.kind {
            case .symptom:
                let duplicatesCheck = checks.contains { abs($0.date.timeIntervalSince(event.date)) < 1 && $0.symptomIDs == event.symptomIDs }
                if duplicatesCheck { continue }
                result.append(HealthLogEntry(
                    source: .event(event.id), date: event.date, category: .symptoms,
                    title: event.title.isEmpty ? SymptomText.phrase(rawIDs: event.symptomIDs, species: pet.species) : event.title,
                    detail: joined([String(localized: "Symptom"), event.detail.lowercasedFirst]),
                    icon: "stethoscope", tone: .urgent, canDelete: false
                ))
            case .note:
                result.append(HealthLogEntry(
                    source: .event(event.id), date: event.date, category: .other,
                    title: event.title.isEmpty ? String(localized: "Note") : event.title,
                    detail: joined([event.title.isEmpty ? nil : String(localized: "Note"), event.detail]),
                    icon: "note.text", tone: .neutral, canDelete: true
                ))
            case .appetite:
                result.append(HealthLogEntry(
                    source: .event(event.id), date: event.date, category: .food,
                    title: String(localized: "Appetite: \(event.level?.label ?? String(localized: "Not set"))"),
                    detail: String(localized: "Your note"),
                    icon: "fork.knife", tone: .accent, canDelete: false
                ))
            case .water:
                result.append(HealthLogEntry(
                    source: .event(event.id), date: event.date, category: .food,
                    title: String(localized: "Water: \(event.level?.label ?? String(localized: "Not set"))"),
                    detail: String(localized: "Your note"),
                    icon: "drop.fill", tone: .accent, canDelete: false
                ))
            case .vetVisit:
                result.append(HealthLogEntry(
                    source: .event(event.id), date: event.date, category: .medical,
                    title: event.title.isEmpty ? String(localized: "Vet visit") : event.title,
                    detail: joined([event.title.isEmpty ? nil : String(localized: "Vet visit"), event.detail]),
                    icon: "stethoscope", tone: .medical, canDelete: false
                ))
            }
        }

        for log in pet.snackLogs ?? [] {
            result.append(HealthLogEntry(
                source: .snack(log.id), date: log.date, category: .food,
                title: log.name.isEmpty ? String(localized: "Snack") : log.name,
                detail: joined([log.name.isEmpty ? nil : String(localized: "Snack"), Fmt.kcal(log.kcal)]),
                icon: "carrot.fill", tone: .caution, canDelete: true
            ))
        }

        for treatment in pet.treatments ?? [] {
            let doses = treatment.doses ?? []
            let name = treatment.name.isEmpty ? treatment.kind.label : treatment.name
            let icon = treatment.kind == .parasite ? "cross.case.fill" : treatment.kind.symbol
            for dose in doses {
                let action: String
                switch (treatment.kind, dose.status) {
                case (.vaccine, .given): action = String(localized: "Vaccine given")
                case (.vetVisit, .given): action = String(localized: "Vet visit")
                case (.medicine, .given), (.parasite, .given): action = String(localized: "Dose given")
                case (_, .skipped): action = String(localized: "Dose skipped")
                }
                result.append(HealthLogEntry(
                    source: .dose(dose.id, treatment: treatment.id), date: dose.givenAt ?? dose.scheduledDate, category: .medical,
                    title: name,
                    detail: joined([action, dose.wasEdited ? String(localized: "entry edited") : nil, dose.note]),
                    icon: icon, tone: .medical, canDelete: false
                ))
            }
            if doses.isEmpty, treatment.kind == .vetVisit || treatment.kind == .vaccine {
                result.append(HealthLogEntry(
                    source: .treatment(treatment.id), date: treatment.startDate, category: .medical,
                    title: name,
                    detail: joined([treatment.kind == .vaccine ? String(localized: "Vaccine") : String(localized: "Vet visit"), treatment.clinic]),
                    icon: icon, tone: .medical, canDelete: false
                ))
            }
        }

        for activity in pet.activities ?? [] {
            let title = activity.kind == .custom && !activity.customTitle.isEmpty ? activity.customTitle : activity.kind.label
            result.append(HealthLogEntry(
                source: .activity(activity.id), date: activity.date, category: .other,
                title: title,
                detail: joined([
                    String(localized: "Routine"),
                    activity.durationMinutes > 0 ? String(localized: "\(activity.durationMinutes) min") : nil,
                    activity.note
                ]),
                icon: activity.kind.symbol, tone: .accent, canDelete: true
            ))
        }

        for record in pet.assessments ?? [] {
            result.append(HealthLogEntry(
                source: .assessment(record.id), date: record.date, category: .other,
                title: String(localized: "Health check run"),
                detail: FindingText.countsLine(watch: record.watchCount, onTrack: record.onTrackCount),
                icon: "heart.text.square.fill", tone: .ok, canDelete: false
            ))
        }

        return result.sorted { $0.date > $1.date }
    }

    static func grouped(_ entries: [HealthLogEntry], filter: HealthLogFilter = .all, now: Date = .now, calendar: Calendar = .current) -> [HealthLogDay] {
        let visible = entries.filter { filter.includes($0.category) }.sorted { $0.date > $1.date }
        var order: [Date] = []
        var buckets: [Date: [HealthLogEntry]] = [:]
        for entry in visible {
            let day = calendar.startOfDay(for: entry.date)
            if buckets[day] == nil { order.append(day) }
            buckets[day, default: []].append(entry)
        }
        return order.map { day in
            HealthLogDay(day: day, title: Fmt.relativeDay(day, now: now, calendar: calendar), entries: buckets[day] ?? [])
        }
    }

    static func delete(_ entry: HealthLogEntry, from pet: Pet, in context: ModelContext) {
        guard entry.canDelete else { return }
        switch entry.source {
        case .weight(let id):
            (pet.weights ?? []).filter { $0.id == id }.forEach(context.delete)
        case .event(let id):
            (pet.healthEvents ?? []).filter { $0.id == id && $0.kind == .note }.forEach(context.delete)
        case .snack(let id):
            (pet.snackLogs ?? []).filter { $0.id == id }.forEach(context.delete)
        case .activity(let id):
            (pet.activities ?? []).filter { $0.id == id }.forEach(context.delete)
        case .bodyCondition, .symptomCheck, .dose, .treatment, .assessment:
            return
        }
        CareActions.saved(context)
    }
}
