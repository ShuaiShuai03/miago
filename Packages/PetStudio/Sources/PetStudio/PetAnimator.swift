import Foundation
import simd

public enum PetReaction: String, Sendable, CaseIterable {
    case joyful
    case calm
    case comforting
    case curious
}

public enum TouchSpot: String, Sendable, CaseIterable {
    case head
    case ear
    case back
    case tail
}

public enum DayPhase: String, Sendable, CaseIterable {
    case morning
    case day
    case evening
    case night

    public init(hour: Int) {
        switch hour {
        case 5..<10: self = .morning
        case 10..<18: self = .day
        case 18..<22: self = .evening
        default: self = .night
        }
    }

    public var pose: PetPose {
        switch self {
        case .morning, .day: .sit
        case .evening: .lie
        case .night: .sleep
        }
    }
}

public struct PetMotion: Sendable {
    public var rotations = [simd_quatf](repeating: simd_quatf(ix: 0, iy: 0, iz: 0, r: 1), count: Bone.count)
    public var scales = [Vec3](repeating: Vec3(repeating: 1), count: Bone.count)
    public var offset = Vec3.zero
    public var pupil: Float = 0.5
    public var eyeOpenness: Float = 1

    public init() {}

    subscript(_ bone: Bone) -> simd_quatf {
        get { rotations[bone.rawValue] }
        set { rotations[bone.rawValue] = newValue }
    }
}

struct Spring: Sendable {
    var value: Float = 0
    var velocity: Float = 0
    var target: Float = 0

    mutating func step(_ dt: Float, stiffness: Float, damping: Float = 1) {
        let accel = (target - value) * stiffness * stiffness - velocity * 2 * damping * stiffness
        velocity += accel * dt
        value += velocity * dt
    }
}

struct SeededRandom: RandomNumberGenerator, Sendable {
    var state: UInt64

    mutating func next() -> UInt64 {
        state &+= 0x9E3779B97F4A7C15
        var z = state
        z = (z ^ (z >> 30)) &* 0xBF58476D1CE4E5B9
        z = (z ^ (z >> 27)) &* 0x94D049BB133111EB
        return z ^ (z >> 31)
    }

    mutating func range(_ low: Float, _ high: Float) -> Float {
        Float.random(in: low..<high, using: &self)
    }
}

public struct PetAnimator: Sendable {
    public let kind: PetKind
    public let pose: PetPose
    public let phase: DayPhase
    public var reduceMotion: Bool
    public private(set) var reaction: PetReaction?
    public private(set) var touched: TouchSpot?
    public private(set) var time: Float = 0

    private var random: SeededRandom
    private var yaw = Spring()
    private var pitch = Spring()
    private var roll = Spring()
    private var lids = Spring(value: 1, velocity: 0, target: 1)
    private var ears = [Spring(), Spring()]
    private var earFold = Spring()
    private var tailEnergy = Spring()
    private var hop = Spring()
    private var tailPhase: Float = 0
    private var nextBlink: Float = 2
    private var blinkStart: Float = -10
    private var doubleBlink = false
    private var nextLook: Float = 3
    private var nextEar: Float = 1.6
    private var nextTail: Float = 2.4
    private var tailUntil: Float = 0
    private var reactionStart: Float = 0
    private var touchUntil: Float = -1
    private var touchSide: Float = 0
    private var gaze: Vec2?

    public init(kind: PetKind, pose: PetPose, phase: DayPhase, seed: UInt64 = 7, reduceMotion: Bool = false) {
        self.kind = kind
        self.pose = pose
        self.phase = phase
        self.reduceMotion = reduceMotion
        random = SeededRandom(state: seed)
        lids.value = restingLids
        lids.target = restingLids
    }

    public var isBusy: Bool { reaction != nil || touched != nil }

    private var restingLids: Float {
        switch pose {
        case .sleep: 0
        case .lie: 0.78
        default: phase == .morning ? 0.92 : 1
        }
    }

    public mutating func react(_ reaction: PetReaction) {
        self.reaction = reaction
        reactionStart = time
        if reaction == .joyful { hop.velocity = reduceMotion ? 0 : 2.4 }
    }

    public mutating func touch(_ spot: TouchSpot, side: Float) {
        touched = spot
        touchSide = side
        touchUntil = time + 1.8
        if spot == .ear, !reduceMotion {
            ears[side > 0 ? 0 : 1].velocity += 14
        }
    }

    public mutating func look(at point: Vec2?) {
        gaze = point
    }

    private var reactionLength: Float {
        switch reaction {
        case .joyful: 4.5
        case .calm: 5
        case .comforting: 6.5
        case .curious: 4
        case nil: 0
        }
    }

