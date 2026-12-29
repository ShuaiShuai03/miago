import Foundation
import simd

public typealias Vec2 = SIMD2<Float>
public typealias Vec3 = SIMD3<Float>
public typealias Vec4 = SIMD4<Float>
public typealias Mat4 = simd_float4x4

@inline(__always) func mixf(_ a: Float, _ b: Float, _ t: Float) -> Float { a + (b - a) * t }
@inline(__always) func clamp01(_ v: Float) -> Float { min(1, max(0, v)) }
@inline(__always) func smooth(_ a: Float, _ b: Float, _ v: Float) -> Float {
    let t = clamp01((v - a) / (b - a))
    return t * t * (3 - 2 * t)
}

extension Mat4 {
    init(rotation: simd_quatf, translation: Vec3) {
        self = Mat4(rotation)
        columns.3 = Vec4(translation, 1)
    }

    init(translation: Vec3) {
        self = matrix_identity_float4x4
        columns.3 = Vec4(translation, 1)
    }

    init(scale: Vec3) {
        self = Mat4(diagonal: Vec4(scale, 1))
    }

    @inline(__always) func point(_ p: Vec3) -> Vec3 {
        let r = self * Vec4(p, 1)
        return Vec3(r.x, r.y, r.z)
    }

    @inline(__always) func direction(_ d: Vec3) -> Vec3 {
        let r = self * Vec4(d, 0)
        return Vec3(r.x, r.y, r.z)
    }

    var origin: Vec3 { Vec3(columns.3.x, columns.3.y, columns.3.z) }

    static func perspective(fovY: Float, aspect: Float, near: Float, far: Float) -> Mat4 {
        let y = 1 / tan(fovY * 0.5)
        let x = y / aspect
        let z = far / (near - far)
        return Mat4(columns: (Vec4(x, 0, 0, 0), Vec4(0, y, 0, 0), Vec4(0, 0, z, -1), Vec4(0, 0, z * near, 0)))
    }

    static func orthographic(width: Float, height: Float, near: Float, far: Float) -> Mat4 {
        Mat4(columns: (Vec4(2 / width, 0, 0, 0), Vec4(0, 2 / height, 0, 0), Vec4(0, 0, 1 / (near - far), 0), Vec4(0, 0, near / (near - far), 1)))
    }

    static func look(from eye: Vec3, at target: Vec3, up: Vec3 = Vec3(0, 1, 0)) -> Mat4 {
        let z = simd_normalize(eye - target)
        let x = simd_normalize(simd_cross(up, z))
        let y = simd_cross(z, x)
        return Mat4(columns: (
            Vec4(x.x, y.x, z.x, 0), Vec4(x.y, y.y, z.y, 0), Vec4(x.z, y.z, z.z, 0),
            Vec4(-simd_dot(x, eye), -simd_dot(y, eye), -simd_dot(z, eye), 1)
        ))
    }
}

func quat(_ degrees: Float, _ axis: Vec3) -> simd_quatf {
    simd_quatf(angle: degrees * .pi / 180, axis: simd_normalize(axis))
}

func frame(origin: Vec3, axis: Vec3, up: Vec3) -> Mat4 {
    let z = simd_normalize(axis)
    var x = simd_cross(up, z)
    if simd_length(x) < 1e-4 { x = simd_cross(Vec3(0, 0, 1), z) }
    if simd_length(x) < 1e-4 { x = Vec3(1, 0, 0) }
    x = simd_normalize(x)
    let y = simd_cross(z, x)
    return Mat4(columns: (Vec4(x, 0), Vec4(y, 0), Vec4(z, 0), Vec4(origin, 1)))
}
