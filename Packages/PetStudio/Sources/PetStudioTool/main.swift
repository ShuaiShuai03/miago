import CoreGraphics
import Foundation
import ImageIO
import Metal
import PetStudio
import UniformTypeIdentifiers

func save(_ image: CGImage, _ path: String) {
    guard let destination = CGImageDestinationCreateWithURL(URL(fileURLWithPath: path) as CFURL, UTType.png.identifier as CFString, 1, nil) else { return }
    CGImageDestinationAddImage(destination, image, nil)
    CGImageDestinationFinalize(destination)
}

func sheet(_ images: [CGImage], columns: Int) -> CGImage? {
    guard let first = images.first else { return nil }
    let rows = (images.count + columns - 1) / columns
    guard let context = CGContext(data: nil, width: first.width * columns, height: first.height * rows, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) else { return nil }
    for (index, image) in images.enumerated() {
        context.draw(image, in: CGRect(x: (index % columns) * first.width, y: (rows - 1 - index / columns) * first.height, width: first.width, height: first.height))
    }
    return context.makeImage()
}

let arguments = CommandLine.arguments
let command = arguments.count > 1 ? arguments[1] : "base"
let output = arguments.count > 2 ? arguments[2] : "out.png"
let renderer = try PetRenderer()
let backdrop = MTLClearColor(red: 0.93, green: 0.85, blue: 0.76, alpha: 1)

if command == "base" {
    var images: [CGImage] = []
    for kind in PetKind.allCases {
        for pose in [PetPose.sit, .stand, .lie, .sleep] {
            let shape = PetShape.base(kind)
            let start = Date()
            let build = MeshBuilder.build(shape: shape, pose: pose)
            let elapsed = Date().timeIntervalSince(start)
            let tint: SIMD4<UInt8> = kind == .cat ? SIMD4(196, 142, 92, 255) : SIMD4(205, 170, 125, 255)
            renderer.load(build, coat: CoatImage(side: 2048, pixels: [SIMD4<UInt8>](repeating: tint, count: 2048 * 2048)), palette: .base(kind))
            var animator = PetAnimator(kind: kind, pose: pose, phase: pose == .sleep ? .night : .day)
            var motion = PetMotion()
            for _ in 0..<10 { motion = animator.advance(by: 0.03) }
            let camera = PetCamera(yaw: pose == .stand ? -1.1 : -0.5, pitch: 0.12, distance: 10.5, target: SIMD3(0, max(1.2, build.mesh.height * 0.48), 0))
            if let image = renderer.snapshot(width: 700, height: 700, motion: motion, camera: camera, lighting: PetLighting(.day), clear: backdrop) { images.append(image) }
            print(kind, pose, build.mesh.vertices.count, build.mesh.indices.count / 3, String(format: "%.2fs", elapsed), build.mesh.height)
        }
    }
    if let image = sheet(images, columns: 4) { save(image, output) }
}

func readImage(_ path: String) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
    return CGImageSourceCreateImageAtIndex(source, 0, nil)
}

func thumbnail(_ path: String) -> CGImage? {
    guard let source = CGImageSourceCreateWithURL(URL(fileURLWithPath: path) as CFURL, nil) else { return nil }
    return CGImageSourceCreateThumbnailAtIndex(source, 0, [kCGImageSourceCreateThumbnailFromImageAlways: true, kCGImageSourceCreateThumbnailWithTransform: true, kCGImageSourceThumbnailMaxPixelSize: 1600] as CFDictionary)
}

if command == "analyse" {
    for path in arguments.dropFirst(3) {
        guard let image = thumbnail(path), let mark = PhotoFingerprint.make(image) else { print("skip", path); continue }
        let name = URL(fileURLWithPath: path).deletingPathExtension().lastPathComponent
        let record = RecordedAnalysis(name: name, fingerprint: mark, analysis: try await VisionPhotoReader().read(image))
        try JSONEncoder().encode(record).write(to: URL(fileURLWithPath: output).appendingPathComponent(name + ".json"))
        print(name, record.analysis.animals.map(\.kind), record.analysis.joints.count)
    }
}

if command == "photo" {
    var images: [CGImage] = []
    for stem in arguments.dropFirst(3) {
        guard let source = thumbnail(stem) else { print("skip", stem); continue }
        let analysis = try await VisionPhotoReader().read(source)
        let kind = analysis.animals.first?.kind ?? .dog
        do {
            let start = Date()
            let look = try await FigureMaker.make(from: source, kind: kind)
            print(URL(fileURLWithPath: stem).lastPathComponent, String(format: "%.2fs seen %.2f", Date().timeIntervalSince(start), look.seenShare), look.shape)
            let side = 700
            if let context = CGContext(data: nil, width: side, height: side, bitsPerComponent: 8, bytesPerRow: 0, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue) {
                let scale = Double(side) / Double(max(source.width, source.height))
                context.draw(source, in: CGRect(x: 0, y: 0, width: Double(source.width) * scale, height: Double(source.height) * scale))
                if let image = context.makeImage() { images.append(image) }
            }
            let views: [(PetPose, Float, Float, Bool)] = [(.sit, 0.0, 5.2, true), (.sit, -0.6, 10, false), (.stand, -1.2, 10.5, false)]
            for (pose, yaw, distance, close) in views {
                let build = MeshBuilder.build(shape: look.shape, pose: pose)
                renderer.load(build, coat: look.coat, palette: look.palette)
                var animator = PetAnimator(kind: look.shape.kind, pose: pose, phase: .day)
                var motion = PetMotion()
                for _ in 0..<10 { motion = animator.advance(by: 0.03) }
                let target = close ? build.mesh.headCenter + SIMD3(0, 0.05, 0) : SIMD3(0, max(1.2, build.mesh.height * 0.48), 0)
                if let image = renderer.snapshot(width: side, height: side, motion: motion, camera: PetCamera(yaw: yaw, pitch: 0.08, distance: distance, target: target), lighting: PetLighting(.day), clear: backdrop) { images.append(image) }
            }
            if ProcessInfo.processInfo.environment["ATLAS"] != nil {
                let provider = CGDataProvider(data: look.coat.pixels.withUnsafeBytes { Data($0) } as CFData)!
                if let atlas = CGImage(width: 2048, height: 2048, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: 8192, space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.noneSkipLast.rawValue), provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent) { save(atlas, output + ".atlas.png") }
            }
        } catch { print(stem, error) }
    }
    if let image = sheet(images, columns: 4) { save(image, output) }
}
