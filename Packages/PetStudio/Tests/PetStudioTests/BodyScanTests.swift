import CoreGraphics
import CoreVideo
import Foundation
import ImageIO
import Testing
import simd
@testable import PetStudio

struct BodyScanTests {
    static func shape(_ kind: PetKind, body: Float = 1, leg: Float = 1, girth: Float = 1) -> PetShape {
        var shape = PetShape.base(kind)
        shape.bodyLength = body
        shape.legLength = leg
        shape.legThickness = mixf(1, 1 / max(0.6, leg), 0.4)
        shape.girth = girth
        return shape
    }

    private func walkAround(_ truth: PetShape, metresPerUnit: Float, moves: Bool = false, pose: PetPose = .stand, frames: Int = 110) -> BodyScanner {
        let body = SyntheticBody(shape: truth, metresPerUnit: metresPerUnit, pose: pose)
        var scanner = BodyScanner()
        for index in 0..<frames where !scanner.status.isComplete {
            let step = Float(index)
            let offset = moves ? SIMD3<Float>(sin(step) * 0.12, 0, cos(step * 1.7) * 0.12) : .zero
            scanner.add(body.frame(angle: 0.5 + step * 0.13, height: 0.45 + 0.25 * sin(step), offset: offset, seed: UInt64(index + 1)))
        }
        return scanner
    }

    @Test(arguments: [
        (PetKind.dog, Float(1.1), Float(0.62), Float(1.15), Float(0.17)),
        (.dog, 0.92, 1.18, 0.85, 0.24),
        (.cat, 1, 1, 1, 0.11),
        (.cat, 1.1, 0.9, 1.3, 0.12)
    ])
    func findsTheProportionsOfAPetThatMovesAbout(kind: PetKind, body: Float, leg: Float, girth: Float, unit: Float) throws {
        let scanner = walkAround(Self.shape(kind, body: body, leg: leg, girth: girth), metresPerUnit: unit, moves: true)
        #expect(scanner.status.isComplete)
        #expect(scanner.status.hint == .done)
        #expect(scanner.status.progress == 1)
        let scan = try scanner.result()
        var bare = PetShape.base(kind)
        bare.furLength = -0.15
        let found = bare.fitted(to: scan, style: .exact)
        #expect(abs(found.bodyLength / body - 1) < 0.12)
        #expect(abs(found.legLength / leg - 1) < 0.15)
        #expect(abs(found.girth / girth - 1) < 0.15)
    }

    @Test func aLowLongDogAndATallLeanDogComeOutDifferent() throws {
        let low = try walkAround(Self.shape(.dog, body: 1.15, leg: 0.6, girth: 1.2), metresPerUnit: 0.17).result()
        let tall = try walkAround(Self.shape(.dog, body: 0.95, leg: 1.2, girth: 0.8), metresPerUnit: 0.25).result()
        let photo = PetShape.base(.dog)
        let one = photo.fitted(to: low), other = photo.fitted(to: tall)
        #expect(one.legLength < other.legLength * 0.7)
        #expect(one.girth > other.girth * 1.2)
        #expect(one.earStyle == photo.earStyle && one.furLength == photo.furLength && one.headScale == photo.headScale)
    }

    @Test(arguments: [(PetKind.dog, Float(1.15), Float(0.6), Float(1.2), Float(0.17)), (.dog, 0.95, 1.2, 0.8, 0.25), (.cat, 1, 1, 1, 0.11)])
    func aSteadyPetIsAcceptedWhereverTheWalkStarts(kind: PetKind, body: Float, leg: Float, girth: Float, unit: Float) throws {
        let pet = SyntheticBody(shape: Self.shape(kind, body: body, leg: leg, girth: girth), metresPerUnit: unit)
        var bare = PetShape.base(kind)
        bare.furLength = -0.15
        for start in 0..<5 {
            var scanner = BodyScanner()
            for index in 0..<160 where !scanner.status.isComplete {
                let step = Float(index)
                scanner.add(pet.frame(angle: Float(start) * 1.3 + step * 0.13, height: 0.45 + 0.25 * sin(step), noise: 0.015, seed: UInt64(index + 1 + start * 500), width: 192))
            }
            let found = bare.fitted(to: try scanner.result(), style: .exact)
            #expect(abs(found.legLength / leg - 1) < 0.15)
            #expect(abs(found.girth / girth - 1) < 0.15)
        }
    }

