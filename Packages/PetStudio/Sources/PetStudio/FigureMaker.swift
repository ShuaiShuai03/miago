import CoreGraphics
import Foundation
import ImageIO
import UniformTypeIdentifiers
import simd

public enum FigureProblem: Error, Sendable, Equatable {
    case noPet
    case otherSpecies(PetKind)
    case severalPets
    case faceHidden
    case turnedAway
    case tooSmall
    case tooDark
    case blurry
    case colouredLight
    case readerUnavailable
    case failed
}

public struct FigureRecipe: Codable, Sendable, Equatable {
    public var version: Int
    public var shape: PetShape
    public var palette: PetPalette
    public var scan: BodyScan?

    public init(version: Int = CoatPainter.version, shape: PetShape, palette: PetPalette, scan: BodyScan? = nil) {
        self.version = version
        self.shape = shape
        self.palette = palette
        self.scan = scan
    }

    public var fittedShape: PetShape { shape.fitted(to: scan) }
}

public enum FigureMaker {
    @concurrent
    public static func make(
        from image: CGImage,
        kind: PetKind,
        hints: PetHints = PetHints(),
        reader: any PetPhotoReader = VisionPhotoReader(),
        progress: (@Sendable (PetFitStep, Double) -> Void)? = nil
    ) async throws(FigureProblem) -> PetLook {
        progress?(.face, 0.02)
        let analysis: PetPhotoAnalysis
        do {
            analysis = try await reader.read(image)
        } catch {
            throw .readerUnavailable
        }
        if Task.isCancelled { throw .failed }
        let photo = try prepare(image, analysis: analysis, kind: kind)
        do {
            return try CoatPainter.paint(photo, hints: hints, progress: progress)
        } catch let error as PetFitError {
            switch error {
            case .faceHidden, .headUnclear: throw .faceHidden
            case .turnedAway: throw .turnedAway
            case .tooSmall: throw .tooSmall
            case .tooLittleCoat: throw .faceHidden
            }
        } catch {
            throw .failed
        }
    }

    static func prepare(_ image: CGImage, analysis: PetPhotoAnalysis, kind: PetKind) throws(FigureProblem) -> PetPhoto {
        let ranked = analysis.animals.sorted { $0.area > $1.area }
        let joints = analysis.named
        if let first = ranked.first {
            if ranked.dropFirst().contains(where: { $0.area > first.area * 0.35 }) { throw .severalPets }
            if first.kind != kind, !ranked.contains(where: { $0.kind == kind && $0.area > first.area * 0.6 }) { throw .otherSpecies(first.kind) }
        } else if joints.isEmpty {
            throw .noPet
        }
        guard (joints[.nose]?.confidence ?? 0) > 0.3 else { throw .faceHidden }
        var left = 1.0, top = 1.0, right = 0.0, bottom = 0.0
        if let box = ranked.first {
            left = box.x; top = box.y; right = box.x + box.width; bottom = box.y + box.height
        }
        for point in joints.values where point.confidence > 0.3 {
            left = min(left, Double(point.x)); right = max(right, Double(point.x))
            top = min(top, Double(point.y)); bottom = max(bottom, Double(point.y))
        }
        let marginX = (right - left) * 0.14, marginY = (bottom - top) * 0.14
        left = max(0, left - marginX); right = min(1, right + marginX)
        top = max(0, top - marginY); bottom = min(1, bottom + marginY)
        let crop = CGRect(x: (left * Double(image.width)).rounded(.down), y: (top * Double(image.height)).rounded(.down), width: ((right - left) * Double(image.width)).rounded(.up), height: ((bottom - top) * Double(image.height)).rounded(.up))
        guard crop.width > 40, crop.height > 40, let cropped = image.cropping(to: crop) else { throw .tooSmall }
        var mask: CGImage?
        if let data = analysis.mask, let source = CGImageSourceCreateWithData(data as CFData, nil), let full = CGImageSourceCreateImageAtIndex(source, 0, nil) {
            mask = full.cropping(to: CGRect(x: left * Double(full.width), y: top * Double(full.height), width: (right - left) * Double(full.width), height: (bottom - top) * Double(full.height)))
        }
        let moved = joints.mapValues { point in
            JointPoint(x: Float((Double(point.x) * Double(image.width) - crop.minX) / Double(cropped.width)), y: Float((Double(point.y) * Double(image.height) - crop.minY) / Double(cropped.height)), confidence: point.confidence)
        }
        guard let photo = PetPhoto(image: cropped, mask: mask, joints: moved, kind: kind) else { throw .failed }
        try check(photo)
        return photo
    }

