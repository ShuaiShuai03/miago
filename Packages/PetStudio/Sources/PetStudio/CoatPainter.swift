import Foundation
import simd

public struct PetLook: Sendable {
    public var shape: PetShape
    public var palette: PetPalette
    public var coat: CoatImage
    public var seenShare: Float
}

public enum PetFitError: Error, Sendable, Equatable {
    case faceHidden
    case turnedAway
    case headUnclear
    case tooSmall
    case tooLittleCoat
}

public enum PetFitStep: Sendable, Equatable, CaseIterable {
    case face
    case body
    case coat
    case finish
}

public enum CoatPainter {
    public static let version = 1

    static func balanced(_ photo: PetPhoto) -> PetPhoto {
        var samples: [Vec3] = []
        let step = max(1, max(photo.width, photo.height) / 160)
        for y in stride(from: 0, to: photo.height, by: step) {
            for x in stride(from: 0, to: photo.width, by: step) where photo.mask[y * photo.width + x] > 200 {
                let c = photo.pixels[y * photo.width + x]
                samples.append(Vec3(Float(c.x), Float(c.y), Float(c.z)) / 255)
            }
        }
        guard samples.count > 80 else { return photo }
        let sorted = samples.filter { $0.max() < 0.985 }.sorted { luma($0) < luma($1) }
        guard sorted.count > 60 else { return photo }
        let bright = Array(sorted.suffix(max(10, sorted.count / 12)))
        let white = bright.reduce(.zero, +) / Float(bright.count)
        let level = luma(white)
        var gain = Vec3(repeating: 1)
        if white.z > white.x * 1.04, chroma(white) < 0.28, level > 0.3 {
            gain = Vec3(repeating: 1) + (Vec3(repeating: level) / white - Vec3(repeating: 1)) * 0.85
        }
        if level > 0.45, level < 0.78 { gain *= min(1.32, 0.78 / level) }
        if gain == Vec3(repeating: 1) { return photo }
        var result = photo
        for index in result.pixels.indices {
            let c = result.pixels[index]
            let v = simd_min(Vec3(Float(c.x), Float(c.y), Float(c.z)) * gain, Vec3(repeating: 255))
            result.pixels[index] = SIMD4(UInt8(v.x), UInt8(v.y), UInt8(v.z), 255)
        }
        return result
    }

    public static func paint(_ original: PetPhoto, hints: PetHints = PetHints(), progress: (@Sendable (PetFitStep, Double) -> Void)? = nil) throws -> PetLook {
        progress?(.face, 0.05)
        let photo = balanced(original)
        var start = PetShape.base(photo.kind)
        if let muzzle = hints.muzzleLength { start.muzzleLength = muzzle }
        guard photo.joint(.nose, minimum: 0.3) != nil, photo.joint(.leftEye, minimum: 0.3) != nil || photo.joint(.rightEye, minimum: 0.3) != nil else { throw PetFitError.faceHidden }
        guard var (head, shape) = HeadFit.fit(photo, shape: start) else { throw PetFitError.headUnclear }
        guard head.error < 0.5 else { throw PetFitError.headUnclear }
        guard head.scale > 58 else { throw PetFitError.tooSmall }
        guard head.forward.z > 0.45 else { throw PetFitError.turnedAway }
        HeadFit.ears(photo, pose: head, shape: &shape, hints: hints)
        BodyFit.proportions(photo, head: head, shape: &shape, hints: hints)
        let eyes = EyeReader.read(photo, head: head, shape: &shape)
        progress?(.body, 0.2)
        let build = MeshBuilder.build(shape: shape, pose: .stand, cell: 0.075)
        let body = BodyFit.fit(photo, head: head, sculpt: build.sculpt)
        let sampler = PhotoSampler(photo: photo, head: head, body: body, build: build)
        progress?(.coat, 0.35)
        let colors = VertexColors.solve(build, sampler)
        guard colors.seenShare > 0.04 else { throw PetFitError.tooLittleCoat }
        progress?(.coat, 0.55)
        let coat = TilePainter.paint(build, sampler, colors)
        progress?(.finish, 0.95)
        var palette = PetPalette.base(photo.kind)
        if let iris = eyes.iris {
            let bright = toLinear(iris)
            palette.irisInner = bright * 1.15
            palette.irisOuter = bright * 0.75
        }
        if let nose = eyes.nose { palette.nose = toLinear(nose) }
        if let inner = sampler.innerEar() {
            palette.innerEar = toLinear(inner * 0.6 + Vec3(0.86, 0.66, 0.6) * 0.4)
        }
        if photo.kind == .cat, let muzzle = colors.muzzle, luma(muzzle) < 0.2 { palette.whisker = Vec3(0.75, 0.74, 0.74) }
        return PetLook(shape: shape, palette: palette, coat: coat, seenShare: colors.seenShare)
    }
}

struct EyeReading: Sendable {
    var iris: Vec3?
    var nose: Vec3?
}

