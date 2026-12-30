import Foundation
import simd

struct Primitive: Sendable {
    enum Form: Sendable {
        case cone
        case ellipsoid
    }

    var form: Form
    var bone: Bone
    var a: Vec3
    var b: Vec3
    var ra: Float
    var rb: Float
    var inverse: Mat4
    var radii: Vec3
    var blend: Float
    var carves: Bool
    var center: Vec3
    var bound: Float

    @inline(__always) func distance(_ p: Vec3) -> Float {
        switch form {
        case .cone:
            let pa = p - a
            let ba = b - a
            let h = clamp01(simd_dot(pa, ba) / max(simd_dot(ba, ba), 1e-6))
            return simd_length(pa - ba * h) - mixf(ra, rb, h)
        case .ellipsoid:
            let q = inverse.point(p)
            let k0 = simd_length(q / radii)
            let k1 = simd_length(q / (radii * radii))
            return k0 < 1e-4 ? -radii.min() : k0 * (k0 - 1) / k1
        }
    }
}

struct PetSculpt: Sendable {
    let shape: PetShape
    let pose: PetPose
    let skeleton: PetSkeleton
    let canonical: PetSkeleton
    let toCanonical: [Mat4]
    let primitives: [Primitive]
    let layout: FaceLayout

    init(shape: PetShape, pose: PetPose) {
        self.shape = shape
        self.pose = pose
        skeleton = PetSkeleton(shape: shape, pose: pose)
        canonical = PetSkeleton(shape: shape, pose: .stand)
        layout = FaceLayout(shape)
        var maps: [Mat4] = []
        for bone in Bone.allCases {
            maps.append(canonical[bone] * skeleton[bone].inverse)
        }
        toCanonical = maps
        primitives = Self.primitives(shape: shape, pose: pose, skeleton: skeleton, layout: layout)
    }

