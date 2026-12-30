import Foundation
import simd

public struct BodyFrame: Sendable {
    public struct Map<Value: Sendable>: Sendable {
        public var width: Int
        public var height: Int
        public var values: [Value]

        public init(width: Int, height: Int, values: [Value]) {
            self.width = width
            self.height = height
            self.values = values
        }

        @inline(__always) func at(_ p: Vec2) -> Value? {
            let x = Int((p.x * Float(width)).rounded(.down)), y = Int((p.y * Float(height)).rounded(.down))
            guard x >= 0, y >= 0, x < width, y < height else { return nil }
            return values[y * width + x]
        }
    }

    public var joints: [PetJoint: JointPoint]
    public var mask: Map<UInt8>?
    public var depth: Map<Float>
    public var confidence: Map<UInt8>?
    public var focal: Vec2
    public var center: Vec2
    public var cameraToWorld: Mat4
    public var brightness: Float

    public init(joints: [PetJoint: JointPoint], mask: Map<UInt8>?, depth: Map<Float>, confidence: Map<UInt8>?, focal: Vec2, center: Vec2, cameraToWorld: Mat4, brightness: Float = 1000) {
        self.joints = joints
        self.mask = mask
        self.depth = depth
        self.confidence = confidence
        self.focal = focal
        self.center = center
        self.cameraToWorld = cameraToWorld
        self.brightness = brightness
    }

    func inside(_ p: Vec2) -> Bool { (mask?.at(p) ?? 0) > 127 }

    func surface(at p: Vec2) -> Float? {
        var found: [Float] = []
        let step = Vec2(1 / Float(depth.width), 1 / Float(depth.height))
        for dy in -2...2 {
            for dx in -2...2 {
                let q = p + step * Vec2(Float(dx), Float(dy))
                guard let z = depth.at(q), z.isFinite, z > 0.15, z < 5 else { continue }
                if let mask, (mask.at(q) ?? 0) <= 127 { continue }
                if let confidence, (confidence.at(q) ?? 0) < 1 { continue }
                found.append(z)
            }
        }
        guard found.count >= 3 else { return nil }
        found.sort()
        return found[found.count * 2 / 5]
    }

    func tangent(_ p: Vec2) -> Vec2 { (p - center) / focal }
    func image(_ t: Vec2) -> Vec2 { t * focal + center }

    func world(_ joint: PetJoint, minimum: Float = 0.45) -> Vec3? {
        guard let value = joints[joint], value.confidence >= minimum else { return nil }
        let p = Vec2(value.x, value.y)
        guard let z = surface(at: p) else { return nil }
        let t = tangent(p)
        return cameraToWorld.point(Vec3(t.x * z, -t.y * z, -z))
    }
}

public enum BodyScanHint: Sendable, Equatable, CaseIterable {
    case findPet
    case tooDark
    case moveCloser
    case stepBack
    case showWholePet
    case standUp
    case walkAround
    case showLegs
    case showFace
    case keepGoing
    case done
}

public enum BodyScanPart: Sendable, Equatable, CaseIterable {
    case back
    case legs
    case girth
    case face
}

public struct BodyScanStatus: Sendable, Equatable {
    public var hint: BodyScanHint
    public var parts: [BodyScanPart: Double]
    public var sides: Set<Int>
    public var isComplete: Bool
    public var canFinish: Bool

    public init(hint: BodyScanHint = .findPet, parts: [BodyScanPart: Double] = [:], sides: Set<Int> = [], isComplete: Bool = false, canFinish: Bool = false) {
        self.hint = hint
        self.parts = parts
        self.sides = sides
        self.isComplete = isComplete
        self.canFinish = canFinish
    }

    public var progress: Double {
        let measured = BodyScanPart.allCases.reduce(0.0) { $0 + (parts[$1] ?? 0) } / Double(BodyScanPart.allCases.count)
        return isComplete ? 1 : min(0.99, measured * 0.8 + min(1, Double(sides.count) / Double(BodyScanner.sidesNeeded)) * 0.2)
    }
}

public enum BodyScanProblem: Error, Sendable, Equatable {
    case notEnough
    case unsteady
}

public struct BodyScanner: Sendable {
    public static let sideCount = 8
    public static let sidesNeeded = 3
    private static let needed: [BodyScanPart: Int] = [.back: 14, .legs: 14, .girth: 10, .face: 8]

    private var backs: [Float] = []
    private var legs: [Float] = []
    private var depths: [Float] = []
    private var eyeSpans: [Float] = []
    private var eyeNoses: [Float] = []
    private var earSpans: [Float] = []
    private var faceFrames = 0
    private var usedFrames = 0
    public private(set) var status = BodyScanStatus()

    public init() {}

    @discardableResult
    public mutating func add(_ frame: BodyFrame) -> BodyScanStatus {
        guard !status.isComplete else { return status }
        let hint = measure(frame)
        refresh(hint)
        return status
    }