enum EyeReader {
    static func read(_ photo: PetPhoto, head: HeadPose, shape: inout PetShape) -> EyeReading {
        var irises: [Vec3] = []
        var sizes: [Float] = []
        let layout = FaceLayout(shape)
        let expected = layout.eyeRadius * head.scale
        for (joint, side) in [(PetJoint.leftEye, Float(1)), (.rightEye, -1)] {
            guard let center = photo.joint(joint, minimum: 0.5) else { continue }
            let toward = head.rotation.act(layout.eyeRotation(side).act(Vec3(0, 0, 1))).z
            guard toward > 0.45 else { continue }
            let ring = photo.colors(around: center, from: 0, to: expected * 0.62)
            if photo.kind == .cat {
                let vivid = ring.filter { luma($0) > 0.16 && luma($0) < 0.93 }.sorted { chroma($0) > chroma($1) }
                if vivid.count > 6 {
                    let top = Array(vivid.prefix(max(6, vivid.count * 2 / 3)))
                    if let color = medianColor(top) { irises.append(color) }
                }
                var bestRadius: Float = expected
                var bestStep: Float = 0
                var previous: Vec3?
                for index in 5...17 {
                    let r = expected * Float(index) * 0.1
                    guard let color = medianColor(photo.colors(around: center, from: r * 0.86, to: r)) else { continue }
                    if let previous {
                        let change = simd_length(color - previous)
                        if change > bestStep, index > 6 {
                            bestStep = change
                            bestRadius = r
                        }
                    }
                    previous = color
                }
                if bestStep > 0.06 { sizes.append(bestRadius / expected) }
            } else {
                let sorted = ring.filter { luma($0) < 0.75 }.sorted { luma($0) < luma($1) }
                let blue = ring.filter { $0.z > $0.x * 1.12 && luma($0) > 0.34 && luma($0) < 0.9 }
                if blue.count * 5 > ring.count, let color = medianColor(blue) {
                    irises.append(color)
                } else if sorted.count > 8 {
                    let slice = Array(sorted[(sorted.count * 2 / 5)..<(sorted.count * 4 / 5)])
                    if let color = medianColor(slice) { irises.append(color) }
                }
            }
        }
        if let size = sizes.max() { shape.eyeSize = max(0.88, min(1.14, shape.eyeSize * mixf(1, size, 0.5))) }
        var reading = EyeReading()
        if !irises.isEmpty {
            var color = irises.reduce(.zero, +) / Float(irises.count)
            if photo.kind == .cat {
                let grey = luma(color)
                let cool = color.z >= color.x * 0.97 && chroma(color) < 0.2
                if cool { color = Vec3(grey * 0.72, grey * 0.98, grey * 1.3) }
                color = Vec3(repeating: grey) + (color - Vec3(repeating: grey)) * (cool ? 1 : 1.25)
                let level = max(0.36, min(0.72, grey * 1.12))
                color *= level / max(grey, 0.05)
            } else if color.z > color.x * 1.15, luma(color) > 0.3 {
                color *= 1.1
            } else {
                let level = max(0.12, min(0.36, luma(color)))
                let warm = Vec3(1.45, 0.88, 0.5)
                color = warm * level * 0.7 + color * 0.3
            }
            reading.iris = simd_clamp(color, .zero, Vec3(repeating: 1))
        }
        if photo.kind == .dog, let nose = photo.joint(.nose, minimum: 0.5), head.forward.z > 0.6 {
            let right = head.rotation.act(Vec3(1, 0, 0))
            let axis = simd_normalize(Vec2(right.x, -right.y))
            let core = medianColor(photo.colors(around: nose, from: 0, to: max(2, 0.03 * head.scale))) ?? .zero
            if luma(core) < 0.35 {
                var span: Float = 0
                for sign in [Float(1), -1] {
                    var t: Float = 0
                    while t < head.scale * 0.24, luma(photo.color(nose + axis * t * sign)) < luma(core) + 0.17 { t += 1 }
                    span += t
                }
                if span < head.scale * 0.34 { shape.noseSize = max(0.85, min(1.22, span / head.scale / 0.21)) }
            }
        }
        if let nose = photo.joint(.nose, minimum: 0.5) {
            let radius = max(2, 0.032 * head.scale * (photo.kind == .dog ? 1.5 : 1))
            if var color = medianColor(photo.colors(around: nose, from: 0, to: radius)) {
                if photo.kind == .dog { color = simd_min(color, Vec3(0.55, 0.42, 0.38)) * 0.8 }
                reading.nose = color
            }
        }
        return reading
    }
}

struct PhotoSampler: Sendable {
    let photo: PetPhoto
    let head: HeadPose
    let body: BodyPose
    let layout: FaceLayout
    let headLocal: Mat4
    let kind: PetKind
    let shape: PetShape
    private let anchors: [(Vec2, Vec2)]
    private let reach: Float
    private let nearest: [Int32]
    private let nearestWidth: Int
    private let nearestHeight: Int
    private let depth: [Float]
    private let depthWidth: Int
    private let depthHeight: Int
    private let depthScale: Float
    private let mouth: Set<Int>
    let tabby: Float
    let darkCoat: Vec3
    let lightCoat: Vec3
    private static let nearestStep = 3