    public mutating func advance(by step: Float) -> PetMotion {
        let dt = min(max(step, 0), 0.05)
        time += dt
        if reaction != nil, time - reactionStart > reactionLength { reaction = nil }
        if touched != nil, time > touchUntil { touched = nil }
        let asleep = pose == .sleep
        let energy: Float = asleep ? 0.12 : (pose == .lie ? 0.55 : 1)

        var lidTarget = restingLids
        var yawTarget: Float = yaw.target
        var pitchTarget: Float = asleep ? 0 : pitch.target
        var rollTarget: Float = 0
        var foldTarget: Float = 0
        var tailTarget: Float = 0

        if !asleep, time > nextLook {
            nextLook = time + random.range(2.8, 6.5)
            yawTarget = random.range(-1, 1) * 0.42 * energy
            pitchTarget = random.range(-0.1, 0.14) * energy
        }
        if let gaze, !asleep {
            yawTarget = max(-0.7, min(0.7, gaze.x * 0.75))
            pitchTarget = max(-0.35, min(0.3, -gaze.y * 0.4))
        }
        if time > nextEar {
            nextEar = time + random.range(asleep ? 4 : 1.8, asleep ? 9 : 5)
            let index = random.range(0, 1) > 0.5 ? 0 : 1
            ears[index].velocity += random.range(4, 9) * (asleep ? 0.6 : 1)
        }
        if time > nextTail {
            nextTail = time + random.range(asleep ? 6 : 3, asleep ? 12 : 7)
            tailUntil = time + random.range(1.4, 3.2)
        }
        if time < tailUntil { tailTarget = asleep ? 0.15 : 0.45 * energy }

        if let touched {
            switch touched {
            case .head:
                lidTarget = asleep ? 0.0 : 0.18
                rollTarget = -touchSide * 0.2
                pitchTarget = asleep ? -0.05 : -0.12
                foldTarget = 0.35
                tailTarget = max(tailTarget, asleep ? 0.2 : 0.7)
            case .ear:
                rollTarget = -touchSide * 0.14
                foldTarget = 0.2
                lidTarget = asleep ? 0.16 : 0.7
            case .back:
                lidTarget = asleep ? 0.25 : 0.75
                yawTarget = asleep ? 0 : touchSide * 0.5
                tailTarget = max(tailTarget, asleep ? 0.3 : 0.9)
            case .tail:
                lidTarget = asleep ? 0.45 : 1
                yawTarget = asleep ? 0.1 * touchSide : touchSide * 0.6
                tailTarget = 1
            }
        }
        if let reaction {
            let t = time - reactionStart
            let fade = smooth(0, 0.35, t) * smooth(reactionLength, reactionLength - 0.8, t)
            switch reaction {
            case .joyful:
                tailTarget = max(tailTarget, 1.5 * fade)
                rollTarget += sin(t * 3.4) * 0.13 * fade
                pitchTarget = 0.1 * fade * -1
                yawTarget = sin(t * 1.7) * 0.15 * fade
                lidTarget = mixf(lidTarget, 0.82, fade)
            case .calm:
                lidTarget = mixf(lidTarget, 0.12 + 0.55 * (0.5 - 0.5 * cos(t * 1.6)), fade)
                pitchTarget = 0.08 * fade
                yawTarget = 0
                tailTarget = max(tailTarget, 0.3 * fade)
            case .comforting:
                pitchTarget = 0.2 * fade
                rollTarget = 0.24 * fade
                yawTarget = 0
                foldTarget = 0.5 * fade
                lidTarget = mixf(lidTarget, 0.62, fade)
                tailTarget = max(tailTarget, 0.18 * fade)
            case .curious:
                rollTarget = sin(min(t, 1.2) / 1.2 * .pi * 0.5) * 0.3 * fade
                yawTarget = 0
                lidTarget = 1
            }
        }

        yaw.target = yawTarget
        pitch.target = pitchTarget
        roll.target = rollTarget
        earFold.target = foldTarget
        tailEnergy.target = tailTarget
        lids.target = lidTarget

        yaw.step(dt, stiffness: 5)
        pitch.step(dt, stiffness: 5)
        roll.step(dt, stiffness: 5.5)
        earFold.step(dt, stiffness: 8)
        tailEnergy.step(dt, stiffness: 4)
        lids.step(dt, stiffness: 9)
        hop.step(dt, stiffness: 11, damping: 0.42)
        for index in ears.indices { ears[index].step(dt, stiffness: 22, damping: 0.32) }

        if time > nextBlink, !asleep {
            blinkStart = time
            doubleBlink.toggle()
            nextBlink = time + (doubleBlink && random.range(0, 1) > 0.7 ? 0.32 : random.range(2.4, 6))
        }
        let sinceBlink = time - blinkStart
        let blink = sinceBlink < 0.26 ? smooth(0, 0.085, sinceBlink) * smooth(0.26, 0.12, sinceBlink) : 0
        let openness = max(0, min(1.05, lids.value)) * (1 - blink)

        var motion = PetMotion()
        motion.eyeOpenness = openness
        let breathRate: Float = asleep ? 1.35 : 1.9
        let breath = sin(time * breathRate) * 0.5 + 0.5
        let calmFactor: Float = reduceMotion ? 0.35 : 1
        let swell = breath * (asleep ? 0.034 : 0.024) * calmFactor
        motion.scales[Bone.spine.rawValue] = Vec3(1 + swell, 1 + swell * 0.9, 1)
        motion.scales[Bone.chest.rawValue] = Vec3(1 + swell, 1 + swell, 1 + swell * 0.3)
        motion.scales[Bone.pelvis.rawValue] = Vec3(1 + swell * 0.6, 1 + swell * 0.6, 1)
        motion.pupil = phase == .night || phase == .evening ? 0.78 : (reaction == .joyful || reaction == .curious ? 0.72 : 0.5)

        if reduceMotion {
            setLids(&motion, openness: max(0, min(1, lids.value)))
            return motion
        }

        motion.offset = Vec3(0, max(0, hop.value) * 0.9, 0)
        let bob = (breath - 0.5) * 0.018
        motion[.neck] = quat((yaw.value * 0.35) * 57.3, Vec3(0, 0, 1)) * quat((pitch.value * 0.4 + bob) * 57.3, Vec3(1, 0, 0))
        motion[.head] = quat(yaw.value * 0.65 * 57.3, Vec3(0, 1, 0)) * quat((pitch.value * 0.6 - bob * 0.4) * 57.3, Vec3(1, 0, 0)) * quat(roll.value * 57.3, Vec3(0, 0, 1))
        for (index, bone) in [Bone.earLeft, .earRight].enumerated() {
            let side: Float = index == 0 ? 1 : -1
            let flick = ears[index].value
            let droop = earFold.value
            motion[bone] = quat(-side * (droop * 26 + flick * 9), Vec3(0, 0, 1)) * quat(-droop * 24 + flick * 16, Vec3(1, 0, 0)) * quat(side * (flick * 14 - droop * 18), Vec3(0, 1, 0))
        }
        let speed: Float = kind == .dog ? 9.5 : 2.6
        tailPhase += dt * speed * (0.55 + 0.45 * min(1.6, tailEnergy.value))
        for (index, bone) in Bone.tails.enumerated() {
            let i = Float(index)
            let amplitude = (kind == .dog ? 11 - i * 1.2 : 4 + i * 2.6) * tailEnergy.value + 0.8
            let swing = sin(tailPhase - i * (kind == .dog ? 0.35 : 0.7)) * amplitude
            motion[bone] = quat(swing, Vec3(0, 1, 0)) * quat(sin(tailPhase * 0.6 - i * 0.5) * amplitude * (kind == .cat && index > 2 ? 0.5 : 0.08), Vec3(1, 0, 0))
        }
        let glance = Vec2(yaw.target - yaw.value, pitch.target - pitch.value)
        for bone in [Bone.eyeLeft, .eyeRight] {
            motion[bone] = quat(max(-14, min(14, glance.x * 34)), Vec3(0, 1, 0)) * quat(max(-9, min(9, glance.y * 28)), Vec3(1, 0, 0))
        }
        setLids(&motion, openness: openness)
        return motion
    }

