import Foundation
import MiagoKit
import SwiftData

extension AgentExecutor {
    func applyJourney(_ action: AgentAction) throws -> AgentActivity {
        func memory() throws -> (Memory, Pet) {
            try item(action, { $0.sortedMemories }, names: { [$0.caption, AgentRecords.day($0.date)] })
        }
        switch action.kind {
        case .addMemory:
            let pet = try pet(action)
            let isLetter = action.flag("letter") ?? false
            let saved = JourneyActions.saveMemory(nil, for: pet, caption: action.text("caption") ?? "", date: try day(action), photo: attachment, isMilestone: action.flag("milestone") ?? false, isLetter: isLetter, in: context)
            return .done(isLetter ? String(localized: "Saved a letter to \(pet.name)") : String(localized: "Added a memory of \(pet.name)"), saved.caption, link: .route(.memories))
        case .editMemory:
            let (existing, pet) = try memory()
            blobs.keep(existing.id, existing.photo)
            JourneyActions.saveMemory(existing, for: pet, caption: action.text("caption") ?? existing.caption, date: action.text("date") == nil ? existing.date : try day(action), photo: attachment ?? existing.photo, isMilestone: action.flag("milestone") ?? existing.isMilestone, isLetter: existing.isLetter, in: context)
            return .done(String(localized: "Changed a memory of \(pet.name)"), existing.caption, link: .route(.memories))
        case .deleteMemory:
            let (existing, pet) = try memory()
            let detail = existing.caption
            blobs.keep(existing.id, existing.photo)
            JourneyActions.deleteMemory(existing, in: context)
            return .done(String(localized: "Deleted a memory of \(pet.name)"), detail)
        case .saveDayEntry:
            let pet = try pet(action)
            guard let rating = action.text("rating").flatMap(DayRating.init(rawValue:)) else {
                throw AgentRefusal(String(localized: "Tell me if the day was good, mixed or hard."), link: .sheet(.dayEntry))
            }
            let existing = pet.dayEntry(on: now, calendar: calendar)
            let good = action.list("good")
            let hard = action.list("hard")
            JourneyActions.saveDayEntry(
                for: pet,
                rating: rating,
                goodTags: good.isEmpty ? existing?.goodTags ?? [] : ComfortCare.goodDayTags.filter(good.contains),
                hardTags: hard.isEmpty ? existing?.hardTags ?? [] : ComfortCare.hardDayTags.filter(hard.contains),
                note: action.text("note") ?? existing?.note ?? "",
                in: context,
                now: now,
                calendar: calendar
            )
            return .done(String(localized: "Saved today’s rating for \(pet.name)"), rating.label)
        case .saveSeniorCheck:
            let pet = try pet(action)
            let wanted = Set(action.list("items"))
            let ids = SeniorCheckInItemID.allCases.map(\.rawValue).filter(wanted.contains)
            guard !ids.isEmpty else { throw AgentRefusal(String(localized: "Pick what you noticed in the senior check-in."), link: .route(.seniorCheckIn)) }
            JourneyActions.saveSeniorCheckIn(for: pet, itemIDs: ids, in: context, now: now, calendar: calendar)
            return .done(String(localized: "Saved a senior check-in for \(pet.name)"), link: .route(.seniorCheckIn))
        case .setChecklistItem:
            return try setChecklistItem(action)
        case .finishWelcome:
            let pet = try pet(action)
            guard !pet.welcomeFinished else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
            JourneyActions.finishWelcome(for: pet, in: context)
            return .done(String(localized: "Finished welcoming \(pet.name)"))
        default:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        }
    }

    private func preparingPet(_ action: AgentAction) throws -> Pet? {
        if action.text("pet") != nil {
            let named = try pet(action)
            guard named.status == .preparing else { throw AgentRefusal(String(localized: "That change doesn’t fit \(named.name)’s status now.")) }
            return named
        }
        if let current = CurrentPet.resolve(pets, settings: settings), current.status == .preparing { return current }
        return pets.first { $0.status == .preparing }
    }

    private func setStandalonePreparingItem(_ action: AgentAction) throws -> AgentActivity {
        let values = AgentSettings.values(settings)
        let species = values["preparing_species"].flatMap(Species.init(rawValue:)) ?? .cat
        let entry = try checklistEntry(action, in: PreparingChecklist.groups(for: species).flatMap(\.items), link: .preparing)
        let done = action.flag("done") ?? true
        let list = (values[AgentSettings.preparingDone] ?? "").split(separator: ",").map(String.init)
        guard list.contains(entry.id) != done else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
        AgentSettings.set(AgentSettings.preparingDone, to: Checklist.toggled(entry.id, in: list).joined(separator: ","), in: settings)
        return .done(done ? String(localized: "Ticked off the preparing checklist") : String(localized: "Unticked on the preparing checklist"), entry.title, link: .route(.preparing))
    }