    init(photo: PetPhoto, head: HeadPose, body: BodyPose, build: PetBuild) {
        self.photo = photo
        self.head = head
        self.body = body
        layout = build.sculpt.layout
        shape = build.shape
        kind = build.shape.kind
        headLocal = build.coat.headInverse
        reach = head.scale * 0.4
        let face = build.sculpt.layout
        var anchors: [(Vec2, Vec2)] = []
        func anchor(_ joint: PetJoint, _ q: Vec3, _ minimum: Float) {
            guard let p = photo.joint(joint, minimum: minimum) else { return }
            let from = head.project(q)
            var delta = p - from
            let limit = head.scale * 0.22
            let length = simd_length(delta)
            if length > limit { delta *= limit / length }
            anchors.append((from, delta))
        }
        for side in [Float(1), -1] {
            let left = side > 0
            anchor(left ? .leftEye : .rightEye, face.eye(side) + face.eyeRotation(side).act(Vec3(0, 0, 1)) * face.eyeRadius * 0.9, 0.3)
            anchor(left ? .leftEarBottom : .rightEarBottom, face.earBase(side) + Vec3(side * 0.02, 0, 0.06), 0.5)
        }
        anchor(.nose, face.nose, 0.3)
        self.anchors = anchors

        let step = Self.nearestStep
        let nw = (photo.width + step - 1) / step
        let nh = (photo.height + step - 1) / step
        nearestWidth = nw
        nearestHeight = nh
        var owner = [Int32](repeating: -1, count: nw * nh)
        let margin = max(2, Int(head.scale * 0.025))
        for y in 0..<nh {
            for x in 0..<nw {
                let px = min(photo.width - 1, x * step + 1), py = min(photo.height - 1, y * step + 1)
                var inside = true
                for (dx, dy) in [(0, 0), (margin, 0), (-margin, 0), (0, margin), (0, -margin)] {
                    let sx = px + dx, sy = py + dy
                    if sx < 0 || sy < 0 || sx >= photo.width || sy >= photo.height { continue }
                    if photo.mask[sy * photo.width + sx] < 160 { inside = false; break }
                }
                if inside { owner[y * nw + x] = Int32(y * nw + x) }
            }
        }
        func relax(_ x: Int, _ y: Int, _ nx: Int, _ ny: Int) {
            guard nx >= 0, ny >= 0, nx < nw, ny < nh else { return }
            let candidate = owner[ny * nw + nx]
            guard candidate >= 0 else { return }
            let index = y * nw + x
            let cx = Int(candidate) % nw, cy = Int(candidate) / nw
            let distance = (cx - x) * (cx - x) + (cy - y) * (cy - y)
            if owner[index] < 0 {
                owner[index] = candidate
            } else {
                let ox = Int(owner[index]) % nw, oy = Int(owner[index]) / nw
                if distance < (ox - x) * (ox - x) + (oy - y) * (oy - y) { owner[index] = candidate }
            }
        }
        for y in 0..<nh {
            for x in 0..<nw {
                relax(x, y, x - 1, y); relax(x, y, x, y - 1); relax(x, y, x - 1, y - 1); relax(x, y, x + 1, y - 1)
            }
            for x in stride(from: nw - 1, through: 0, by: -1) { relax(x, y, x + 1, y) }
        }
        for y in stride(from: nh - 1, through: 0, by: -1) {
            for x in stride(from: nw - 1, through: 0, by: -1) {
                relax(x, y, x + 1, y); relax(x, y, x, y + 1); relax(x, y, x + 1, y + 1); relax(x, y, x - 1, y + 1)
            }
            for x in 0..<nw { relax(x, y, x - 1, y) }
        }
        nearest = owner

        depthScale = 400 / Float(max(photo.width, photo.height))
        depthWidth = Int(Float(photo.width) * depthScale) + 1
        depthHeight = Int(Float(photo.height) * depthScale) + 1
        var buffer = [Float](repeating: -.greatestFiniteMagnitude, count: depthWidth * depthHeight)
        let vertices = build.mesh.vertices
        var placed = [Vec3?](repeating: nil, count: vertices.count)
        for (index, vertex) in vertices.enumerated() where vertex.kind < 2.5 {
            placed[index] = Self.place(vertex.canonical, vertex.bones, vertex.weights, body.transforms)
        }
        var i = 0
        let indices = build.mesh.indices
        while i < indices.count {
            if let a = placed[Int(indices[i])], let b = placed[Int(indices[i + 1])], let c = placed[Int(indices[i + 2])] {
                Self.fill(a, b, c, depthScale, depthWidth, depthHeight, &buffer)
            }
            i += 3
        }
        depth = buffer
        mouth = Self.findMouth(photo, head: head)
        (tabby, darkCoat, lightCoat) = Self.readCoat(photo, head: head, kind: build.shape.kind)
    }

    private static func fill(_ a: Vec3, _ b: Vec3, _ c: Vec3, _ s: Float, _ w: Int, _ h: Int, _ buffer: inout [Float]) {
        let p = [Vec2(a.x, -a.y) * s, Vec2(b.x, -b.y) * s, Vec2(c.x, -c.y) * s]
        let area = (p[1].x - p[0].x) * (p[2].y - p[0].y) - (p[2].x - p[0].x) * (p[1].y - p[0].y)
        if abs(area) < 1e-4 { return }
        let x0 = max(0, Int(min(p[0].x, p[1].x, p[2].x))), x1 = min(w - 1, Int(max(p[0].x, p[1].x, p[2].x)) + 1)
        let y0 = max(0, Int(min(p[0].y, p[1].y, p[2].y))), y1 = min(h - 1, Int(max(p[0].y, p[1].y, p[2].y)) + 1)
        if x0 > x1 || y0 > y1 || (x1 - x0) * (y1 - y0) > 40_000 { return }
        for y in y0...y1 {
            for x in x0...x1 {
                let q = Vec2(Float(x) + 0.5, Float(y) + 0.5)
                let u = ((p[1].x - q.x) * (p[2].y - q.y) - (p[2].x - q.x) * (p[1].y - q.y)) / area
                let v = ((p[2].x - q.x) * (p[0].y - q.y) - (p[0].x - q.x) * (p[2].y - q.y)) / area
                let t = 1 - u - v
                if u < -0.01 || v < -0.01 || t < -0.01 { continue }
                let z = a.z * u + b.z * v + c.z * t
                if z > buffer[y * w + x] { buffer[y * w + x] = z }
            }
        }
    }

    static func place(_ p: Vec3, _ bones: SIMD4<UInt8>, _ weights: Vec4, _ transforms: [Mat4?]) -> Vec3? {
        var sum = Vec3.zero
        var total: Float = 0
        for slot in 0..<4 where weights[slot] > 0 {
            guard let map = transforms[Int(bones[slot])] else {
                if slot == 0 { return nil }
                continue
            }
            sum += map.point(p) * weights[slot]
            total += weights[slot]
        }
        return total > 0.3 ? sum / total : nil
    }

