import MetalKit
import MiagoKit
import PetStudio
import SwiftUI

struct StageLook: Equatable {
    let id: UUID
    let shape: PetShape
    let painted: PetShape
    let palette: PetPalette
    let coat: CoatSource

    enum CoatSource: Equatable {
        case image(CoatImage, UUID)
        case data(Data)

        static func == (first: CoatSource, second: CoatSource) -> Bool {
            switch (first, second) {
            case (.image(_, let one), .image(_, let other)): one == other
            case (.data(let one), .data(let other)): one == other
            default: false
            }
        }
    }

    init(id: UUID, shape: PetShape, painted: PetShape, palette: PetPalette, coat: CoatSource) {
        self.id = id
        self.shape = shape
        self.painted = painted
        self.palette = palette
        self.coat = coat
    }

    init?(_ figure: PetFigure?) {
        guard let figure, !figure.isDeleted, let coat = figure.coat, let recipe = FigureStore.recipe(of: figure) else { return nil }
        self.init(id: figure.id, shape: recipe.fittedShape, painted: recipe.shape, palette: recipe.palette, coat: .data(coat))
    }

    init(_ draft: FigureDraft) {
        self.init(id: draft.id, shape: draft.shape.fitted(to: draft.scan), painted: draft.shape, palette: draft.look.palette, coat: .image(draft.look.coat, draft.id))
    }
}

struct StageCue: Equatable {
    let id = UUID()
    let reaction: PetReaction

    init(_ reaction: PetReaction) {
        self.reaction = reaction
    }

    init(_ mood: DiaryMood) {
        reaction = switch mood {
        case .joyful: .joyful
        case .curious: .curious
        case .calm, .tender: .calm
        case .worried: .comforting
        }
    }
}

enum StageFraming: Equatable {
    case hero
    case room
    case portrait
}

@Observable
final class StageModel {
    fileprivate(set) var isReady = false
    fileprivate(set) var hasFailed = false
    fileprivate(set) var lastTouch: TouchSpot?
    fileprivate(set) var touchCount = 0
    @ObservationIgnored fileprivate weak var driver: StageDriver?

    nonisolated deinit {}

    func touch(_ spot: TouchSpot) {
        driver?.touch(spot, side: 1)
    }
}

struct PetStage: View {
    let look: StageLook
    var phase: DayPhase
    var framing: StageFraming = .hero
    var cue: StageCue?
    var isInteractive = true
    var isActive = true
    let model: StageModel
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        StageSurface(look: look, phase: phase, framing: framing, cue: cue, reduceMotion: reduceMotion, isRunning: isActive && scenePhase == .active, isInteractive: isInteractive, model: model)
            .opacity(model.isReady ? 1 : 0)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.45), value: model.isReady)
            .sensoryFeedback(.impact(flexibility: .soft, intensity: 0.6), trigger: model.touchCount)
    }
}

private struct StageSurface: UIViewRepresentable {
    let look: StageLook
    let phase: DayPhase
    let framing: StageFraming
    let cue: StageCue?
    let reduceMotion: Bool
    let isRunning: Bool
    let isInteractive: Bool
    let model: StageModel

    func makeCoordinator() -> StageDriver {
        StageDriver(model: model)
    }

    func makeUIView(context: Context) -> MTKView {
        let view = MTKView(frame: .zero, device: MTLCreateSystemDefaultDevice())
        view.colorPixelFormat = PetRenderer.colorFormat
        view.depthStencilPixelFormat = PetRenderer.depthFormat
        view.sampleCount = PetRenderer.samples
        view.clearColor = MTLClearColor(red: 0, green: 0, blue: 0, alpha: 0)
        view.isOpaque = false
        view.backgroundColor = .clear
        view.layer.isOpaque = false
        view.isPaused = true
        view.enableSetNeedsDisplay = false
        view.delegate = context.coordinator
        view.isAccessibilityElement = false
        context.coordinator.attach(view)
        return view
    }

    func updateUIView(_ view: MTKView, context: Context) {
        context.coordinator.update(look: look, phase: phase, framing: framing, cue: cue, reduceMotion: reduceMotion, isRunning: isRunning, isInteractive: isInteractive)
    }

    static func dismantleUIView(_ view: MTKView, coordinator: StageDriver) {
        view.isPaused = true
        view.delegate = nil
        coordinator.stop()
    }
}

nonisolated struct FurBudget: Equatable, Sendable {
    static let fewest = 8
    var limit = 26 { didSet { shells = min(shells, limit) == shells && !isReduced ? limit : min(shells, limit) } }
    var frame = 1.0 / 60
    private(set) var shells = 26
    private var isReduced = false
    private var total = 0.0
    private var count = 0

    mutating func note(_ cost: Double) {
        guard cost > 0, cost < 1 else { return }
        total += cost
        count += 1
        guard count == 20 else { return }
        let average = total / 20
        total = 0
        count = 0
        if average > frame * 0.7, shells > Self.fewest {
            shells = max(Self.fewest, shells - 4)
            isReduced = true
        }
    }
}

