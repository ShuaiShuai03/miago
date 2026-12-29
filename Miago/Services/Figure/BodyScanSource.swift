import ARKit
import Foundation
import PetStudio
import simd

nonisolated enum BodyScanEvent: Sendable {
    case frame(BodyFrame)
    case paused
    case resumed
    case cameraDenied
    case stopped
}

nonisolated protocol BodyScanSource: AnyObject, Sendable {
    func start(_ deliver: @escaping @Sendable (BodyScanEvent) -> Void)
    func stop()
}

nonisolated final class LidarBodySource: NSObject, BodyScanSource, ARSessionDelegate, @unchecked Sendable {
    static var isSupported: Bool {
        ARWorldTrackingConfiguration.isSupported && ARWorldTrackingConfiguration.supportsFrameSemantics(.sceneDepth)
    }

    private struct Snapshot: @unchecked Sendable {
        var image: CVPixelBuffer
        var depth: CVPixelBuffer
        var confidence: CVPixelBuffer?
        var focal: SIMD2<Float>
        var center: SIMD2<Float>
        var cameraToWorld: simd_float4x4
        var brightness: Float
    }

    let session = ARSession()
    private let work = DispatchQueue(label: "miago.body-scan", qos: .userInitiated)
    private let lock = NSLock()
    private var deliver: (@Sendable (BodyScanEvent) -> Void)?
    private var isBusy = false
    private var lastTime: TimeInterval = 0
    private let interval: TimeInterval = 0.22

    func start(_ deliver: @escaping @Sendable (BodyScanEvent) -> Void) {
        lock.withLock {
            self.deliver = deliver
            isBusy = false
            lastTime = 0
        }
        let configuration = ARWorldTrackingConfiguration()
        configuration.frameSemantics = .sceneDepth
        configuration.worldAlignment = .gravity
        session.delegate = self
        session.run(configuration, options: [.resetTracking, .removeExistingAnchors])
    }

    func stop() {
        lock.withLock { deliver = nil }
        session.pause()
        session.delegate = nil
    }

    func session(_ session: ARSession, didUpdate frame: ARFrame) {
        guard let scene = frame.sceneDepth else { return }
        let begins = lock.withLock { () -> Bool in
            guard deliver != nil, !isBusy, frame.timestamp - lastTime >= interval else { return false }
            isBusy = true
            lastTime = frame.timestamp
            return true
        }
        guard begins else { return }
        let size = frame.camera.imageResolution
        let intrinsics = frame.camera.intrinsics
        let width = Float(size.width), height = Float(size.height)
        let snapshot = Snapshot(
            image: frame.capturedImage,
            depth: scene.depthMap,
            confidence: scene.confidenceMap,
            focal: SIMD2(intrinsics.columns.0.x / width, intrinsics.columns.1.y / height),
            center: SIMD2(intrinsics.columns.2.x / width, intrinsics.columns.2.y / height),
            cameraToWorld: frame.camera.transform,
            brightness: Float(frame.lightEstimate?.ambientIntensity ?? 1000)
        )
        work.async { [self] in
            let result = Self.analyse(snapshot)
            let target = lock.withLock { () -> (@Sendable (BodyScanEvent) -> Void)? in
                isBusy = false
                return deliver
            }
            if let result { target?(.frame(result)) }
        }
    }

    func sessionWasInterrupted(_ session: ARSession) {
        send(.paused)
    }

    func sessionInterruptionEnded(_ session: ARSession) {
        send(.resumed)
    }

    func session(_ session: ARSession, didFailWithError error: any Error) {
        send((error as? ARError)?.code == .cameraUnauthorized ? .cameraDenied : .stopped)
    }

    private func send(_ event: BodyScanEvent) {
        lock.withLock { deliver }?(event)
    }

    private static func analyse(_ snapshot: Snapshot) -> BodyFrame? {
        let transform = snapshot.cameraToWorld
        let up = SIMD3(transform.columns.0.y, transform.columns.1.y, transform.columns.2.y)
        guard let depth = floats(snapshot.depth) else { return nil }
        let sighting = (try? BodyFrameReader.read(snapshot.image, turn: SensorTurn(up: up))) ?? BodySighting(joints: [:], mask: nil)
        return BodyFrame(
            joints: sighting.joints, mask: sighting.mask, depth: depth, confidence: snapshot.confidence.flatMap(bytes),
            focal: snapshot.focal, center: snapshot.center, cameraToWorld: transform, brightness: snapshot.brightness
        )
    }

    static func floats(_ buffer: CVPixelBuffer) -> BodyFrame.Map<Float>? {
        guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_DepthFloat32 else { return nil }
        return read(buffer, empty: 0)
    }

    static func bytes(_ buffer: CVPixelBuffer) -> BodyFrame.Map<UInt8>? {
        guard CVPixelBufferGetPixelFormatType(buffer) == kCVPixelFormatType_OneComponent8 else { return nil }
        return read(buffer, empty: 0)
    }

    private static func read<Value: BitwiseCopyable & Sendable>(_ buffer: CVPixelBuffer, empty: Value) -> BodyFrame.Map<Value>? {
        CVPixelBufferLockBaseAddress(buffer, .readOnly)
        defer { CVPixelBufferUnlockBaseAddress(buffer, .readOnly) }
        guard let base = CVPixelBufferGetBaseAddress(buffer) else { return nil }
        let width = CVPixelBufferGetWidth(buffer), height = CVPixelBufferGetHeight(buffer), row = CVPixelBufferGetBytesPerRow(buffer)
        var values = [Value](repeating: empty, count: width * height)
        values.withUnsafeMutableBytes { target in
            guard let start = target.baseAddress else { return }
            let length = width * MemoryLayout<Value>.stride
            for y in 0..<height { memcpy(start + y * length, base + y * row, length) }
        }
        return BodyFrame.Map(width: width, height: height, values: values)
    }
}

