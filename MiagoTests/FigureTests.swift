import Foundation
import MiagoKit
import PetStudio
import SwiftData
import Testing
import UIKit
@testable import Miago

@MainActor
struct FigureTests {
    private static var kept: [ModelContainer] = []

    private static let analysis = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Tools/PetFigure/Fixtures/analysis")

    private struct FixedReader: PetPhotoReader {
        var result: PetPhotoAnalysis?
        func read(_ image: CGImage) async throws -> PetPhotoAnalysis {
            guard let result else { throw PhotoReaderError.unavailable }
            return result
        }
    }

    private struct SlowReader: PetPhotoReader {
        func read(_ image: CGImage) async throws -> PetPhotoAnalysis {
            try await Task.sleep(for: .seconds(5))
            throw PhotoReaderError.unavailable
        }
    }

    private func seeded() throws -> (ModelContainer, [Pet]) {
        let schema = Schema(MiagoSchema.models)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration("Figure-\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)])
        Self.kept.append(container)
        SampleData.seed("sample", into: container.mainContext)
        return (container, try container.mainContext.fetch(FetchDescriptor<Pet>(sortBy: [SortDescriptor(\.sortIndex)])))
    }

    private func photo(_ name: String) throws -> UIImage {
        try #require(UIImage(named: name))
    }

    private func draft(_ name: String, _ kind: PetKind) async throws -> FigureDraft {
        let studio = FigureStudio(reader: RecordedPhotoReader(directory: Self.analysis), pace: .zero)
        studio.make(from: try photo(name), kind: kind, hints: PetHints())
        #expect(studio.isWorking)
        await studio.waitUntilFinished()
        guard case .ready(let draft) = studio.state else {
            Issue.record("No figure for \(name): \(studio.state)")
            throw FigureProblem.failed
        }
        return draft
    }

    @Test(arguments: [("SampleMochi", PetKind.cat), ("SampleKoda", .dog)])
    func makesSavesAndShowsAFigure(name: String, kind: PetKind) async throws {
        let (container, pets) = try seeded()
        let pet = try #require(pets.first { ($0.species == .cat) == (kind == .cat) })
        let original = pet.photo
        #expect(StageLook(pet.figure) == nil)
        let draft = try await draft(name, kind)
        let saved = try #require(await FigureStore.save(draft, for: pet, in: container.mainContext))
        #expect(pet.figure?.id == saved.id)
        #expect(pet.photo == original)
        #expect(FigureStore.recipe(of: saved)?.shape.kind == kind)
        let look = try #require(StageLook(pet.figure))
        #expect(look.palette == draft.look.palette)
        let coat = try #require(saved.coat)
        #expect(CoatImage(data: coat) != nil)
        #expect(!saved.photoMark.isEmpty)
    }

    @Test func remakingReplacesTheOldFigureAndRemovingRestoresThePhoto() async throws {
        let (container, pets) = try seeded()
        let context = container.mainContext
        let mochi = try #require(pets.first)
        let first = try #require(await FigureStore.save(try await draft("SampleMochi", .cat), for: mochi, in: context))
        let firstID = first.id
        let second = try #require(await FigureStore.save(try await draft("SampleCat2", .cat), for: mochi, in: context))
        #expect(second.id != firstID)
        #expect(try context.fetchCount(FetchDescriptor<PetFigure>()) == 1)
        FigureStore.remove(from: mochi, in: context)
        #expect(mochi.figure == nil)
        #expect(mochi.photo != nil)
        #expect(try context.fetchCount(FetchDescriptor<PetFigure>()) == 0)
    }

    @Test func figureGoesWithItsPet() async throws {
        let (container, pets) = try seeded()
        let context = container.mainContext
        let mochi = try #require(pets.first)
        await FigureStore.save(try await draft("SampleMochi", .cat), for: mochi, in: context)
        context.delete(mochi)
        try context.save()
        #expect(try context.fetchCount(FetchDescriptor<PetFigure>()) == 0)
    }

    @Test func coatLengthCanBeAdjustedBeforeKeeping() async throws {
        let (container, pets) = try seeded()
        let studio = FigureStudio(reader: RecordedPhotoReader(directory: Self.analysis), pace: .zero)
        studio.make(from: try photo("SampleMochi"), kind: .cat, hints: PetHints())
        await studio.waitUntilFinished()
        studio.setFurLength(0.9)
        guard case .ready(let draft) = studio.state else { return #expect(Bool(false)) }
        let mochi = try #require(pets.first)
        let saved = try #require(await FigureStore.save(draft, for: mochi, in: container.mainContext))
        #expect(FigureStore.recipe(of: saved)?.shape.furLength == 0.9)
    }

    @Test func unsuitablePhotosAreExplained() async throws {
        let (_, pets) = try seeded()
        let mochi = try #require(pets.first)
        let box = AnimalBox(kind: .dog, x: 0.1, y: 0.1, width: 0.8, height: 0.8)
        let cases: [(PetPhotoAnalysis?, FigureProblem)] = [
            (nil, .readerUnavailable),
            (PetPhotoAnalysis(animals: [], joints: [:], mask: nil), .noPet),
            (PetPhotoAnalysis(animals: [box], joints: [:], mask: nil), .otherSpecies(.dog))
        ]
        for (analysis, expected) in cases {
            let studio = FigureStudio(reader: FixedReader(result: analysis), pace: .zero)
            studio.make(from: try photo("SampleMochi"), for: mochi)
            await studio.waitUntilFinished()
            #expect(studio.state == .failed(expected))
            #expect(mochi.figure == nil)
        }
        let all: [FigureProblem] = [.noPet, .otherSpecies(.cat), .otherSpecies(.dog), .severalPets, .faceHidden, .turnedAway, .tooSmall, .tooDark, .blurry, .colouredLight, .readerUnavailable, .failed]
        #expect(Set(all.map { FigureText.problemTitle($0, pet: mochi) }).count == all.count)
        #expect(all.allSatisfy { !FigureText.problemAdvice($0, pet: mochi).isEmpty })
    }

    @Test func cancellingStopsTheWork() async throws {
        let studio = FigureStudio(reader: SlowReader(), pace: .zero)
        studio.make(from: try photo("SampleMochi"), kind: .cat, hints: PetHints())
        try await Task.sleep(for: .milliseconds(120))
        studio.cancel()
        #expect(studio.state == .idle)
        try await Task.sleep(for: .milliseconds(200))
        #expect(studio.state == .idle)
    }

    @Test func aDamagedFigureFallsBackToThePhoto() throws {
        #expect(StageLook(PetFigure(recipe: Data([1, 2]), coat: Data([3]))) == nil)
        let recipe = try JSONEncoder().encode(FigureRecipe(shape: .base(.cat), palette: .base(.cat)))
        #expect(StageLook(PetFigure(recipe: recipe, coat: nil)) == nil)
    }

    @Test func breedOnlyFillsInWhatThePhotoCannotShow() {
        #expect(FigureHints.make(species: .dog, breedNames: ["Pembroke Welsh Corgi"]).legLength == 0.62)
        #expect(FigureHints.make(species: .dog, breedNames: ["Pug"]).muzzleLength == 0.42)
        #expect(FigureHints.make(species: .cat, breedNames: ["Scottish Fold"]).earStyle == .folded)
        #expect(FigureHints.make(species: .cat, breedNames: []) == PetHints())
        #expect(FigureHints.make(species: .dog, breedNames: ["Pug", "Beagle"]) == PetHints())
    }

    @Test func slowPhonesDrawLessFurInsteadOfStuttering() {
        var budget = FurBudget()
        budget.limit = 22
        budget.frame = 1.0 / 30
        #expect(budget.shells == 22)
        for _ in 0..<40 { budget.note(0.005) }
        #expect(budget.shells == 22)
        for _ in 0..<20 { budget.note(0.03) }
        #expect(budget.shells == 18)
        budget.limit = 26
        #expect(budget.shells == 18)
        budget.limit = 16
        #expect(budget.shells == 16)
        for _ in 0..<400 { budget.note(0.2) }
        #expect(budget.shells == FurBudget.fewest)
    }

    @Test func undoBringsBackAFigure() async throws {
        let (container, pets) = try seeded()
        let context = container.mainContext
        let mochi = try #require(pets.first)
        let coat = Data(repeating: 9, count: 5000)
        let figure = PetFigure(recipe: Data([1]), coat: coat)
        context.insert(figure)
        figure.pet = mochi
        try context.save()
        let archive = try DataExport.makeArchive(context: context)
        #expect(archive.petFigures.first?.coat == coat)
        FigureStore.remove(from: mochi, in: context)
        try DataExport.restore(archive, into: context, mode: .merge)
        #expect(mochi.figure?.coat == coat)
    }
}