final class StageDriver: NSObject, MTKViewDelegate, UIGestureRecognizerDelegate {
    private struct Key: Equatable {
        var look: StageLook
        var pose: PetPose
    }

    private let model: StageModel
    private weak var view: MTKView?
    private var renderer: PetRenderer?
    private var animator: PetAnimator?
    private var camera = PetCamera()
    private var loaded: Key?
    private var wanted: Key?
    private var loading: Task<Void, Never>?
    private var phase: DayPhase = .day
    private var framing: StageFraming = .hero
    private var cue: StageCue?
    private var pendingCue: StageCue?
    private var reduceMotion = false
    private var isRunning = false
    private var lastTime: CFTimeInterval = 0
    private var yaw: Float = -0.36
    private var yawTarget: Float = -0.36
    private var dragStart: Float = 0
    private var isStroking = false
    private var budget = FurBudget()
    private lazy var tap = UITapGestureRecognizer(target: self, action: #selector(tapped))
    private lazy var pan = UIPanGestureRecognizer(target: self, action: #selector(panned))

    init(model: StageModel) {
        self.model = model
        super.init()
        model.driver = self
    }

    nonisolated deinit {}

    func attach(_ view: MTKView) {
        self.view = view
        pan.delegate = self
        pan.maximumNumberOfTouches = 1
        view.addGestureRecognizer(tap)
        view.addGestureRecognizer(pan)
    }

    func update(look: StageLook, phase: DayPhase, framing: StageFraming, cue: StageCue?, reduceMotion: Bool, isRunning: Bool, isInteractive: Bool) {
        self.phase = phase
        self.framing = framing
        self.reduceMotion = reduceMotion
        animator?.reduceMotion = reduceMotion
        tap.isEnabled = isInteractive
        pan.isEnabled = isInteractive && framing == .room
        view?.isUserInteractionEnabled = isInteractive
        self.isRunning = isRunning
        let key = Key(look: look, pose: framing == .portrait ? .sit : phase.pose)
        if key != wanted {
            wanted = key
            load(key)
        }
        if let cue, cue != self.cue {
            self.cue = cue
            if animator == nil { pendingCue = cue } else { animator?.react(cue.reaction) }
        }
        applyRunning()
    }

    func stop() {
        loading?.cancel()
        loading = nil
        renderer = nil
        animator = nil
    }

    func touch(_ spot: TouchSpot, side: Float) {
        animator?.touch(spot, side: side)
        model.lastTouch = spot
        model.touchCount += 1
    }

    private func applyRunning() {
        guard let view else { return }
        let saving = ProcessInfo.processInfo.isLowPowerModeEnabled
        view.preferredFramesPerSecond = framing == .hero || saving ? 30 : 60
        budget.limit = saving ? 16 : (framing == .hero ? 22 : 26)
        budget.frame = 1 / Double(view.preferredFramesPerSecond)
        let shouldRun = isRunning && renderer != nil && animator != nil
        if view.isPaused == shouldRun {
            lastTime = 0
            view.isPaused = !shouldRun
        }
    }

    private func load(_ key: Key) {
        loading?.cancel()
        let previous = loaded
        loading = Task { [weak self] in
            let work = Task.detached(priority: .userInitiated) { () -> (PetRenderer, PetBuild)? in
                guard let pipelines = try? await PetPipelines.shared(), let renderer = try? PetRenderer(pipelines: pipelines) else { return nil }
                let coat: CoatImage? = switch key.look.coat {
                case .image(let image, _): image
                case .data(let data): CoatImage(data: data)
                }
                guard let coat, !Task.isCancelled else { return nil }
                let build = MeshBuilder.build(shape: key.look.shape, paintedOn: key.look.painted, pose: key.pose)
                renderer.load(build, coat: coat, palette: key.look.palette)
                return (renderer, build)
            }
            let result = await work.value
            guard let self, !Task.isCancelled else { return }
            guard let (renderer, build) = result else {
                if self.loaded == nil { self.model.hasFailed = true }
                return
            }
            self.renderer = renderer
            self.loaded = key
            if previous?.pose != key.pose || self.animator == nil || previous?.look.id != key.look.id {
                self.animator = PetAnimator(kind: key.look.shape.kind, pose: key.pose, phase: self.phase, seed: UInt64.random(in: 1...9999), reduceMotion: self.reduceMotion)
            }
            self.frame(build)
            if let cue = self.pendingCue {
                self.pendingCue = nil
                self.animator?.react(cue.reaction)
            }
            self.model.hasFailed = false
            self.applyRunning()
        }
    }

    private func frame(_ build: PetBuild) {
        let height = build.mesh.height
        switch framing {
        case .portrait:
            camera = PetCamera(yaw: yaw, pitch: 0.06, distance: 8.4, target: SIMD3(0, height * 0.56, 0))
        case .hero:
            camera = PetCamera(yaw: yaw, pitch: 0.1, distance: max(8.8, height * 2.7), target: SIMD3(0, height * 0.5, 0))
        case .room:
            camera = PetCamera(yaw: yaw, pitch: 0.12, distance: max(9.4, height * 2.75), target: SIMD3(0, height * 0.5, 0))
        }
    }

    func mtkView(_ view: MTKView, drawableSizeWillChange size: CGSize) {}

    func draw(in view: MTKView) {
        guard let renderer, animator != nil, let pass = view.currentRenderPassDescriptor, let drawable = view.currentDrawable,
              let commands = renderer.queue.makeCommandBuffer() else { return }
        let now = CACurrentMediaTime()
        let step = lastTime == 0 ? 1 / 60 : now - lastTime
        lastTime = now
        yaw += (yawTarget - yaw) * Float(min(1, step * 8))
        camera.yaw = yaw
        guard let motion = animator?.advance(by: Float(step)) else { return }
        renderer.shells = budget.shells
        renderer.encode(commands, pass: pass, size: view.drawableSize, motion: motion, camera: camera, lighting: PetLighting(phase), time: Float(now.truncatingRemainder(dividingBy: 1000)))
        commands.addCompletedHandler { [weak self] done in
            let cost = done.gpuEndTime - done.gpuStartTime
            Task { @MainActor in self?.budget.note(cost) }
        }
        commands.present(drawable)
        commands.commit()
        if !model.isReady { model.isReady = true }
    }

    private func spot(at point: CGPoint) -> (TouchSpot, Float)? {
        guard let renderer, let view else { return nil }
        let size = view.bounds.size
        var best: (TouchSpot, Float, CGFloat)?
        for spot in TouchSpot.allCases {
            for side in spot == .ear ? [Float(1), -1] : [1] {
                guard let target = renderer.project(spot, side: side, camera: camera, size: size) else { continue }
                let distance = hypot(target.x - point.x, target.y - point.y) * (spot == .ear || spot == .tail ? 1.5 : 1)
                if distance < (best?.2 ?? .infinity) { best = (spot, spot == .ear ? side : (point.x > target.x ? 1 : -1), distance) }
            }
        }
        guard let best, best.2 < min(size.width, size.height) * 0.34 else { return nil }
        return (best.0, best.1)
    }

    @objc private func tapped(_ gesture: UITapGestureRecognizer) {
        guard let (spot, side) = spot(at: gesture.location(in: view)) else { return }
        touch(spot, side: side)
    }

    @objc private func panned(_ gesture: UIPanGestureRecognizer) {
        guard let view else { return }
        switch gesture.state {
        case .began:
            let start = gesture.location(in: view)
            let moved = gesture.translation(in: view)
            isStroking = spot(at: CGPoint(x: start.x - moved.x, y: start.y - moved.y)).map { $0.0 == .head || $0.0 == .ear } ?? false
            dragStart = yawTarget
        case .changed:
            if isStroking {
                if let (spot, side) = spot(at: gesture.location(in: view)), animator?.isBusy != true { touch(spot, side: side) }
                let point = gesture.location(in: view)
                animator?.look(at: SIMD2(Float(point.x / view.bounds.width * 2 - 1), Float(1 - point.y / view.bounds.height * 2)))
            } else {
                yawTarget = dragStart - Float(gesture.translation(in: view).x / max(1, view.bounds.width)) * 3.4
            }
        default:
            animator?.look(at: nil)
            isStroking = false
        }
    }

    func gestureRecognizerShouldBegin(_ gesture: UIGestureRecognizer) -> Bool {
        guard gesture === pan, let view else { return true }
        let speed = pan.velocity(in: view)
        if spot(at: pan.location(in: view)) != nil { return true }
        return abs(speed.x) > abs(speed.y)
    }
}

struct StageBackdrop: View {
    let phase: DayPhase
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        let glow = PetTheme.shared.glow
        ZStack {
            Color.mAccentSubtle
            LinearGradient(colors: [glow.opacity(top), glow.opacity(bottom)], startPoint: .top, endPoint: .bottom)
            RadialGradient(colors: [Color.mCard.opacity(colorScheme == .dark ? 0.16 : 0.75), Color.mCard.opacity(0)], center: UnitPoint(x: phase == .evening ? 0.72 : 0.3, y: 0.2), startRadius: 0, endRadius: 320)
            if phase == .night {
                Color.mTextPrimary.opacity(colorScheme == .dark ? 0 : 0.2)
            }
        }
        .accessibilityHidden(true)
    }

    private var top: Double {
        switch phase {
        case .morning: 0.3
        case .day: 0.2
        case .evening: 0.6
        case .night: 0.45
        }
    }

    private var bottom: Double {
        switch phase {
        case .morning: 0.6
        case .day: 0.5
        case .evening: 0.85
        case .night: 0.7
        }
    }
}