    private static func findMouth(_ photo: PetPhoto, head: HeadPose) -> Set<Int> {
        guard let nose = photo.joint(.nose, minimum: 0.4) else { return [] }
        let down = head.rotation.act(Vec3(0, -1, 0))
        let axis = simd_normalize(Vec2(down.x, -down.y) + Vec2(0, 0.6))
        let step = nearestStep
        let width = (photo.width + step - 1) / step
        let height = (photo.height + step - 1) / step
        let s = head.scale
        var reds: Set<Int> = []
        let radius = Int(1.15 * s)
        for y in stride(from: max(0, Int(nose.y) - radius), to: min(photo.height, Int(nose.y) + radius), by: step) {
            for x in stride(from: max(0, Int(nose.x) - radius), to: min(photo.width, Int(nose.x) + radius), by: step) {
                let d = Vec2(Float(x), Float(y)) - nose
                let along = simd_dot(d, axis)
                guard along > 0.1 * s, simd_length(d) < 1.15 * s, simd_length(d - axis * along) < 0.6 * s else { continue }
                let c = photo.color(Vec2(Float(x) + 0.5, Float(y) + 0.5))
                if c.x > 0.3, c.x > c.y * 1.28, c.z > c.y * 0.88, c.x - c.y > 0.12 { reds.insert((y / step) * width + x / step) }
            }
        }
        let share = Float(reds.count * step * step) / (s * s)
        var muzzle: [Float] = []
        let across = Vec2(-axis.y, axis.x)
        for sign in [Float(1), -1] {
            for offset in stride(from: Float(0.24), through: 0.4, by: 0.04) {
                let p = nose + across * offset * sign * s + axis * 0.05 * s
                if photo.inside(p) { muzzle.append(luma(photo.color(p))) }
            }
        }
        var lips: Set<Int> = []
        let reference = muzzle.sorted().dropFirst(muzzle.count / 2).first ?? 0
        if reference > 0.42 {
            for y in stride(from: max(0, Int(nose.y) - radius), to: min(photo.height, Int(nose.y) + radius), by: step) {
                for x in stride(from: max(0, Int(nose.x) - radius), to: min(photo.width, Int(nose.x) + radius), by: step) {
                    let d = Vec2(Float(x), Float(y)) - nose
                    let along = simd_dot(d, axis)
                    guard along > 0.04 * s, along < 0.42 * s, simd_length(d - axis * along) < 0.3 * s else { continue }
                    if luma(photo.color(Vec2(Float(x) + 0.5, Float(y) + 0.5))) < reference * 0.58 { lips.insert((y / step) * width + x / step) }
                }
            }
        }
        guard share > 0.018 else { return lips }
        let grow = max(2, Int(0.075 * s) / step)
        var found = reds
        let wide = max(2, Int(0.2 * s) / step)
        for index in reds {
            let x = index % width, y = index / width
            for dy in stride(from: -wide, through: wide, by: 1) {
                for dx in stride(from: -wide, through: wide, by: 1) where dx * dx + dy * dy <= wide * wide {
                    let nx = x + dx, ny = y + dy
                    guard nx >= 0, ny >= 0, nx < width, ny < height, !found.contains(ny * width + nx) else { continue }
                    let p = Vec2(Float(nx * step + 1), Float(ny * step + 1))
                    if simd_dot(p - nose, axis) > 0.1 * s, luma(photo.color(p)) < 0.3 { found.insert(ny * width + nx) }
                }
            }
        }
        for index in reds {
            let x = index % width, y = index / width
            for dy in -grow...grow {
                for dx in -grow...grow where dx * dx + dy * dy <= grow * grow {
                    let nx = x + dx, ny = y + dy
                    if nx >= 0, ny >= 0, nx < width, ny < height { found.insert(ny * width + nx) }
                }
            }
        }
        return found.union(lips)
    }

    static func plausible(_ c: Vec3) -> Bool {
        let spread = c.max() - c.min()
        if spread < 0.07 { return true }
        if c.y >= c.x * 1.0, c.y > c.z * 1.06 { return false }
        if c.z > c.x * 1.5, spread > 0.24 { return false }
        return true
    }

    private static func readCoat(_ photo: PetPhoto, head: HeadPose, kind: PetKind) -> (Float, Vec3, Vec3) {
        var values: [Vec3] = []
        var ridge: [Float] = []
        for row in 0..<14 {
            var line: [Float] = []
            for column in 0..<48 {
                let x = (Float(column) / 47 - 0.5) * 0.56
                let y = 0.18 + Float(row) / 13 * 0.24
                let p = head.project(Vec3(x, y, 0.36 - (y - 0.1) * 0.55))
                guard photo.inside(p) else { continue }
                let c = photo.color(p)
                values.append(c)
                line.append(luma(c))
            }
            guard line.count > 24 else { continue }
            for index in 4..<(line.count - 4) {
                let around = line[(index - 4)...(index + 4)].reduce(0, +) / 9
                ridge.append(line[index] - around)
            }
        }
        guard values.count > 60, !ridge.isEmpty else { return (0, Vec3(repeating: 0.4), Vec3(repeating: 0.6)) }
        let sorted = values.sorted { luma($0) < luma($1) }
        let dark = medianColor(Array(sorted.prefix(sorted.count / 4))) ?? .zero
        let light = medianColor(Array(sorted.suffix(sorted.count / 3))) ?? .zero
        let deviation = sqrt(ridge.reduce(0) { $0 + $1 * $1 } / Float(ridge.count))
        let strength = kind == .cat && head.forward.z > 0.45 ? smooth(0.028, 0.06, deviation) * smooth(0.06, 0.14, luma(light) - luma(dark)) : 0
        return (strength, dark, light)
    }

    func innerEar() -> Vec3? {
        var colors: [Vec3] = []
        for joint in [PetJoint.leftEarMiddle, .rightEarMiddle] {
            guard shape.earStyle == .erect, head.forward.z > 0.55, let p = photo.joint(joint, minimum: 0.6), photo.inside(p) else { continue }
            if let c = medianColor(photo.colors(around: p, from: 0, to: head.scale * 0.05)) { colors.append(c) }
        }
        return colors.isEmpty ? nil : colors.reduce(.zero, +) / Float(colors.count)
    }

