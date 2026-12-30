import CoreGraphics
import Foundation
import Metal
import simd

public struct PetPalette: Codable, Sendable, Equatable {
    public var irisInner: Vec3
    public var irisOuter: Vec3
    public var nose: Vec3
    public var innerEar: Vec3
    public var whisker: Vec3

    public init(irisInner: Vec3, irisOuter: Vec3, nose: Vec3, innerEar: Vec3, whisker: Vec3) {
        self.irisInner = irisInner
        self.irisOuter = irisOuter
        self.nose = nose
        self.innerEar = innerEar
        self.whisker = whisker
    }

    public static func base(_ kind: PetKind) -> PetPalette {
        switch kind {
        case .cat:
            PetPalette(irisInner: Vec3(0.55, 0.42, 0.08), irisOuter: Vec3(0.3, 0.32, 0.06), nose: Vec3(0.5, 0.2, 0.17), innerEar: Vec3(0.72, 0.42, 0.36), whisker: Vec3(0.95, 0.93, 0.9))
        case .dog:
            PetPalette(irisInner: Vec3(0.14, 0.06, 0.025), irisOuter: Vec3(0.06, 0.025, 0.012), nose: Vec3(0.02, 0.018, 0.018), innerEar: Vec3(0.6, 0.38, 0.32), whisker: Vec3(0.2, 0.18, 0.16))
        }
    }
}

public struct PetLighting: Sendable {
    public var keyDirection: Vec3
    public var keyColor: Vec3
    public var sky: Vec3
    public var ground: Vec3
    public var rim: Vec3

    public init(_ phase: DayPhase) {
        switch phase {
        case .morning:
            keyDirection = simd_normalize(Vec3(-0.62, 0.62, 0.62))
            keyColor = Vec3(1.18, 0.96, 0.74)
            sky = Vec3(0.55, 0.56, 0.6)
            ground = Vec3(0.36, 0.29, 0.23)
            rim = Vec3(0.75, 0.6, 0.42)
        case .day:
            keyDirection = simd_normalize(Vec3(-0.45, 0.85, 0.68))
            keyColor = Vec3(1.12, 1.03, 0.92)
            sky = Vec3(0.6, 0.62, 0.65)
            ground = Vec3(0.38, 0.33, 0.28)
            rim = Vec3(0.5, 0.48, 0.44)
        case .evening:
            keyDirection = simd_normalize(Vec3(0.62, 0.52, 0.66))
            keyColor = Vec3(1.18, 0.82, 0.55)
            sky = Vec3(0.46, 0.43, 0.48)
            ground = Vec3(0.34, 0.25, 0.2)
            rim = Vec3(0.85, 0.5, 0.3)
        case .night:
            keyDirection = simd_normalize(Vec3(0.5, 0.75, 0.55))
            keyColor = Vec3(0.86, 0.68, 0.5)
            sky = Vec3(0.33, 0.35, 0.45)
            ground = Vec3(0.24, 0.2, 0.2)
            rim = Vec3(0.34, 0.4, 0.6)
        }
    }
}

public struct PetCamera: Sendable {
    public var yaw: Float
    public var pitch: Float
    public var distance: Float
    public var target: Vec3
    public var fieldOfView: Float

    public init(yaw: Float = -0.42, pitch: Float = 0.1, distance: Float = 11, target: Vec3 = Vec3(0, 1.7, 0), fieldOfView: Float = 0.42) {
        self.yaw = yaw
        self.pitch = pitch
        self.distance = distance
        self.target = target
        self.fieldOfView = fieldOfView
    }

    public var position: Vec3 {
        target + Vec3(sin(yaw) * cos(pitch), sin(pitch), cos(yaw) * cos(pitch)) * distance
    }

    public func matrix(aspect: Float) -> Mat4 {
        var fov = fieldOfView
        if aspect < 1 { fov = 2 * atan(tan(fieldOfView * 0.5) / aspect) }
        return Mat4.perspective(fovY: fov, aspect: aspect, near: 1, far: 40) * Mat4.look(from: position, at: target)
    }
}

