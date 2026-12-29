import Foundation
import simd

struct HeadPose: Sendable {
    var rotation: simd_quatf
    var scale: Float
    var offset: Vec2
    var error: Float

    @inline(__always) func project(_ q: Vec3) -> Vec2 {
        let r = rotation.act(q) * scale
        return Vec2(r.x + offset.x, offset.y - r.y)
    }

    func unproject(_ d: Vec2) -> Vec3 {
        rotation.inverse.act(Vec3(d.x, -d.y, 0) / scale)
    }

    var forward: Vec3 { rotation.act(Vec3(0, 0, 1)) }
}

public struct PetHints: Sendable, Equatable {
    public var muzzleLength: Float?
    public var legLength: Float?
    public var bodyLength: Float?
    public var girth: Float?
    public var furLength: Float?
    public var earStyle: EarStyle?
    public var tailLength: Float?
    public var tailCurl: Float?

    public init(muzzleLength: Float? = nil, legLength: Float? = nil, bodyLength: Float? = nil, girth: Float? = nil, furLength: Float? = nil, earStyle: EarStyle? = nil, tailLength: Float? = nil, tailCurl: Float? = nil) {
        self.muzzleLength = muzzleLength
        self.legLength = legLength
        self.bodyLength = bodyLength
        self.girth = girth
        self.furLength = furLength
        self.earStyle = earStyle
        self.tailLength = tailLength
        self.tailCurl = tailCurl
    }
}

