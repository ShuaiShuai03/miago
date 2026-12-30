import CoreGraphics
import Foundation
import ImageIO
import Testing
import simd
@testable import PetStudio

private enum Fixture {
    static let root = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
        .deletingLastPathComponent().deletingLastPathComponent()
    static let folder = root.appendingPathComponent("Tools/PetFigure/Fixtures")
    static let reader = RecordedPhotoReader(directory: folder.appendingPathComponent("analysis"))

    static func image(_ name: String) throws -> CGImage {
        let url = name.hasPrefix("Sample")
            ? root.appendingPathComponent("Miago/Resources/Assets.xcassets/\(name).imageset/\(name).jpg")
            : folder.appendingPathComponent("photos/\(name).jpg")
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        return try #require(CGImageSourceCreateThumbnailAtIndex(source, 0, [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1600
        ] as CFDictionary))
    }

    static func look(_ name: String, _ kind: PetKind) async throws -> PetLook {
        try await FigureMaker.make(from: image(name), kind: kind, reader: reader)
    }

    static func average(_ look: PetLook, _ tile: CoatTile) -> Vec3 {
        var sum = Vec3.zero
        var count: Float = 0
        for y in stride(from: tile.y + tile.height / 4, to: tile.y + tile.height * 3 / 4, by: 6) {
            for x in stride(from: tile.x + tile.width / 4, to: tile.x + tile.width * 3 / 4, by: 6) {
                let c = look.coat.pixels[y * look.coat.side + x]
                sum += Vec3(Float(c.x), Float(c.y), Float(c.z)) / 255
                count += 1
            }
        }
        return sum / count
    }
}

private struct FixedReader: PetPhotoReader {
    var analysis: PetPhotoAnalysis?
    func read(_ image: CGImage) async throws -> PetPhotoAnalysis {
        guard let analysis else { throw PhotoReaderError.unavailable }
        return analysis
    }
}

private func problem(_ image: CGImage, _ kind: PetKind, _ analysis: PetPhotoAnalysis?) async -> FigureProblem? {
    do {
        _ = try await FigureMaker.make(from: image, kind: kind, reader: FixedReader(analysis: analysis))
        return nil
    } catch { return error }
}

private func filled(_ red: Double, _ green: Double, _ blue: Double) -> CGImage {
    let context = CGContext(data: nil, width: 600, height: 600, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue)!
    context.setFillColor(CGColor(red: red, green: green, blue: blue, alpha: 1))
    context.fill(CGRect(x: 0, y: 0, width: 600, height: 600))
    return context.makeImage()!
}

private func face(leftEye: (Float, Float) = (0.58, 0.45), rightEye: (Float, Float) = (0.42, 0.45), nose: (Float, Float) = (0.5, 0.55)) -> [PetJoint: JointPoint] {
    [
        .leftEye: JointPoint(x: leftEye.0, y: leftEye.1, confidence: 0.9),
        .rightEye: JointPoint(x: rightEye.0, y: rightEye.1, confidence: 0.9),
        .nose: JointPoint(x: nose.0, y: nose.1, confidence: 0.9)
    ]
}

private let wholeFrame = AnimalBox(kind: .cat, x: 0.1, y: 0.1, width: 0.8, height: 0.8)

struct FigureMakerTests {
    @Test(arguments: [("SampleMochi", PetKind.cat), ("SampleCat2", .cat), ("SampleKoda", .dog), ("SampleCorgi", .dog)])
    func makesAFigureFromAPhoto(name: String, kind: PetKind) async throws {
        let look = try await Fixture.look(name, kind)
        #expect(look.shape.kind == kind)
        #expect(look.seenShare > 0.2)
        #expect(look.coat.side == CoatLayout.side)
    }

    @Test func keepsTheCoatAndEyesOfThePhoto() async throws {
        let corgi = try await Fixture.look("SampleCorgi", .dog)
        let flank = Fixture.average(corgi, CoatLayout.headLeft)
        #expect(flank.x > flank.z * 1.4)
        let mochi = try await Fixture.look("SampleMochi", .cat)
        #expect(mochi.palette.irisInner.z > mochi.palette.irisInner.x * 1.5)
        let tabby = try await Fixture.look("SampleCat2", .cat)
        #expect(tabby.palette.irisInner.x > tabby.palette.irisInner.z * 2)
    }