    private mutating func measure(_ frame: BodyFrame) -> BodyScanHint? {
        let known = frame.joints.values.filter { $0.confidence > 0.4 }
        guard known.count >= 4 else { return frame.brightness < 90 ? .tooDark : .findPet }
        let distances = frame.joints.filter { $0.value.confidence > 0.4 }.keys.compactMap { frame.world($0, minimum: 0.4) }.map { simd_length($0 - frame.cameraToWorld.origin) }.sorted()
        guard !distances.isEmpty else { return .moveCloser }
        let distance = distances[distances.count / 2]
        if distance > 3 { return .moveCloser }
        if distance < 0.4 { return .stepBack }

        var used = false
        if let leftEye = frame.world(.leftEye, minimum: 0.55), let rightEye = frame.world(.rightEye, minimum: 0.55) {
            let span = simd_length(leftEye - rightEye)
            if span > 0.02, span < 0.18 { eyeSpans.append(span) }
        }
        let nose = frame.world(.nose, minimum: 0.55)
        if let nose {
            let reaches = [PetJoint.leftEye, .rightEye].compactMap { frame.world($0, minimum: 0.55) }.map { simd_length($0 - nose) }.filter { $0 > 0.015 && $0 < 0.3 }
            if !reaches.isEmpty {
                eyeNoses.append(reaches.reduce(0, +) / Float(reaches.count))
                faceFrames += 1
                used = true
            }
        }
        if let left = frame.world(.leftEarBottom, minimum: 0.55), let right = frame.world(.rightEarBottom, minimum: 0.55) {
            let span = simd_length(left - right)
            if span > 0.03, span < 0.35 { earSpans.append(span) }
        }

        var standing = false
        for (top, middle, end) in [(PetJoint.leftFrontElbow, PetJoint.leftFrontKnee, PetJoint.leftFrontPaw), (.rightFrontElbow, .rightFrontKnee, .rightFrontPaw)] {
            guard let a = frame.world(top), let b = frame.world(middle), let c = frame.world(end) else { continue }
            let length = simd_length(b - a) + simd_length(c - b)
            guard length > 0.04, length < 1.1 else { continue }
            legs.append(length)
            used = true
            if a.y - c.y > length * 0.68 { standing = true }
        }

        guard let neck = frame.world(.neck, minimum: 0.4), let rump = frame.world(.tailBottom, minimum: 0.4) else {
            if used { usedFrames += 1 }
            return touchesEdge(frame) ? .showWholePet : .walkAround
        }
        let axisLine = neck - rump
        let back = simd_length(axisLine)
        guard back > 0.1, back < 1.4 else { return .keepGoing }
        backs.append(back)
        usedFrames += 1
        let axis = axisLine / back
        note(side: frame.cameraToWorld.origin - (neck + rump) * 0.5, axis: axis)
        if abs(axis.y) > 0.5 { standing = false }
        guard standing else { return .standUp }
        if let depth = bodyDepth(frame, axis: axis, back: back) { depths.append(depth) }
        return touchesEdge(frame) ? .showWholePet : nil
    }

    private mutating func note(side: Vec3, axis: Vec3) {
        let flatAxis = simd_normalize(Vec3(axis.x, 0, axis.z) + Vec3(1e-5, 0, 0))
        let across = Vec3(flatAxis.z, 0, -flatAxis.x)
        let angle = atan2(simd_dot(side, across), simd_dot(side, flatAxis)) + .pi
        status.sides.insert(min(Self.sideCount - 1, Int(angle / (2 * .pi) * Float(Self.sideCount))))
    }

    private func touchesEdge(_ frame: BodyFrame) -> Bool {
        guard let mask = frame.mask else { return false }
        var touching = 0
        let total = 2 * (mask.width + mask.height)
        for x in 0..<mask.width {
            if mask.values[x] > 127 { touching += 1 }
            if mask.values[(mask.height - 1) * mask.width + x] > 127 { touching += 1 }
        }
        for y in 0..<mask.height {
            if mask.values[y * mask.width] > 127 { touching += 1 }
            if mask.values[y * mask.width + mask.width - 1] > 127 { touching += 1 }
        }
        return Double(touching) / Double(total) > 0.03
    }