#if DEBUG
nonisolated final class ScriptedBodySource: BodyScanSource, @unchecked Sendable {
    enum Script: String, Sendable {
        case granted
        case denied
        case unsteady
        case empty
    }

    private let script: Script
    private let kind: PetKind
    private let pace: Duration
    private let lock = NSLock()
    private var task: Task<Void, Never>?

    init(_ script: Script, kind: PetKind, pace: Duration = .milliseconds(220)) {
        self.script = script
        self.kind = kind
        self.pace = pace
    }

    @MainActor static var fromLaunch: Script? { DebugLaunch.value("-MiagoScan").flatMap(Script.init(rawValue:)) }

    func start(_ deliver: @escaping @Sendable (BodyScanEvent) -> Void) {
        let script = script, kind = kind, pace = pace
        let task = Task.detached {
            if script == .denied { return deliver(.cameraDenied) }
            var shape = PetShape.base(kind)
            shape.bodyLength = 1.15
            shape.legLength = 0.62
            shape.girth = 1.2
            let one = SyntheticBody(shape: shape, metresPerUnit: kind == .cat ? 0.11 : 0.17)
            let other = SyntheticBody(shape: shape, metresPerUnit: kind == .cat ? 0.21 : 0.3)
            for index in 0..<240 {
                if Task.isCancelled { return }
                let step = Float(index)
                let body = script == .unsteady && index % 2 == 1 ? other : one
                var frame = body.frame(angle: 0.5 + step * 0.13, height: 0.45 + 0.25 * sin(step), seed: UInt64(index + 1), width: 96)
                if script == .empty { frame.joints = [:] }
                if Task.isCancelled { return }
                deliver(.frame(frame))
                try? await Task.sleep(for: pace)
            }
        }
        lock.withLock { self.task = task }
    }

    func stop() {
        lock.withLock {
            task?.cancel()
            task = nil
        }
    }
}
#endif