    private static func primitives(shape: PetShape, pose: PetPose, skeleton: PetSkeleton, layout: FaceLayout) -> [Primitive] {
        var list: [Primitive] = []
        let d = skeleton.dimensions
        let isCat = shape.kind == .cat
        let g = shape.girth

        func cone(_ bone: Bone, _ a: Vec3, _ b: Vec3, _ ra: Float, _ rb: Float, _ blend: Float, carves: Bool = false) {
            list.append(Primitive(form: .cone, bone: bone, a: a, b: b, ra: ra, rb: rb, inverse: matrix_identity_float4x4, radii: .zero, blend: blend, carves: carves, center: (a + b) * 0.5, bound: simd_length(a - b) * 0.5 + max(ra, rb)))
        }

        func egg(_ bone: Bone, _ local: Mat4, _ radii: Vec3, _ blend: Float, carves: Bool = false) {
            list.append(Primitive(form: .ellipsoid, bone: bone, a: .zero, b: .zero, ra: 0, rb: 0, inverse: local.inverse, radii: radii, blend: blend, carves: carves, center: local.origin, bound: radii.max()))
        }

        func along(_ bone: Bone, _ t: Float, _ offset: Vec3 = .zero) -> Vec3 {
            let start = skeleton[bone].origin
            let point = start + (skeleton.end(bone) - start) * t
            return point + skeleton[bone].direction(offset)
        }

        let flat: Float = pose == .lie || pose == .sleep ? 1.08 : 1
        let hipR: Float = (isCat ? 0.56 : 0.55) * g
        let bellyR: Float = (isCat ? 0.58 : 0.56) * g
        let chestR: Float = (isCat ? 0.55 : 0.62) * g
        let pelvis = skeleton[.pelvis]
        egg(.pelvis, pelvis * Mat4(translation: Vec3(0, -0.02, 0.05)), Vec3(hipR * 0.98 * flat, hipR, hipR * 1.15), 0.3)
        let spineLength = simd_length(skeleton.end(.pelvis) - pelvis.origin)
        egg(.pelvis, pelvis * Mat4(translation: Vec3(0, -0.06, spineLength * 0.6)), Vec3(bellyR * 0.95 * flat, bellyR * 0.98, spineLength * 0.75), 0.35)
        let spine = skeleton[.spine]
        let chestLength = simd_length(skeleton.end(.spine) - spine.origin)
        egg(.spine, spine * Mat4(translation: Vec3(0, -0.07, chestLength * 0.35)), Vec3(bellyR * 0.95 * flat, bellyR * 1.02, chestLength * 0.75), 0.35)
        let chest = skeleton[.chest]
        egg(.chest, Mat4(translation: chest.origin) * Mat4(rotation: simd_quatf(simd_float3x3(columns: (spine.columns.0.xyz, spine.columns.1.xyz, spine.columns.2.xyz))), translation: .zero) * Mat4(translation: Vec3(0, -0.08, 0)), Vec3(chestR * 0.92, chestR * 1.05, chestR * 1.05), 0.32)
        let neckR: Float = isCat ? 0.33 : 0.35
        cone(.chest, chest.origin + chest.direction(Vec3(0, 0, 0.06)), skeleton.end(.chest), chestR * 0.72, neckR * 1.18, 0.3)
        let headScale = d.headScale
        cone(.neck, skeleton[.neck].origin, skeleton.end(.neck), neckR * 1.12, neckR * 0.98 * headScale, 0.25)

        for side in [Float(1), -1] {
            let left = side > 0
            let upper: Bone = left ? .upperArmLeft : .upperArmRight
            let fore: Bone = left ? .forearmLeft : .forearmRight
            let hand: Bone = left ? .handLeft : .handRight
            let thigh: Bone = left ? .thighLeft : .thighRight
            let shin: Bone = left ? .shinLeft : .shinRight
            let meta: Bone = left ? .metatarsalLeft : .metatarsalRight
            let foot: Bone = left ? .footLeft : .footRight
            let k = shape.legThickness
            cone(upper, along(upper, 0.05), along(upper, 1), 0.27 * k, 0.19 * k, 0.16)
            cone(fore, along(fore, 0), along(fore, 1), 0.185 * k, 0.138 * k, 0.1)
            cone(hand, along(hand, 0), along(hand, 0.85), 0.138 * k, 0.15 * k, 0.07)
            let pawR: Float = (isCat ? 0.165 : 0.17) * k
            let handEnd = skeleton.end(hand)
            egg(hand, Mat4(translation: handEnd + Vec3(0, -0.02, 0.1)), Vec3(pawR * 1.05, pawR * 0.86, pawR * 1.35), 0.08)
            for toe in 0..<4 {
                let offset = (Float(toe) - 1.5) / 1.5
                egg(hand, Mat4(translation: handEnd + Vec3(offset * pawR * 0.68, -0.05, 0.1 + pawR * (1.05 - 0.22 * offset * offset))), Vec3(pawR * 0.34, pawR * 0.5, pawR * 0.46), 0.03)
            }
            cone(thigh, along(thigh, 0.12), along(thigh, 0.95), (isCat ? 0.42 : 0.41) * (0.5 + 0.5 * k) * (0.6 + 0.4 * g), 0.25 * k, 0.16)
            cone(shin, along(shin, 0), along(shin, 1), 0.23 * k, 0.135 * k, 0.1)
            cone(meta, along(meta, 0), along(meta, 1), 0.135 * k, 0.135 * k, 0.07)
            let ball = skeleton[foot].origin
            let toward = simd_normalize(Vec3(skeleton.end(foot).x - ball.x, 0, skeleton.end(foot).z - ball.z))
            let across = simd_cross(Vec3(0, 1, 0), toward)
            let footFrame = Mat4(columns: (Vec4(across, 0), Vec4(0, 1, 0, 0), Vec4(toward, 0), Vec4(ball + Vec3(0, 0, 0) + toward * 0.08, 1)))
            egg(foot, footFrame, Vec3(pawR, pawR * 0.84, pawR * 1.4), 0.08)
            for toe in 0..<4 {
                let offset = (Float(toe) - 1.5) / 1.5
                egg(foot, footFrame * Mat4(translation: Vec3(offset * pawR * 0.66, -0.03, pawR * (1.08 - 0.22 * offset * offset))), Vec3(pawR * 0.33, pawR * 0.5, pawR * 0.45), 0.03)
            }
        }

        let tailR: Float = (isCat ? 0.13 : 0.13) * shape.tailThickness
        for (index, bone) in Bone.tails.enumerated() {
            let t0 = Float(index) / 5
            let t1 = Float(index + 1) / 5
            let taper: (Float) -> Float = { isCat ? mixf(1.15, 0.78, $0) : mixf(1.25, 0.5, $0) }
            cone(bone, along(bone, 0), along(bone, 1), tailR * taper(t0), tailR * taper(t1), index == 0 ? 0.14 : 0.05)
        }

        let head = skeleton[.head] * Mat4(scale: Vec3(repeating: headScale))
        let s = headScale
        func headEgg(_ c: Vec3, _ r: Vec3, _ blend: Float, _ turn: simd_quatf = quat(0, Vec3(0, 1, 0)), carves: Bool = false) {
            let local = Mat4(translation: skeleton[.head].point(c * s)) * Mat4(rotation: skeleton[.head].rotation * turn, translation: .zero)
            egg(.head, local, r * s, blend * s, carves: carves)
        }
        func headCone(_ a: Vec3, _ b: Vec3, _ ra: Float, _ rb: Float, _ blend: Float, carves: Bool = false) {
            cone(.head, head.point(a), head.point(b), ra * s, rb * s, blend * s, carves: carves)
        }
        let w = shape.skullWidth
        let nose = layout.nose
        let mw = shape.muzzleWidth
        if isCat {
            headEgg(Vec3(0, 0.1, -0.04), Vec3(0.47 * w, 0.42, 0.47), 0.2)
            headEgg(Vec3(0, 0.17, 0.16), Vec3(0.34 * w, 0.27, 0.28), 0.14)
            for side in [Float(1), -1] {
                headEgg(Vec3(side * 0.285 * w, -0.13, 0.13), Vec3(0.25, 0.235, 0.26) * shape.cheekFullness, 0.16)
                headEgg(Vec3(side * 0.085 * mw, nose.y - 0.07, nose.z - 0.095), Vec3(0.115 * mw, 0.09, 0.105), 0.055)
            }
            headCone(Vec3(0, 0.1, 0.33), Vec3(0, nose.y + 0.055, nose.z - 0.075), 0.15, 0.072 * mw, 0.1)
            headEgg(Vec3(0, nose.y - 0.17, nose.z - 0.16), Vec3(0.12 * mw, 0.085, 0.11), 0.07)
            headEgg(Vec3(0, -0.2, 0.18), Vec3(0.24, 0.17, 0.26), 0.12)
            headEgg(nose + Vec3(0, 0.0, -0.028), Vec3(0.058, 0.04, 0.045) * shape.noseSize, 0.02)
            headCone(nose + Vec3(0, -0.045, 0.012), Vec3(0, nose.y - 0.118, nose.z - 0.004), 0.006, 0.007, 0.012, carves: true)
            for side in [Float(1), -1] {
                headCone(Vec3(side * 0.008, nose.y - 0.126, nose.z - 0.006), Vec3(side * 0.075 * mw, nose.y - 0.138, nose.z - 0.05), 0.009, 0.007, 0.014, carves: true)
                headCone(Vec3(side * 0.075 * mw, nose.y - 0.138, nose.z - 0.05), Vec3(side * 0.15 * mw, nose.y - 0.092, nose.z - 0.15), 0.007, 0.004, 0.014, carves: true)
                headEgg(nose + Vec3(side * 0.03, -0.012, 0.012) * shape.noseSize, Vec3(0.012, 0.009, 0.012) * shape.noseSize, 0.008, carves: true)
            }
        } else {
            let m = shape.muzzleLength
            headEgg(Vec3(0, 0.1, -0.06), Vec3(0.44 * w, 0.4, 0.48), 0.2)
            headEgg(Vec3(0, 0.19, 0.17), Vec3(0.31 * w, 0.23, 0.26), 0.13)
            for side in [Float(1), -1] {
                headEgg(Vec3(side * 0.25 * w, -0.1, 0.14), Vec3(0.21, 0.23, 0.26) * shape.cheekFullness, 0.16)
                headEgg(Vec3(side * 0.095 * mw, nose.y - 0.085, nose.z - 0.13), Vec3(0.115 * mw, 0.11, 0.16), 0.07)
                headEgg(Vec3(side * 0.15 * w, 0.215, 0.36), Vec3(0.085, 0.05, 0.07), 0.08)
            }
            headCone(Vec3(0, 0.0, 0.32), Vec3(0, nose.y + 0.005, nose.z - 0.13), 0.225 * mw, 0.125 * mw, 0.13)
            headCone(Vec3(0, -0.2, 0.2), Vec3(0, nose.y - 0.2, nose.z - 0.2), 0.17 * mw, 0.085 * mw, 0.09)
            headEgg(Vec3(0, nose.y - 0.215, nose.z - 0.17), Vec3(0.095 * mw, 0.065, 0.11), 0.06)
            headEgg(nose + Vec3(0, 0, -0.05), Vec3(0.098, 0.073, 0.075) * shape.noseSize, 0.022)
            headCone(nose + Vec3(0, -0.07, 0.0), Vec3(0, nose.y - 0.15, nose.z - 0.035), 0.007, 0.008, 0.014, carves: true)
            for side in [Float(1), -1] {
                headCone(Vec3(side * 0.012, nose.y - 0.17, nose.z - 0.035), Vec3(side * 0.1 * mw, nose.y - 0.18, nose.z - 0.12), 0.01, 0.009, 0.02, carves: true)
                headCone(Vec3(side * 0.1 * mw, nose.y - 0.18, nose.z - 0.12), Vec3(side * 0.2 * mw, nose.y - 0.1, nose.z - 0.3 * min(1.2, m) - 0.12), 0.01, 0.006, 0.02, carves: true)
                headEgg(nose + Vec3(side * 0.048, -0.008, 0.018) * shape.noseSize, Vec3(0.021, 0.017, 0.02) * shape.noseSize, 0.012, carves: true)
            }
        }
        for side in [Float(1), -1] {
            let eye = layout.eye(side)
            let forward = layout.eyeRotation(side).act(Vec3(0, 0, 1))
            headEgg(eye + forward * layout.eyeRadius * 0.62, Vec3(1.0, 0.82, 0.6) * layout.eyeRadius, 0.05, layout.eyeRotation(side), carves: true)
        }
        return list
    }

