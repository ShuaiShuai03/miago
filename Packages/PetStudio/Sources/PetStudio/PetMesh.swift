import Foundation
import simd

public struct PetVertex: Sendable {
    public var position: Vec3
    public var normal: Vec3
    public var canonical: Vec3
    public var canonicalNormal: Vec3
    public var comb: Vec3
    public var weights: Vec4
    public var bones: SIMD4<UInt8>
    public var fur: Float
    public var kind: Float
    public var occlusion: Float
    public var region: Float
    public var uv: Vec2
}

public enum SurfaceKind: Int, Sendable {
    case fur = 0
    case nose = 1
    case innerEar = 2
    case eyelid = 3
    case lip = 4
}

public enum CoatRegion: Int, Sendable {
    case body = 0
    case limb = 1
    case head = 2
    case earOuter = 3
    case earInner = 4
}

public struct PetMesh: Sendable {
    public var vertices: [PetVertex] = []
    public var indices: [UInt32] = []
    public var furIndexCount = 0
    public var eyeVertices: [PetVertex] = []
    public var eyeIndices: [UInt32] = []
    public var whiskerVertices: [PetVertex] = []
    public var whiskerIndices: [UInt32] = []
    public var height: Float = 0
    public var headCenter: Vec3 = .zero
}

struct UncheckedBox<T>: @unchecked Sendable {
    let value: T
}

func concurrentRows(_ count: Int, _ body: @Sendable (Int) -> Void) {
    DispatchQueue.concurrentPerform(iterations: count, execute: body)
}

struct SurfaceExtractor {
    static func extract(_ sculpt: PetSculpt, cell: Float) -> (points: [Vec3], indices: [UInt32]) {
        let (low, high) = sculpt.bounds
        let size = high - low
        let nx = Int(size.x / cell) + 2
        let ny = Int(size.y / cell) + 2
        let nz = Int(size.z / cell) + 2
        var field = [Float](repeating: 1, count: nx * ny * nz)
        field.withUnsafeMutableBufferPointer { buffer in
            let box = UncheckedBox(value: buffer)
            concurrentRows(nz) { z in
                var previous: Float = 0
                for y in 0..<ny {
                    var x = 0
                    while x < nx {
                        let p = low + Vec3(Float(x), Float(y), Float(z)) * cell
                        previous = sculpt.distance(p)
                        box.value[(z * ny + y) * nx + x] = previous
                        if previous > cell * 3.5 {
                            let skip = min(nx - x - 1, Int(previous / cell * 0.6))
                            if skip > 0 {
                                for fill in 1...skip { box.value[(z * ny + y) * nx + x + fill] = previous * 0.4 }
                                x += skip
                            }
                        }
                        x += 1
                    }
                }
            }
        }
        var ids = [Int32](repeating: -1, count: nx * ny * nz)
        var points: [Vec3] = []
        points.reserveCapacity(60_000)
        let corner = [0, 1, nx, nx + 1, nx * ny, nx * ny + 1, nx * ny + nx, nx * ny + nx + 1]
        let offsets: [Vec3] = [Vec3(0, 0, 0), Vec3(1, 0, 0), Vec3(0, 1, 0), Vec3(1, 1, 0), Vec3(0, 0, 1), Vec3(1, 0, 1), Vec3(0, 1, 1), Vec3(1, 1, 1)]
        let edges = [(0, 1), (2, 3), (4, 5), (6, 7), (0, 2), (1, 3), (4, 6), (5, 7), (0, 4), (1, 5), (2, 6), (3, 7)]
        for z in 0..<(nz - 1) {
            for y in 0..<(ny - 1) {
                for x in 0..<(nx - 1) {
                    let base = (z * ny + y) * nx + x
                    var mask = 0
                    for c in 0..<8 where field[base + corner[c]] < 0 { mask |= 1 << c }
                    if mask == 0 || mask == 255 { continue }
                    var sum = Vec3.zero
                    var count: Float = 0
                    for (i, j) in edges where ((mask >> i) & 1) != ((mask >> j) & 1) {
                        let a = field[base + corner[i]]
                        let b = field[base + corner[j]]
                        sum += offsets[i] + (offsets[j] - offsets[i]) * (a / (a - b))
                        count += 1
                    }
                    ids[base] = Int32(points.count)
                    points.append(low + (Vec3(Float(x), Float(y), Float(z)) + sum / count) * cell)
                }
            }
        }
        var indices: [UInt32] = []
        indices.reserveCapacity(points.count * 6)
        func quad(_ a: Int, _ b: Int, _ c: Int, _ d: Int, _ flip: Bool) {
            let ia = ids[a], ib = ids[b], ic = ids[c], id = ids[d]
            guard ia >= 0, ib >= 0, ic >= 0, id >= 0 else { return }
            let list = flip ? [ia, ic, ib, ia, id, ic] : [ia, ib, ic, ia, ic, id]
            for item in list { indices.append(UInt32(item)) }
        }
        let sx = 1, sy = nx, sz = nx * ny
        for z in 1..<(nz - 1) {
            for y in 1..<(ny - 1) {
                for x in 1..<(nx - 1) {
                    let base = (z * ny + y) * nx + x
                    let inside = field[base] < 0
                    if inside != (field[base + sx] < 0) {
                        quad(base - sy - sz, base - sz, base, base - sy, !inside)
                    }
                    if inside != (field[base + sy] < 0) {
                        quad(base - sx - sz, base - sx, base, base - sz, !inside)
                    }
                    if inside != (field[base + sz] < 0) {
                        quad(base - sx - sy, base - sy, base, base - sx, !inside)
                    }
                }
            }
        }
        return (points, indices)
    }

    static func refine(_ points: inout [Vec3], _ indices: [UInt32], where test: (Vec3) -> Bool) -> [UInt32] {
        var middles: [UInt64: UInt32] = [:]
        var flags: [UInt64: Bool] = [:]
        func key(_ a: UInt32, _ b: UInt32) -> UInt64 { UInt64(min(a, b)) << 32 | UInt64(max(a, b)) }
        func split(_ a: UInt32, _ b: UInt32) -> UInt32? {
            let k = key(a, b)
            if let known = middles[k] { return known }
            if flags[k] == false { return nil }
            let m = (points[Int(a)] + points[Int(b)]) * 0.5
            guard test(m) else {
                flags[k] = false
                return nil
            }
            let id = UInt32(points.count)
            points.append(m)
            middles[k] = id
            return id
        }
        var out: [UInt32] = []
        out.reserveCapacity(indices.count * 2)
        var i = 0
        while i < indices.count {
            let a = indices[i], b = indices[i + 1], c = indices[i + 2]
            i += 3
            let ab = split(a, b), bc = split(b, c), ca = split(c, a)
            switch (ab, bc, ca) {
            case (nil, nil, nil): out += [a, b, c]
            case let (x?, nil, nil): out += [a, x, c, x, b, c]
            case let (nil, x?, nil): out += [a, b, x, a, x, c]
            case let (nil, nil, x?): out += [a, b, x, x, b, c]
            case let (x?, y?, nil): out += [a, x, c, x, y, c, x, b, y]
            case let (nil, y?, z?): out += [a, b, z, b, y, z, y, c, z]
            case let (x?, nil, z?): out += [a, x, z, x, b, z, b, c, z]
            case let (x?, y?, z?): out += [a, x, z, x, b, y, z, y, c, x, y, z]
            }
        }
        return out
    }
}