struct SceneUniforms {
    var viewProjection: Mat4
    var lightProjection: Mat4
    var headInverse: Mat4
    var bodyLow: Vec4
    var bodyHigh: Vec4
    var camera: Vec4
    var keyDirection: Vec4
    var keyColor: Vec4
    var skyColor: Vec4
    var groundColor: Vec4
    var rimColor: Vec4
    var irisInner: Vec4
    var irisOuter: Vec4
    var noseColor: Vec4
    var innerEarColor: Vec4
    var whiskerColor: Vec4
    var noseCenter: Vec4
    var noseRadii: Vec4
    var time: Float
    var furScale: Float
    var shells: Float
    var pupil: Float
    var slit: Float
    var density: Float
    var shadowStrength: Float
    var furLength: Float
}

public enum PetRenderError: Error {
    case unavailable
    case shaders
}

public final class PetPipelines: @unchecked Sendable {
    public let device: MTLDevice
    let queue: MTLCommandQueue
    let base: MTLRenderPipelineState
    let fur: MTLRenderPipelineState
    let eye: MTLRenderPipelineState
    let whisker: MTLRenderPipelineState
    let shadow: MTLRenderPipelineState
    let ground: MTLRenderPipelineState
    let depthWrite: MTLDepthStencilState
    let depthRead: MTLDepthStencilState

    private static let store = Task.detached(priority: .userInitiated) { try PetPipelines() }

    public static func shared() async throws -> PetPipelines {
        try await store.value
    }

    public init(device: MTLDevice? = MTLCreateSystemDefaultDevice()) throws {
        guard let device, let queue = device.makeCommandQueue(),
              let url = Bundle.module.url(forResource: "PetShaders", withExtension: "txt"),
              let source = try? String(contentsOf: url, encoding: .utf8) else { throw PetRenderError.unavailable }
        self.device = device
        self.queue = queue
        let library = try device.makeLibrary(source: source, options: nil)
        func pipeline(_ vertex: String, _ fragment: String?, blend: Bool = false, coverage: Bool = false, premultiplied: Bool = false) throws -> MTLRenderPipelineState {
            let descriptor = MTLRenderPipelineDescriptor()
            descriptor.vertexFunction = library.makeFunction(name: vertex)
            descriptor.fragmentFunction = fragment.flatMap { library.makeFunction(name: $0) }
            descriptor.depthAttachmentPixelFormat = PetRenderer.depthFormat
            if fragment != nil {
                descriptor.rasterSampleCount = PetRenderer.samples
                descriptor.colorAttachments[0].pixelFormat = PetRenderer.colorFormat
                descriptor.isAlphaToCoverageEnabled = coverage
                descriptor.isAlphaToOneEnabled = coverage
                if blend {
                    descriptor.colorAttachments[0].isBlendingEnabled = true
                    descriptor.colorAttachments[0].sourceRGBBlendFactor = premultiplied ? .one : .sourceAlpha
                    descriptor.colorAttachments[0].destinationRGBBlendFactor = .oneMinusSourceAlpha
                    descriptor.colorAttachments[0].sourceAlphaBlendFactor = .one
                    descriptor.colorAttachments[0].destinationAlphaBlendFactor = .oneMinusSourceAlpha
                }
            }
            return try device.makeRenderPipelineState(descriptor: descriptor)
        }
        base = try pipeline("furVertex", "furFragment")
        fur = try pipeline("furVertex", "furFragment", coverage: true)
        eye = try pipeline("eyeVertex", "eyeFragment")
        whisker = try pipeline("whiskerVertex", "whiskerFragment", blend: true)
        shadow = try pipeline("shadowVertex", nil)
        ground = try pipeline("groundVertex", "groundFragment", blend: true, premultiplied: true)
        let write = MTLDepthStencilDescriptor()
        write.depthCompareFunction = .less
        write.isDepthWriteEnabled = true
        let read = MTLDepthStencilDescriptor()
        read.depthCompareFunction = .less
        guard let depthWrite = device.makeDepthStencilState(descriptor: write),
              let depthRead = device.makeDepthStencilState(descriptor: read) else { throw PetRenderError.unavailable }
        self.depthWrite = depthWrite
        self.depthRead = depthRead
    }
}