    private func checklistEntry(_ action: AgentAction, in items: [ChecklistItem], link: Route) throws -> ChecklistItem {
        let wanted = (action.text("item") ?? "").lowercased()
        guard let entry = items.first(where: { $0.id.lowercased() == wanted || $0.title.lowercased() == wanted }) else {
            throw AgentRefusal(String(localized: "Miago couldn’t tell which entry you mean."), link: .route(link))
        }
        return entry
    }

    private func setStageGuideItem(_ action: AgentAction) throws -> AgentActivity {
        let pet = try pet(action)
        let wanted = (action.text("item") ?? "").lowercased()
        let result = pet.lifeStageResult(now: now)
        let matches = [JourneyStepKind.juvenile, .adult, .senior].compactMap { step -> (StageGuide, GuideAction)? in
            guard let guide = StageGuide.make(step: step, species: pet.species, currentStage: result?.stage, petName: pet.displayName),
                  let entry = guide.actions.first(where: { $0.id.lowercased() == wanted || $0.title.lowercased() == wanted || guide.storageID($0).lowercased() == wanted }) else { return nil }
            return (guide, entry)
        }
        func applies(_ step: JourneyStepKind) -> Bool {
            guard let result, pet.status == .active || pet.status == .comfortCare else { return false }
            return step.lifeStages.contains(result.stage) || (step == .senior && result.seniorThresholdUnknown && result.stage != .juvenile)
        }
        guard let (guide, entry) = matches.first(where: { applies($0.0.step) }) else {
            throw AgentRefusal(matches.isEmpty ? String(localized: "Miago couldn’t tell which entry you mean.") : String(localized: "\(pet.displayName) is not at this stage now, so nothing here needs doing yet."))
        }
        let link = AgentLink.route(.stageGuide(guide.step))
        guard entry.kind == .manual else {
            throw AgentRefusal(String(localized: "This item ticks itself once it is set up. Ask for that step, or open the guide."), link: link)
        }
        let id = guide.storageID(entry)
        let done = action.flag("done") ?? true
        guard pet.welcomeDone.contains(id) != done else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
        JourneyActions.toggleWelcome(id, for: pet, in: context)
        return .done(done ? String(localized: "Ticked off for \(pet.name)") : String(localized: "Unticked for \(pet.name)"), entry.title, link: link)
    }

    private func setChecklistItem(_ action: AgentAction) throws -> AgentActivity {
        let list = action.text("list")
        if list == "stage_guide" { return try setStageGuideItem(action) }
        let preparing = list == "preparing"
        let chosen: Pet?
        if preparing {
            chosen = try preparingPet(action)
            if chosen == nil { return try setStandalonePreparingItem(action) }
        } else {
            chosen = try pet(action)
        }
        guard let pet = chosen else { throw AgentRefusal(String(localized: "Add a pet first.")) }
        subject.petID = pet.id
        let isJuvenile = pet.lifeStageResult(now: now)?.stage == .juvenile
        let items = preparing
            ? PreparingChecklist.groups(for: pet.species).flatMap(\.items)
            : WelcomeChecklist.groups(species: pet.species, isJuvenile: isJuvenile, petName: pet.name).flatMap(\.items)
        let entry = try checklistEntry(action, in: items, link: preparing ? .preparing : .welcomeHome)
        let done = action.flag("done") ?? true
        let ticked = preparing ? pet.preparingDone : pet.welcomeDone
        guard ticked.contains(entry.id) != done else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
        if preparing {
            JourneyActions.togglePreparing(entry.id, for: pet, in: context)
        } else {
            JourneyActions.toggleWelcome(entry.id, for: pet, in: context)
        }
        return .done(done ? String(localized: "Ticked off for \(pet.name)") : String(localized: "Unticked for \(pet.name)"), entry.title, link: .route(preparing ? .preparing : .welcomeHome))
    }

