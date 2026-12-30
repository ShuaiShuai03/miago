import Foundation
import MiagoKit
import SwiftData
import Testing
@testable import Miago

@MainActor
struct UpgradeTests {
    private static var kept: [ModelContainer] = []

    private static let fixture = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Tools/UpgradeFixtures/store-1.0-5")

    private func copyStore() throws -> URL {
        let folder = FileManager.default.temporaryDirectory.appendingPathComponent("upgrade-\(UUID().uuidString)")
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        try FileManager.default.copyItem(at: Self.fixture.appendingPathComponent("Miago.store"), to: folder.appendingPathComponent("Miago.store"))
        try FileManager.default.copyItem(at: Self.fixture.appendingPathComponent("support"), to: folder.appendingPathComponent(".Miago_SUPPORT"))
        return folder.appendingPathComponent("Miago.store")
    }

    private func open(_ url: URL) throws -> ModelContainer {
        let schema = Schema(MiagoSchema.models)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration(schema: schema, url: url, cloudKitDatabase: .none)])
        Self.kept.append(container)
        return container
    }

    @Test func dataFromTheLastReleaseSurvives() throws {
        let url = try copyStore()
        let context = try open(url).mainContext
        let pets = try context.fetch(FetchDescriptor<Pet>(sortBy: [SortDescriptor(\.sortIndex)]))
        #expect(pets.map(\.name) == ["Mochi", "Biscuit", "Sunny"])
        #expect(pets.allSatisfy { ($0.photo?.count ?? 0) > 10_000 })
        #expect(pets.allSatisfy { $0.figure == nil })
        let mochi = try #require(pets.first)
        #expect(mochi.species == .cat)
        #expect(!mochi.sortedWeights.isEmpty)
        #expect(!mochi.activeTreatments.isEmpty)
        let memories = try context.fetch(FetchDescriptor<Memory>())
        #expect(memories.count == 6)
        #expect(memories.allSatisfy { !$0.caption.isEmpty && $0.pet != nil && ($0.photo?.count ?? 0) > 10_000 })
        #expect(memories.allSatisfy { $0.mood == nil && $0.promptID.isEmpty })
    }

    @Test func newRecordsLiveNextToOldOnesAndPersist() throws {
        let url = try copyStore()
        do {
            let context = try open(url).mainContext
            let mochi = try #require(try context.fetch(FetchDescriptor<Pet>()).first { $0.name == "Mochi" })
            JourneyActions.saveMemory(nil, for: mochi, caption: "今天特别开心", date: .now, photo: nil, isMilestone: false, isLetter: false, promptID: "madeYouSmile", in: context)
            let figure = PetFigure(recipe: Data([1]), coat: Data(repeating: 7, count: 300_000), photoMark: "mark")
            context.insert(figure)
            figure.pet = mochi
            try context.save()
        }
        let context = try open(url).mainContext
        let mochi = try #require(try context.fetch(FetchDescriptor<Pet>()).first { $0.name == "Mochi" })
        #expect(mochi.diaryPages.count == 4)
        #expect(mochi.diaryPages.first?.mood == .joyful)
        #expect(mochi.figure?.coat?.count == 300_000)
        #expect(try context.fetchCount(FetchDescriptor<Memory>()) == 7)
    }

    @Test func everyModelStaysReadyForCloudKit() {
        for entity in Schema(MiagoSchema.models).entities {
            #expect(entity.uniquenessConstraints.isEmpty, "\(entity.name) has a unique constraint")
            for attribute in entity.attributes {
                #expect(attribute.isOptional || attribute.defaultValue != nil, "\(entity.name).\(attribute.name) needs a default")
            }
            for relationship in entity.relationships {
                #expect(relationship.isOptional, "\(entity.name).\(relationship.name) must be optional")
                #expect(relationship.inverseName != nil, "\(entity.name).\(relationship.name) needs an inverse")
            }
        }
    }
}