    func sample(_ p: Vec3, _ n: Vec3, _ bones: SIMD4<UInt8>, _ weights: Vec4, region: CoatRegion) -> (Vec3, Float) {
        guard let place = Self.place(p, bones, weights, body.transforms), let map = body.transforms[Int(bones[0])] else { return (.zero, 0) }
        let normal = simd_normalize(map.direction(n))
        var confidence = smooth(0.12, 0.6, normal.z)
        if confidence <= 0 { return (.zero, 0) }
        confidence *= body.trust[Int(bones[0])]
        var q = Vec2(place.x, -place.y)
        let isHead = region == .head || region == .earOuter || region == .earInner
        if isHead || Int(bones[0]) == Bone.neck.rawValue {
            var shift = Vec2.zero
            var total: Float = 0.12
            for (from, delta) in anchors {
                let d = simd_length_squared(q - from) / (reach * reach)
                let w = exp(-d * 2.2)
                shift += delta * w
                total += w
            }
            q += shift / total
        }
        let dx = Int(place.x * depthScale), dy = Int(-place.y * depthScale)
        if dx >= 0, dy >= 0, dx < depthWidth, dy < depthHeight {
            let top = depth[dy * depthWidth + dx]
            let tolerance = body.unit * (isHead ? 0.09 : 0.16)
            if top > place.z + tolerance { return (.zero, 0) }
        }
        if region == .head {
            let local = headLocal.point(p)
            for side in [Float(1), -1] {
                let e = (local - layout.eye(side)) / Vec3(1.12, 1, 1)
                let d = simd_length(e)
                confidence *= smooth(layout.eyeRadius * 1.12, layout.eyeRadius * 1.38, d)
            }
            let fromNose = simd_length(local - layout.nose + Vec3(0, 0, 0.03))
            confidence *= smooth(0.05 * shape.noseSize * (kind == .dog ? 2.3 : 1), 0.085 * shape.noseSize * (kind == .dog ? 2.5 : 1), fromNose)
        }
        let step = Self.nearestStep
        let nx = Int(q.x) / step, ny = Int(q.y) / step
        guard q.x >= 0, q.y >= 0, nx < nearestWidth, ny < nearestHeight else { return (.zero, 0) }
        let owner = nearest[ny * nearestWidth + nx]
        guard owner >= 0 else { return (.zero, 0) }
        if mouth.contains(ny * nearestWidth + nx) { return (.zero, 0) }
        if Int(owner) != ny * nearestWidth + nx {
            let target = Vec2(Float(Int(owner) % nearestWidth * step + 1), Float(Int(owner) / nearestWidth * step + 1))
            let away = simd_length(target - q) / body.unit
            confidence *= smooth(0.38, 0.04, away) * 0.6
            q = target
            if mouth.contains(Int(owner)) { return (.zero, 0) }
        }
        if confidence < 0.01 { return (.zero, 0) }
        let color = photo.color(q)
        if !Self.plausible(color) { return (.zero, 0) }
        return (color, confidence)
    }
}

extension Bone {
    var mirrored: Bone {
        switch self {
        case .earLeft: .earRight
        case .earRight: .earLeft
        case .eyeLeft: .eyeRight
        case .eyeRight: .eyeLeft
        case .lidUpperLeft: .lidUpperRight
        case .lidUpperRight: .lidUpperLeft
        case .lidLowerLeft: .lidLowerRight
        case .lidLowerRight: .lidLowerLeft
        case .upperArmLeft: .upperArmRight
        case .upperArmRight: .upperArmLeft
        case .forearmLeft: .forearmRight
        case .forearmRight: .forearmLeft
        case .handLeft: .handRight
        case .handRight: .handLeft
        case .thighLeft: .thighRight
        case .thighRight: .thighLeft
        case .shinLeft: .shinRight
        case .shinRight: .shinLeft
        case .metatarsalLeft: .metatarsalRight
        case .metatarsalRight: .metatarsalLeft
        case .footLeft: .footRight
        case .footRight: .footLeft
        default: self
        }
    }

    static let mirrorTable: [UInt8] = allCases.map { UInt8($0.mirrored.rawValue) }
}

@inline(__always) func mirror(_ v: Vec3) -> Vec3 { Vec3(-v.x, v.y, v.z) }

@inline(__always) func mirror(_ bones: SIMD4<UInt8>) -> SIMD4<UInt8> {
    SIMD4(Bone.mirrorTable[Int(bones.x)], Bone.mirrorTable[Int(bones.y)], Bone.mirrorTable[Int(bones.z)], Bone.mirrorTable[Int(bones.w)])
}

struct VertexColors: Sendable {
    var colors: [Vec3]
    var seenShare: Float
    var muzzle: Vec3?

