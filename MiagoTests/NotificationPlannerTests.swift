import Foundation
import MiagoKit
import SwiftData
import Testing
@testable import Miago

@MainActor
@Suite struct NotificationPlannerTests {
    private func makeStore() throws -> (ModelContainer, AppSettings) {
        let schema = Schema(MiagoSchema.models)
        let configuration = ModelConfiguration("NotificationPlannerTests-\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let suite = "miago.tests.\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        return (container, AppSettings(defaults: defaults))
    }

    private var calendar: Calendar { .current }

    private func noon(_ offset: Int = 0) -> Date {
        let start = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_798_000_000))
        let day = calendar.date(byAdding: .day, value: offset, to: start) ?? start
        return calendar.date(bySettingHour: 12, minute: 0, second: 0, of: day) ?? day
    }

    private func pet(_ name: String, status: PetStatus = .active, in context: ModelContext) -> Pet {
        let pet = Pet(name: name, species: .dog, status: status)
        pet.birthDate = calendar.date(byAdding: .year, value: -4, to: noon())
        context.insert(pet)
        return pet
    }

    private func dailyMedicine(for pet: Pet, minute: Int, in context: ModelContext) -> Treatment {
        let treatment = Treatment(kind: .medicine, name: "Tablet", frequency: .daily, startDate: calendar.startOfDay(for: noon(-3)))
        treatment.minutesOfDay = [minute]
        treatment.pet = pet
        context.insert(treatment)
        return treatment
    }

    @Test func medicalDosesAreTimeSensitiveAndNameThePetAndTreatment() throws {
        let (container, settings) = try makeStore()
        let context = container.mainContext
        let rex = pet("Rex", in: context)
        _ = dailyMedicine(for: rex, minute: 18 * 60, in: context)
        let drafts = NotificationPlanner.drafts(pets: [rex], settings: settings, now: noon(), calendar: calendar)
        let doses = drafts.filter { $0.category == .medical && !$0.isFollowUp }
        #expect(!doses.isEmpty)
        #expect(doses.allSatisfy { $0.level == .timeSensitive })
        #expect(doses.allSatisfy { $0.title.contains("Rex") && $0.title.contains("Tablet") })
        #expect(doses.allSatisfy { $0.body.hasPrefix("Why:") })
        #expect(doses.allSatisfy { $0.fireDate > noon() })
    }

    @Test func turningOffTimeSensitiveKeepsMedicalAlertsButLowersTheirLevel() throws {
        let (container, settings) = try makeStore()
        let context = container.mainContext
        let rex = pet("Rex", in: context)
        _ = dailyMedicine(for: rex, minute: 18 * 60, in: context)
        settings.medicalTimeSensitive = false
        let drafts = NotificationPlanner.drafts(pets: [rex], settings: settings, now: noon(), calendar: calendar)
        let doses = drafts.filter { $0.category == .medical }
        #expect(!doses.isEmpty)
        #expect(doses.allSatisfy { $0.level == .active })
    }

    @Test func snackRemindersAreNeverTimeSensitive() throws {
        let (container, settings) = try makeStore()
        let context = container.mainContext
        let rex = pet("Rex", in: context)
        let plan = SnackPlanItem(title: "Evening treat", minuteOfDay: 19 * 60, approxKcal: 10)
        plan.pet = rex
        context.insert(plan)
        let drafts = NotificationPlanner.drafts(pets: [rex], settings: settings, now: noon(), calendar: calendar)
        let snacks = drafts.filter { $0.category == .snack }
        #expect(!snacks.isEmpty)
        #expect(snacks.allSatisfy { $0.level == .passive })
    }

    @Test func categoryTogglesRemoveOnlyThatCategory() throws {
        let (container, settings) = try makeStore()
        let context = container.mainContext
        let rex = pet("Rex", in: context)
        _ = dailyMedicine(for: rex, minute: 18 * 60, in: context)
        let routine = RoutineReminder(kind: .walk, frequency: .daily, minuteOfDay: 17 * 60)
        routine.pet = rex
        context.insert(routine)
        settings.routineNotifications = false
        let drafts = NotificationPlanner.drafts(pets: [rex], settings: settings, now: noon(), calendar: calendar)
        #expect(drafts.contains { $0.category == .medical })
        #expect(!drafts.contains { $0.category == .routine })
    }

    @Test func rememberedAndPreparingPetsGetNothingAndComfortCareKeepsMedicine() throws {
        let (container, settings) = try makeStore()
        let context = container.mainContext
        let remembered = pet("Old", status: .remembered, in: context)
        let preparing = pet("Soon", status: .preparing, in: context)
        let comfort = pet("Sunny", status: .comfortCare, in: context)
        for item in [remembered, preparing, comfort] {
            _ = dailyMedicine(for: item, minute: 18 * 60, in: context)
            let routine = RoutineReminder(kind: .walk, frequency: .daily, minuteOfDay: 17 * 60)
            routine.pet = item
            context.insert(routine)
        }
        let drafts = NotificationPlanner.drafts(pets: [remembered, preparing, comfort], settings: settings, now: noon(), calendar: calendar)
        #expect(!drafts.contains { $0.petID == remembered.id })
        #expect(!drafts.contains { $0.petID == preparing.id })
        #expect(drafts.contains { $0.petID == comfort.id && $0.category == .medical })
        #expect(!drafts.contains { $0.petID == comfort.id && $0.category == .routine })
    }

    @Test func totalNeverExceedsTheSystemLimitAcrossPets() throws {
        let (container, settings) = try makeStore()
        let context = container.mainContext
        var pets: [Pet] = []
        for index in 0..<6 {
            let item = pet("Pet\(index)", in: context)
            for minute in [8 * 60, 13 * 60, 18 * 60, 21 * 60] {
                _ = dailyMedicine(for: item, minute: minute, in: context)
            }
            pets.append(item)
        }
        let drafts = NotificationPlanner.drafts(pets: pets, settings: settings, now: noon(), calendar: calendar)
        #expect(drafts.count <= NotificationPlanner.pendingLimit)
        #expect(Set(drafts.map(\.id)).count == drafts.count)
        #expect(drafts == drafts.sorted { $0.fireDate < $1.fireDate || ($0.fireDate == $1.fireDate && false) } || zip(drafts, drafts.dropFirst()).allSatisfy { $0.fireDate <= $1.fireDate })
    }

    @Test func sayWhyOffUsesAGenericBody() throws {
        let (container, settings) = try makeStore()
        let context = container.mainContext
        let rex = pet("Rex", in: context)
        _ = dailyMedicine(for: rex, minute: 18 * 60, in: context)
        settings.notificationsSayWhy = false
        let drafts = NotificationPlanner.drafts(pets: [rex], settings: settings, now: noon(), calendar: calendar)
        #expect(!drafts.isEmpty)
        #expect(drafts.allSatisfy { !$0.body.hasPrefix("Why:") })
    }
}