    @inline(__always) func distance(_ p: Vec3) -> Float {
        var d: Float = 1e3
        for item in primitives {
            let near = simd_length(p - item.center) - item.bound
            if item.carves {
                if near > 0.1 { continue }
                let cut = -item.distance(p)
                let k = item.blend
                let h = clamp01(0.5 - 0.5 * (d - cut) / k)
                d = mixf(d, cut, h) + k * h * (1 - h)
            } else {
                if near > d + item.blend { continue }
                let next = item.distance(p)
                let k = item.blend
                let h = clamp01(0.5 + 0.5 * (d - next) / k)
                d = mixf(d, next, h) - k * h * (1 - h)
            }
        }
        return d
    }

    func normal(_ p: Vec3) -> Vec3 {
        let e: Float = 0.006
        let g = Vec3(
            distance(p + Vec3(e, 0, 0)) - distance(p - Vec3(e, 0, 0)),
            distance(p + Vec3(0, e, 0)) - distance(p - Vec3(0, e, 0)),
            distance(p + Vec3(0, 0, e)) - distance(p - Vec3(0, 0, e))
        )
        let length = simd_length(g)
        return length > 1e-7 ? g / length : Vec3(0, 1, 0)
    }

    func occlusion(_ p: Vec3, _ n: Vec3) -> Float {
        var total: Float = 0
        var weight: Float = 1
        for step in 1...5 {
            let h = 0.05 * Float(step) * Float(step) * 0.55 + 0.02
            total += max(0, h - distance(p + n * h)) * weight / h
            weight *= 0.72
        }
        return clamp01(1 - total * 0.42)
    }