    static func solve(_ build: PetBuild, _ sampler: PhotoSampler) -> VertexColors {
        let vertices = build.mesh.vertices
        let count = vertices.count
        var seeds = [Vec4](repeating: .zero, count: count)
        seeds.withUnsafeMutableBufferPointer { buffer in
            let box = UncheckedBox(value: buffer)
            let chunk = 256
            concurrentRows((count + chunk - 1) / chunk) { block in
                for index in (block * chunk)..<min(count, (block + 1) * chunk) {
                    let v = vertices[index]
                    if v.kind > 2.5 || (v.kind > 0.5 && v.kind < 1.5) { continue }
                    let region = CoatRegion(rawValue: Int(v.region)) ?? .body
                    let (own, a) = sampler.sample(v.canonical, v.canonicalNormal, v.bones, v.weights, region: region)
                    let (other, b) = sampler.sample(mirror(v.canonical), mirror(v.canonicalNormal), mirror(v.bones), v.weights, region: region)
                    let wa = a, wb = b * 0.75 * max(0, 1 - a * 1.6)
                    let total = wa + wb
                    if total > 0.015 { box.value[index] = Vec4((own * wa + other * wb) / total, min(1, total)) }
                }
            }
        }
        var edges = [[Int32]](repeating: [], count: count)
        let indices = build.mesh.indices
        var i = 0
        while i < indices.count {
            let a = indices[i], b = indices[i + 1], c = indices[i + 2]
            edges[Int(a)].append(Int32(b))
            edges[Int(b)].append(Int32(c))
            edges[Int(c)].append(Int32(a))
            i += 3
        }
        var bridges = [Int32](repeating: -1, count: count)
        let bodyIndices = vertices.indices.filter { vertices[$0].region == 2 && vertices[$0].kind < 0.5 }
        for index in vertices.indices where vertices[index].region > 2.5 && vertices[index].uv.y < 0.2 {
            var best: Int32 = -1
            var distance = Float.greatestFiniteMagnitude
            for other in bodyIndices {
                let d = simd_length_squared(vertices[other].canonical - vertices[index].canonical)
                if d < distance { distance = d; best = Int32(other) }
            }
            bridges[index] = best
        }
        var top: [Vec3] = []
        for index in 0..<count where seeds[index].w > 0.35 {
            let v = vertices[index]
            if v.region == 2 {
                let q = build.coat.headInverse.point(v.canonical)
                if q.y > 0.16 || (abs(q.x) > 0.3 && q.z < 0.3) { top.append(seeds[index].xyz) }
            } else if v.region == 0, v.canonicalNormal.y > -0.25, v.canonicalNormal.z < 0.5 {
                top.append(seeds[index].xyz)
                top.append(seeds[index].xyz)
            }
        }
        let dorsal = medianColor(top)
        var front: [Vec3] = []
        for index in 0..<count where seeds[index].w > 0.35 && vertices[index].region < 0.5 && vertices[index].canonicalNormal.z > 0.3 { front.append(seeds[index].xyz) }
        let ventral = medianColor(front)
        var isSolid = false
        if let dorsal, let ventral {
            let step = luma(dorsal) - luma(ventral)
            isSolid = step > -0.03 && step < 0.28 && luma(dorsal) > 0.4
            let white = front.filter { luma($0) > 0.7 && chroma($0) < 0.13 }.count
            if white * 5 > front.count, chroma(dorsal) > 0.2 { isSolid = false }
        }
        var anchors = [Float](repeating: 0, count: count)
        if dorsal != nil {
            for index in 0..<count where seeds[index].w < 0.1 {
                let v = vertices[index]
                if isSolid, v.region < 1.5 {
                    anchors[index] = 0.14
                } else if v.region == 0 {
                    anchors[index] = smooth(-0.45, 0.35, v.canonicalNormal.y) * smooth(0.5, 0.0, v.canonicalNormal.z) * 0.05
                } else if v.region == 2 {
                    let q = build.coat.headInverse.point(v.canonical)
                    anchors[index] = q.z < 0.1 && q.y > -0.1 ? 0.04 : 0
                } else if v.region == 3 {
                    anchors[index] = 0.02
                }
            }
        }
        var state = seeds.map { $0.xyz }
        let seen = seeds.filter { $0.w > 0.2 }
        let average = dorsal ?? (seen.isEmpty ? Vec3(repeating: 0.5) : seen.reduce(Vec3.zero) { $0 + $1.xyz } / Float(seen.count))
        var filled = seeds.map { $0.w > 0.015 }
        for index in 0..<count where !filled[index] { state[index] = average }
        for _ in 0..<420 {
            var next = state
            var nextFilled = filled
            for index in 0..<count {
                let seed = seeds[index]
                if seed.w > 0.95 { continue }
                var sum = Vec3.zero
                var total: Float = 0
                let ear = vertices[index].region > 2.5
                for neighbour in edges[index] where filled[Int(neighbour)] && (vertices[Int(neighbour)].region > 2.5) == ear {
                    sum += state[Int(neighbour)]
                    total += 1
                }
                if bridges[index] >= 0, filled[Int(bridges[index])] {
                    sum += state[Int(bridges[index])]
                    total += 1
                }
                if total == 0 { continue }
                let pull = seed.w * seed.w * 24
                let anchor = anchors[index]
                next[index] = (sum / total + seed.xyz * pull + average * anchor) / (1 + pull + anchor)
                nextFilled[index] = true
            }
            state = next
            filled = nextFilled
        }
        let mirrors = Self.mirrors(vertices)
        let settled = state
        for index in 0..<count where mirrors[index] >= 0 {
            let other = Int(mirrors[index])
            let mine = seeds[index].w + 0.08, theirs = seeds[other].w + 0.08
            let share = max(0, 1 - seeds[index].w * 2.5)
            let blended = (settled[index] * mine + settled[other] * theirs) / (mine + theirs)
            state[index] = settled[index] + (blended - settled[index]) * share
        }
        var furry = 0
        var visible = 0
        var muzzle = Vec3.zero
        var muzzleCount: Float = 0
        for index in 0..<count where vertices[index].kind < 0.5 {
            furry += 1
            if seeds[index].w > 0.2 { visible += 1 }
            if vertices[index].region == 2 {
                let q = build.coat.headInverse.point(vertices[index].canonical)
                if simd_length(q - build.sculpt.layout.nose) < 0.22 { muzzle += state[index]; muzzleCount += 1 }
            }
        }
        return VertexColors(colors: state, seenShare: Float(visible) / Float(max(1, furry)), muzzle: muzzleCount > 0 ? muzzle / muzzleCount : nil)
    }
}

extension VertexColors {
    static func mirrors(_ vertices: [PetVertex]) -> [Int32] {
        let cell: Float = 0.12
        struct Key: Hashable { var x: Int32; var y: Int32; var z: Int32 }
        func key(_ p: Vec3) -> Key { Key(x: Int32((p.x / cell).rounded(.down)), y: Int32((p.y / cell).rounded(.down)), z: Int32((p.z / cell).rounded(.down))) }
        var grid: [Key: [Int32]] = [:]
        for index in vertices.indices { grid[key(vertices[index].canonical), default: []].append(Int32(index)) }
        return vertices.indices.map { index in
            let v = vertices[index]
            let target = mirror(v.canonical)
            let k = key(target)
            var best: Int32 = -1
            var distance: Float = 0.04
            for dx in Int32(-1)...1 {
                for dy in Int32(-1)...1 {
                    for dz in Int32(-1)...1 {
                        for other in grid[Key(x: k.x + dx, y: k.y + dy, z: k.z + dz)] ?? [] where vertices[Int(other)].region == v.region {
                            let d = simd_length_squared(vertices[Int(other)].canonical - target)
                            if d < distance { distance = d; best = other }
                        }
                    }
                }
            }
            return best
        }
    }
}