public final class PetRenderer: @unchecked Sendable {
    public var device: MTLDevice { pipelines.device }
    public var queue: MTLCommandQueue { pipelines.queue }
    public static let colorFormat = MTLPixelFormat.bgra8Unorm_srgb
    public static let depthFormat = MTLPixelFormat.depth32Float
    public static let samples = 4
    public var shells = 26
    public private(set) var build: PetBuild?

    private let pipelines: PetPipelines
    private let shadowMap: MTLTexture
    private var atlas: MTLTexture?
    private var vertices: MTLBuffer?
    private var indices: MTLBuffer?
    private var eyeVertices: MTLBuffer?
    private var eyeIndices: MTLBuffer?
    private var whiskerVertices: MTLBuffer?
    private var whiskerIndices: MTLBuffer?
    private var binds: MTLBuffer?
    private var palette = PetPalette.base(.cat)

    public convenience init() throws {
        try self.init(pipelines: PetPipelines())
    }

    public init(pipelines: PetPipelines) throws {
        self.pipelines = pipelines
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: Self.depthFormat, width: 1024, height: 1024, mipmapped: false)
        descriptor.usage = [.renderTarget, .shaderRead]
        descriptor.storageMode = .private
        guard let shadowMap = pipelines.device.makeTexture(descriptor: descriptor) else { throw PetRenderError.unavailable }
        self.shadowMap = shadowMap
    }

    public func project(_ spot: TouchSpot, side: Float, camera: PetCamera, size: CGSize) -> CGPoint? {
        guard let build, size.width > 0, size.height > 0 else { return nil }
        let skeleton = build.sculpt.skeleton
        let bone: Bone = switch spot {
        case .head: .head
        case .ear: side > 0 ? .earLeft : .earRight
        case .back: build.pose == .sit ? .chest : .spine
        case .tail: .tail2
        }
        let start = skeleton[bone].origin
        let point = spot == .ear ? skeleton.end(bone) : start
        let clip = camera.matrix(aspect: Float(size.width / size.height)) * Vec4(point, 1)
        guard clip.w > 0 else { return nil }
        return CGPoint(x: CGFloat(clip.x / clip.w * 0.5 + 0.5) * size.width, y: CGFloat(0.5 - clip.y / clip.w * 0.5) * size.height)
    }

    public func load(_ build: PetBuild, coat: CoatImage, palette: PetPalette) {
        self.build = build
        self.palette = palette
        let mesh = build.mesh
        func buffer<T>(_ items: [T]) -> MTLBuffer? {
            items.isEmpty ? nil : items.withUnsafeBytes { device.makeBuffer(bytes: $0.baseAddress!, length: $0.count, options: .storageModeShared) }
        }
        vertices = buffer(mesh.vertices)
        indices = buffer(mesh.indices)
        eyeVertices = buffer(mesh.eyeVertices)
        eyeIndices = buffer(mesh.eyeIndices)
        whiskerVertices = buffer(mesh.whiskerVertices)
        whiskerIndices = buffer(mesh.whiskerIndices)
        binds = buffer(build.sculpt.skeleton.frames)
        let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: .rgba8Unorm_srgb, width: coat.side, height: coat.side, mipmapped: true)
        descriptor.usage = [.shaderRead, .renderTarget]
        guard let texture = device.makeTexture(descriptor: descriptor) else { return }
        coat.pixels.withUnsafeBytes {
            texture.replace(region: MTLRegionMake2D(0, 0, coat.side, coat.side), mipmapLevel: 0, withBytes: $0.baseAddress!, bytesPerRow: coat.side * 4)
        }
        if let commands = queue.makeCommandBuffer(), let blit = commands.makeBlitCommandEncoder() {
            blit.generateMipmaps(for: texture)
            blit.endEncoding()
            commands.commit()
        }
        atlas = texture
    }

    public func encode(_ commands: MTLCommandBuffer, pass: MTLRenderPassDescriptor, size: CGSize, motion: PetMotion, camera: PetCamera, lighting: PetLighting, time: Float) {
        guard let build, let atlas, let vertices, let indices, let eyeVertices, let eyeIndices, let binds, size.width > 0, size.height > 0 else { return }
        let light = lighting.keyDirection
        let center = Vec3(0, build.mesh.height * 0.45, 0)
        let lightView = Mat4.look(from: center + light * 8, at: center)
        let lightProjection = Mat4.orthographic(width: 6.4, height: 6.4, near: 1, far: 16) * lightView
        var uniforms = SceneUniforms(
            viewProjection: camera.matrix(aspect: Float(size.width / size.height)),
            lightProjection: lightProjection,
            headInverse: build.coat.headInverse,
            bodyLow: Vec4(build.coat.bodyLow, 0), bodyHigh: Vec4(build.coat.bodyHigh, 0),
            camera: Vec4(camera.position, 1), keyDirection: Vec4(light, 0), keyColor: Vec4(lighting.keyColor, 1),
            skyColor: Vec4(lighting.sky, 1), groundColor: Vec4(lighting.ground, 1), rimColor: Vec4(lighting.rim, 1),
            irisInner: Vec4(palette.irisInner, 1), irisOuter: Vec4(palette.irisOuter, 1), noseColor: Vec4(palette.nose, 1),
            innerEarColor: Vec4(palette.innerEar, 1), whiskerColor: Vec4(palette.whisker, 1),
            noseCenter: Vec4(build.sculpt.layout.noseCenter, 1), noseRadii: Vec4(build.sculpt.layout.noseRadii, 1),
            time: time, furScale: 1, shells: Float(shells), pupil: motion.pupil, slit: build.shape.kind == .cat ? 1 : 0,
            density: mixf(66, 50, build.shape.furLength), shadowStrength: 0.75, furLength: build.shape.furLength
        )
        let bones = build.sculpt.skeleton.palette(motion)

        func bind(_ encoder: MTLRenderCommandEncoder, _ buffer: MTLBuffer?) {
            encoder.setVertexBuffer(buffer, offset: 0, index: 0)
            encoder.setVertexBytes(&uniforms, length: MemoryLayout<SceneUniforms>.stride, index: 1)
            encoder.setFragmentBytes(&uniforms, length: MemoryLayout<SceneUniforms>.stride, index: 1)
            bones.withUnsafeBytes { encoder.setVertexBytes($0.baseAddress!, length: $0.count, index: 2) }
        }

        let shadowPass = MTLRenderPassDescriptor()
        shadowPass.depthAttachment.texture = shadowMap
        shadowPass.depthAttachment.loadAction = .clear
        shadowPass.depthAttachment.storeAction = .store
        shadowPass.depthAttachment.clearDepth = 1
        if let encoder = commands.makeRenderCommandEncoder(descriptor: shadowPass) {
            encoder.setRenderPipelineState(pipelines.shadow)
            encoder.setDepthStencilState(pipelines.depthWrite)
            bind(encoder, vertices)
            encoder.drawIndexedPrimitives(type: .triangle, indexCount: build.mesh.furIndexCount, indexType: .uint32, indexBuffer: indices, indexBufferOffset: 0)
            encoder.endEncoding()
        }
        guard let encoder = commands.makeRenderCommandEncoder(descriptor: pass) else { return }
        encoder.setFrontFacing(.counterClockwise)
        encoder.setFragmentTexture(atlas, index: 0)
        encoder.setFragmentTexture(shadowMap, index: 1)
        bind(encoder, vertices)
        encoder.setDepthStencilState(pipelines.depthRead)
        encoder.setRenderPipelineState(pipelines.ground)
        encoder.drawPrimitives(type: .triangleStrip, vertexStart: 0, vertexCount: 4)
        encoder.setDepthStencilState(pipelines.depthWrite)
        encoder.setRenderPipelineState(pipelines.base)
        encoder.drawIndexedPrimitives(type: .triangle, indexCount: build.mesh.indices.count, indexType: .uint32, indexBuffer: indices, indexBufferOffset: 0)
        bind(encoder, eyeVertices)
        encoder.setVertexBuffer(binds, offset: 0, index: 3)
        encoder.setRenderPipelineState(pipelines.eye)
        encoder.drawIndexedPrimitives(type: .triangle, indexCount: build.mesh.eyeIndices.count, indexType: .uint32, indexBuffer: eyeIndices, indexBufferOffset: 0)
        bind(encoder, vertices)
        encoder.setRenderPipelineState(pipelines.fur)
        encoder.setCullMode(.back)
        encoder.drawIndexedPrimitives(type: .triangle, indexCount: build.mesh.furIndexCount, indexType: .uint32, indexBuffer: indices, indexBufferOffset: 0, instanceCount: max(1, shells - 1), baseVertex: 0, baseInstance: 1)
        encoder.setCullMode(.none)
        if let whiskerVertices, let whiskerIndices {
            bind(encoder, whiskerVertices)
            encoder.setDepthStencilState(pipelines.depthRead)
            encoder.setRenderPipelineState(pipelines.whisker)
            encoder.drawIndexedPrimitives(type: .triangle, indexCount: build.mesh.whiskerIndices.count, indexType: .uint32, indexBuffer: whiskerIndices, indexBufferOffset: 0)
        }
        encoder.endEncoding()
    }

    public func snapshot(width: Int, height: Int, motion: PetMotion, camera: PetCamera, lighting: PetLighting, clear: MTLClearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)) -> CGImage? {
        func texture(_ format: MTLPixelFormat, multisample: Bool, shared: Bool) -> MTLTexture? {
            let descriptor = MTLTextureDescriptor.texture2DDescriptor(pixelFormat: format, width: width, height: height, mipmapped: false)
            descriptor.usage = [.renderTarget, .shaderRead]
            descriptor.storageMode = shared ? .shared : .private
            if multisample {
                descriptor.textureType = .type2DMultisample
                descriptor.sampleCount = Self.samples
            }
            return device.makeTexture(descriptor: descriptor)
        }
        guard let color = texture(Self.colorFormat, multisample: true, shared: false),
              let depth = texture(Self.depthFormat, multisample: true, shared: false),
              let resolved = texture(Self.colorFormat, multisample: false, shared: true),
              let commands = queue.makeCommandBuffer() else { return nil }
        let pass = MTLRenderPassDescriptor()
        pass.colorAttachments[0].texture = color
        pass.colorAttachments[0].resolveTexture = resolved
        pass.colorAttachments[0].loadAction = .clear
        pass.colorAttachments[0].storeAction = .multisampleResolve
        pass.colorAttachments[0].clearColor = clear
        pass.depthAttachment.texture = depth
        pass.depthAttachment.loadAction = .clear
        pass.depthAttachment.clearDepth = 1
        encode(commands, pass: pass, size: CGSize(width: width, height: height), motion: motion, camera: camera, lighting: lighting, time: 0)
        commands.commit()
        commands.waitUntilCompleted()
        var bytes = [UInt8](repeating: 0, count: width * height * 4)
        resolved.getBytes(&bytes, bytesPerRow: width * 4, from: MTLRegionMake2D(0, 0, width, height), mipmapLevel: 0)
        guard let provider = CGDataProvider(data: Data(bytes) as CFData), let space = CGColorSpace(name: CGColorSpace.sRGB) else { return nil }
        return CGImage(
            width: width, height: height, bitsPerComponent: 8, bitsPerPixel: 32, bytesPerRow: width * 4, space: space,
            bitmapInfo: CGBitmapInfo(rawValue: CGImageAlphaInfo.premultipliedFirst.rawValue | CGBitmapInfo.byteOrder32Little.rawValue),
            provider: provider, decode: nil, shouldInterpolate: false, intent: .defaultIntent
        )
    }
}