    @Test(arguments: [("labrador-black", "labrador-yellow", PetKind.dog), ("persian-black", "persian-orange", .cat)])
    func petsOfOneBreedLookDifferent(first: String, second: String, kind: PetKind) async throws {
        let one = try await Fixture.look(first, kind)
        let other = try await Fixture.look(second, kind)
        for tile in [CoatLayout.headFront, CoatLayout.headLeft, CoatLayout.bodyLeft] {
            #expect(simd_length(Fixture.average(one, tile) - Fixture.average(other, tile)) > 0.25)
        }
        #expect(one.shape != other.shape)
    }

    @Test func readsEarShape() async throws {
        #expect(try await Fixture.look("SampleKoda", .dog).shape.earStyle == .erect)
        #expect(try await Fixture.look("labrador-yellow", .dog).shape.earStyle == .dropped)
    }

    @Test func samePhotoGivesTheSameFigure() async throws {
        let first = try await Fixture.look("SampleKoda", .dog)
        let second = try await Fixture.look("SampleKoda", .dog)
        #expect(first.shape == second.shape)
        #expect(first.palette == second.palette)
        #expect(first.coat.pixels == second.coat.pixels)
    }

    @Test func reportsProgressInOrder() async throws {
        final class Steps: @unchecked Sendable {
            let lock = NSLock()
            var values: [Double] = []
        }
        let steps = Steps()
        _ = try await FigureMaker.make(from: Fixture.image("SampleKoda"), kind: .dog, reader: Fixture.reader) { _, value in
            steps.lock.withLock { steps.values.append(value) }
        }
        #expect(steps.values.count >= 5)
        #expect(steps.values == steps.values.sorted())
    }

    @Test func hintsShapeWhatThePhotoCannotShow() async throws {
        let plain = try await Fixture.look("SampleMochi", .cat)
        let fluffy = try await FigureMaker.make(from: Fixture.image("SampleMochi"), kind: .cat, hints: PetHints(legLength: 0.7, furLength: 0.9), reader: Fixture.reader)
        #expect(fluffy.shape.furLength > plain.shape.furLength)
        #expect(fluffy.shape.legLength < plain.shape.legLength)
    }
}

struct FigureProblemTests {
    private let grey = filled(0.5, 0.5, 0.5)

    @Test func explainsWhatIsWrongWithThePhoto() async throws {
        #expect(await problem(grey, .cat, nil) == .readerUnavailable)
        #expect(await problem(grey, .cat, PetPhotoAnalysis(animals: [], joints: [:], mask: nil)) == .noPet)
        #expect(await problem(grey, .cat, PetPhotoAnalysis(animals: [wholeFrame], joints: [:], mask: nil)) == .faceHidden)
        #expect(await problem(grey, .dog, PetPhotoAnalysis(animals: [wholeFrame], joints: face(), mask: nil)) == .otherSpecies(.cat))
        let second = AnimalBox(kind: .cat, x: 0.5, y: 0.1, width: 0.5, height: 0.8)
        #expect(await problem(grey, .cat, PetPhotoAnalysis(animals: [wholeFrame, second], joints: face(), mask: nil)) == .severalPets)
    }

    @Test func refusesBadLightAndBlur() async throws {
        let analysis = PetPhotoAnalysis(animals: [wholeFrame], joints: face(), mask: nil)
        #expect(await problem(filled(0.05, 0.05, 0.05), .cat, analysis) == .tooDark)
        #expect(await problem(filled(0.8, 0.35, 0.85), .cat, analysis) == .colouredLight)
        #expect(await problem(grey, .cat, analysis) == .blurry)
    }

    @Test func refusesATinyFace() async throws {
        let image = try Fixture.image("SampleKoda")
        let joints = face(leftEye: (0.503, 0.5), rightEye: (0.497, 0.5), nose: (0.5, 0.504))
        #expect(await problem(image, .cat, PetPhotoAnalysis(animals: [wholeFrame], joints: joints, mask: nil)) == .tooSmall)
    }
}

struct FigureDataTests {
    @Test func recipeAndCoatSurviveStorage() async throws {
        let look = try await Fixture.look("SampleCorgi", .dog)
        let recipe = FigureRecipe(shape: look.shape, palette: look.palette)
        #expect(try JSONDecoder().decode(FigureRecipe.self, from: JSONEncoder().encode(recipe)) == recipe)
        let data = try #require(look.coat.encoded())
        #expect(data.count < 3_000_000)
        let back = try #require(CoatImage(data: data))
        #expect(back.side == look.coat.side)
        #expect(CoatImage(data: Data([1, 2, 3])) == nil)
    }
}

