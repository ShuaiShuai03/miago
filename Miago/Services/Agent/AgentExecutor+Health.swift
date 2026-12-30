import Foundation
import MiagoKit
import SwiftData

extension AgentExecutor {
    private func kilograms(_ action: AgentAction) throws -> Double? {
        guard let value = action.number("weight") else { return nil }
        let unit: WeightUnit = switch action.text("unit")?.lowercased() {
        case "kg": .kilograms
        case "lb", "lbs": .pounds
        default: settings.weightUnit
        }
        return try validWeight(Fmt.kilograms(fromDisplay: value, unit: unit))
    }

    private func weightText(_ entry: WeightEntry) -> String {
        "\(Fmt.weight(entry.kilograms, unit: settings.weightUnit)) · \(Fmt.day(entry.date))"
    }

    func applyHealthLog(_ action: AgentAction) throws -> AgentActivity {
        switch action.kind {
        case .logWeight:
            let pet = try pet(action)
            guard let value = try kilograms(action) else { throw AgentRefusal(String(localized: "That weight doesn’t look right.")) }
            let entry = CareActions.logWeight(value, date: try day(action), note: action.text("note") ?? "", for: pet, in: context)
            return .done(String(localized: "Logged weight for \(pet.name)"), weightText(entry), link: .route(.weight))
        case .editWeight:
            let (entry, pet) = try item(action, { $0.sortedWeights }, names: { [AgentRecords.day($0.date)] })
            if let value = try kilograms(action) { entry.kilograms = value }
            if action.text("date") != nil { entry.date = try day(action) }
            if let note = action.text("note") { entry.note = note }
            return .done(String(localized: "Changed a weight for \(pet.name)"), weightText(entry), link: .route(.weight))
        case .deleteWeight:
            let (entry, pet) = try item(action, { $0.sortedWeights }, names: { [AgentRecords.day($0.date)] })
            let detail = weightText(entry)
            context.delete(entry)
            return .done(String(localized: "Deleted a weight for \(pet.name)"), detail)
        case .logBodyCondition:
            let pet = try pet(action)
            guard let ribs = action.text("ribs").flatMap(RibFeel.init(rawValue:)),
                  let waist = action.text("waist").flatMap(WaistView.init(rawValue:)),
                  let tummy = action.text("tummy").flatMap(TummyView.init(rawValue:)) else {
                throw AgentRefusal(String(localized: "Miago needs how the ribs, waist and tummy look."), link: .route(.bodyCondition))
            }
            let score = BodyCondition.estimatedScore(ribs: ribs, waist: waist, tummy: tummy)
            let entry = BodyConditionEntry(date: now, ribs: ribs, waist: waist, tummy: tummy, score: score)
            entry.pet = pet
            context.insert(entry)
            return .done(String(localized: "Saved a body condition check for \(pet.name)"), String(localized: "Score \(score) of 9"), link: .route(.bodyCondition))
        case .logNote:
            let pet = try pet(action)
            let text = action.text("text") ?? ""
            let parts = LogNoteSheet.split(text)
            let date = try day(action)
            let event = HealthEvent(date: date, kind: .note, title: parts.title, detail: parts.detail)
            event.photo = attachment
            event.pet = pet
            context.insert(event)
            if action.flag("add_to_story") == true {
                let memory = Memory(date: date, caption: text, photo: attachment)
                memory.pet = pet
                context.insert(memory)
            }
            return .done(String(localized: "Added a note for \(pet.name)"), text, link: .route(.healthLog))
        case .deleteNote:
            let (event, pet) = try item(action, { pet in (pet.healthEvents ?? []).filter { $0.kind == .note }.sorted { $0.date > $1.date } }, names: { [$0.title, AgentRecords.day($0.date)] })
            let detail = event.title
            blobs.keep(event.id, event.photo)
            context.delete(event)
            return .done(String(localized: "Deleted a note for \(pet.name)"), detail)
        case .logActivity:
            let pet = try pet(action)
            guard let kind = action.text("kind").flatMap(RoutineKind.init(rawValue:)) else {
                throw AgentRefusal(String(localized: "Miago couldn’t tell which activity this is."), link: .sheet(.logActivity(nil)))
            }
            let title = kind == .custom ? action.text("title") ?? "" : ""
            CareActions.logActivity(kind, date: try day(action), durationMinutes: max(0, action.integer("minutes") ?? 0), customTitle: title, note: action.text("note") ?? "", for: pet, in: context)
            return .done(String(localized: "Logged an activity for \(pet.name)"), title.isEmpty ? kind.label : title, link: .route(.healthLog))
        case .deleteActivity:
            let (log, pet) = try item(action, { pet in (pet.activities ?? []).sorted { $0.date > $1.date } }, names: { [$0.kind.label, $0.kindRaw, $0.customTitle, AgentRecords.day($0.date)] })
            let detail = "\(log.customTitle.isEmpty ? log.kind.label : log.customTitle) · \(Fmt.day(log.date))"
            context.delete(log)
            return .done(String(localized: "Deleted an activity for \(pet.name)"), detail)
        default:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        }
    }