    @Test func alwaysStaysWithinWhatTheBodyCanDraw() {
        let odd = [
            BodyScan(date: .now, backLength: 1.2, legLength: 0.05, bodyDepth: 0.9, eyeSpan: 0.03, frames: 30),
            BodyScan(date: .now, backLength: 0.12, legLength: 0.9, bodyDepth: 0.04, eyeSpan: 0.15, frames: 30),
            BodyScan(date: .now, backLength: 0.4, legLength: 0.2, bodyDepth: 0.15, frames: 30)
        ]
        for scan in odd {
            let shape = PetShape.base(.cat).fitted(to: scan)
            #expect((0.699...1.501).contains(shape.bodyLength))
            #expect(PetShape.legRange.contains(shape.legLength))
            #expect(PetShape.girthRange.contains(shape.girth))
        }
        let base = PetShape.base(.cat)
        #expect(base.fitted(to: nil) == base)
        #expect(base.fitted(to: BodyScan(date: .now, backLength: .nan, legLength: 0.2, bodyDepth: 0.1, frames: 3)) == base)
        #expect(base.fitted(to: BodyScan(date: .now, backLength: 0, legLength: 0, bodyDepth: 0, frames: 0)) == base)
    }

    @Test func fittingTwiceChangesNothingMore() throws {
        let scan = BodyScan(date: .now, backLength: 0.42, legLength: 0.13, bodyDepth: 0.2, eyeToNose: 0.07, frames: 40)
        let photo = PetShape.base(.dog)
        #expect(photo.fitted(to: scan) == photo.fitted(to: scan))
        let recipe = FigureRecipe(shape: photo, palette: .base(.dog), scan: scan)
        let restored = try JSONDecoder().decode(FigureRecipe.self, from: JSONEncoder().encode(recipe))
        #expect(restored.shape == photo)
        #expect(restored.fittedShape == recipe.fittedShape)
    }

    @Test func recipesFromTheFirstBuildStillOpen() throws {
        var object = try #require(JSONSerialization.jsonObject(with: JSONEncoder().encode(FigureRecipe(shape: .base(.cat), palette: .base(.cat)))) as? [String: Any])
        object["scan"] = nil
        let old = try JSONDecoder().decode(FigureRecipe.self, from: JSONSerialization.data(withJSONObject: object))
        #expect(old.scan == nil)
        #expect(old.fittedShape == .base(.cat))
    }

    @Test func saysWhatIsMissing() {
        var scanner = BodyScanner()
        let empty = BodyFrame(joints: [:], mask: nil, depth: .init(width: 4, height: 3, values: [Float](repeating: 1, count: 12)), confidence: nil, focal: SIMD2(0.8, 1.06), center: SIMD2(0.5, 0.5), cameraToWorld: matrix_identity_float4x4)
        #expect(scanner.add(empty).hint == .findPet)
        var dark = empty
        dark.brightness = 20
        #expect(scanner.add(dark).hint == .tooDark)
        let body = SyntheticBody(shape: .base(.dog), metresPerUnit: 0.2)
        #expect(scanner.add(body.frame(angle: 1.5, distance: 3.6)).hint == .moveCloser)
        var lying = BodyScanner()
        let down = SyntheticBody(shape: .base(.dog), metresPerUnit: 0.2, pose: .lie)
        for index in 0..<12 { lying.add(down.frame(angle: 1.2 + Float(index) * 0.1, seed: UInt64(index + 1))) }
        #expect(!lying.status.canFinish)
        #expect((lying.status.parts[.girth] ?? 0) == 0)
        #expect(throws: BodyScanProblem.notEnough) { try scanner.result() }
    }

    @Test func refusesAScanThatDisagreesWithItself() {
        var scanner = BodyScanner()
        let small = SyntheticBody(shape: .base(.dog), metresPerUnit: 0.1), large = SyntheticBody(shape: .base(.dog), metresPerUnit: 0.24)
        for index in 0..<60 where !scanner.status.canFinish {
            scanner.add((index % 2 == 0 ? small : large).frame(angle: 1.1 + Float(index) * 0.03, seed: UInt64(index + 1)))
        }
        #expect(scanner.status.canFinish)
        #expect(throws: BodyScanProblem.unsteady) { try scanner.result() }
    }

