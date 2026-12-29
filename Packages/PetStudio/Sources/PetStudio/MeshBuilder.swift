import Foundation
import simd

public struct PetBuild: Sendable {
    public let mesh: PetMesh
    public let shape: PetShape
    public let pose: PetPose
    let sculpt: PetSculpt
    let coat: CoatLayout
}

public enum MeshBuilder {
    public static func build(shape: PetShape, pose: PetPose, cell: Float = 0.075) -> PetBuild {
        let sculpt = PetSculpt(shape: shape, pose: pose)
        let coat = CoatLayout(sculpt: sculpt)
        var (points, indices) = SurfaceExtractor.extract(sculpt, cell: cell)
        let head = sculpt.skeleton[.head]
        let headInverse = Mat4(scale: Vec3(repeating: 1 / sculpt.skeleton.dimensions.headScale)) * head.inverse
        let layout = sculpt.layout
        indices = SurfaceExtractor.refine(&points, indices) { p in
            let q = headInverse.point(p)
            return simd_length(q) < 1.6 && q.z > 0.12
        }
        project(&points, sculpt)
        let fine = max(0.012, layout.eyeRadius * 0.4)
        indices = SurfaceExtractor.refine(&points, indices) { p in
            let q = headInverse.point(p)
            if q.z < 0.2 || simd_length(q) > 1.6 { return false }
            let nearNose = simd_length(q - layout.nose) < 0.3
            let nearEye = min(simd_length(q - layout.eye(1)), simd_length(q - layout.eye(-1))) < layout.eyeRadius + fine * 2
            return nearNose || nearEye
        }
        project(&points, sculpt)
        var mesh = PetMesh()
        let final = points
        mesh.vertices = [PetVertex](unsafeUninitializedCapacity: final.count) { buffer, count in
            let box = UncheckedBox(value: buffer)
            let chunk = 512
            concurrentRows((final.count + chunk - 1) / chunk) { block in
                for index in (block * chunk)..<min(final.count, (block + 1) * chunk) {
                    (box.value.baseAddress! + index).initialize(to: vertex(final[index], sculpt))
                }
            }
            count = final.count
        }
        mesh.indices = indices
        for side in [Float(1), -1] {
            addEar(side, sculpt, &mesh)
        }
        for side in [Float(1), -1] {
            addEye(side, sculpt, &mesh)
            addLids(side, sculpt, &mesh)
        }
        mesh.furIndexCount = mesh.indices.count
        if shape.kind == .cat { addWhiskers(sculpt, &mesh) }
        mesh.height = mesh.vertices.reduce(0) { max($0, $1.position.y) }
        mesh.headCenter = head.origin
        return PetBuild(mesh: mesh, shape: shape, pose: pose, sculpt: sculpt, coat: coat)
    }

    private static func project(_ points: inout [Vec3], _ sculpt: PetSculpt) {
        let source = points
        points.withUnsafeMutableBufferPointer { buffer in
            let box = UncheckedBox(value: buffer)
            let chunk = 512
            concurrentRows((source.count + chunk - 1) / chunk) { block in
                for index in (block * chunk)..<min(source.count, (block + 1) * chunk) {
                    var p = source[index]
                    for _ in 0..<2 {
                        let d = sculpt.distance(p)
                        p -= sculpt.normal(p) * max(-0.03, min(0.03, d)) * 0.9
                    }
                    box.value[index] = p
                }
            }
        }
    }

    static func toCanonical(_ p: Vec3, _ n: Vec3, _ bones: SIMD4<UInt8>, _ weights: Vec4, _ sculpt: PetSculpt) -> (Vec3, Vec3) {
        var c = Vec3.zero
        var m = Vec3.zero
        for slot in 0..<4 where weights[slot] > 0 {
            let map = sculpt.toCanonical[Int(bones[slot])]
            c += map.point(p) * weights[slot]
            m += map.direction(n) * weights[slot]
        }
        return (c, simd_normalize(m))
    }