    private func setLids(_ motion: inout PetMotion, openness: Float) {
        let upper: Float = kind == .cat ? 38 : 42
        let lower: Float = kind == .cat ? 31 : 34
        let closed: Float = -14
        let up = mixf(closed, upper, openness)
        let down = mixf(-closed, lower, openness)
        for bone in [Bone.eyeLeft, .eyeRight, .lidUpperLeft, .lidUpperRight, .lidLowerLeft, .lidLowerRight] {
            motion.scales[bone.rawValue] = Vec3(1, 1, mixf(0.86, 1, openness))
        }
        for bone in [Bone.lidUpperLeft, .lidUpperRight] { motion[bone] = quat(-up, Vec3(1, 0, 0)) }
        for bone in [Bone.lidLowerLeft, .lidLowerRight] { motion[bone] = quat(down, Vec3(1, 0, 0)) }
    }
}

extension PetSkeleton {
    func palette(_ motion: PetMotion) -> [Mat4] {
        var world = [Mat4](repeating: matrix_identity_float4x4, count: Bone.count)
        var palette = world
        for bone in Bone.allCases {
            let index = bone.rawValue
            let bind = frames[index]
            let parentWorld: Mat4
            let local: Mat4
            if let parent = bone.parent {
                parentWorld = world[parent.rawValue]
                local = frames[parent.rawValue].inverse * bind
            } else {
                parentWorld = Mat4(translation: motion.offset)
                local = bind
            }
            world[index] = parentWorld * local * Mat4(motion.rotations[index])
            palette[index] = world[index] * Mat4(scale: motion.scales[index]) * bind.inverse
        }
        return palette
    }
}
