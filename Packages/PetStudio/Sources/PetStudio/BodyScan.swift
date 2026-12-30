import Foundation
import simd

public struct BodyScan: Codable, Sendable, Equatable {
    public var date: Date
    public var backLength: Float
    public var legLength: Float
    public var bodyDepth: Float
    public var eyeSpan: Float?
    public var eyeToNose: Float?
    public var earSpan: Float?
    public var frames: Int

    public init(date: Date, backLength: Float, legLength: Float, bodyDepth: Float, eyeSpan: Float? = nil, eyeToNose: Float? = nil, earSpan: Float? = nil, frames: Int) {
        self.date = date
        self.backLength = backLength
        self.legLength = legLength
        self.bodyDepth = bodyDepth
        self.eyeSpan = eyeSpan
        self.eyeToNose = eyeToNose
        self.earSpan = earSpan
        self.frames = frames
    }

    public var isUsable: Bool {
        let values = [backLength, legLength, bodyDepth]
        return values.allSatisfy { $0.isFinite && $0 > 0.02 && $0 < 2 }
    }
}

struct BodyStyle: Sendable {
    var head: Float
    var depth: Float
    var headTrust: Float

    static let miago = BodyStyle(head: 0.6, depth: 0.87, headTrust: 0.5)
    static let exact = BodyStyle(head: 1, depth: 1, headTrust: 1)
}

struct BodyReference: Sendable {
    let back: Float
    let leg: Float
    let depth: Float
    let eyeSpan: Float
    let eyeToNose: Float
    let earSpan: Float

    init(_ shape: PetShape) {
        var plain = shape
        plain.bodyLength = 1
        plain.legLength = 1
        plain.legThickness = 1
        plain.girth = 1
        let skeleton = PetSkeleton(shape: plain, pose: .stand)
        let marks = BodyMarks(skeleton, layout: FaceLayout(plain))
        back = marks.back * 0.93
        leg = marks.leg
        depth = shape.kind == .cat ? 1.19 : 1.17
        eyeSpan = simd_length(marks[.leftEye] - marks[.rightEye])
        eyeToNose = simd_length(marks[.leftEye] - marks[.nose])
        earSpan = simd_length(marks[.leftEarBottom] - marks[.rightEarBottom])
    }
}

struct BodyMarks: Sendable {
    private var points: [PetJoint: Vec3] = [:]

    subscript(_ joint: PetJoint) -> Vec3 { points[joint] ?? .zero }
    var all: [PetJoint: Vec3] { points }

    init(_ skeleton: PetSkeleton, layout: FaceLayout) {
        let head = skeleton[.head]
        let s = skeleton.dimensions.headScale
        points[.leftEye] = head.point(layout.eye(1) * s)
        points[.rightEye] = head.point(layout.eye(-1) * s)
        points[.nose] = head.point(layout.nose * s)
        points[.leftEarBottom] = head.point(layout.earBase(1) * s)
        points[.rightEarBottom] = head.point(layout.earBase(-1) * s)
        points[.neck] = skeleton[.neck].origin
        points[.tailBottom] = skeleton[.tail0].origin
        points[.leftFrontElbow] = skeleton.end(.upperArmLeft)
        points[.leftFrontKnee] = skeleton.end(.forearmLeft)
        points[.leftFrontPaw] = skeleton.end(.handLeft)
        points[.rightFrontElbow] = skeleton.end(.upperArmRight)
        points[.rightFrontKnee] = skeleton.end(.forearmRight)
        points[.rightFrontPaw] = skeleton.end(.handRight)
        points[.leftBackElbow] = skeleton.end(.thighLeft)
        points[.leftBackKnee] = skeleton.end(.shinLeft)
        points[.leftBackPaw] = skeleton.end(.metatarsalLeft)
        points[.rightBackElbow] = skeleton.end(.thighRight)
        points[.rightBackKnee] = skeleton.end(.shinRight)
        points[.rightBackPaw] = skeleton.end(.metatarsalRight)
    }

    var back: Float { simd_length(self[.neck] - self[.tailBottom]) }
    var leg: Float {
        simd_length(self[.leftFrontElbow] - self[.leftFrontKnee]) + simd_length(self[.leftFrontKnee] - self[.leftFrontPaw])
    }
}

extension PetShape {
    static let bodyRange: ClosedRange<Float> = 0.7...1.5
    static let legRange: ClosedRange<Float> = 0.5...1.4
    static let girthRange: ClosedRange<Float> = 0.7...1.5

    var furDepth: Float { 0.45 * (0.045 + 0.3 * furLength) }

    public func fitted(to scan: BodyScan?) -> PetShape {
        fitted(to: scan, style: .miago)
    }

    func fitted(to scan: BodyScan?, style: BodyStyle) -> PetShape {
        guard let scan, scan.isUsable else { return self }
        let reference = BodyReference(self)
        var sum: Float = 0
        var weight: Float = 0
        for (measured, expected, trust) in [(scan.eyeSpan, reference.eyeSpan, Float(1)), (scan.eyeToNose, reference.eyeToNose, 0.7), (scan.earSpan, reference.earSpan, 1)] {
            guard let measured, measured > 0.01, measured.isFinite else { continue }
            sum += log(measured / (expected * style.head)) * trust
            weight += trust
        }
        let anchor = scan.backLength / (reference.back * bodyLength)
        var unit = weight > 0 ? exp(mixf(log(anchor), sum / weight, style.headTrust)) : anchor
        let longest = scan.backLength / (reference.back * Self.bodyRange.lowerBound)
        let shortest = scan.backLength / (reference.back * Self.bodyRange.upperBound)
        unit = max(shortest, min(longest, unit))
        var result = self
        result.bodyLength = scan.backLength / unit / reference.back
        result.legLength = (scan.legLength / unit / reference.leg).held(in: Self.legRange)
        result.girth = ((scan.bodyDepth / unit / style.depth - 2 * furDepth) / reference.depth).held(in: Self.girthRange)
        result.legThickness = mixf(1, 1 / max(0.6, result.legLength), 0.4)
        return result
    }
}

extension Float {
    func held(in range: ClosedRange<Float>) -> Float { Swift.min(range.upperBound, Swift.max(range.lowerBound, self)) }
}