    func weights(_ p: Vec3) -> (SIMD4<UInt8>, Vec4) {
        var nearest = [Float](repeating: .greatestFiniteMagnitude, count: Bone.count)
        for item in primitives where !item.carves {
            let index = item.bone.rawValue
            nearest[index] = min(nearest[index], item.distance(p))
        }
        var best = 0
        for index in 1..<Bone.count where nearest[index] < nearest[best] { best = index }
        let dominant = Bone(rawValue: best) ?? .pelvis
        let tau: Float = 0.085
        var picks: [(Int, Float)] = []
        for index in 0..<Bone.count where nearest[index] < 10 {
            guard let bone = Bone(rawValue: index), Bone.touches(dominant, bone) else { continue }
            let w = exp(-(nearest[index] - nearest[best]) / tau)
            if w > 0.02 { picks.append((index, w)) }
        }
        picks.sort { $0.1 > $1.1 }
        var bones = SIMD4<UInt8>(repeating: UInt8(best))
        var values = Vec4(repeating: 0)
        for (slot, pick) in picks.prefix(4).enumerated() {
            bones[slot] = UInt8(pick.0)
            values[slot] = pick.1
        }
        return (bones, values / values.sum())
    }

    var bounds: (Vec3, Vec3) {
        var low = Vec3(repeating: .greatestFiniteMagnitude)
        var high = Vec3(repeating: -.greatestFiniteMagnitude)
        for item in primitives where !item.carves {
            switch item.form {
            case .cone:
                low = simd_min(low, simd_min(item.a - item.ra, item.b - item.rb))
                high = simd_max(high, simd_max(item.a + item.ra, item.b + item.rb))
            case .ellipsoid:
                low = simd_min(low, item.center - item.bound)
                high = simd_max(high, item.center + item.bound)
            }
        }
        return (low - 0.12, high + 0.12)
    }
}

extension Vec4 {
    var xyz: Vec3 { Vec3(x, y, z) }
}

extension Mat4 {
    var rotation: simd_quatf {
        simd_quatf(simd_float3x3(columns: (simd_normalize(columns.0.xyz), simd_normalize(columns.1.xyz), simd_normalize(columns.2.xyz))))
    }
}