struct MeshTests {
    @Test(arguments: PetKind.allCases, PetPose.allCases)
    func everyPoseIsAClosedBodyOnTheGround(kind: PetKind, pose: PetPose) {
        let build = MeshBuilder.build(shape: .base(kind), pose: pose)
        #expect(build.mesh.vertices.count > 5000)
        #expect(build.mesh.vertices.count < 40_000)
        let lowest = build.mesh.vertices.map(\.position.y).min() ?? -1
        #expect(lowest > -0.12 && lowest < 0.15)
        #expect(build.mesh.vertices.allSatisfy { $0.position.x.isFinite && $0.normal.x.isFinite && $0.canonical.x.isFinite })
        #expect(build.mesh.vertices.allSatisfy { abs($0.weights.sum() - 1) < 0.01 })
        #expect(build.mesh.indices.allSatisfy { Int($0) < build.mesh.vertices.count })
    }
}

struct AnimatorTests {
    private func run(_ animator: inout PetAnimator, seconds: Float) -> [PetMotion] {
        (0..<Int(seconds * 60)).map { _ in animator.advance(by: 1 / 60) }
    }

    @Test func breathesBlinksAndMovesEarsAndTail() {
        var animator = PetAnimator(kind: .cat, pose: .sit, phase: .day)
        let motions = run(&animator, seconds: 14)
        let breath = motions.map { $0.scales[Bone.chest.rawValue].x }
        #expect((breath.max() ?? 0) - (breath.min() ?? 0) > 0.015)
        #expect(motions.contains { $0.eyeOpenness < 0.1 })
        #expect(motions.contains { $0.eyeOpenness > 0.9 })
        #expect(Set(motions.map { Int($0[.earLeft].angle * 200) }).count > 5)
        #expect(Set(motions.map { Int($0[.tail3].angle * 200) }).count > 5)
    }

    @Test func sleepsAtNightWithClosedEyesAndStirsWhenTouched() {
        #expect(DayPhase(hour: 2).pose == .sleep)
        #expect(DayPhase(hour: 8).pose == .sit)
        #expect(DayPhase(hour: 20).pose == .lie)
        var animator = PetAnimator(kind: .dog, pose: .sleep, phase: .night)
        #expect(run(&animator, seconds: 5).allSatisfy { $0.eyeOpenness < 0.1 })
        animator.touch(.tail, side: 1)
        #expect(run(&animator, seconds: 1.5).contains { $0.eyeOpenness > 0.2 })
    }

    @Test func reactionsDifferByMood() {
        func pose(_ reaction: PetReaction) -> PetMotion {
            var animator = PetAnimator(kind: .dog, pose: .sit, phase: .day)
            _ = run(&animator, seconds: 0.5)
            animator.react(reaction)
            return run(&animator, seconds: 1.4).last ?? PetMotion()
        }
        let heads = PetReaction.allCases.map { pose($0).rotations[Bone.head.rawValue].vector }
        for (index, head) in heads.enumerated() {
            for other in heads.dropFirst(index + 1) { #expect(simd_length(head - other) > 0.01) }
        }
        var joyful = PetAnimator(kind: .dog, pose: .sit, phase: .day)
        joyful.react(.joyful)
        #expect(run(&joyful, seconds: 0.4).contains { $0.offset.y > 0.05 })
        #expect(run(&joyful, seconds: 6).last?.offset.y ?? 1 < 0.01)
        #expect(joyful.reaction == nil)
    }

    @Test func reduceMotionKeepsStillAndOnlyBreathes() {
        var animator = PetAnimator(kind: .cat, pose: .sit, phase: .day, reduceMotion: true)
        animator.react(.joyful)
        let motions = run(&animator, seconds: 6)
        #expect(motions.allSatisfy { $0.offset == .zero })
        #expect(motions.allSatisfy { abs($0[.head].angle) < 1e-4 && abs($0[.tail2].angle) < 1e-4 })
    }
}

struct RendererTests {
    @Test func drawsThePetWithTransparentSurroundings() async throws {
        let renderer = try PetRenderer()
        let look = try await Fixture.look("SampleKoda", .dog)
        let build = MeshBuilder.build(shape: look.shape, pose: .sit)
        renderer.load(build, coat: look.coat, palette: look.palette)
        var animator = PetAnimator(kind: .dog, pose: .sit, phase: .day)
        let image = try #require(renderer.snapshot(width: 200, height: 200, motion: animator.advance(by: 0.02), camera: PetCamera(), lighting: PetLighting(.day)))
        let data = try #require(image.dataProvider?.data as Data?)
        #expect(data[3] == 0)
        let opaque = stride(from: 3, to: data.count, by: 4).filter { data[$0] > 250 }.count
        #expect(opaque > 3000)
        #expect(opaque < 30_000)
    }
}
