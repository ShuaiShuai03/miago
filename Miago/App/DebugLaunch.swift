#if DEBUG
import Foundation
import MiagoKit
import SwiftData

enum DebugLaunch {
    static func value(_ flag: String) -> String? {
        let arguments = ProcessInfo.processInfo.arguments
        guard let index = arguments.firstIndex(of: flag), arguments.indices.contains(index + 1) else { return nil }
        return arguments[index + 1]
    }

    static var keepsTodayAtLaunch: Bool {
        let arguments = ProcessInfo.processInfo.arguments
        return arguments.contains("-MiagoInMemory") && !arguments.contains("-MiagoLaunchDefault")
    }

    static func makeFigures(pets: [Pet], context: ModelContext) async {
        guard ProcessInfo.processInfo.arguments.contains("-MiagoFigure") else { return }
        for pet in pets where pet.figure == nil && pet.status != .remembered {
            guard let photo = PhotoCodec.image(from: pet.photo) else { continue }
            let studio = FigureStudio(pace: .zero)
            studio.make(from: photo, for: pet)
            await studio.waitUntilFinished()
            if case .ready(let draft) = studio.state { await FigureStore.save(draft, for: pet, in: context) }
        }
    }

    static func apply(router: AppRouter, settings: AppSettings, pets: [Pet]) {
        if let name = value("-MiagoPet"), let pet = pets.first(where: { $0.name == name }) {
            settings.selectedPetID = pet.id
        }
        if let tab = value("-MiagoTab").flatMap(AppTab.init(rawValue:)) {
            router.selectedTab = tab
        }
        if let segment = value("-MiagoCareSegment").flatMap(CareSegment.init(rawValue:)) {
            router.careSegment = segment
        }
        guard let target = value("-MiagoOpen") else { return }
        let pet = CurrentPet.resolve(pets, settings: settings)
        if target.hasPrefix("sheet:") {
            if let sheet = sheet(String(target.dropFirst(6)), pet: pet) {
                router.present(sheet)
            }
        } else if let route = route(target, pet: pet) {
            router.push(route)
        }
    }

    private static func route(_ name: String, pet: Pet?) -> Route? {
        if name.hasPrefix("stage:") {
            return JourneyStepKind(rawValue: String(name.dropFirst(6))).map(Route.stageGuide)
        }
        switch name {
        case "weight": return .weight
        case "bodyCondition": return .bodyCondition
        case "symptomCheck": return .symptomCheck
        case "symptomResult": return pet?.symptomChecks?.max(by: { $0.date < $1.date }).map { .symptomResult($0.id) }
        case "assessmentRun": return .assessmentRun
        case "assessmentResult": return pet?.assessments?.max(by: { $0.date < $1.date }).map { .assessmentResult($0.id) }
        case "records": return .records
        case "vetSummary": return .vetSummary(reason: "")
        case "healthLog": return .healthLog
        case "treatmentDetail": return firstDosedTreatment(pet).map { .treatmentDetail($0.id) }
        case "vaccinePlan": return .vaccinePlan
        case "foodsToAvoid": return .foodsToAvoid
        case "preparing": return .preparing
        case "welcomeHome": return .welcomeHome
        case "memories": return .memories
        case "seniorCheckIn": return .seniorCheckIn
        case "comfortCare": return .comfortCare
        case "sayingGoodbye": return .sayingGoodbye
        case "remembrance": return .remembrance
        case "petProfile": return .petProfile
        case "petFigure": return .petFigure
        case "inMemory": return .inMemory
        case "settings": return .settings
        case "settingsAI": return .settingsAI
        case "settingsModel": return .settingsModel
        case "askMiago": return .askMiago
        case "settingsReferences": return .settingsReferences
        case "settingsNotifications": return .settingsNotifications
        case "settingsData": return .settingsData
        case "healthDisclaimer": return .healthDisclaimer
        case "licences": return .licences
        case "qualityOfLifeTools": return .qualityOfLifeTools
        case "petLossSupport": return .petLossSupport
        default: return nil
        }
    }

    private static func sheet(_ name: String, pet: Pet?) -> SheetRoute? {
        switch name {
        case "petSwitcher": return .petSwitcher
        case "quickLog": return .quickLog
        case "logWeight": return .logWeight
        case "logDose": return firstDosedTreatment(pet).map { .logDose(treatment: $0.id, scheduled: .now) }
        case "addTreatment": return .addTreatment(nil)
        case "addSnack": return .addSnack(planItem: nil)
        case "reminderDetail": return pet?.routines?.sorted(by: { $0.kindRaw < $1.kindRaw }).first.map { .reminderDetail(routine: $0.id) }
        case "editRoutine": return pet?.routines?.sorted(by: { $0.kindRaw < $1.kindRaw }).first.map { .editRoutine($0.id) }
        case "newRoutine": return .editRoutine(nil)
        case "logActivity": return .logActivity(nil)
        case "logNote": return .logNote
        case "addMemory": return .addMemory(isLetter: false)
        case "addLetter": return .addMemory(isLetter: true)
        case "makeFigure": return .makeFigure
        case "dayEntry": return .dayEntry
        case "addDocument": return .addDocument
        case "language": return .language
        case "addProvider": return .editProvider(nil)
        case "editProvider": return .editProvider(ModelDebug.sampleProviderID)
        case "providerConsent": return .providerConsent(ModelDebug.sampleProviderID)
        case "addPet": return .addPet(preparing: false)
        case "addPetPreparing": return .addPet(preparing: true)
        case "identifyBreed": return pet.map { .identifyBreed(pet: $0.id) }
        default: return nil
        }
    }

    private static func firstDosedTreatment(_ pet: Pet?) -> Treatment? {
        pet?.activeTreatments
            .filter { $0.kind != .vaccine && $0.kind != .vetVisit }
            .sorted { $0.createdAt < $1.createdAt }
            .first
    }
}
#endif