enum Tabby {
    static func wave(_ p: Vec3) -> Float {
        sin(p.x * 1.7 + p.y * 2.3) * 0.5 + sin(p.y * 4.1 - p.z * 1.9 + 1.3) * 0.3 + sin(p.z * 5.3 + p.x * 3.7 + 0.6) * 0.2
    }

    static func stripe(_ base: Vec3, at p: Vec3, normal: Vec3, bone: Bone, sampler: PhotoSampler) -> Vec3 {
        let warp = wave(p) * 0.55
        var phase: Float
        var strength = sampler.tabby
        switch bone {
        case .pelvis, .spine, .chest, .neck:
            phase = (p.z * 13 + p.y * 2.4 + warp * 5.5)
            strength *= smooth(-0.75, -0.1, normal.y) * smooth(0.75, 0.2, normal.z)
        case .tail0, .tail1, .tail2, .tail3, .tail4:
            phase = simd_length(Vec2(p.y, p.z)) * 11 + warp
        case .thighLeft, .thighRight, .upperArmLeft, .upperArmRight:
            phase = p.y * 13 + p.z * 7 + warp * 4
        default:
            phase = p.y * 14 + warp * 2.6
            strength *= 0.6
        }
        strength *= 1 - smooth(0.46, 0.64, luma(base))
        let band = smooth(0.0, 0.95, sin(phase)) * clamp01(0.55 + 0.75 * wave(p * 2.3))
        let contrast = max(0.42, min(0.88, luma(sampler.darkCoat) / max(0.08, luma(sampler.lightCoat))))
        let deep = base * contrast
        let bright = base * (1 + (1 - contrast) * 0.22)
        return bright + (deep - bright) * clamp01(band) * strength
    }
}