enum HeadFit {
    static func fit(_ photo: PetPhoto, shape base: PetShape) -> (HeadPose, PetShape)? {
        guard let nose = photo.joint(.nose, minimum: 0.3) else { return nil }
        let leftEye = photo.joint(.leftEye, minimum: 0.3)
        let rightEye = photo.joint(.rightEye, minimum: 0.3)
        guard let anyEye = leftEye ?? rightEye else { return nil }
        var observed: [(PetJoint, Vec2, Float)] = [(.nose, nose, 1)]
        if let leftEye { observed.append((.leftEye, leftEye, 1.2)) }
        if let rightEye { observed.append((.rightEye, rightEye, 1.2)) }
        if let p = photo.joint(.leftEarBottom, minimum: 0.4) { observed.append((.leftEarBottom, p, 0.4)) }
        if let p = photo.joint(.rightEarBottom, minimum: 0.4) { observed.append((.rightEarBottom, p, 0.4)) }
        guard observed.count >= 3 else { return nil }

        func model(_ joint: PetJoint, _ shape: PetShape) -> Vec3 {
            let layout = FaceLayout(shape)
            func eye(_ side: Float) -> Vec3 { layout.eye(side) + layout.eyeRotation(side).act(Vec3(0, 0, 1)) * layout.eyeRadius * 0.9 }
            switch joint {
            case .leftEye: return eye(1)
            case .rightEye: return eye(-1)
            case .leftEarBottom: return layout.earBase(1) + Vec3(0.02, 0, 0.06)
            case .rightEarBottom: return layout.earBase(-1) + Vec3(-0.02, 0, 0.06)
            default: return layout.nose
            }
        }

        let extent = observed.map(\.1).reduce((Vec2(repeating: .greatestFiniteMagnitude), Vec2(repeating: -.greatestFiniteMagnitude))) { (simd_min($0.0, $1), simd_max($0.1, $1)) }
        let size = max(8, simd_length(extent.1 - extent.0))
        let eyes: Vec2
        if let leftEye, let rightEye { eyes = (leftEye + rightEye) * 0.5 } else { eyes = anyEye }
        let shapeCount = 5
        func decode(_ v: [Float]) -> (HeadPose, PetShape) {
            var shape = base
            shape.eyeSpacing = base.eyeSpacing * exp(v[6])
            shape.noseDrop = base.noseDrop * exp(v[7])
            shape.muzzleLength = base.muzzleLength * exp(v[8])
            shape.eyeHeight = base.eyeHeight + v[9]
            shape.skullWidth = base.skullWidth * exp(v[10])
            let rotation = quat(v[2] * 57.2958, Vec3(0, 0, 1)) * quat(v[1] * 57.2958, Vec3(1, 0, 0)) * quat(v[0] * 57.2958, Vec3(0, 1, 0))
            return (HeadPose(rotation: rotation, scale: size * exp(v[3]), offset: eyes + Vec2(v[4], v[5]) * size, error: 0), shape)
        }
        let isCat = base.kind == .cat
        let priors: [Float] = [0.12, 0.5, 0.18, 0.04, 0, 0, 1.6, 1.8, isCat ? 6 : 2.2, 9, 2.2]
        func residuals(_ v: [Float]) -> [Float] {
            let (pose, shape) = decode(v)
            var r: [Float] = []
            for (joint, point, weight) in observed {
                let e = (pose.project(model(joint, shape)) - point) / size * weight * 6
                r.append(e.x)
                r.append(e.y)
            }
            for index in v.indices { r.append(v[index] * priors[index]) }
            return r
        }
        func cost(_ v: [Float]) -> Float { residuals(v).reduce(0) { $0 + $1 * $1 } }
        var best: ([Float], Float)?
        for startYaw in [Float(-1.1), -0.5, 0, 0.5, 1.1] {
            var v = [Float](repeating: 0, count: 6 + shapeCount)
            v[0] = startYaw
            var lambda: Float = 0.05
            var current = cost(v)
            for _ in 0..<60 {
                let r0 = residuals(v)
                let n = v.count
                var jacobian = [[Float]](repeating: [], count: n)
                for index in 0..<n {
                    var w = v
                    w[index] += 1e-3
                    let r1 = residuals(w)
                    jacobian[index] = zip(r1, r0).map { ($0 - $1) / 1e-3 }
                }
                var a = [[Float]](repeating: [Float](repeating: 0, count: n + 1), count: n)
                for i in 0..<n {
                    for j in 0..<n { a[i][j] = zip(jacobian[i], jacobian[j]).reduce(0) { $0 + $1.0 * $1.1 } }
                    a[i][i] *= 1 + lambda
                    a[i][i] += 1e-6
                    a[i][n] = -zip(jacobian[i], r0).reduce(0) { $0 + $1.0 * $1.1 }
                }
                guard let step = solve(&a) else { break }
                let next = zip(v, step).map { $0 + max(-0.4, min(0.4, $1)) }
                let value = cost(next)
                if value < current {
                    let gain = current - value
                    v = next
                    current = value
                    lambda = max(1e-4, lambda * 0.4)
                    if gain < 1e-7 { break }
                } else {
                    lambda *= 4
                    if lambda > 1e4 { break }
                }
            }
            if best == nil || current < best!.1 { best = (v, current) }
        }
        guard let best else { return nil }
        var (pose, shape) = decode(best.0)
        var error: Float = 0
        for (joint, point, _) in observed { error = max(error, simd_length(pose.project(model(joint, shape)) - point) / size) }
        pose.error = error
        shape.eyeSpacing = max(0.82, min(1.2, shape.eyeSpacing))
        shape.noseDrop = max(0.55, min(1.6, shape.noseDrop))
        shape.muzzleLength = max(isCat ? 0.6 : 0.3, min(isCat ? 1.3 : 1.5, shape.muzzleLength))
        shape.eyeHeight = max(-0.06, min(0.07, shape.eyeHeight))
        shape.skullWidth = max(0.86, min(1.18, shape.skullWidth))
        return (pose, shape)
    }

