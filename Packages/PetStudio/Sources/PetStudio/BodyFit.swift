import Foundation
import simd

struct BodyPose: Sendable {
    var transforms: [Mat4?]
    var trust: [Float]
    var unit: Float
}

enum BodyFit {
    static func fit(_ photo: PetPhoto, head: HeadPose, sculpt: PetSculpt) -> BodyPose {
        let canonical = sculpt.canonical
        let d = canonical.dimensions
        let unit = head.scale / d.headScale * (sculpt.shape.kind == .cat ? 1.22 : 1.18)
        var transforms = [Mat4?](repeating: nil, count: Bone.count)
        var trust = [Float](repeating: 0, count: Bone.count)

        func camera(_ p: Vec2, _ z: Float) -> Vec3 { Vec3(p.x, -p.y, z) }

        let headMap = Mat4(translation: Vec3(head.offset.x, -head.offset.y, 0)) * Mat4(rotation: head.rotation, translation: .zero) * Mat4(scale: Vec3(repeating: head.scale / d.headScale)) * canonical[.head].inverse
        for bone in Bone.allCases where bone == .head || bone.parent == .head {
            transforms[bone.rawValue] = headMap
            trust[bone.rawValue] = 1
        }

        func mean(_ names: [PetJoint], _ minimum: Float) -> Vec2? {
            let points = names.compactMap { photo.joint($0, minimum: minimum) }
            return points.isEmpty ? nil : points.reduce(.zero, +) / Float(points.count)
        }

        let forward = head.forward
        let headCenter = headMap.point(canonical[.head].origin)
        let frontElbows = mean([.leftFrontElbow, .rightFrontElbow], 0.35)
        let neckPoint = photo.joint(.neck, minimum: 0.25)
        let hips = mean([.leftBackElbow, .rightBackElbow], 0.35)
        let rump = photo.joint(.tailBottom, minimum: 0.35)
        let chestPoint: Vec3
        var chestTrust: Float = 0.75
        if let frontElbows, let neckPoint {
            chestPoint = camera(neckPoint * 0.55 + frontElbows * 0.45, headCenter.z - 0.35 * unit)
            chestTrust = 0.9
        } else if let anchor = frontElbows ?? neckPoint {
            chestPoint = camera(anchor, headCenter.z - 0.35 * unit)
        } else {
            let down = head.rotation.act(Vec3(0, -1, 0))
            chestPoint = headCenter + simd_normalize(Vec3(down.x * 0.5, -1, -0.3)) * unit * 0.95
        }
        let shoulderLine = canonical[.chest].origin
        let hipLine = canonical[.pelvis].origin
        let span = simd_length(shoulderLine - hipLine) * unit
        var backward: Vec3
        var pelvisTrust: Float = 0
        if let end = rump ?? hips {
            let target = (rump != nil && hips != nil) ? (rump! * 0.6 + hips! * 0.4) : end
            let flat = Vec2(target.x, -target.y) - Vec2(chestPoint.x, chestPoint.y)
            let length = simd_length(flat)
            let depth = length < span ? -sqrt(span * span - length * length) * (forward.z > -0.2 ? 1 : -1) : 0
            backward = Vec3(flat.x, flat.y, depth)
            pelvisTrust = 0.85
        } else {
            backward = Vec3(-forward.x * 0.6, -0.95, -max(0.25, forward.z) * 0.75) * span
        }
        let axis = simd_normalize(-backward)
        let heading = simd_normalize(Vec3(axis.x + forward.x * 0.35, 0, axis.z + forward.z * 0.35) + Vec3(0, 0, 1e-3))
        let dorsal = Vec3(0, 1, 0) - heading * max(0, axis.y) * 1.2
        let torsoCanonical = frame(origin: shoulderLine, axis: shoulderLine - hipLine, up: Vec3(0, 1, 0))
        let torsoTarget = frame(origin: chestPoint, axis: axis, up: dorsal)

        var girth: Float = 1
        if pelvisTrust > 0 {
            let middle3 = chestPoint + backward * 0.5
            let middle = Vec2(middle3.x, -middle3.y)
            let direction = simd_normalize(Vec2(backward.x, -backward.y) + Vec2(1e-3, 0))
            let across = Vec2(-direction.y, direction.x)
            if photo.inside(middle), simd_length(Vec2(backward.x, backward.y)) > span * 0.5 {
                var reach: Float = 0
                for sign in [Float(1), -1] {
                    var t: Float = 0
                    while t < unit * 1.4, photo.inside(middle + across * t * sign) { t += 1 }
                    reach += t
                }
                girth = max(0.75, min(1.45, reach / (1.16 * unit)))
            }
        }
        let stretch = pelvisTrust > 0 ? max(0.6, min(1.5, simd_length(backward) / span)) : 1
        let torso = torsoTarget * Mat4(scale: Vec3(girth, girth, stretch) * unit) * torsoCanonical.inverse
        for bone in [Bone.pelvis, .spine, .chest] {
            transforms[bone.rawValue] = torso
        }
        trust[Bone.chest.rawValue] = chestTrust
        trust[Bone.spine.rawValue] = max(0.45, pelvisTrust)
        trust[Bone.pelvis.rawValue] = pelvisTrust > 0 ? pelvisTrust : 0.3

        func segment(_ bone: Bone, _ a: Vec3, _ b: Vec3, up canonicalUp: Vec3, _ targetUp: Vec3, thickness: Float) -> Mat4 {
            let start = canonical[bone].origin
            let end = canonical.end(bone)
            let from = frame(origin: start, axis: end - start, up: canonicalUp)
            let to = frame(origin: a, axis: b - a, up: targetUp)
            let ratio = simd_length(b - a) / max(simd_length(end - start), 1e-3)
            return to * Mat4(scale: Vec3(thickness, thickness, ratio)) * from.inverse
        }

        let neckStart = torso.point(canonical[.neck].origin)
        let neckEnd = headMap.point(canonical.end(.neck))
        transforms[Bone.neck.rawValue] = segment(.neck, neckStart, neckEnd, up: Vec3(0, 0.3, -1), -forward + Vec3(0, 0.3, 0), thickness: unit * 1.05)
        trust[Bone.neck.rawValue] = 0.9

        let chains: [(Bone, Bone, Bone, Bone?, PetJoint, PetJoint, PetJoint)] = [
            (.upperArmLeft, .forearmLeft, .handLeft, nil, .leftFrontElbow, .leftFrontKnee, .leftFrontPaw),
            (.upperArmRight, .forearmRight, .handRight, nil, .rightFrontElbow, .rightFrontKnee, .rightFrontPaw),
            (.thighLeft, .shinLeft, .metatarsalLeft, .footLeft, .leftBackElbow, .leftBackKnee, .leftBackPaw),
            (.thighRight, .shinRight, .metatarsalRight, .footRight, .rightBackElbow, .rightBackKnee, .rightBackPaw)
        ]
        for (upper, middle, lower, foot, topJoint, midJoint, endJoint) in chains {
            let root = torso.point(canonical[upper].origin)
            let isFront = foot == nil
            guard isFront || pelvisTrust > 0 else { continue }
            guard let top = photo.joint(topJoint, minimum: 0.35) else { continue }
            let z = root.z
            let elbow = camera(top, z)
            transforms[upper.rawValue] = segment(upper, root, elbow, up: Vec3(0, 0, 1), heading, thickness: unit)
            trust[upper.rawValue] = 0.7
            guard let mid = photo.joint(midJoint, minimum: 0.35) else { continue }
            let joint = camera(mid, z)
            transforms[middle.rawValue] = segment(middle, elbow, joint, up: Vec3(0, 0, 1), heading, thickness: unit)
            trust[middle.rawValue] = 0.8
            guard let end = photo.joint(endJoint, minimum: 0.35) else { continue }
            let paw = camera(end, z)
            transforms[lower.rawValue] = segment(lower, joint, paw, up: Vec3(0, 0, 1), heading, thickness: unit)
            trust[lower.rawValue] = 0.85
            if let foot {
                transforms[foot.rawValue] = segment(foot, paw, paw + heading * unit * 0.18, up: Vec3(0, 1, 0), Vec3(0, 1, 0), thickness: unit)
                trust[foot.rawValue] = 0.85
            }
        }
        if let base = photo.joint(.tailBottom, minimum: 0.4), let middle = photo.joint(.tailMiddle, minimum: 0.4), let tip = photo.joint(.tailTop, minimum: 0.4) {
            let z = torso.point(canonical[.tail0].origin).z
            func along(_ t: Float) -> Vec3 {
                let p = t < 0.5 ? base + (middle - base) * t * 2 : middle + (tip - middle) * (t - 0.5) * 2
                return camera(p, z)
            }
            for (index, bone) in Bone.tails.enumerated() {
                let a = along(Float(index) / 5)
                let b = along(Float(index + 1) / 5)
                if simd_length(b - a) < 1 { continue }
                transforms[bone.rawValue] = segment(bone, a, b, up: Vec3(0, 1, 0.01), Vec3(0, 1, 0.3), thickness: unit)
                trust[bone.rawValue] = 0.7
            }
        }
        return BodyPose(transforms: transforms, trust: trust, unit: unit)
    }

