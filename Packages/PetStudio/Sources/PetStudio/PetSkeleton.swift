import Foundation
import simd

public enum Bone: Int, CaseIterable, Sendable {
    case pelvis, spine, chest, neck, head
    case earLeft, earRight
    case eyeLeft, eyeRight
    case lidUpperLeft, lidLowerLeft, lidUpperRight, lidLowerRight
    case tail0, tail1, tail2, tail3, tail4
    case upperArmLeft, forearmLeft, handLeft
    case upperArmRight, forearmRight, handRight
    case thighLeft, shinLeft, metatarsalLeft, footLeft
    case thighRight, shinRight, metatarsalRight, footRight

    static let count = allCases.count

    var parent: Bone? {
        switch self {
        case .pelvis: nil
        case .spine: .pelvis
        case .chest: .spine
        case .neck: .chest
        case .head: .neck
        case .earLeft, .earRight, .eyeLeft, .eyeRight, .lidUpperLeft, .lidLowerLeft, .lidUpperRight, .lidLowerRight: .head
        case .tail0: .pelvis
        case .tail1: .tail0
        case .tail2: .tail1
        case .tail3: .tail2
        case .tail4: .tail3
        case .upperArmLeft, .upperArmRight: .chest
        case .forearmLeft: .upperArmLeft
        case .handLeft: .forearmLeft
        case .forearmRight: .upperArmRight
        case .handRight: .forearmRight
        case .thighLeft, .thighRight: .pelvis
        case .shinLeft: .thighLeft
        case .metatarsalLeft: .shinLeft
        case .footLeft: .metatarsalLeft
        case .shinRight: .thighRight
        case .metatarsalRight: .shinRight
        case .footRight: .metatarsalRight
        }
    }

    static let tails: [Bone] = [.tail0, .tail1, .tail2, .tail3, .tail4]

    static func touches(_ a: Bone, _ b: Bone) -> Bool {
        a == b || a.parent == b || b.parent == a || a.parent?.parent == b || b.parent?.parent == a
    }
}

struct PetDimensions: Sendable {
    var legFront: (upper: Float, fore: Float, hand: Float)
    var legHind: (thigh: Float, shin: Float, meta: Float, foot: Float)
    var trunk: Float
    var neck: Float
    var tail: Float
    var headScale: Float
    var hipWidth: Float
    var shoulderWidth: Float

    init(_ shape: PetShape) {
        let l = shape.legLength
        switch shape.kind {
        case .cat:
            legFront = (0.68 * l, 0.76 * l, 0.36 * l)
            legHind = (0.8 * l, 0.8 * l, 0.56 * l, 0.36)
            trunk = 2.1 * shape.bodyLength
            neck = 0.3
            tail = 2.5 * shape.tailLength
            headScale = 1.2 * shape.headScale
            hipWidth = 0.36
            shoulderWidth = 0.31
        case .dog:
            legFront = (0.78 * l, 0.86 * l, 0.42 * l)
            legHind = (0.86 * l, 0.88 * l, 0.66 * l, 0.36)
            trunk = 2.2 * shape.bodyLength
            neck = 0.42
            tail = 1.9 * shape.tailLength
            headScale = 1.2 * shape.headScale
            hipWidth = 0.38
            shoulderWidth = 0.35
        }
    }
}

public struct PetSkeleton: Sendable {
    public var frames: [Mat4]
    var ends: [Vec3]
    let dimensions: PetDimensions

    subscript(_ bone: Bone) -> Mat4 { frames[bone.rawValue] }

    func end(_ bone: Bone) -> Vec3 { ends[bone.rawValue] }