    static func vertex(_ p: Vec3, _ sculpt: PetSculpt) -> PetVertex {
        let n = sculpt.normal(p)
        let (bones, weights) = sculpt.weights(p)
        let (canonical, canonicalNormal) = toCanonical(p, n, bones, weights, sculpt)
        let shape = sculpt.shape
        let dominant = Bone(rawValue: Int(bones[0])) ?? .pelvis
        let base = 0.045 + 0.3 * shape.furLength
        let headScale = sculpt.canonical.dimensions.headScale
        let q = sculpt.canonical[.head].inverse.point(canonical) / headScale
        var fur = base
        var kind: Float = 0
        var region = CoatRegion.body
        var comb = Vec3(0, -0.35, -1)
        let layout = sculpt.layout
        switch dominant {
        case .head:
            region = .head
            let fromNose = simd_length(q - layout.nose)
            comb = simd_normalize(q - layout.nose + Vec3(0, 0.1, -0.05))
            comb = simd_normalize(comb + Vec3(0, -0.5 * smooth(0.5, 0.9, fromNose), 0))
            let ramp = smooth(0.04, 0.75, fromNose)
            fur = mixf(0.016, base * 0.85, ramp)
            let eye = min(simd_length((q - layout.eye(1)) / Vec3(1, 0.95, 1)), simd_length((q - layout.eye(-1)) / Vec3(1, 0.95, 1)))
            fur *= mixf(0.12, 1, smooth(layout.eyeRadius * 0.95, layout.eyeRadius * 2.4, eye))
            let cheek = smooth(0.2, 0.5, abs(q.x)) * smooth(0.3, -0.2, q.y) * smooth(0.45, 0.0, q.z)
            fur *= 1 + cheek * 0.5 * shape.furLength
            let noseRadii = (shape.kind == .cat ? Vec3(0.058, 0.04, 0.045) : Vec3(0.098, 0.073, 0.075)) * shape.noseSize
            let noseCentre = layout.nose + (shape.kind == .cat ? Vec3(0, 0, -0.028) : Vec3(0, 0, -0.05))
            let inNose = simd_length((q - noseCentre) / noseRadii)
            if inNose < 1.32 {
                kind = 1
                fur = 0
            }
            fur *= smooth(1.2, 2.2, inNose)
            let mouthLine = abs(q.y - (layout.nose.y - (shape.kind == .cat ? 0.13 : 0.17)))
            if q.z > layout.nose.z - 0.4 { fur *= mixf(0.35, 1, smooth(0.0, 0.05, mouthLine)) }
        case .neck:
            fur = base * (1.15 + 0.5 * shape.furLength * smooth(0.2, 1, canonicalNormal.z))
            comb = Vec3(0, -0.8, canonicalNormal.z > 0 ? -0.1 : -0.8)
        case .chest, .spine, .pelvis:
            let front = smooth(0.2, 0.9, canonicalNormal.z)
            fur = base * (1 + 0.6 * front * shape.furLength)
            comb = simd_normalize(Vec3(0, -0.45 - front, -1 + front))
        case .tail0, .tail1, .tail2, .tail3, .tail4:
            fur = base * (1.15 + 0.7 * shape.furLength)
            let axis = sculpt.canonical.end(dominant) - sculpt.canonical[dominant].origin
            comb = simd_normalize(axis) + canonicalNormal * 0.15
        case .upperArmLeft, .upperArmRight, .thighLeft, .thighRight:
            region = .limb
            fur = base * 0.95
            comb = Vec3(0, -1, -0.45)
        case .handLeft, .handRight, .footLeft, .footRight:
            region = .limb
            fur = base * 0.32
            comb = Vec3(0, -0.5, 0.6)
        default:
            region = .limb
            fur = base * 0.55
            comb = Vec3(0, -1, -0.15)
        }
        comb -= canonicalNormal * simd_dot(comb, canonicalNormal)
        let length = simd_length(comb)
        comb = length > 1e-4 ? comb / length : .zero
        var posedComb = Vec3.zero
        for slot in 0..<4 where weights[slot] > 0 {
            posedComb += sculpt.toCanonical[Int(bones[slot])].inverse.direction(comb) * weights[slot]
        }
        return PetVertex(position: p, normal: n, canonical: canonical, canonicalNormal: canonicalNormal, comb: posedComb, weights: weights, bones: bones, fur: fur, kind: kind, occlusion: sculpt.occlusion(p, n), region: Float(region.rawValue), uv: .zero)
    }

