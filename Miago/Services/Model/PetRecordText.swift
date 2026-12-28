import Foundation
import MiagoKit

struct RecordLine: Codable, Hashable {
    var label: String
    var text: String
}

enum PetRecordText {
    static let recentEntries = 8
    static let referenceLimit = 10

    static func lines(pet: Pet, settings: AppSettings, now: Date = .now) -> [RecordLine] {
        var result: [RecordLine] = [RecordLine(label: String(localized: "Profile"), text: VetSummary.identity(pet: pet, now: now, settings: settings))]
        let summary = VetSummary.make(pet: pet, reason: "", now: now, settings: settings)
        for section in summary.sections where section.kind != .reason && !section.body.isEmpty {
            result.append(RecordLine(label: section.title, text: "\(section.title): \(section.body)"))
        }
        if let stage = pet.lifeStageLabel(now: now) {
            result.append(RecordLine(label: String(localized: "Life stage"), text: stage))
        }
        let entries = HealthLog.entries(for: pet, unit: settings.weightUnit).filter { $0.date <= now }.sorted { $0.date > $1.date }.prefix(recentEntries)
        for entry in entries {
            let body = entry.detail.isEmpty ? entry.title : "\(entry.title), \(entry.detail)"
            result.append(RecordLine(label: "\(entry.title) · \(Fmt.day(entry.date))", text: "\(Fmt.day(entry.date)): \(body)"))
        }
        return result
    }

    static func allowedNames(pet: Pet) -> [String] {
        (pet.treatments ?? []).map(\.name).filter { !$0.trimmingCharacters(in: .whitespaces).isEmpty }
    }

    static func references(for pet: Pet) -> [ModelReferenceNote] {
        let topics: [ReferenceTopic] = [.dailyCare, .lifeStages, .weightAndNutrition, .vaccinesAndParasites, .warningSigns]
        var seen: Set<ReferenceID> = []
        var notes: [ModelReferenceNote] = []
        for topic in topics {
            for reference in ReferenceLibrary.references(for: topic) where seen.insert(reference.id).inserted {
                guard fits(reference, species: pet.species), notes.count < referenceLimit else { continue }
                let covers = reference.topics.map(\.label).joined(separator: ", ")
                notes.append(ModelReferenceNote(id: reference.id, title: reference.shortCitation, covers: covers))
            }
        }
        return notes
    }

    static func fits(_ reference: Reference, species: Species) -> Bool {
        let title = reference.title.lowercased()
        switch species {
        case .cat: return !(title.contains("canine") || title.contains("dog"))
        case .dog: return !(title.contains("feline") || title.contains(" cat"))
        }
    }
}