    public init(shape: PetShape, pose: PetPose) {
        let d = PetDimensions(shape)
        dimensions = d
        var frames = [Mat4](repeating: matrix_identity_float4x4, count: Bone.count)
        var ends = [Vec3](repeating: .zero, count: Bone.count)
        let frontHeight = d.legFront.upper * 0.93 + d.legFront.fore + d.legFront.hand * 0.96
        let isCat = shape.kind == .cat

        func put(_ bone: Bone, _ a: Vec3, _ b: Vec3, up: Vec3 = Vec3(0, 1, 0)) {
            frames[bone.rawValue] = frame(origin: a, axis: b - a, up: up)
            ends[bone.rawValue] = b
        }

        func knee(_ a: Vec3, _ b: Vec3, _ la: Float, _ lb: Float, _ pole: Vec3) -> (Vec3, Vec3) {
            var dir = b - a
            let reach = la + lb
            var distance = simd_length(dir)
            dir = distance > 1e-5 ? dir / distance : Vec3(0, -1, 0)
            distance = min(distance, reach * 0.999)
            distance = max(distance, abs(la - lb) + 1e-3)
            let along = (la * la - lb * lb + distance * distance) / (2 * distance)
            let height = sqrt(max(0, la * la - along * along))
            var side = pole - dir * simd_dot(pole, dir)
            side = simd_normalize(side)
            return (a + dir * along + side * height, a + dir * distance)
        }

        let pelvis: Vec3, spineMid: Vec3, chest: Vec3, neckBase: Vec3, headBase: Vec3
        var headPitch: Float = 0
        let hipDrop: Float = 0.12
        switch pose {
        case .stand:
            let h = frontHeight + 0.42
            pelvis = Vec3(0, h + 0.05, -d.trunk * 0.5)
            spineMid = Vec3(0, h + 0.1, 0)
            chest = Vec3(0, h, d.trunk * 0.44)
            neckBase = chest + Vec3(0, 0.3, 0.32)
            headBase = neckBase + simd_normalize(Vec3(0, isCat ? 0.8 : 1.1, isCat ? 0.65 : 0.55)) * d.neck
        case .sit:
            let shoulderY = frontHeight + 0.18
            pelvis = Vec3(0, 0.78, -d.trunk * 0.33)
            chest = Vec3(0, max(shoulderY + 0.12, 1.55), d.trunk * 0.06)
            let mid = (pelvis + chest) * 0.5
            spineMid = mid + Vec3(0, 0.12, -d.trunk * 0.09)
            neckBase = chest + Vec3(0, 0.36, 0.12)
            headBase = neckBase + simd_normalize(Vec3(0, 1, 0.22)) * d.neck
        case .lie:
            pelvis = Vec3(0, 0.62, -d.trunk * 0.52)
            spineMid = Vec3(0, 0.74, -d.trunk * 0.05)
            chest = Vec3(0, 0.78, d.trunk * 0.36)
            neckBase = chest + Vec3(0, 0.42, 0.22)
            headBase = neckBase + simd_normalize(Vec3(0, 1, 0.3)) * d.neck
        case .sleep:
            pelvis = Vec3(0, 0.6, -d.trunk * 0.5)
            spineMid = Vec3(0, 0.7, -d.trunk * 0.05)
            chest = Vec3(0, 0.62, d.trunk * 0.36)
            neckBase = chest + Vec3(0, 0.02, 0.42)
            headBase = neckBase + simd_normalize(Vec3(0, -0.1, 1)) * (d.neck * 0.8)
            headPitch = 10
        }

        put(.pelvis, pelvis, spineMid)
        put(.spine, spineMid, chest)
        put(.chest, chest, neckBase, up: pose == .stand ? Vec3(0, 1, -0.4) : Vec3(0, 0.3, -1))
        put(.neck, neckBase, headBase, up: Vec3(0, 0.3, -1))
        let headRotation = quat(headPitch, Vec3(1, 0, 0))
        let headFrame = Mat4(rotation: headRotation, translation: headBase) * Mat4(translation: Vec3(0, 0.3, 0.12) * d.headScale)
        frames[Bone.head.rawValue] = headFrame
        ends[Bone.head.rawValue] = headFrame.point(Vec3(0, 0, 0.5) * d.headScale)

        for side in [Float(1), -1] {
            let left = side > 0
            let upper: Bone = left ? .upperArmLeft : .upperArmRight
            let fore: Bone = left ? .forearmLeft : .forearmRight
            let hand: Bone = left ? .handLeft : .handRight
            let thigh: Bone = left ? .thighLeft : .thighRight
            let shin: Bone = left ? .shinLeft : .shinRight
            let meta: Bone = left ? .metatarsalLeft : .metatarsalRight
            let foot: Bone = left ? .footLeft : .footRight
            let shoulder: Vec3, wrist: Vec3, handEnd: Vec3, hip: Vec3, hock: Vec3, ball: Vec3, toe: Vec3
            var pole = Vec3(0, 0, -1)
            var kneePole = Vec3(side * 0.12, 0, 1)
            let handRest: Float = 0.17
            switch pose {
            case .stand:
                shoulder = chest + Vec3(side * d.shoulderWidth, -0.24, 0.02)
                handEnd = Vec3(side * d.shoulderWidth, handRest, shoulder.z + 0.12)
                wrist = handEnd + Vec3(0, d.legFront.hand * 0.96, -0.06)
                hip = pelvis + Vec3(side * d.hipWidth, -hipDrop, 0.05)
                ball = Vec3(side * d.hipWidth, 0.15, hip.z - 0.18)
                hock = ball + Vec3(0, d.legHind.meta * 0.96, -0.16)
                toe = ball + Vec3(0, -0.02, d.legHind.foot * 0.5)
            case .sit:
                shoulder = chest + Vec3(side * d.shoulderWidth, -0.22, 0.1)
                handEnd = Vec3(side * (d.shoulderWidth - 0.1), handRest, shoulder.z + 0.3)
                wrist = handEnd + Vec3(side * 0.02, d.legFront.hand * 0.96, -0.05)
                hip = pelvis + Vec3(side * (d.hipWidth + 0.08), 0, 0.12)
                hock = Vec3(side * (d.hipWidth + 0.3), 0.2, hip.z + 0.02)
                ball = hock + Vec3(side * 0.1, -0.05, d.legHind.meta * 0.95)
                toe = ball + Vec3(side * 0.04, 0, d.legHind.foot * 0.5)
                kneePole = Vec3(side * 0.45, 0.8, 0.7)
            case .lie, .sleep:
                shoulder = chest + Vec3(side * (d.shoulderWidth + 0.02), -0.25, 0.02)
                let reach: Float = pose == .lie ? 0.62 : 0.5
                handEnd = Vec3(side * (d.shoulderWidth - 0.05), 0.15, shoulder.z + d.legFront.fore * reach + d.legFront.hand)
                wrist = handEnd + Vec3(side * 0.02, 0.03, -d.legFront.hand * 0.95)
                pole = Vec3(side * 0.3, -0.25, -1)
                hip = pelvis + Vec3(side * (d.hipWidth + 0.08), 0, 0.12)
                hock = Vec3(side * (d.hipWidth + 0.32), 0.18, hip.z - 0.02)
                ball = hock + Vec3(side * 0.08, -0.04, d.legHind.meta * 0.95)
                toe = ball + Vec3(side * 0.03, 0, d.legHind.foot * 0.5)
                kneePole = Vec3(side * 0.6, 0.6, 0.7)
            }
            var elbow = knee(shoulder, wrist, d.legFront.upper, d.legFront.fore, pole)
            if pose == .lie || pose == .sleep {
                elbow = (Vec3(side * (d.shoulderWidth + 0.14), 0.2, shoulder.z - 0.1), wrist)
            }
            put(upper, shoulder, elbow.0, up: Vec3(0, 0, 1))
            put(fore, elbow.0, elbow.1, up: Vec3(0, 0, 1))
            put(hand, elbow.1, handEnd, up: Vec3(0, 0, 1))
            let bend = knee(hip, hock, d.legHind.thigh, d.legHind.shin, kneePole)
            put(thigh, hip, bend.0, up: Vec3(0, 0, 1))
            put(shin, bend.0, bend.1, up: Vec3(0, 0, 1))
            put(meta, bend.1, ball, up: Vec3(0, 0, 1))
            put(foot, ball, toe)
        }

        var point = pelvis + Vec3(0, pose == .stand ? 0.12 : 0.02, pose == .stand ? -0.36 : -0.42)
        let segment = d.tail / Float(Bone.tails.count)
        let curl = shape.tailCurl
        for (index, bone) in Bone.tails.enumerated() {
            let t = Float(index) / Float(Bone.tails.count - 1)
            var direction: Vec3
            switch pose {
            case .stand:
                let start: Float = isCat ? -25 : 10
                let angle = (start + curl * 170 * t + (isCat ? 40 * t : 0)) * .pi / 180
                direction = Vec3(0, sin(angle), -cos(angle))
            default:
                let limit: Float = isCat ? 200 : 120
                let angle = (20 + limit * t * min(1, 0.6 + shape.tailLength * 0.4)) * .pi / 180
                direction = Vec3(sin(angle), 0, -cos(angle))
                direction.y = (0.17 - point.y) / segment * 0.75
                if curl > 0.65 {
                    let up = (40 + 220 * t) * .pi / 180
                    direction = Vec3(0.12, sin(up), -cos(up))
                }
            }
            let next = point + simd_normalize(direction) * segment
            put(bone, point, next, up: Vec3(0, 1, 0.01))
            point = next
        }
        self.frames = frames
        self.ends = ends
        placeFace(shape: shape)
    }