    private static func addEar(_ side: Float, _ sculpt: PetSculpt, _ mesh: inout PetMesh) {
        let shape = sculpt.shape
        let bone: Bone = side > 0 ? .earLeft : .earRight
        let s = sculpt.skeleton.dimensions.headScale
        let base = sculpt.skeleton[bone]
        let isCat = shape.kind == .cat
        let rows = 22
        let columns = 28
        var length: Float
        var halfWidth: Float
        switch shape.earStyle {
        case .erect:
            length = (isCat ? 0.5 : 0.56) * shape.earLength
            halfWidth = (isCat ? 0.225 : 0.19) * shape.earWidth
        case .folded:
            length = 0.5 * shape.earLength
            halfWidth = 0.2 * shape.earWidth
        case .dropped:
            length = 0.72 * shape.earLength
            halfWidth = 0.21 * shape.earWidth
        }
        var center = Vec3(0, -0.1, 0)
        var centers: [Vec3] = []
        var tangents: [Vec3] = []
        let step = (length + 0.1) / Float(rows)
        let outward = shape.earSpread * .pi / 180
        for row in 0...rows {
            let v = Float(row) / Float(rows)
            var direction: Vec3
            switch shape.earStyle {
            case .erect:
                direction = Vec3(side * sin(outward) * (1 - 0.35 * v), cos(outward), -0.06 + shape.earTilt * v)
            case .folded:
                let fold = smooth(0.42, 0.72, v)
                direction = simd_normalize(mix(Vec3(side * sin(outward), cos(outward), -0.05), Vec3(side * 0.35, -0.75, 0.75), t: Vec3(repeating: fold)))
            case .dropped:
                let bend = smooth(-0.05, 0.4, v)
                direction = simd_normalize(mix(Vec3(side * 0.95, 0.35, 0.0), Vec3(side * (0.18 - 0.3 * v), -1, 0.16), t: Vec3(repeating: bend)))
            }
            direction = simd_normalize(direction)
            centers.append(center)
            tangents.append(direction)
            center += direction * step
        }
        let start = UInt32(mesh.vertices.count)
        for row in 0...rows {
            let v = Float(row) / Float(rows)
            let along = tangents[row]
            let facing: Vec3
            switch shape.earStyle {
            case .erect: facing = simd_normalize(Vec3(side * (isCat ? 0.32 : 0.4), 0, 1))
            case .folded: facing = simd_normalize(Vec3(side * 0.45, along.y < 0 ? -1.2 : 0, along.y < 0 ? -0.9 : 1))
            case .dropped: facing = simd_normalize(Vec3(-side, -0.15, -0.95 + 0.25 * v))
            }
            let across = simd_normalize(simd_cross(along, facing))
            let front = simd_normalize(simd_cross(across, along))
            let profile: Float
            switch shape.earStyle {
            case .erect: profile = pow(max(0, 1 - pow(v, isCat ? 1.55 : 1.9)), 0.82) * mixf(0.62, 1, smooth(0, 0.3, v))
            case .folded: profile = pow(max(0, 1 - pow(v, 2.0)), 0.75)
            case .dropped: profile = (0.72 + 0.45 * sin(.pi * min(1, v * 0.95))) * pow(max(0, 1 - pow(v, 5)), 0.55)
            }
            let width = max(0.004, halfWidth * profile)
            let thickness: Float = mixf(shape.earStyle == .dropped ? 0.03 : 0.035, 0.012, v)
            let cup: Float
            switch shape.earStyle {
            case .erect: cup = 0.62 * (1 - 0.65 * v)
            case .folded: cup = 0.3 * (1 - v)
            case .dropped: cup = 0.18 * (1 - v)
            }
            for column in 0...columns {
                let phi = Float(column) / Float(columns) * 2 * .pi
                let x = cos(phi)
                let z = sin(phi)
                let curve = cup * width * x * x
                let local = centers[row] + across * (x * width) + front * (z * thickness + curve)
                let inner = z > 0
                var normal = simd_normalize(across * (x * thickness / width) + front * z - across * (2 * cup * x * (inner ? 1 : -1)) * 0.7)
                if row == rows { normal = along }
                let position = base.point(local * s)
                let worldNormal = base.direction(normal)
                let map = sculpt.toCanonical[Bone.head.rawValue]
                let edge = 1 - abs(z)
                let length = 0.045 + 0.3 * shape.furLength
                var fur = inner ? length * 0.3 * (0.4 + edge) : length * mixf(0.75, shape.earStyle == .erect ? 0.3 : 0.75, v)
                if inner, isCat { fur = length * (0.25 + 0.9 * smooth(0.55, 0.0, v) * smooth(0.0, 0.7, x * -side * 1.0 + 0.35)) }
                let combDirection = shape.earStyle == .erect ? along + across * (x * 0.4) : along
                let blendHead = smooth(0.3, 0.0, v) * 0.7
                let u = inner ? 0.5 + x * 0.5 : 0.5 + x * 0.5
                let half: Float = side > 0 ? 0 : 0.5
                mesh.vertices.append(PetVertex(
                    position: position, normal: worldNormal, canonical: map.point(position), canonicalNormal: map.direction(worldNormal),
                    comb: base.direction(combDirection), weights: Vec4(1 - blendHead, blendHead, 0, 0),
                    bones: SIMD4<UInt8>(UInt8(bone.rawValue), UInt8(Bone.head.rawValue), 0, 0), fur: fur,
                    kind: inner && z > 0.05 ? 2 : 0, occlusion: inner ? mixf(0.55, 1, v) : mixf(0.7, 1, smooth(0, 0.35, v)),
                    region: Float(inner ? CoatRegion.earInner.rawValue : CoatRegion.earOuter.rawValue),
                    uv: Vec2(half + (0.02 + u * 0.96) * 0.5, 0.02 + v * 0.96)
                ))
            }
        }
        let stride = UInt32(columns + 1)
        for row in 0..<UInt32(rows) {
            for column in 0..<UInt32(columns) {
                let a = start + row * stride + column
                let b = a + 1
                let c = a + stride
                let d = c + 1
                mesh.indices += [a, c, b, b, c, d]
            }
        }
    }

