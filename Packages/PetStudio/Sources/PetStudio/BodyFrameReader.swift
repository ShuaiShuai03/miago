import CoreVideo
import Foundation
import ImageIO
import Vision
import simd

public enum SensorTurn: Sendable, Equatable, CaseIterable {
    case none
    case half
    case right
    case left

    public init(up: Vec3) {
        if abs(up.y) >= abs(up.x) {
            self = up.y >= 0 ? .none : .half
        } else {
            self = up.x < 0 ? .right : .left
        }
    }

    public var orientation: CGImagePropertyOrientation {
        switch self {
        case .none: .up
        case .half: .down
        case .right: .right
        case .left: .left
        }
    }

    func sensor(_ p: Vec2) -> Vec2 {
        switch self {
        case .none: p
        case .half: Vec2(1 - p.x, 1 - p.y)
        case .right: Vec2(p.y, 1 - p.x)
        case .left: Vec2(1 - p.y, p.x)
        }
    }

    func upright(_ p: Vec2) -> Vec2 {
        switch self {
        case .none: p
        case .half: Vec2(1 - p.x, 1 - p.y)
        case .right: Vec2(1 - p.y, p.x)
        case .left: Vec2(p.y, 1 - p.x)
        }
    }
}

public struct BodySighting: Sendable {
    public var joints: [PetJoint: JointPoint]
    public var mask: BodyFrame.Map<UInt8>?

    public init(joints: [PetJoint: JointPoint], mask: BodyFrame.Map<UInt8>?) {
        self.joints = joints
        self.mask = mask
    }
}

public enum BodyFrameReader {
    public static func read(_ image: CVPixelBuffer, turn: SensorTurn) throws -> BodySighting {
        let handler = VNImageRequestHandler(cvPixelBuffer: image, orientation: turn.orientation)
        let pose = VNDetectAnimalBodyPoseRequest()
        do {
            try handler.perform([pose])
        } catch {
            throw PhotoReaderError.unavailable
        }
        let poses = (pose.results ?? []).compactMap { try? $0.recognizedPoints(.all) }.map { VisionPhotoReader.convert($0, padding: 0) }
        guard let best = poses.max(by: { strength($0) < strength($1) }) else { return BodySighting(joints: [:], mask: nil) }
        let subject = VNGenerateForegroundInstanceMaskRequest()
        var mask: BodyFrame.Map<UInt8>?
        if (try? handler.perform([subject])) != nil, let result = subject.results?.first, !result.allInstances.isEmpty {
            let chosen = VisionPhotoReader.instances(result, joints: best)
            if let buffer = try? result.generateScaledMaskForImage(forInstances: chosen, from: handler) { mask = sensorMask(buffer, turn: turn) }
        }
        let joints = best.mapValues { point in
            let p = turn.sensor(Vec2(point.x, point.y))
            return JointPoint(x: p.x, y: p.y, confidence: point.confidence)
        }
        return BodySighting(joints: joints, mask: mask)
    }

    private static func strength(_ pose: [PetJoint: JointPoint]) -> Float {
        pose.values.reduce(0) { $0 + $1.confidence }
    }

    static func sensorMask(_ buffer: CVPixelBuffer, turn: SensorTurn, longest: Int = 384) -> BodyFrame.Map<UInt8>? {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_OneComponent32Float, let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }
        let sourceWidth = CVPixelBufferGetWidth(buffer), sourceHeight = CVPixelBufferGetHeight(buffer), row = CVPixelBufferGetBytesPerRow(buffer)
        let swaps = turn == .left || turn == .right
        let fullWidth = swaps ? sourceHeight : sourceWidth, fullHeight = swaps ? sourceWidth : sourceHeight
        let scale = min(1, Float(longest) / Float(max(fullWidth, fullHeight)))
        let width = max(1, Int(Float(fullWidth) * scale)), height = max(1, Int(Float(fullHeight) * scale))
        var values = [UInt8](repeating: 0, count: width * height)
        for y in 0..<height {
            for x in 0..<width {
                let p = turn.upright(Vec2((Float(x) + 0.5) / Float(width), (Float(y) + 0.5) / Float(height)))
                let column = min(sourceWidth - 1, max(0, Int(p.x * Float(sourceWidth))))
                let line = min(sourceHeight - 1, max(0, Int(p.y * Float(sourceHeight))))
                values[y * width + x] = UInt8(clamp01(base.load(fromByteOffset: line * row + column * 4, as: Float.self)) * 255)
            }
        }
        return BodyFrame.Map(width: width, height: height, values: values)
    }
}
