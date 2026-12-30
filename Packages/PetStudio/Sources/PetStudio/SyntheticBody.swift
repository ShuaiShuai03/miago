#if DEBUG
import Foundation
import simd

public struct SyntheticBody: Sendable {
    public var shape: PetShape
    public var metresPerUnit: Float
    let sculpt: PetSculpt
    let marks: BodyMarks

    public init(shape: PetShape, metresPerUnit: Float, pose: PetPose = .stand) {
        self.shape = shape
        self.metresPerUnit = metresPerUnit
        sculpt = PetSculpt(shape: shape, pose: pose)
        marks = BodyMarks(sculpt.skeleton, layout: sculpt.layout)
    }

    public func frame(angle: Float, height: Float = 0.6, distance: Float = 1.3, offset: SIMD3<Float> = .zero, noise: Float = 0.006, seed: UInt64 = 1, width: Int = 256) -> BodyFrame {
        let rows = width * 3 / 4
        let focal = Vec2(0.78, 0.78 * 4 / 3)
        let middle = Vec3(0, sculpt.canonical[.chest].origin.y * 0.8, 0) * metresPerUnit + offset
        let eye = middle + Vec3(sin(angle) * distance, height, cos(angle) * distance)
        let toWorld = Mat4.look(from: eye, at: middle).inverse
        let toUnits = 1 / metresPerUnit
        var depth = [Float](repeating: 0, count: width * rows)
        var mask = [UInt8](repeating: 0, count: width * rows)
        let reach = simd_length(sculpt.bounds.1 - sculpt.bounds.0) * metresPerUnit
        depth.withUnsafeMutableBufferPointer { depths in
            mask.withUnsafeMutableBufferPointer { masks in
                let depthBox = UncheckedBox(value: depths), maskBox = UncheckedBox(value: masks)
                concurrentRows(rows) { row in
                    var random = Noise(state: seed &* 7919 &+ UInt64(row + 1) &* 104729)
                    for column in 0..<width {
                        let t = (Vec2((Float(column) + 0.5) / Float(width), (Float(row) + 0.5) / Float(rows)) - Vec2(repeating: 0.5)) / focal
                        let ray = toWorld.direction(Vec3(t.x, -t.y, -1))
                        let length = simd_length(ray)
                        var travelled = max(0.1, simd_length(eye - middle) - reach)
                        var hit = false
                        for _ in 0..<60 {
                            let p = (eye + ray / length * travelled - offset) * toUnits
                            let d = sculpt.distance(p) * metresPerUnit
                            if d < 0.0015 { hit = true; break }
                            travelled += d * 0.9
                            if travelled > distance + reach + 1 { break }
                        }
                        var z = travelled / length
                        if !hit {
                            z = ray.y < -1e-3 ? min(4.5, (eye.y - offset.y) / -ray.y) : 4.5
                        }
                        let index = row * width + column
                        depthBox.value[index] = z * (1 + noise * random.next())
                        maskBox.value[index] = hit ? 255 : 0
                    }
                }
            }
        }
        let toCamera = toWorld.inverse
        var joints: [PetJoint: JointPoint] = [:]
        var random = Noise(state: seed &* 31 &+ 17)
        for (joint, unit) in marks.all.sorted(by: { $0.key.rawValue < $1.key.rawValue }) {
            let point = unit * metresPerUnit + offset
            let camera = toCamera.point(point)
            guard camera.z < -0.1 else { continue }
            let p = Vec2(camera.x / -camera.z, -camera.y / -camera.z) * focal + Vec2(repeating: 0.5)
            guard p.x > 0, p.y > 0, p.x < 1, p.y < 1 else { continue }
            let x = min(width - 1, Int(p.x * Float(width))), y = min(rows - 1, Int(p.y * Float(rows)))
            let seen = depth[y * width + x]
            let buried = -camera.z - seen
            let limit = (joint == .neck || joint == .tailBottom ? 0.75 : 0.3) * metresPerUnit
            let jitter = Vec2(random.next(), random.next()) * 0.003
            joints[joint] = JointPoint(x: p.x + jitter.x, y: p.y + jitter.y, confidence: buried < limit ? 0.85 : 0.2)
        }
        return BodyFrame(joints: joints, mask: .init(width: width, height: rows, values: mask), depth: .init(width: width, height: rows, values: depth), confidence: nil, focal: focal, center: Vec2(repeating: 0.5), cameraToWorld: toWorld)
    }
}

private struct Noise {
    var state: UInt64

    mutating func next() -> Float {
        state = state &* 6364136223846793005 &+ 1442695040888963407
        let one = Float((state >> 33) & 0xFFFF) / 65535
        state = state &* 6364136223846793005 &+ 1442695040888963407
        let two = Float((state >> 33) & 0xFFFF) / 65535
        return one + two - 1
    }
}
#endif