    private static func addEye(_ side: Float, _ sculpt: PetSculpt, _ mesh: inout PetMesh) {
        let bone: Bone = side > 0 ? .eyeLeft : .eyeRight
        let radius = sculpt.layout.eyeRadius * sculpt.skeleton.dimensions.headScale
        let base = sculpt.skeleton[bone]
        let start = UInt32(mesh.eyeVertices.count)
        let rings = 20
        let sectors = 32
        for ring in 0...rings {
            let theta = Float(ring) / Float(rings) * .pi * 0.62
            for sector in 0...sectors {
                let phi = Float(sector) / Float(sectors) * 2 * .pi
                let n = Vec3(sin(theta) * cos(phi), sin(theta) * sin(phi), cos(theta))
                let bulge: Float = 1 + 0.05 * smooth(0.75, 1, n.z)
                mesh.eyeVertices.append(PetVertex(
                    position: base.point(n * radius * bulge), normal: base.direction(n), canonical: n, canonicalNormal: n, comb: .zero,
                    weights: Vec4(1, 0, 0, 0), bones: SIMD4<UInt8>(UInt8(bone.rawValue), 0, 0, 0), fur: 0, kind: 0,
                    occlusion: 1, region: side, uv: Vec2(n.x, n.y)
                ))
            }
        }
        let stride = UInt32(sectors + 1)
        for ring in 0..<UInt32(rings) {
            for sector in 0..<UInt32(sectors) {
                let a = start + ring * stride + sector
                mesh.eyeIndices += [a, a + stride, a + 1, a + 1, a + stride, a + stride + 1]
            }
        }
    }

