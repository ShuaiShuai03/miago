import Foundation
import simd

public struct CoatTile: Sendable {
    var x: Int
    var y: Int
    var width: Int
    var height: Int
}

struct CoatLayout: Sendable {
    static let side = 2048
    static let headFront = CoatTile(x: 0, y: 0, width: 1024, height: 1024)
    static let headLeft = CoatTile(x: 1024, y: 0, width: 512, height: 512)
    static let headRight = CoatTile(x: 1536, y: 0, width: 512, height: 512)
    static let headTop = CoatTile(x: 1024, y: 512, width: 512, height: 512)
    static let headBack = CoatTile(x: 1536, y: 512, width: 256, height: 256)
    static let headUnder = CoatTile(x: 1792, y: 512, width: 256, height: 256)
    static let earOuter = CoatTile(x: 1536, y: 768, width: 256, height: 256)
    static let earInner = CoatTile(x: 1792, y: 768, width: 256, height: 256)
    static let bodyLeft = CoatTile(x: 0, y: 1024, width: 1024, height: 768)
    static let bodyRight = CoatTile(x: 1024, y: 1024, width: 1024, height: 768)
    static let bodyTop = CoatTile(x: 0, y: 1792, width: 1024, height: 256)
    static let bodyFront = CoatTile(x: 1024, y: 1792, width: 512, height: 256)
    static let bodyUnder = CoatTile(x: 1536, y: 1792, width: 512, height: 256)

    static let headLow = Vec3(-0.75, -0.8, -0.7)
    static let headHigh = Vec3(0.75, 0.7, 1.3)

    let headInverse: Mat4
    let bodyLow: Vec3
    let bodyHigh: Vec3

    init(sculpt: PetSculpt) {
        let canonical = sculpt.canonical
        headInverse = Mat4(scale: Vec3(repeating: 1 / canonical.dimensions.headScale)) * canonical[.head].inverse
        let d = canonical.dimensions
        let tail = Bone.tails.map { canonical.end($0) }
        let back = tail.map(\.z).min() ?? -d.trunk
        let top = max(tail.map(\.y).max() ?? 0, canonical[.head].origin.y) + 0.2
        bodyLow = Vec3(-0.95, -0.05, min(back, canonical[.pelvis].origin.z) - 0.35)
        bodyHigh = Vec3(0.95, top, canonical[.head].origin.z + 0.5)
    }

    static func head(_ q: Vec3) -> Vec3 {
        (q - headLow) / (headHigh - headLow)
    }

    func body(_ p: Vec3) -> Vec3 {
        (p - bodyLow) / (bodyHigh - bodyLow)
    }

    @inline(__always) static func texel(_ tile: CoatTile, _ u: Float, _ v: Float) -> Vec2 {
        Vec2(Float(tile.x) + clamp01(u) * Float(tile.width), Float(tile.y) + clamp01(1 - v) * Float(tile.height))
    }

    func projections(canonical p: Vec3, normal n: Vec3, region: CoatRegion, uv: Vec2) -> [(Vec2, Float)] {
        switch region {
        case .earOuter:
            return [(Self.texel(Self.earOuter, uv.x, uv.y), 1)]
        case .earInner:
            return [(Self.texel(Self.earInner, uv.x, uv.y), 1)]
        case .head:
            let c = Self.head(headInverse.point(p))
            let m = headInverse.direction(n)
            let a = simd_abs(m) / max(simd_length(m), 1e-5)
            var w = a * a * a
            w.z *= m.z > 0 ? 2.2 : 1
            w /= w.sum()
            let side = m.x > 0 ? Self.headLeft : Self.headRight
            let front = m.z > 0 ? Self.headFront : Self.headBack
            let vertical = m.y > 0 ? Self.headTop : Self.headUnder
            return [(Self.texel(side, c.z, c.y), w.x), (Self.texel(vertical, c.x, c.z), w.y), (Self.texel(front, c.x, c.y), w.z)]
        case .limb:
            let c = body(p)
            return [(Self.texel(p.x > 0 ? Self.bodyLeft : Self.bodyRight, c.z, c.y), 1)]
        case .body:
            let c = body(p)
            let a = simd_abs(n)
            var w = a * a * a
            w.z = n.z > 0.2 && c.z > 0.62 ? w.z : 0
            w /= max(w.sum(), 1e-5)
            let side = n.x > 0 ? Self.bodyLeft : Self.bodyRight
            let vertical = n.y > 0 ? Self.bodyTop : Self.bodyUnder
            if w.sum() < 0.5 { return [(Self.texel(side, c.z, c.y), 1)] }
            return [(Self.texel(side, c.z, c.y), w.x), (Self.texel(vertical, c.z, c.x), w.y), (Self.texel(Self.bodyFront, c.x, c.y), w.z)]
        }
    }
}

struct CoatTransfer: Sendable {
    let layout: CoatLayout
    private let maps: [Mat4]

    init?(from sculpt: PetSculpt, to painted: PetShape) {
        let shape = sculpt.shape
        if shape.bodyLength == painted.bodyLength, shape.legLength == painted.legLength, shape.girth == painted.girth, shape.legThickness == painted.legThickness { return nil }
        let target = PetSculpt(shape: painted, pose: .stand)
        layout = CoatLayout(sculpt: target)
        let girth = painted.girth / shape.girth
        let limb = painted.legThickness / shape.legThickness
        maps = Bone.allCases.map { bone in
            let start = sculpt.canonical[bone], end = target.canonical[bone]
            let length = simd_length(target.canonical.end(bone) - end.origin) / max(1e-4, simd_length(sculpt.canonical.end(bone) - start.origin))
            let scale: Vec3 = switch bone {
            case .pelvis, .spine, .chest: Vec3(girth, girth, length)
            case .upperArmLeft, .upperArmRight, .forearmLeft, .forearmRight, .handLeft, .handRight, .thighLeft, .thighRight, .shinLeft, .shinRight, .metatarsalLeft, .metatarsalRight, .footLeft, .footRight: Vec3(limb, limb, length)
            default: Vec3(repeating: 1)
            }
            return end * Mat4(scale: scale) * start.inverse
        }
    }

    func apply(to vertices: inout [PetVertex]) {
        for index in vertices.indices {
            let vertex = vertices[index]
            var moved = Vec3.zero
            for slot in 0..<4 where vertex.weights[slot] > 0 {
                moved += maps[Int(vertex.bones[slot])].point(vertex.canonical) * vertex.weights[slot]
            }
            vertices[index].canonical = moved
        }
    }
}

public struct CoatImage: Sendable {
    public var side: Int
    public var pixels: [SIMD4<UInt8>]

    public init(side: Int, pixels: [SIMD4<UInt8>]) {
        self.side = side
        self.pixels = pixels
    }
}