    private func bodyDepth(_ frame: BodyFrame, axis: Vec3, back: Float) -> Float? {
        guard frame.mask != nil, let front = frame.joints[.neck], let rear = frame.joints[.tailBottom] else { return nil }
        let a = frame.tangent(Vec2(front.x, front.y)), b = frame.tangent(Vec2(rear.x, rear.y))
        let line = a - b
        guard simd_length(line) > 0.02 else { return nil }
        let direction = simd_normalize(line)
        let across = Vec2(-direction.y, direction.x)
        let rotation = simd_float3x3(columns: (frame.cameraToWorld.columns.0.xyz, frame.cameraToWorld.columns.1.xyz, frame.cameraToWorld.columns.2.xyz))
        let view = -rotation.columns.2
        guard simd_length(simd_cross(axis, view)) > 0.85 else { return nil }
        var widths: [Float] = []
        for t in [Float(0.42), 0.48, 0.54, 0.6] {
            let start = b + line * t
            let limit = back * 0.75
            guard let hint = nearestInside(frame, from: start, across: across, reach: 0.25) else { continue }
            guard let z = frame.surface(at: frame.image(hint)) else { continue }
            let step: Float = 0.0025
            var low: Float = 0, high: Float = 0
            var isOpen = false
            for (sign, isHigh) in [(Float(1), true), (-1, false)] {
                var travelled: Float = 0
                while true {
                    let p = frame.image(hint + across * travelled * sign)
                    if p.x <= 0.004 || p.y <= 0.004 || p.x >= 0.996 || p.y >= 0.996 || travelled * z > limit { isOpen = true; break }
                    if !frame.inside(p) { break }
                    travelled += step
                }
                if isHigh { high = travelled } else { low = travelled }
            }
            if isOpen { continue }
            let span = low + high
            let width = span * z / max(0.5, 1 - span * 0.45)
            if width > 0.03 { widths.append(width) }
        }
        guard widths.count >= 2 else { return nil }
        widths.sort()
        let width = widths[widths.count / 2]
        let along = rotation * simd_normalize(Vec3(across.x, -across.y, 0))
        let lateral = simd_normalize(simd_cross(Vec3(0, 1, 0), axis))
        let vertical = simd_cross(axis, lateral)
        let sideways = simd_dot(along, lateral) * 0.95
        let upright = simd_dot(along, vertical)
        return width / max(0.6, sqrt(sideways * sideways + upright * upright))
    }

    private func nearestInside(_ frame: BodyFrame, from start: Vec2, across: Vec2, reach: Float) -> Vec2? {
        var entered: Float?
        for sign in [Float(1), -1] {
            var t: Float = 0
            while t < reach {
                if frame.inside(frame.image(start + across * t * sign)) {
                    if entered == nil || t < abs(entered!) { entered = t * sign }
                    break
                }
                t += 0.004
            }
        }
        guard let entered else { return nil }
        let inner = entered == 0 ? 0 : entered + (entered > 0 ? 0.012 : -0.012)
        return start + across * inner
    }

    private mutating func refresh(_ hint: BodyScanHint?) {
        let counts: [BodyScanPart: Int] = [.back: backs.count, .legs: legs.count, .girth: depths.count, .face: faceFrames]
        for (part, count) in counts { status.parts[part] = min(1, Double(count) / Double(Self.needed[part] ?? 1)) }
        func full(_ part: BodyScanPart) -> Bool { status.parts[part] == 1 }
        status.canFinish = full(.back) && full(.legs) && full(.girth)
        status.isComplete = status.canFinish && full(.face) && status.sides.count >= Self.sidesNeeded
        if status.isComplete {
            status.hint = .done
        } else if full(.back), !full(.legs), hint == nil || hint == .walkAround {
            status.hint = .showLegs
        } else if let hint, hint != .standUp || !full(.girth) {
            status.hint = hint
        } else if status.canFinish, !full(.face) {
            status.hint = .showFace
        } else if status.sides.count < Self.sidesNeeded {
            status.hint = .walkAround
        } else {
            status.hint = .keepGoing
        }
    }

    public func result(date: Date = .now) throws(BodyScanProblem) -> BodyScan {
        guard status.canFinish, let back = Self.middle(backs), let leg = Self.middle(legs), let depth = Self.middle(depths, at: 0.4) else { throw .notEnough }
        if back.spread > 0.25 || leg.spread > 0.35 || depth.spread > 0.45 { throw .unsteady }
        func span(_ values: [Float]) -> Float? {
            guard values.count >= 5, let middle = Self.middle(values), middle.spread < 0.35 else { return nil }
            return middle.value
        }
        let scan = BodyScan(date: date, backLength: back.value, legLength: leg.value, bodyDepth: depth.value, eyeSpan: span(eyeSpans), eyeToNose: span(eyeNoses), earSpan: span(earSpans), frames: usedFrames)
        guard scan.isUsable else { throw .notEnough }
        return scan
    }

    static func middle(_ values: [Float], at share: Double = 0.5) -> (value: Float, spread: Float)? {
        guard !values.isEmpty else { return nil }
        let sorted = values.sorted()
        let value = sorted[min(sorted.count - 1, Int(Double(sorted.count) * share))]
        let low = sorted[(sorted.count - 1) * 3 / 20], high = sorted[(sorted.count - 1) * 17 / 20]
        return (value, (high - low) / 2 / max(value, 1e-4))
    }
}