    static func proportions(_ photo: PetPhoto, head: HeadPose, shape: inout PetShape, hints: PetHints) {
        let d = PetDimensions(shape)
        let unit = head.scale / d.headScale * (shape.kind == .cat ? 1.22 : 1.18)
        func length(_ a: PetJoint, _ b: PetJoint, _ c: PetJoint) -> Float? {
            guard let p = photo.joint(a, minimum: 0.45), let q = photo.joint(b, minimum: 0.45), let r = photo.joint(c, minimum: 0.45) else { return nil }
            return (simd_length(q - p) + simd_length(r - q)) / unit
        }
        let legs = [length(.leftFrontElbow, .leftFrontKnee, .leftFrontPaw), length(.rightFrontElbow, .rightFrontKnee, .rightFrontPaw)].compactMap { $0 }
        var leg = hints.legLength ?? 1
        if let measured = legs.max() {
            let ratio = max(0.6, min(1.3, measured / ((d.legFront.fore + d.legFront.hand) * 1.05)))
            leg = hints.legLength == nil ? mixf(1, ratio, 0.6) : mixf(leg, ratio, 0.35)
        }
        shape.legLength = leg
        shape.legThickness = mixf(1, 1 / max(0.6, leg), 0.4)
        shape.bodyLength = hints.bodyLength ?? 1
        shape.girth = hints.girth ?? 1
        shape.furLength = hints.furLength ?? shape.furLength
        shape.tailThickness = 0.85 + shape.furLength * 0.6
        var tail = hints.tailLength ?? 1
        if let base = photo.joint(.tailBottom, minimum: 0.6), let middle = photo.joint(.tailMiddle, minimum: 0.6), let tip = photo.joint(.tailTop, minimum: 0.6) {
            let measured = (simd_length(middle - base) + simd_length(tip - middle)) / unit / (shape.kind == .cat ? 2.5 : 1.9)
            tail = max(tail * 0.8, min(tail * 1.25, measured))
        }
        shape.tailLength = tail
        shape.tailCurl = hints.tailCurl ?? shape.tailCurl
    }
}