    private mutating func placeFace(shape: PetShape) {
        let layout = FaceLayout(shape)
        let head = self[.head]
        let s = dimensions.headScale
        for side in [Float(1), -1] {
            let left = side > 0
            let eye = layout.eye(side) * s
            let eyeFrame = head * Mat4(rotation: layout.eyeRotation(side), translation: eye)
            let bones: [Bone] = left ? [.eyeLeft, .lidUpperLeft, .lidLowerLeft] : [.eyeRight, .lidUpperRight, .lidLowerRight]
            for bone in bones {
                frames[bone.rawValue] = eyeFrame
                ends[bone.rawValue] = eyeFrame.point(Vec3(0, 0, layout.eyeRadius * s))
            }
            let ear: Bone = left ? .earLeft : .earRight
            let earFrame = head * Mat4(translation: layout.earBase(side) * s)
            frames[ear.rawValue] = earFrame
            ends[ear.rawValue] = earFrame.point(Vec3(0, 0.4, 0) * s)
        }
    }
}

struct FaceLayout: Sendable {
    let shape: PetShape
    let eyeRadius: Float
    let nose: Vec3
    let chin: Vec3

    init(_ shape: PetShape) {
        self.shape = shape
        switch shape.kind {
        case .cat:
            eyeRadius = 0.142 * shape.eyeSize
            nose = Vec3(0, -0.15 * shape.noseDrop, 0.52 + 0.1 * shape.muzzleLength)
            chin = Vec3(0, nose.y - 0.2, nose.z - 0.12)
        case .dog:
            eyeRadius = 0.118 * shape.eyeSize
            nose = Vec3(0, -0.14 * shape.noseDrop, 0.52 + 0.42 * shape.muzzleLength)
            chin = Vec3(0, nose.y - 0.24, nose.z - 0.14)
        }
    }

