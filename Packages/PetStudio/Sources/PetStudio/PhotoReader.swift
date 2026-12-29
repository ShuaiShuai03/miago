import CoreGraphics
import CoreImage
import Foundation
import ImageIO
import UniformTypeIdentifiers
import Vision

public struct AnimalBox: Codable, Sendable, Equatable {
    public var kind: PetKind
    public var x: Double
    public var y: Double
    public var width: Double
    public var height: Double

    public init(kind: PetKind, x: Double, y: Double, width: Double, height: Double) {
        self.kind = kind
        self.x = x
        self.y = y
        self.width = width
        self.height = height
    }

    var area: Double { width * height }
}

public struct PetPhotoAnalysis: Codable, Sendable, Equatable {
    public var animals: [AnimalBox]
    public var joints: [String: JointPoint]
    public var mask: Data?

    public init(animals: [AnimalBox], joints: [PetJoint: JointPoint], mask: Data?) {
        self.animals = animals
        self.joints = Dictionary(uniqueKeysWithValues: joints.map { ($0.key.rawValue, $0.value) })
        self.mask = mask
    }

    var named: [PetJoint: JointPoint] {
        var result: [PetJoint: JointPoint] = [:]
        for (key, value) in joints { if let joint = PetJoint(rawValue: key) { result[joint] = value } }
        return result
    }
}

public enum PhotoReaderError: Error, Sendable, Equatable {
    case unavailable
}

public protocol PetPhotoReader: Sendable {
    func read(_ image: CGImage) async throws -> PetPhotoAnalysis
}

public struct VisionPhotoReader: PetPhotoReader {
    public init() {}

    @concurrent
    public func read(_ image: CGImage) async throws -> PetPhotoAnalysis {
        try Self.analyse(image)
    }

    static func analyse(_ image: CGImage) throws -> PetPhotoAnalysis {
        let handler = VNImageRequestHandler(cgImage: image)
        let recognise = VNRecognizeAnimalsRequest()
        let subject = VNGenerateForegroundInstanceMaskRequest()
        do {
            try handler.perform([recognise, subject])
        } catch {
            throw PhotoReaderError.unavailable
        }
        let animals = (recognise.results ?? []).compactMap { item -> AnimalBox? in
            guard let label = item.labels.first?.identifier else { return nil }
            let box = item.boundingBox
            return AnimalBox(kind: label == "Dog" ? .dog : .cat, x: box.minX, y: 1 - box.maxY, width: box.width, height: box.height)
        }
        let joints = try bestPose(image, near: animals.max { $0.area < $1.area })
        var mask: Data?
        if let result = subject.results?.first, !result.allInstances.isEmpty {
            let chosen = instances(result, joints: joints)
            if let buffer = try? result.generateScaledMaskForImage(forInstances: chosen, from: handler) {
                mask = encode(buffer)
            }
        }
        return PetPhotoAnalysis(animals: animals, joints: joints, mask: mask)
    }

    private static func bestPose(_ image: CGImage, near box: AnimalBox?) throws -> [PetJoint: JointPoint] {
        for padding in [0.0, 0.35, 0.7, 1.1] {
            let framed = padding == 0 ? image : pad(image, by: padding)
            guard let framed else { continue }
            let request = VNDetectAnimalBodyPoseRequest()
            do {
                try VNImageRequestHandler(cgImage: framed).perform([request])
            } catch {
                throw PhotoReaderError.unavailable
            }
            let poses = (request.results ?? []).compactMap { try? $0.recognizedPoints(.all) }.map { convert($0, padding: padding) }
            let ranked = poses.filter { ($0[.nose]?.confidence ?? 0) > 0.3 }.max { score($0, box) < score($1, box) }
            if let ranked { return ranked }
        }
        return [:]
    }

    private static func score(_ pose: [PetJoint: JointPoint], _ box: AnimalBox?) -> Float {
        let strong = pose.values.reduce(0) { $0 + $1.confidence }
        guard let box, let nose = pose[.nose] else { return strong }
        let inside = Double(nose.x) >= box.x && Double(nose.x) <= box.x + box.width && Double(nose.y) >= box.y && Double(nose.y) <= box.y + box.height
        return strong + (inside ? 20 : 0)
    }

    private static func pad(_ image: CGImage, by fraction: Double) -> CGImage? {
        let width = Int(Double(image.width) * (1 + fraction))
        let height = Int(Double(image.height) * (1 + fraction))
        guard let context = CGContext(data: nil, width: width, height: height, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return nil }
        context.setFillColor(CGColor(red: 1, green: 1, blue: 1, alpha: 1))
        context.fill(CGRect(x: 0, y: 0, width: width, height: height))
        context.draw(image, in: CGRect(x: (width - image.width) / 2, y: (height - image.height) / 2, width: image.width, height: image.height))
        return context.makeImage()
    }

