import Foundation
import MiagoKit
import SwiftData

enum JourneyActions {
    static func togglePreparing(_ id: String, for pet: Pet, in context: ModelContext) {
        pet.preparingDone = Checklist.toggled(id, in: pet.preparingDone)
        try? context.save()
    }

    static func toggleWelcome(_ id: String, for pet: Pet, in context: ModelContext) {
        pet.welcomeDone = Checklist.toggled(id, in: pet.welcomeDone)
        try? context.save()
    }

    static func markWelcome(_ id: String, for pet: Pet, in context: ModelContext) {
        guard !pet.welcomeDone.contains(id) else { return }
        pet.welcomeDone = pet.welcomeDone + [id]
        try? context.save()
    }

    static func finishWelcome(for pet: Pet, in context: ModelContext) {
        pet.welcomeFinished = true
        CareActions.saved(context)
    }

    static func convertToHome(_ pet: Pet, arrival: Date, in context: ModelContext, now: Date = .now, calendar: Calendar = .current) {
        pet.status = .active
        pet.homeDate = min(arrival, now)
        pet.welcomeFinished = false
        CareActions.addSuggestedRoutines(to: pet, in: context, now: now, calendar: calendar)
    }

    static func startComfortCare(for pet: Pet, in context: ModelContext) {
        guard pet.status == .active else { return }
        pet.status = .comfortCare
        CareActions.saved(context)
    }

    static func endComfortCare(for pet: Pet, in context: ModelContext) {
        guard pet.status == .comfortCare else { return }
        pet.status = .active
        CareActions.saved(context)
    }

    static func markPassedAway(_ pet: Pet, on date: Date = .now, in context: ModelContext) {
        guard pet.status != .remembered else { return }
        pet.statusBeforeRemembranceRaw = pet.statusRaw
        pet.status = .remembered
        pet.passedDate = date
        CareActions.saved(context)
    }

    @discardableResult
    static func saveDayEntry(
        for pet: Pet,
        rating: DayRating,
        goodTags: [String],
        hardTags: [String],
        note: String,
        in context: ModelContext,
        now: Date = .now,
        calendar: Calendar = .current
    ) -> DayEntry {
        let trimmed = note.trimmingCharacters(in: .whitespacesAndNewlines)
        if let existing = pet.dayEntry(on: now, calendar: calendar) {
            existing.rating = rating
            existing.goodTags = goodTags
            existing.hardTags = hardTags
            existing.note = trimmed
            CareActions.saved(context)
            return existing
        }
        let entry = DayEntry(date: now, rating: rating, goodTags: goodTags, hardTags: hardTags, note: trimmed)
        entry.pet = pet
        context.insert(entry)
        CareActions.saved(context)
        return entry
    }

    @discardableResult
    static func saveSeniorCheckIn(for pet: Pet, itemIDs: [String], in context: ModelContext, now: Date = .now, calendar: Calendar = .current) -> SeniorCheckIn {
        let ordered = SeniorCheckInItemID.allCases.map(\.rawValue).filter(itemIDs.contains)
        if let existing = (pet.seniorCheckIns ?? []).first(where: { calendar.isDate($0.date, inSameDayAs: now) }) {
            existing.itemIDs = ordered
            existing.date = now
            CareActions.saved(context)
            return existing
        }
        let checkIn = SeniorCheckIn(date: now, itemIDs: ordered)
        checkIn.pet = pet
        context.insert(checkIn)
        if (pet.routines ?? []).contains(where: { $0.kind == .seniorCheckIn }) {
            CareActions.logActivity(.seniorCheckIn, date: now, for: pet, in: context)
        } else {
            CareActions.saved(context)
        }
        return checkIn
    }

    @discardableResult
    static func saveMemory(
        _ existing: Memory?,
        for pet: Pet,
        caption: String,
        date: Date,
        photo: Data?,
        isMilestone: Bool,
        isLetter: Bool,
        promptID: String? = nil,
        in context: ModelContext
    ) -> Memory {
        let trimmed = caption.trimmingCharacters(in: .whitespacesAndNewlines)
        let mood = isLetter || trimmed.isEmpty ? nil : DiaryMoodReader.mood(of: trimmed)
        if let existing {
            existing.caption = trimmed
            existing.date = date
            existing.photo = photo
            existing.isMilestone = isMilestone
            existing.mood = mood
            try? context.save()
            return existing
        }
        let memory = Memory(date: date, caption: trimmed, photo: photo, isMilestone: isMilestone, isLetter: isLetter)
        memory.mood = mood
        memory.promptID = promptID ?? ""
        memory.pet = pet
        context.insert(memory)
        try? context.save()
        return memory
    }

    static func deleteMemory(_ memory: Memory, in context: ModelContext) {
        context.delete(memory)
        try? context.save()
    }
}

extension Pet {
    var sortedMemories: [Memory] {
        (memories ?? []).sorted { $0.date > $1.date }
    }

    var photoMemories: [Memory] {
        sortedMemories.filter { !$0.isLetter && $0.photo != nil }
    }

    var seniorCheckInSamples: [SeniorCheckInSample] {
        (seniorCheckIns ?? []).map { SeniorCheckInSample(date: $0.date, itemIDs: $0.itemIDs) }
    }

    func hasRoutine(_ kind: RoutineKind) -> Bool {
        (routines ?? []).contains { $0.kind == kind && $0.isEnabled }
    }

    func missingSuggestedRoutines(now: Date = .now, calendar: Calendar = .current) -> [RoutineSuggestion] {
        let existing = Set((routines ?? []).map(\.kindRaw))
        return ReminderEngine.suggestedRoutines(profile: profile, status: status, now: now, calendar: calendar)
            .filter { !existing.contains($0.kind.rawValue) }
    }
}

extension AppRouter {
    func replaceCurrentStack(with routes: [Route]) {
        currentPath = routes
    }
}

#if DEBUG
enum JourneyDebug {
    private static var applied = false

    static func applyIfNeeded(pets: [Pet], settings: AppSettings, context: ModelContext) {
        guard !applied, ProcessInfo.processInfo.arguments.contains("-MiagoJourneyPreparing") else { return }
        applied = true
        guard !pets.contains(where: { $0.status == .preparing }) else { return }
        let pet = Pet(name: "", species: .cat, status: .preparing)
        pet.sortIndex = (pets.map(\.sortIndex).max() ?? -1) + 1
        context.insert(pet)
        try? context.save()
        settings.selectedPetID = pet.id
    }
}
#endif