    var noseCenter: Vec3 { nose + (shape.kind == .cat ? Vec3(0, 0, -0.028) : Vec3(0, 0, -0.05)) }
    var noseRadii: Vec3 { (shape.kind == .cat ? Vec3(0.058, 0.04, 0.045) : Vec3(0.098, 0.073, 0.075)) * shape.noseSize }

    func eye(_ side: Float) -> Vec3 {
        switch shape.kind {
        case .cat: Vec3(side * 0.232 * shape.eyeSpacing, 0.045 + shape.eyeHeight, 0.336)
        case .dog: Vec3(side * 0.205 * shape.eyeSpacing, 0.1 + shape.eyeHeight, 0.35)
        }
    }

    func eyeRotation(_ side: Float) -> simd_quatf {
        let yaw: Float = shape.kind == .cat ? 17 : 16
        let tilt: Float = shape.kind == .cat ? 5 : -5
        return quat(side * yaw, Vec3(0, 1, 0)) * quat(shape.kind == .cat ? -4 : -2, Vec3(1, 0, 0)) * quat(side * tilt, Vec3(0, 0, 1))
    }

    func earBase(_ side: Float) -> Vec3 {
        switch shape.kind {
        case .cat: Vec3(side * 0.29 * shape.skullWidth, 0.33, -0.03)
        case .dog: Vec3(side * (shape.earStyle == .dropped ? 0.4 : 0.31) * shape.skullWidth, shape.earStyle == .dropped ? 0.3 : 0.36, -0.06)
        }
    }
}