    func applyApp(_ action: AgentAction) throws -> AgentActivity {
        switch action.kind {
        case .changeSetting:
            let name = action.text("setting") ?? ""
            let value = action.text("value") ?? ""
            let before = AgentSettings.values(settings)[name]
            if name == "language" { AppRouter.pendingRoute = .askMiago }
            guard AgentActionKind.settingNames.contains(name), AgentSettings.set(name, to: value, in: settings) else {
                AppRouter.pendingRoute = nil
                throw AgentRefusal(String(localized: "Miago couldn’t change that setting. Open Settings to do it."), link: .route(.settings))
            }
            let after = AgentSettings.values(settings)[name]
            guard before != after else {
                AppRouter.pendingRoute = nil
                throw AgentRefusal(String(localized: "That setting already has this value."))
            }
            return .done(String(localized: "Changed a setting"), "\(Self.settingLabel(name)): \(Self.settingValue(name, after ?? value))", link: .route(.settings))
        case .exportData:
            router.push(.settingsData)
            return .opened(String(localized: "Opened Data and privacy"), String(localized: "Choose Export to save a backup file."))
        case .importData:
            router.push(.settingsData)
            return .opened(String(localized: "Opened Data and privacy"), String(localized: "Choose Import and pick your backup file."))
        case .deleteAllData:
            let checks = try context.fetch(FetchDescriptor<SymptomCheckRecord>())
            if checks.contains(where: { UrgentProtection.protects($0.urgency) }) || pets.contains(where: Self.holdsWarnings) {
                throw AgentRefusal(String(localized: "Your records hold vet warnings, so Miago won’t delete them for you. You can do it yourself in Settings."), link: .route(.settingsData))
            }
            pets.forEach(keepPhotos(of:))
            for event in try context.fetch(FetchDescriptor<HealthEvent>()) { blobs.keep(event.id, event.photo) }
            for document in try context.fetch(FetchDescriptor<PetDocument>()) { blobs.keep(document.id, document.image) }
            for memory in try context.fetch(FetchDescriptor<Memory>()) { blobs.keep(memory.id, memory.photo) }
            for figure in try context.fetch(FetchDescriptor<PetFigure>()) { blobs.keep(figure.id, figure.coat) }
            try DataExport.eraseAll(in: context, forgettingHistory: false)
            settings.selectedPetID = nil
            return .done(String(localized: "Deleted all pet records"), String(localized: "Your AI provider settings were kept."))
        case .shareDocument:
            return try shareDocument(action)
        case .openScreen:
            return try openScreen(action)
        default:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        }
    }

    private func shareDocument(_ action: AgentAction) throws -> AgentActivity {
        let pet = try pet(action)
        switch action.text("document") {
        case "vet_summary":
            let reason = action.text("reason") ?? VetSummary.suggestedReason(pet: pet)
            var activity = AgentActivity.opened(String(localized: "Summary for your vet"), pet.name)
            activity.link = .share(.vetSummary(pet: pet.id, reason: reason))
            return activity
        case "keepsake_book":
            guard !(pet.memories ?? []).isEmpty else {
                throw AgentRefusal(String(localized: "Add a memory first, then the keepsake book can be made."), link: .route(.memories))
            }
            var activity = AgentActivity.opened(String(localized: "Keepsake book"), pet.name)
            activity.link = .share(.keepsakeBook(pet: pet.id))
            return activity
        default:
            throw AgentRefusal(String(localized: "Miago can share the vet summary or the keepsake book."))
        }
    }

    static func settingLabel(_ name: String) -> String {
        switch name {
        case "weight_unit": String(localized: "Weight unit")
        case "appearance": String(localized: "Appearance")
        case "language": String(localized: "Language")
        case "medical_notifications": String(localized: "Medicines, vaccines and deworming")
        case "time_sensitive_alerts": String(localized: "Time-sensitive alerts")
        case "repeat_if_not_logged": String(localized: "Repeat if not logged")
        case "snack_notifications": String(localized: "Snack reminders")
        case "routine_notifications": String(localized: "Walks, grooming and play")
        case "check_in_notifications": String(localized: "Check-ins")
        case "quiet_hours": String(localized: "Quiet hours")
        case "quiet_start": String(localized: "Quiet hours start")
        case "quiet_end": String(localized: "Quiet hours end")
        case "say_why": String(localized: "Say why in the notification")
        case "icloud_sync": String(localized: "iCloud sync")
        case "preparing_species": String(localized: "Species on the preparing checklist")
        default: name
        }
    }

    static func settingValue(_ name: String, _ value: String) -> String {
        if value == "true" { return String(localized: "On") }
        if value == "false" { return String(localized: "Off") }
        if name.hasPrefix("quiet_"), let minute = Int(value) { return Fmt.time(minuteOfDay: minute) }
        switch value {
        case "kilograms": return String(localized: "Kilograms")
        case "pounds": return String(localized: "Pounds")
        case "system": return String(localized: "Same as the iPhone")
        case "light": return String(localized: "Light")
        case "dark": return String(localized: "Dark")
        case "en": return "English"
        case "zh-Hans": return "简体中文"
        case "cat": return Species.cat.label
        case "dog": return Species.dog.label
        default: return value
        }
    }