    static func solve(_ a: inout [[Float]]) -> [Float]? {
        let n = a.count
        for i in 0..<n {
            var pivot = i
            for r in (i + 1)..<max(n, i + 1) where abs(a[r][i]) > abs(a[pivot][i]) { pivot = r }
            if abs(a[pivot][i]) < 1e-12 { return nil }
            a.swapAt(i, pivot)
            for r in (i + 1)..<max(n, i + 1) {
                let f = a[r][i] / a[i][i]
                if f == 0 { continue }
                for c in i...n { a[r][c] -= f * a[i][c] }
            }
        }
        var x = [Float](repeating: 0, count: n)
        for i in stride(from: n - 1, through: 0, by: -1) {
            var sum = a[i][n]
            for c in (i + 1)..<max(n, i + 1) { sum -= a[i][c] * x[c] }
            x[i] = sum / a[i][i]
        }
        return x
    }

    static func ears(_ photo: PetPhoto, pose: HeadPose, shape: inout PetShape, hints: PetHints) {
        var lengths: [Float] = []
        var spreads: [Float] = []
        var votes: [EarStyle: Float] = [:]
        var widths: [Float] = []
        let sides: [(Float, PetJoint, PetJoint, PetJoint)] = [(1, .leftEarBottom, .leftEarMiddle, .leftEarTop), (-1, .rightEarBottom, .rightEarMiddle, .rightEarTop)]
        for (side, bottom, middle, top) in sides {
            guard let b = photo.joint(bottom, minimum: 0.45), let t = photo.joint(top, minimum: 0.45) else { continue }
            let v = pose.unproject(t - b)
            let up = v.y
            let length = simd_length(Vec2(v.x, v.y))
            guard length > 0.05 else { continue }
            let facing = pose.forward.z
            let nearSide = side * pose.forward.x < 0.35
            let weight: Float = nearSide ? 1 : 0.35
            let m = photo.joint(middle, minimum: 0.3).map { pose.unproject($0 - b) }
            if up > length * 0.35 {
                if let m, m.y > up * 0.95 { votes[.folded, default: 0] += weight } else { votes[.erect, default: 0] += weight }
                spreads.append(atan2(side * v.x, v.y) * 57.2958)
            } else if up > -length * 0.25 {
                votes[.folded, default: 0] += weight
            } else {
                votes[.dropped, default: 0] += weight
            }
            if facing > 0.5 || nearSide { lengths.append(length) }
            if up > length * 0.35, let mid = photo.joint(middle, minimum: 0.4) {
                let axis = simd_normalize(t - b)
                let across = Vec2(-axis.y, axis.x)
                var span: Float = 0
                for direction in [Float(1), -1] {
                    var d: Float = 0
                    while d < pose.scale * 0.35, photo.inside(mid + across * d * direction) { d += 1 }
                    span += d
                }
                widths.append(span / pose.scale)
            }
        }
        if shape.kind == .cat {
            shape.earStyle = hints.earStyle ?? ((votes[.folded] ?? 0) > (votes[.erect] ?? 0) * 1.5 && (votes[.folded] ?? 0) > 1 ? .folded : .erect)
        } else if let top = votes.max(by: { $0.value < $1.value }) {
            shape.earStyle = top.key
        } else if let hint = hints.earStyle {
            shape.earStyle = hint
        }
        if let length = lengths.max() {
            switch shape.earStyle {
            case .erect: shape.earLength = max(0.62, min(1.7, (length + 0.04) / (shape.kind == .cat ? 0.5 : 0.56)))
            case .folded: shape.earLength = max(0.6, min(1.3, (length + 0.22) / 0.5))
            case .dropped: shape.earLength = max(0.6, min(1.7, (length + 0.2) / 0.72))
            }
        }
        if shape.earStyle == .erect {
            if !spreads.isEmpty { shape.earSpread = max(4, min(42, spreads.reduce(0, +) / Float(spreads.count) + 4)) }
            if let width = widths.min(), abs(pose.forward.x) < 0.6 {
                shape.earWidth = max(0.8, min(1.22, width / (shape.kind == .cat ? 0.31 : 0.28)))
            }
        } else if shape.kind == .dog {
            shape.earWidth = max(0.85, min(1.3, 0.7 + shape.earLength * 0.32))
        }
    }
}
