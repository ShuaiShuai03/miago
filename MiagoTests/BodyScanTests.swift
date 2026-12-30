import CoreVideo
import Foundation
import MiagoKit
import PetStudio
import SwiftData
import Testing
import UIKit
@testable import Miago

@MainActor
struct BodyScanTests {
    private static var kept: [ModelContainer] = []

    private final class SilentSource: BodyScanSource, @unchecked Sendable {
        var deliver: (@Sendable (BodyScanEvent) -> Void)?
        func start(_ deliver: @escaping @Sendable (BodyScanEvent) -> Void) { self.deliver = deliver }
        func stop() {}
    }

    private let scan = BodyScan(date: Date(timeIntervalSince1970: 1_798_500_000), backLength: 0.46, legLength: 0.13, bodyDepth: 0.23, eyeToNose: 0.07, frames: 40)

    private func seeded() throws -> (ModelContainer, Pet) {
        let schema = Schema(MiagoSchema.models)
        let container = try ModelContainer(for: schema, configurations: [ModelConfiguration("Scan-\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)])
        Self.kept.append(container)
        SampleData.seed("sample", into: container.mainContext)
        let pets = try container.mainContext.fetch(FetchDescriptor<Pet>(sortBy: [SortDescriptor(\.sortIndex)]))
        return (container, try #require(pets.first))
    }

    private func addFigure(to pet: Pet, in context: ModelContext, scan: BodyScan? = nil) throws -> PetFigure {
        let recipe = try JSONEncoder().encode(FigureRecipe(shape: .base(.cat), palette: .base(.cat), scan: scan))
        let figure = PetFigure(recipe: recipe, coat: Data([1, 2, 3]))
        context.insert(figure)
        figure.pet = pet
        try context.save()
        return figure
    }

    private func wait(_ controller: BodyScanController, until done: (BodyScanController.State) -> Bool) async throws {
        for _ in 0..<600 where !done(controller.state) { try await Task.sleep(for: .milliseconds(50)) }
    }

    @Test(arguments: [PetKind.cat, .dog])
    func aWalkAroundThePetGivesItsShape(kind: PetKind) async throws {
        let controller = BodyScanController(source: ScriptedBodySource(.granted, kind: kind, pace: .milliseconds(1)))
        await controller.begin()
        try await wait(controller) { if case .finished = $0 { true } else { false } }
        guard case .finished(let result) = controller.state else {
            Issue.record("\(controller.state)")
            return
        }
        #expect(result.isUsable)
        let base = PetShape.base(kind)
        #expect(base.fitted(to: result).legLength < 0.85)
    }

    @Test func theScanStartsOnceCameraAccessIsTurnedOnInSettings() async throws {
        let source = SilentSource()
        var isReady = false
        let controller = BodyScanController(source: source, isCameraReady: { isReady })
        await controller.begin()
        source.deliver?(.cameraDenied)
        try await wait(controller) { $0 == .cameraDenied }
        controller.returnToApp()
        #expect(controller.state == .cameraDenied)
        isReady = true
        controller.returnToApp()
        #expect(controller.state == .scanning(BodyScanStatus()))
        source.deliver?(.paused)
        try await wait(controller) { $0 == .paused }
        controller.returnToApp()
        #expect(controller.state == .paused)
    }

    @Test func refusedCameraAndUnsteadyPetAreExplained() async throws {
        let denied = BodyScanController(source: ScriptedBodySource(.denied, kind: .cat, pace: .milliseconds(1)))
        await denied.begin()
        try await wait(denied) { $0 == .cameraDenied }
        #expect(denied.state == .cameraDenied)
        let unsteady = BodyScanController(source: ScriptedBodySource(.unsteady, kind: .dog, pace: .milliseconds(1)))
        await unsteady.begin()
        try await wait(unsteady) { if case .failed = $0 { true } else { false } }
        #expect(unsteady.state == .failed(.unsteady))
    }

    @Test func pausesAndGoesOn() async throws {
        let source = SilentSource()
        let controller = BodyScanController(source: source)
        await controller.begin()
        source.deliver?(.paused)
        try await wait(controller) { $0 == .paused }
        #expect(controller.state == .paused)
        source.deliver?(.resumed)
        try await wait(controller) { $0 != .paused }
        #expect(controller.state == .scanning(BodyScanStatus()))
        let old = source.deliver
        controller.stop()
        old?(.stopped)
        try await Task.sleep(for: .milliseconds(80))
        #expect(controller.state == .scanning(BodyScanStatus()))
    }

    @Test func theScanChangesTheBodyAndCanBeTakenBack() throws {
        let (container, pet) = try seeded()
        let figure = try addFigure(to: pet, in: container.mainContext)
        let before = try #require(StageLook(figure))
        #expect(before.shape == before.painted)
        #expect(FigureStore.setScan(scan, for: pet, in: container.mainContext))
        let after = try #require(StageLook(pet.figure))
        #expect(after.id == before.id && after != before)
        #expect(after.shape != before.shape && after.painted == before.painted && after.coat == before.coat)
        #expect(FigureStore.setScan(nil, for: pet, in: container.mainContext))
        #expect(try #require(StageLook(pet.figure)).shape == before.shape)
    }

    @Test func withoutAFigureThereIsNothingToFit() throws {
        let (container, pet) = try seeded()
        #expect(!FigureStore.setScan(scan, for: pet, in: container.mainContext))
    }

    @Test func aNewPhotoKeepsTheMeasuredBody() async throws {
        let (container, pet) = try seeded()
        _ = try addFigure(to: pet, in: container.mainContext, scan: scan)
        let folder = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Tools/PetFigure/Fixtures/analysis")
        let studio = FigureStudio(reader: RecordedPhotoReader(directory: folder), pace: .zero)
        studio.make(from: try #require(UIImage(named: "SampleMochi")), for: pet)
        await studio.waitUntilFinished()
        guard case .ready(let draft) = studio.state else {
            Issue.record("\(studio.state)")
            return
        }
        #expect(draft.scan == scan)
        let look = StageLook(draft)
        #expect(look.shape != look.painted)
        studio.setScan(nil)
        guard case .ready(let plain) = studio.state else { return }
        #expect(StageLook(plain).shape == StageLook(plain).painted)
        let saved = try #require(await FigureStore.save(draft, for: pet, in: container.mainContext))
        #expect(FigureStore.recipe(of: saved)?.scan == scan)
    }

    @Test func theScanIsInTheBackup() throws {
        let (container, pet) = try seeded()
        _ = try addFigure(to: pet, in: container.mainContext, scan: scan)
        let archive = try DataExport.makeArchive(context: container.mainContext)
        FigureStore.remove(from: pet, in: container.mainContext)
        try DataExport.restore(archive, into: container.mainContext, mode: .merge)
        #expect(pet.figure.flatMap(FigureStore.recipe)?.scan == scan)
    }

    @Test func theSimulatorHasNoScanner() {
        #expect(!LidarBodySource.isSupported)
        #expect(!BodyScanController.isSupported)
    }

    @Test func depthRowsWithPaddingAreReadCorrectly() throws {
        var made: CVPixelBuffer?
        CVPixelBufferCreate(nil, 5, 3, kCVPixelFormatType_DepthFloat32, [kCVPixelBufferBytesPerRowAlignmentKey: 64] as CFDictionary, &made)
        let buffer = try #require(made)
        CVPixelBufferLockBaseAddress(buffer, [])
        let base = try #require(CVPixelBufferGetBaseAddress(buffer)), row = CVPixelBufferGetBytesPerRow(buffer)
        for y in 0..<3 { for x in 0..<5 { base.storeBytes(of: Float(y * 10 + x), toByteOffset: y * row + x * 4, as: Float.self) } }
        CVPixelBufferUnlockBaseAddress(buffer, [])
        let map = try #require(LidarBodySource.floats(buffer))
        #expect(map.width == 5 && map.height == 3)
        #expect(map.values == [0, 1, 2, 3, 4, 10, 11, 12, 13, 14, 20, 21, 22, 23, 24])
        #expect(LidarBodySource.bytes(buffer) == nil)
    }

    @Test func lengthsFollowTheRegion() {
        #expect(BodyScanText.length(0.46, locale: Locale(identifier: "zh_CN")).contains("46"))
        #expect(BodyScanText.length(0.46, locale: Locale(identifier: "en_US")).contains("18"))
    }
}