    static func check(_ photo: PetPhoto) throws(FigureProblem) {
        guard let nose = photo.joint(.nose, minimum: 0.3) else { throw .faceHidden }
        let eyes = [PetJoint.leftEye, .rightEye].compactMap { photo.joint($0, minimum: 0.3) }
        guard !eyes.isEmpty else { throw .faceHidden }
        let reach = max(10, eyes.map { simd_length($0 - nose) }.max() ?? 10) * 2.4
        var total = 0, purple = 0
        var brightness: [Float] = []
        let step = max(1, max(photo.width, photo.height) / 200)
        for y in stride(from: 0, to: photo.height, by: step) {
            for x in stride(from: 0, to: photo.width, by: step) where photo.mask[y * photo.width + x] > 160 {
                let p = Vec2(Float(x) + 0.5, Float(y) + 0.5)
                let color = photo.color(p)
                total += 1
                brightness.append(luma(color))
                if color.z > color.y * 1.14, color.x > color.y * 1.05, chroma(color) > 0.16 { purple += 1 }
                if color.z > color.x * 1.7, chroma(color) > 0.3 { purple += 1 }
            }
        }
        guard total > 30 else { throw .noPet }
        if Double(purple) / Double(total) > 0.38 { throw .colouredLight }
        brightness.sort()
        if brightness[brightness.count * 97 / 100] < 0.17 { throw .tooDark }
        if sharpness(photo, around: nose, reach: reach) < 0.0045 { throw .blurry }
    }

    static func sharpness(_ photo: PetPhoto, around center: Vec2, reach: Float) -> Float {
        let count = 72
        let step = reach * 2 / Float(count)
        var sum: Float = 0
        var used: Float = 0
        var low: Float = 1, high: Float = 0
        for row in 1..<(count - 1) {
            for column in 1..<(count - 1) {
                let p = center + (Vec2(Float(column), Float(row)) / Float(count) - Vec2(repeating: 0.5)) * reach * 2
                guard photo.inside(p) else { continue }
                let middle = luma(photo.color(p))
                low = min(low, middle)
                high = max(high, middle)
                let around = luma(photo.color(p + Vec2(step, 0))) + luma(photo.color(p - Vec2(step, 0))) + luma(photo.color(p + Vec2(0, step))) + luma(photo.color(p - Vec2(0, step)))
                sum += abs(middle - around * 0.25)
                used += 1
            }
        }
        guard used > 60 else { return 1 }
        return sum / used / max(0.25, high - low)
    }
}

extension CoatImage {
    public func encoded(quality: Double = 0.86) -> Data? {
        let data = pixels.withUnsafeBytes { Data($0) }
        guard let provider = CGDataProvider(data: data as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB),
              let image = CGImage(width: side, height: side, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: side * 4, space: space, bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) else { return nil }
        let output = NSMutableData()
        guard let destination = CGImageDestinationCreateWithData(output, UTType.jpeg.identifier as CFString, 1, nil) else { return nil }
        CGImageDestinationAddImage(destination, image, [kCGImageDestinationLossyCompressionQuality: quality] as CFDictionary)
        return CGImageDestinationFinalize(destination) ? output as Data : nil
    }

    public init?(data: Data) {
        guard let source = CGImageSourceCreateWithData(data as CFData, nil), let image = CGImageSourceCreateImageAtIndex(source, 0, nil),
              image.width == image.height, image.width == CoatLayout.side, let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let side = image.width
        var pixels = [SIMD4<UInt8>](repeating: .zero, count: side * side)
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        guard drawn else { return nil }
        self.init(side: side, pixels: pixels)
    }
}