    private func openScreen(_ action: AgentAction) throws -> AgentActivity {
        let name = action.text("screen") ?? ""
        let pet = CurrentPet.resolve(pets, settings: settings)
        let unavailable = AgentRefusal(String(localized: "That screen has nothing to show yet."))
        func tab(_ tab: AppTab, _ segment: CareSegment? = nil) {
            router.sheet = nil
            router.selectedTab = tab
            router.popToRoot()
            if let segment { router.careSegment = segment }
        }
        let wanted = action.text("item") ?? ""
        let routes: [String: Route] = [
            "pet_profile": .petProfile, "weight": .weight, "body_condition": .bodyCondition, "symptom_check": .symptomCheck,
            "health_check": .assessmentRun, "records": .records, "vet_summary": .vetSummary(reason: ""), "health_log": .healthLog,
            "vaccine_plan": .vaccinePlan, "foods_to_avoid": .foodsToAvoid, "preparing": .preparing, "welcome_home": .welcomeHome,
            "memories": .memories, "senior_check_in": .seniorCheckIn, "comfort_care": .comfortCare, "saying_goodbye": .sayingGoodbye,
            "remembrance": .remembrance, "in_memory": .inMemory, "pet_loss_support": .petLossSupport, "quality_of_life": .qualityOfLifeTools,
            "settings": .settings, "ai_settings": .settingsAI, "ai_model": .settingsModel, "references": .settingsReferences,
            "notification_settings": .settingsNotifications, "data_and_privacy": .settingsData, "health_disclaimer": .healthDisclaimer,
            "licences": .licences
        ]
        let sheets: [String: SheetRoute] = [
            "pet_switcher": .petSwitcher, "add_provider": .editProvider(nil), "language": .language, "quick_log": .quickLog,
            "log_weight": .logWeight, "add_treatment": .addTreatment(nil), "add_snack": .addSnack(planItem: nil),
            "new_routine": .editRoutine(nil), "log_activity": .logActivity(nil), "log_note": .logNote,
            "add_memory": .addMemory(isLetter: false), "add_letter": .addMemory(isLetter: true), "day_entry": .dayEntry,
            "add_document": .addDocument, "add_pet": .addPet(preparing: false)
        ]
        switch name {
        case "today": tab(.today)
        case "health": tab(.health)
        case "journey": tab(.journey)
        case "care_medical": tab(.care, .medical)
        case "care_snacks": tab(.care, .snacks)
        case "care_routine": tab(.care, .routine)
        case "symptom_result":
            guard let check = pet?.symptomChecks?.max(by: { $0.date < $1.date }) else { throw unavailable }
            router.push(.symptomResult(check.id))
        case "health_check_result":
            guard let record = pet?.assessments?.max(by: { $0.date < $1.date }) else { throw unavailable }
            router.push(.assessmentResult(record.id))
        case "treatment", "log_dose":
            let candidates = (pet?.treatments ?? []).filter { $0.isActive }.sorted { $0.createdAt < $1.createdAt }
            guard let treatment = records.find(wanted, among: pet?.treatments ?? [], names: { [$0.name] }) ?? candidates.first else { throw unavailable }
            if name == "treatment" {
                router.push(.treatmentDetail(treatment.id))
            } else {
                router.present(.logDose(treatment: treatment.id, scheduled: treatment.nextDue(now: now)?.scheduledDate ?? now))
            }
        case "guide_juvenile": router.push(.stageGuide(.juvenile))
        case "guide_adult": router.push(.stageGuide(.adult))
        case "guide_senior": router.push(.stageGuide(.senior))
        case "finding_detail":
            guard let pet, let record = pet.assessments?.max(by: { $0.date < $1.date }),
                  let report = try? AssessmentReport.decoded(from: record.payload) else { throw unavailable }
            let words = FindingContext(pet: pet, settings: settings)
            let lowered = wanted.lowercased()
            let finding = report.findings.first { $0.id.rawValue.lowercased() == lowered || FindingText.copy($0, context: words).title.lowercased() == lowered }
                ?? report.findings.first { !lowered.isEmpty && FindingText.copy($0, context: words).title.lowercased().contains(lowered) }
            guard let finding else { throw AgentRefusal(String(localized: "Miago couldn’t tell which entry you mean."), link: .route(.assessmentResult(record.id))) }
            router.push(.findingDetail(assessment: record.id, finding: finding.id.rawValue))
        case "identify_breed":
            guard let pet else { throw unavailable }
            router.present(.identifyBreed(pet: pet.id))
        default:
            if let route = routes[name] {
                router.push(route)
            } else if let sheet = sheets[name] {
                router.present(sheet)
            } else {
                throw AgentRefusal(String(localized: "Miago couldn’t tell which screen you mean."))
            }
        }
        return .opened(String(localized: "Opened the screen"))
    }
}