    @Test func theCoatStaysOnTheSamePartOfTheBody() {
        let photo = PetShape.base(.dog)
        let fitted = Self.shape(.dog, body: 1.2, leg: 0.6, girth: 1.2)
        let plain = MeshBuilder.build(shape: photo, pose: .stand, cell: 0.12)
        let moved = MeshBuilder.build(shape: fitted, paintedOn: photo, pose: .stand, cell: 0.12)
        #expect(moved.coat.bodyLow == plain.coat.bodyLow && moved.coat.bodyHigh == plain.coat.bodyHigh)
        for bone in [Bone.handLeft, .footRight, .spine, .chest, .head] {
            func middle(_ build: PetBuild) -> Vec3 {
                let own = build.mesh.vertices.filter { Int($0.bones[0]) == bone.rawValue }.map(\.canonical)
                return own.reduce(.zero, +) / Float(max(1, own.count))
            }
            #expect(simd_length(middle(plain) - middle(moved)) < 0.12, "\(bone)")
        }
        #expect(moved.mesh.height < plain.mesh.height)
    }

    @Test(arguments: SensorTurn.allCases)
    func sensorTurnsUndoThemselves(turn: SensorTurn) {
        let p = SIMD2<Float>(0.2, 0.7)
        #expect(simd_length(turn.upright(turn.sensor(p)) - p) < 1e-6)
    }

    @Test func gravityGivesTheTurn() {
        #expect(SensorTurn(up: SIMD3(0, 1, 0.2)) == .none)
        #expect(SensorTurn(up: SIMD3(0.1, -1, 0)) == .half)
        #expect(SensorTurn(up: SIMD3(-1, 0.2, 0)) == .right)
        #expect(SensorTurn(up: SIMD3(1, 0.2, 0)) == .left)
    }

    #if os(macOS)
    @Test(arguments: SensorTurn.allCases)
    func readsTheSameJointsHoweverThePhoneIsHeld(turn: SensorTurn) throws {
        let url = URL(fileURLWithPath: #filePath).deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent().deletingLastPathComponent()
            .appendingPathComponent("Tools/PetFigure/Fixtures/photos/labrador-yellow.jpg")
        let source = try #require(CGImageSourceCreateWithURL(url as CFURL, nil))
        let upright = try #require(CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceThumbnailMaxPixelSize: 900] as CFDictionary))
        let plain = try BodyFrameReader.read(buffer(upright, turn: .none), turn: .none)
        let turned = try BodyFrameReader.read(buffer(upright, turn: turn), turn: turn)
        let nose = try #require(plain.joints[.nose]), found = try #require(turned.joints[.nose])
        let back = turn.upright(SIMD2(found.x, found.y))
        #expect(simd_length(back - SIMD2(nose.x, nose.y)) < 0.03)
        let mask = try #require(turned.mask)
        #expect((mask.at(SIMD2(found.x, found.y)) ?? 0) > 127)
        #expect((mask.at(turn.sensor(SIMD2(0.02, 0.02))) ?? 255) < 127)
    }

    private func buffer(_ image: CGImage, turn: SensorTurn) throws -> CVPixelBuffer {
        let swaps = turn == .left || turn == .right
        let width = swaps ? image.height : image.width, height = swaps ? image.width : image.height
        var made: CVPixelBuffer?
        CVPixelBufferCreate(nil, width, height, kCVPixelFormatType_32BGRA, [kCVPixelBufferCGBitmapContextCompatibilityKey: true] as CFDictionary, &made)
        let result = try #require(made)
        CVPixelBufferLockBaseAddress(result, [])
        defer { CVPixelBufferUnlockBaseAddress(result, []) }
        var source = [SIMD4<UInt8>](repeating: .zero, count: image.width * image.height)
        source.withUnsafeMutableBytes { bytes in
            let context = CGContext(data: bytes.baseAddress, width: image.width, height: image.height, bitsPerComponent: 8, bytesPerRow: image.width * 4, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue)
            context?.draw(image, in: CGRect(x: 0, y: 0, width: image.width, height: image.height))
        }
        let base = try #require(CVPixelBufferGetBaseAddress(result)), row = CVPixelBufferGetBytesPerRow(result)
        for y in 0..<height {
            for x in 0..<width {
                let p = turn.upright(SIMD2((Float(x) + 0.5) / Float(width), (Float(y) + 0.5) / Float(height)))
                let column = min(image.width - 1, Int(p.x * Float(image.width))), line = min(image.height - 1, Int(p.y * Float(image.height)))
                base.storeBytes(of: source[line * image.width + column], toByteOffset: y * row + x * 4, as: SIMD4<UInt8>.self)
            }
        }
        return result
    }
    #endif
}