    private static let names: [(VNAnimalBodyPoseObservation.JointName, PetJoint)] = [
        (.leftEye, .leftEye), (.rightEye, .rightEye), (.nose, .nose), (.neck, .neck),
        (.leftEarTop, .leftEarTop), (.leftEarMiddle, .leftEarMiddle), (.leftEarBottom, .leftEarBottom),
        (.rightEarTop, .rightEarTop), (.rightEarMiddle, .rightEarMiddle), (.rightEarBottom, .rightEarBottom),
        (.leftFrontElbow, .leftFrontElbow), (.leftFrontKnee, .leftFrontKnee), (.leftFrontPaw, .leftFrontPaw),
        (.rightFrontElbow, .rightFrontElbow), (.rightFrontKnee, .rightFrontKnee), (.rightFrontPaw, .rightFrontPaw),
        (.leftBackElbow, .leftBackElbow), (.leftBackKnee, .leftBackKnee), (.leftBackPaw, .leftBackPaw),
        (.rightBackElbow, .rightBackElbow), (.rightBackKnee, .rightBackKnee), (.rightBackPaw, .rightBackPaw),
        (.tailTop, .tailTop), (.tailMiddle, .tailMiddle), (.tailBottom, .tailBottom)
    ]

    private static func convert(_ points: [VNAnimalBodyPoseObservation.JointName: VNRecognizedPoint], padding: Double) -> [PetJoint: JointPoint] {
        var result: [PetJoint: JointPoint] = [:]
        for (name, joint) in names {
            guard let point = points[name] else { continue }
            let x = (point.location.x - 0.5) * (1 + padding) + 0.5
            let y = (0.5 - point.location.y) * (1 + padding) + 0.5
            guard x > -0.02, y > -0.02, x < 1.02, y < 1.02 else { continue }
            result[joint] = JointPoint(x: Float(x), y: Float(y), confidence: Float(point.confidence))
        }
        return result
    }

    private static func instances(_ result: VNInstanceMaskObservation, joints: [PetJoint: JointPoint]) -> IndexSet {
        guard result.allInstances.count > 1 else { return result.allInstances }
        let buffer = result.instanceMask
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return result.allInstances }
        let width = CVPixelBufferGetWidth(buffer), height = CVPixelBufferGetHeight(buffer), row = CVPixelBufferGetBytesPerRow(buffer)
        var votes: [Int: Float] = [:]
        for point in joints.values where point.confidence > 0.3 {
            let x = min(width - 1, max(0, Int(point.x * Float(width))))
            let y = min(height - 1, max(0, Int(point.y * Float(height))))
            let label = Int(base.load(fromByteOffset: y * row + x, as: UInt8.self))
            if label > 0 { votes[label, default: 0] += point.confidence }
        }
        guard let best = votes.max(by: { $0.value < $1.value })?.key, result.allInstances.contains(best) else { return result.allInstances }
        return IndexSet(integer: best)
    }

    private static func encode(_ buffer: CVPixelBuffer) -> Data? {
        let image = CIImage(cvPixelBuffer: buffer)
        let scale = min(1, 800 / max(image.extent.width, image.extent.height))
        let small = image.transformed(by: CGAffineTransform(scaleX: scale, y: scale))
        return CIContext().pngRepresentation(of: small, format: .L8, colorSpace: CGColorSpaceCreateDeviceGray())
    }
}

public enum PhotoFingerprint {
    public static let length = 144

    public static func make(_ image: CGImage) -> [UInt8]? {
        let side = 12
        var values = [UInt8](repeating: 0, count: side * side)
        let drawn = values.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue) else { return false }
            context.interpolationQuality = .medium
            context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
            return true
        }
        return drawn ? values : nil
    }

    static func distance(_ a: [UInt8], _ b: [UInt8]) -> Double {
        guard a.count == b.count, !a.isEmpty else { return .infinity }
        return zip(a, b).reduce(0.0) { $0 + abs(Double($1.0) - Double($1.1)) } / Double(a.count)
    }
}

public struct RecordedAnalysis: Codable, Sendable {
    public var name: String
    public var fingerprint: [UInt8]
    public var analysis: PetPhotoAnalysis

    public init(name: String, fingerprint: [UInt8], analysis: PetPhotoAnalysis) {
        self.name = name
        self.fingerprint = fingerprint
        self.analysis = analysis
    }
}

public struct RecordedPhotoReader: PetPhotoReader {
    let records: [RecordedAnalysis]

    public init(records: [RecordedAnalysis]) {
        self.records = records
    }

    public init(directory: URL) {
        let files = (try? FileManager.default.contentsOfDirectory(at: directory, includingPropertiesForKeys: nil)) ?? []
        records = files.filter { $0.pathExtension == "json" }.compactMap { url in
            (try? Data(contentsOf: url)).flatMap { try? JSONDecoder().decode(RecordedAnalysis.self, from: $0) }
        }
    }

    public func read(_ image: CGImage) async throws -> PetPhotoAnalysis {
        guard let mark = PhotoFingerprint.make(image),
              let best = records.min(by: { PhotoFingerprint.distance($0.fingerprint, mark) < PhotoFingerprint.distance($1.fingerprint, mark) }),
              PhotoFingerprint.distance(best.fingerprint, mark) < 5 else { throw PhotoReaderError.unavailable }
        return best.analysis
    }
}