    private static func addLids(_ side: Float, _ sculpt: PetSculpt, _ mesh: inout PetMesh) {
        let radius = sculpt.layout.eyeRadius * sculpt.skeleton.dimensions.headScale
        let map = sculpt.toCanonical[Bone.head.rawValue]
        for upper in [true, false] {
            let bone: Bone
            switch (side > 0, upper) {
            case (true, true): bone = .lidUpperLeft
            case (true, false): bone = .lidLowerLeft
            case (false, true): bone = .lidUpperRight
            case (false, false): bone = .lidLowerRight
            }
            let base = sculpt.skeleton[bone]
            let start = UInt32(mesh.vertices.count)
            let rows = 14
            let columns = 24
            for row in 0...rows {
                let v = Float(row) / Float(rows)
                let sweep = v * 120 * .pi / 180 * (upper ? 1 : -1)
                for column in 0...columns {
                    let u = Float(column) / Float(columns)
                    let across = (u - 0.5) * .pi * 0.98
                    let flat = Vec3(sin(across), 0, cos(across))
                    let n = simd_quatf(angle: -sweep, axis: Vec3(1, 0, 0)).act(flat)
                    let lip = 1.055 + 0.035 * smooth(0, 0.16, v)
                    let local = n * radius * lip
                    let position = base.point(local)
                    let normal = base.direction(n)
                    let spread = 1.5 + 0.5 * v
                    let canonicalPoint = map.point(base.point(Vec3(n.x * spread, n.y * spread + (upper ? 0.45 : -0.45), n.z) * radius))
                    mesh.vertices.append(PetVertex(
                        position: position, normal: normal, canonical: canonicalPoint, canonicalNormal: map.direction(base.direction(Vec3(0, 0, 1))),
                        comb: base.direction(Vec3(0, upper ? 1 : -1, 0)), weights: Vec4(1, 0, 0, 0), bones: SIMD4<UInt8>(UInt8(bone.rawValue), 0, 0, 0), fur: 0.03 * smooth(0.12, 0.45, v), kind: 3,
                        occlusion: 0.92, region: Float(CoatRegion.head.rawValue), uv: Vec2(u, v)
                    ))
                }
            }
            let stride = UInt32(columns + 1)
            for row in 0..<UInt32(rows) {
                for column in 0..<UInt32(columns) {
                    let a = start + row * stride + column
                    if !upper {
                        mesh.indices += [a, a + 1, a + stride, a + 1, a + stride + 1, a + stride]
                    } else {
                        mesh.indices += [a, a + stride, a + 1, a + 1, a + stride, a + stride + 1]
                    }
                }
            }
        }
    }

    private static func addWhiskers(_ sculpt: PetSculpt, _ mesh: inout PetMesh) {
        let head = sculpt.skeleton[.head]
        let s = sculpt.skeleton.dimensions.headScale
        let nose = sculpt.layout.nose
        for side in [Float(1), -1] {
            for index in 0..<9 {
                let row = Float(index % 3)
                let column = Float(index / 3)
                let root = Vec3(side * (0.09 + column * 0.03), nose.y - 0.045 - row * 0.03, nose.z - 0.02 - column * 0.03)
                let length: Float = 0.62 + 0.18 * column - 0.08 * row
                var direction = simd_normalize(Vec3(side * 1, 0.16 - row * 0.2, 0.12 - 0.22 * column))
                var point = root
                let start = UInt32(mesh.whiskerVertices.count)
                let segments = 10
                for segment in 0...segments {
                    let t = Float(segment) / Float(segments)
                    for edge in [Float(-1), 1] {
                        mesh.whiskerVertices.append(PetVertex(
                            position: head.point(point * s), normal: head.direction(Vec3(0, 0, 1)), canonical: point, canonicalNormal: Vec3(0, 0, 1),
                            comb: head.direction(direction), weights: Vec4(1, 0, 0, 0), bones: SIMD4<UInt8>(UInt8(Bone.head.rawValue), 0, 0, 0),
                            fur: 0.0065 * (1 - t * 0.85), kind: 0, occlusion: 1, region: 0, uv: Vec2(edge, t)
                        ))
                    }
                    point += direction * (length / Float(segments))
                    direction = simd_normalize(direction + Vec3(0, -0.035, -0.03))
                }
                for segment in 0..<UInt32(segments) {
                    let a = start + segment * 2
                    mesh.whiskerIndices += [a, a + 1, a + 2, a + 1, a + 3, a + 2]
                }
            }
        }
    }
}