    func applyHealthCheck(_ action: AgentAction) throws -> AgentActivity {
        switch action.kind {
        case .checkSymptoms:
            return try checkSymptoms(action)
        case .setFollowUp:
            let (check, pet) = try item(action, { pet in (pet.symptomChecks ?? []).sorted { $0.date > $1.date } }, names: { [AgentRecords.day($0.date)] })
            guard let on = action.flag("on") else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
            if !on, UrgentProtection.protects(check.urgency) {
                throw AgentRefusal(String(localized: "This check found an urgent warning, so Miago won’t turn its follow-up off for you."), link: .route(.symptomResult(check.id)))
            }
            check.followUpDate = on ? now.addingTimeInterval(Double(Triage.monitorFollowUpHours) * 3600) : nil
            return .done(on ? String(localized: "Follow-up reminder on for \(pet.name)") : String(localized: "Follow-up reminder off for \(pet.name)"), link: .route(.symptomResult(check.id)))
        case .deleteSymptomRecord:
            let (check, pet) = try item(action, { pet in (pet.symptomChecks ?? []).sorted { $0.date > $1.date } }, names: { [AgentRecords.day($0.date)] })
            if UrgentProtection.protects(check.urgency) {
                throw AgentRefusal(String(localized: "This check found an urgent warning, so Miago won’t delete it."), link: .route(.symptomResult(check.id)))
            }
            let detail = "\(SymptomText.phrase(rawIDs: check.symptomIDs, species: pet.species)) · \(Fmt.day(check.date))"
            for event in pet.healthEvents ?? [] where event.kind == .symptom && abs(event.date.timeIntervalSince(check.date)) < 1 {
                blobs.keep(event.id, event.photo)
                context.delete(event)
            }
            context.delete(check)
            return .done(String(localized: "Deleted a symptom check for \(pet.name)"), detail)
        case .runHealthCheck:
            let pet = try pet(action)
            let report = HealthAssessment.run(input: pet.assessmentInput(), now: now, calendar: calendar)
            let record = try AssessmentRunner.store(report, for: pet, in: context)
            let words = FindingContext(pet: pet, settings: settings)
            var activity = AgentActivity.done(String(localized: "Ran a health check for \(pet.name)"), FindingText.countsLine(watch: report.counts.watch + report.counts.urgent, onTrack: report.counts.onTrack), link: .route(.assessmentResult(record.id)))
            activity.alerts = report.findings.filter { $0.status == .urgent }.map { finding in
                let copy = FindingText.copy(finding, context: words)
                return Fmt.sentences(Fmt.sentence(copy.title), copy.summary)
            }
            activity.petID = pet.id
            return activity
        case .addDocument:
            let pet = try pet(action)
            guard let attachment else {
                throw AgentRefusal(String(localized: "Attach a photo of the document to your message, or add it yourself."), link: .sheet(.addDocument))
            }
            let document = PetDocument(date: try day(action), title: action.text("title") ?? "", image: attachment)
            document.pet = pet
            context.insert(document)
            return .done(String(localized: "Added a document for \(pet.name)"), document.title, link: .route(.records))
        case .deleteDocument:
            let (document, pet) = try item(action, { pet in (pet.documents ?? []).sorted { $0.date > $1.date } }, names: { [$0.title, AgentRecords.day($0.date)] })
            let detail = document.title
            blobs.keep(document.id, document.image)
            context.delete(document)
            return .done(String(localized: "Deleted a document for \(pet.name)"), detail)
        default:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        }
    }

    private func checkSymptoms(_ action: AgentAction) throws -> AgentActivity {
        let pet = try pet(action)
        let available = SymptomCatalog.symptoms(for: pet.species).map(\.id)
        var chosen: Set<SymptomID> = []
        for sign in action.list("signs") {
            let wanted = sign.lowercased()
            if let id = available.first(where: { $0.rawValue.lowercased() == wanted || SymptomText.name($0, species: pet.species).lowercased() == wanted }) {
                chosen.insert(id)
            }
        }
        let isSenior = Triage.isSenior(profile: pet.profile, now: now, calendar: calendar)
        chosen.formUnion(QuestionScreen.warningSigns(in: message, species: pet.species, isSenior: isSenior))
        let ids = available.filter(chosen.contains).map(\.rawValue)
        guard !ids.isEmpty else {
            throw AgentRefusal(String(localized: "Miago couldn’t match these to its list of signs. Pick them in the symptom check."), link: .route(.symptomCheck))
        }
        let duration = action.text("duration").flatMap(SymptomDuration.init(rawValue:)) ?? .today
        let result = Triage.evaluate(symptomIDs: ids, duration: duration, profile: pet.profile, now: now, calendar: calendar)
        let record = SymptomCheckRecord(date: now, symptomIDs: ids, duration: duration, urgency: result.urgency)
        record.followUpDate = result.urgency == .monitor ? result.followUpDate : nil
        record.pet = pet
        context.insert(record)
        let event = HealthEvent(date: now, kind: .symptom, title: SymptomText.phrase(rawIDs: ids, species: pet.species), detail: duration.sincePhrase.capitalisedFirst)
        event.symptomIDs = ids
        event.pet = pet
        context.insert(event)
        var activity = AgentActivity.done(String(localized: "Saved a symptom check for \(pet.name)"), event.title, link: .route(.symptomResult(record.id)))
        if UrgentProtection.protects(result.urgency) { activity.warning = result }
        activity.petID = pet.id
        return activity
    }
}
