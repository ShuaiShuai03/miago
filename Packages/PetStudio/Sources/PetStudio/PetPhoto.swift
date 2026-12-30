import CoreGraphics
import Foundation
import simd

public enum PetJoint: String, Codable, Sendable, CaseIterable {
    case leftEye, rightEye, nose, neck
    case leftEarTop, leftEarMiddle, leftEarBottom
    case rightEarTop, rightEarMiddle, rightEarBottom
    case leftFrontElbow, leftFrontKnee, leftFrontPaw
    case rightFrontElbow, rightFrontKnee, rightFrontPaw
    case leftBackElbow, leftBackKnee, leftBackPaw
    case rightBackElbow, rightBackKnee, rightBackPaw
    case tailTop, tailMiddle, tailBottom
}

public struct JointPoint: Codable, Sendable, Equatable {
    public var x: Float
    public var y: Float
    public var confidence: Float

    public init(x: Float, y: Float, confidence: Float) {
        self.x = x
        self.y = y
        self.confidence = confidence
    }

    var point: Vec2 { Vec2(x, y) }
}

public struct PetPhoto: Sendable {
    public let width: Int
    public let height: Int
    public var pixels: [SIMD4<UInt8>]
    public var mask: [UInt8]
    public var joints: [PetJoint: JointPoint]
    public var kind: PetKind

    public init?(image: CGImage, mask: CGImage?, joints: [PetJoint: JointPoint], kind: PetKind, longestSide: Int = 1200) {
        let scale = min(1, Double(longestSide) / Double(max(image.width, image.height)))
        let width = max(1, Int(Double(image.width) * scale))
        let height = max(1, Int(Double(image.height) * scale))
        self.width = width
        self.height = height
        self.kind = kind
        self.joints = joints
        var pixels = [SIMD4<UInt8>](repeating: SIMD4(0, 0, 0, 255), count: width * height)
        guard let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        let drawn = pixels.withUnsafeMutableBytes { buffer -> Bool in
            guard let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width * 4, space: space, bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue) else { return false }
            context.interpolationQuality = .high
            context.draw(image, in: CGRect(x: 0, y: 0, width: width, height: height))
            return true
        }
        guard drawn else { return nil }
        self.pixels = pixels
        var values = [UInt8](repeating: 255, count: width * height)
        if let mask {
            values = [UInt8](repeating: 0, count: width * height)
            values.withUnsafeMutableBytes { buffer in
                let context = CGContext(data: buffer.baseAddress, width: width, height: height, bitsPerComponent: 8, bytesPerRow: width, space: CGColorSpaceCreateDeviceGray(), bitmapInfo: CGImageAlphaInfo.none.rawValue)
                context?.draw(mask, in: CGRect(x: 0, y: 0, width: width, height: height))
            }
        }
        self.mask = values
    }

    func joint(_ name: PetJoint, minimum: Float = 0.2) -> Vec2? {
        guard let value = joints[name], value.confidence >= minimum else { return nil }
        return Vec2(value.x * Float(width), value.y * Float(height))
    }

    @inline(__always) func inside(_ p: Vec2) -> Bool {
        let x = Int(p.x), y = Int(p.y)
        guard x >= 0, y >= 0, x < width, y < height else { return false }
        return mask[y * width + x] > 140
    }

    @inline(__always) func color(_ p: Vec2) -> Vec3 {
        let fx = max(0, min(Float(width - 1) - 0.001, p.x - 0.5))
        let fy = max(0, min(Float(height - 1) - 0.001, p.y - 0.5))
        let x = Int(fx), y = Int(fy)
        let tx = fx - Float(x), ty = fy - Float(y)
        let x1 = min(width - 1, x + 1), y1 = min(height - 1, y + 1)
        func at(_ i: Int, _ j: Int) -> Vec3 {
            let c = pixels[j * width + i]
            return Vec3(Float(c.x), Float(c.y), Float(c.z)) / 255
        }
        let top = at(x, y) * (1 - tx) + at(x1, y) * tx
        let bottom = at(x, y1) * (1 - tx) + at(x1, y1) * tx
        return top * (1 - ty) + bottom * ty
    }

    func colors(around center: Vec2, from inner: Float, to outer: Float) -> [Vec3] {
        var result: [Vec3] = []
        let r = Int(outer) + 1
        let step = max(1, r / 24)
        for dy in stride(from: -r, through: r, by: step) {
            for dx in stride(from: -r, through: r, by: step) {
                let d = simd_length(Vec2(Float(dx), Float(dy)))
                if d < inner || d > outer { continue }
                let p = center + Vec2(Float(dx), Float(dy))
                if p.x < 0 || p.y < 0 || p.x >= Float(width) || p.y >= Float(height) { continue }
                result.append(color(p))
            }
        }
        return result
    }
}

@inline(__always) func luma(_ c: Vec3) -> Float { simd_dot(c, Vec3(0.299, 0.587, 0.114)) }
@inline(__always) func chroma(_ c: Vec3) -> Float { c.max() - c.min() }

func toLinear(_ c: Vec3) -> Vec3 {
    Vec3(pow(max(0, c.x), 2.2), pow(max(0, c.y), 2.2), pow(max(0, c.z), 2.2))
}

func medianColor(_ colors: [Vec3]) -> Vec3? {
    guard !colors.isEmpty else { return nil }
    let sorted = colors.sorted { luma($0) < luma($1) }
    let low = sorted.count * 2 / 5
    let high = max(low + 1, sorted.count * 3 / 5)
    let slice = sorted[low..<high]
    return slice.reduce(.zero, +) / Float(slice.count)
}
