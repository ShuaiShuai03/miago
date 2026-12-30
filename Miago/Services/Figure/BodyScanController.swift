import Foundation
import Observation
import PetStudio

@Observable
final class BodyScanController {
    enum State: Equatable {
        case starting
        case scanning(BodyScanStatus)
        case paused
        case cameraDenied
        case failed(BodyScanProblem)
        case stopped
        case finished(BodyScan)
    }

    private(set) var state: State = .starting
    private(set) var source: (any BodyScanSource)?
    @ObservationIgnored private var scanner = BodyScanner()
    @ObservationIgnored private var run = 0
    @ObservationIgnored private let isCameraReady: () -> Bool

    init(source: (any BodyScanSource)? = nil, isCameraReady: @escaping () -> Bool = { CameraAccess.current == .ready }) {
        self.source = source
        self.isCameraReady = isCameraReady
    }

    nonisolated deinit {}

    static var isSupported: Bool {
        #if DEBUG
        if ScriptedBodySource.fromLaunch != nil { return true }
        #endif
        return LidarBodySource.isSupported
    }

    private static func source(for kind: PetKind) -> any BodyScanSource {
        #if DEBUG
        if let script = ScriptedBodySource.fromLaunch { return ScriptedBodySource(script, kind: kind) }
        #endif
        return LidarBodySource()
    }

    func begin(for kind: PetKind = .cat) async {
        let source = source ?? Self.source(for: kind)
        self.source = source
        if source is LidarBodySource, CameraAccess.current != .ready, await CameraAccess.request() != .ready {
            state = .cameraDenied
            return
        }
        if Task.isCancelled { return }
        start()
    }

    func returnToApp() {
        guard state == .cameraDenied, isCameraReady() else { return }
        start()
    }

    func start() {
        guard let source else { return }
        source.stop()
        run += 1
        let current = run
        scanner = BodyScanner()
        state = .scanning(BodyScanStatus())
        source.start { [weak self] event in
            Task { @MainActor in self?.receive(event, run: current) }
        }
    }

    func finish() {
        guard case .scanning(let status) = state, status.canFinish else { return }
        close()
    }

    func stop() {
        run += 1
        source?.stop()
    }

    private func receive(_ event: BodyScanEvent, run current: Int) {
        guard current == run else { return }
        switch event {
        case .frame(let frame):
            guard case .scanning = state else { return }
            let status = scanner.add(frame)
            state = .scanning(status)
            if status.isComplete { close() }
        case .paused:
            if case .scanning = state { state = .paused }
        case .resumed:
            if state == .paused { state = .scanning(scanner.status) }
        case .cameraDenied:
            stop()
            state = .cameraDenied
        case .stopped:
            stop()
            state = .stopped
        }
    }

    private func close() {
        stop()
        do throws(BodyScanProblem) {
            state = .finished(try scanner.result())
        } catch {
            state = .failed(error)
        }
    }
}