enum TilePainter {
    static func paint(_ build: PetBuild, _ sampler: PhotoSampler, _ fallback: VertexColors) -> CoatImage {
        let side = CoatLayout.side
        let vertices = build.mesh.vertices
        let indices = build.mesh.indices
        var colors = [Vec4](repeating: .zero, count: side * side)
        var depths = [Float](repeating: -.greatestFiniteMagnitude, count: side * side)
        struct Job { var a: Int; var b: Int; var c: Int; var tile: CoatTile; var ta: Vec2; var tb: Vec2; var tc: Vec2; var axis: Vec3; var region: CoatRegion }
        let layout = build.coat

        func tiles(_ region: CoatRegion, _ n: Vec3, _ center: Vec3) -> [(CoatTile, Vec3)] {
            switch region {
            case .earOuter: return [(CoatLayout.earOuter, .zero)]
            case .earInner: return [(CoatLayout.earInner, .zero)]
            case .limb: return [(center.x > 0 ? CoatLayout.bodyLeft : CoatLayout.bodyRight, Vec3(center.x > 0 ? 1 : -1, 0, 0))]
            case .head:
                let m = simd_normalize(layout.headInverse.direction(n))
                var list: [(CoatTile, Vec3)] = []
                if abs(m.x) > 0.12 { list.append((m.x > 0 ? CoatLayout.headLeft : CoatLayout.headRight, Vec3(m.x > 0 ? 1 : -1, 0, 0))) }
                if abs(m.y) > 0.12 { list.append((m.y > 0 ? CoatLayout.headTop : CoatLayout.headUnder, Vec3(0, m.y > 0 ? 1 : -1, 0))) }
                if abs(m.z) > 0.08 { list.append((m.z > 0 ? CoatLayout.headFront : CoatLayout.headBack, Vec3(0, 0, m.z > 0 ? 1 : -1))) }
                return list
            case .body:
                var list: [(CoatTile, Vec3)] = []
                if abs(n.x) > 0.02 { list.append((n.x > 0 ? CoatLayout.bodyLeft : CoatLayout.bodyRight, Vec3(n.x > 0 ? 1 : -1, 0, 0))) }
                if abs(n.y) > 0.12 { list.append((n.y > 0 ? CoatLayout.bodyTop : CoatLayout.bodyUnder, Vec3(0, n.y > 0 ? 1 : -1, 0))) }
                if n.z > 0.12, layout.body(center).z > 0.58 { list.append((CoatLayout.bodyFront, Vec3(0, 0, 1))) }
                return list
            }
        }

        func texel(_ v: PetVertex, _ tile: CoatTile, _ axis: Vec3, _ region: CoatRegion) -> Vec2 {
            switch region {
            case .earOuter, .earInner: return CoatLayout.texel(tile, v.uv.x, v.uv.y)
            case .head:
                let c = CoatLayout.head(layout.headInverse.point(v.canonical))
                if axis.x != 0 { return CoatLayout.texel(tile, c.z, c.y) }
                if axis.y != 0 { return CoatLayout.texel(tile, c.x, c.z) }
                return CoatLayout.texel(tile, c.x, c.y)
            default:
                let c = layout.body(v.canonical)
                if axis.x != 0 { return CoatLayout.texel(tile, c.z, c.y) }
                if axis.y != 0 { return CoatLayout.texel(tile, c.z, c.x) }
                return CoatLayout.texel(tile, c.x, c.y)
            }
        }

        var jobs: [String: [Job]] = [:]
        var i = 0
        while i < indices.count {
            let a = Int(indices[i]), b = Int(indices[i + 1]), c = Int(indices[i + 2])
            i += 3
            let va = vertices[a], vb = vertices[b], vc = vertices[c]
            if va.kind > 2.5 { continue }
            let n = va.canonicalNormal + vb.canonicalNormal + vc.canonicalNormal
            let normal = simd_length(n) > 1e-4 ? simd_normalize(n) : Vec3(0, 1, 0)
            let center = (va.canonical + vb.canonical + vc.canonical) / 3
            var regions: Set<Int> = [Int(va.region), Int(vb.region), Int(vc.region)]
            if va.region > 2.5 || vb.region > 2.5 || vc.region > 2.5 { regions = regions.filter { $0 > 2 } }
            for raw in regions {
                guard let region = CoatRegion(rawValue: raw) else { continue }
                for (tile, axis) in tiles(region, normal, center) {
                    jobs["\(tile.x)-\(tile.y)", default: []].append(Job(a: a, b: b, c: c, tile: tile, ta: texel(va, tile, axis, region), tb: texel(vb, tile, axis, region), tc: texel(vc, tile, axis, region), axis: axis, region: region))
                }
            }
        }
        let groups = Array(jobs.values)
        colors.withUnsafeMutableBufferPointer { colorBuffer in
            depths.withUnsafeMutableBufferPointer { depthBuffer in
                let colorBox = UncheckedBox(value: colorBuffer)
                let depthBox = UncheckedBox(value: depthBuffer)
                concurrentRows(groups.count) { group in
                    for job in groups[group] {
                        let tile = job.tile
                        let area = (job.tb.x - job.ta.x) * (job.tc.y - job.ta.y) - (job.tc.x - job.ta.x) * (job.tb.y - job.ta.y)
                        if abs(area) < 1e-5 { continue }
                        let x0 = max(tile.x, Int(min(job.ta.x, job.tb.x, job.tc.x)) - 1), x1 = min(tile.x + tile.width - 1, Int(max(job.ta.x, job.tb.x, job.tc.x)) + 1)
                        let y0 = max(tile.y, Int(min(job.ta.y, job.tb.y, job.tc.y)) - 1), y1 = min(tile.y + tile.height - 1, Int(max(job.ta.y, job.tb.y, job.tc.y)) + 1)
                        if x0 > x1 || y0 > y1 { continue }
                        let va = vertices[job.a], vb = vertices[job.b], vc = vertices[job.c]
                        for y in y0...y1 {
                            for x in x0...x1 {
                                let q = Vec2(Float(x) + 0.5, Float(y) + 0.5)
                                let u = ((job.tb.x - q.x) * (job.tc.y - q.y) - (job.tc.x - q.x) * (job.tb.y - q.y)) / area
                                let v = ((job.tc.x - q.x) * (job.ta.y - q.y) - (job.ta.x - q.x) * (job.tc.y - q.y)) / area
                                let w = 1 - u - v
                                if u < -0.02 || v < -0.02 || w < -0.02 { continue }
                                let p = va.canonical * u + vb.canonical * v + vc.canonical * w
                                let depth = simd_dot(p, job.axis)
                                let slot = y * side + x
                                if depth < depthBox.value[slot] { continue }
                                depthBox.value[slot] = depth
                                let n = simd_normalize(va.canonicalNormal * u + vb.canonicalNormal * v + vc.canonicalNormal * w)
                                let source = u > v ? (u > w ? va : vc) : (v > w ? vb : vc)
                                let base = fallback.colors[job.a] * u + fallback.colors[job.b] * v + fallback.colors[job.c] * w
                                var color = base
                                if source.kind < 0.5 || source.kind > 1.5 {
                                    let (own, a) = sampler.sample(p, n, source.bones, source.weights, region: job.region)
                                    let ka = smooth(0.02, 0.35, a)
                                    if ka < 0.99 {
                                        let (other, b) = sampler.sample(mirror(p), mirror(n), mirror(source.bones), source.weights, region: job.region)
                                        color = base + (other - base) * smooth(0.04, 0.45, b)
                                    }
                                        if sampler.tabby > 0.05, job.region == .body || job.region == .limb, color == base {
                                        color = Tabby.stripe(base, at: p, normal: n, bone: Bone(rawValue: Int(source.bones[0])) ?? .spine, sampler: sampler)
                                    }
                                    color = color + (own - color) * ka
                                }
                                colorBox.value[slot] = Vec4(color, 1)
                            }
                        }
                    }
                }
            }
        }
        fillGaps(&colors, side: side)
        let pixels = colors.map { c -> SIMD4<UInt8> in
            let v = simd_clamp(c.xyz, .zero, Vec3(repeating: 1)) * 255
            return SIMD4(UInt8(v.x), UInt8(v.y), UInt8(v.z), 255)
        }
        return CoatImage(side: side, pixels: pixels)
    }

    static func fillGaps(_ colors: inout [Vec4], side: Int) {
        var levels: [(Int, [Vec4])] = [(side, colors)]
        while levels.last!.0 > 8 {
            let (size, source) = levels.last!
            let half = size / 2
            var next = [Vec4](repeating: .zero, count: half * half)
            for y in 0..<half {
                for x in 0..<half {
                    let sum = source[(y * 2) * size + x * 2] + source[(y * 2) * size + x * 2 + 1] + source[(y * 2 + 1) * size + x * 2] + source[(y * 2 + 1) * size + x * 2 + 1]
                    if sum.w > 0 { next[y * half + x] = Vec4(sum.xyz / sum.w, 1) }
                }
            }
            for index in next.indices where next[index].w > 0 && next[index].w < 1 { next[index].w = 1 }
            levels.append((half, next))
        }
        for level in stride(from: levels.count - 2, through: 0, by: -1) {
            let size = levels[level].0
            let half = size / 2
            for y in 0..<size {
                for x in 0..<size where levels[level].1[y * size + x].w == 0 {
                    levels[level].1[y * size + x] = levels[level + 1].1[(y / 2) * half + x / 2]
                }
            }
        }
        colors = levels[0].1
    }
}
