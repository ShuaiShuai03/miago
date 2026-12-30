import Foundation
import Observation

nonisolated enum DictationLanguage: String, CaseIterable, Sendable, Identifiable {
    case simplifiedChinese = "zh-CN"
    case english = "en-US"

    var id: String { rawValue }
    var locale: Locale { Locale(identifier: rawValue) }

    static func preferred(for locale: Locale) -> DictationLanguage {
        locale.language.languageCode?.identifier == "zh" ? .simplifiedChinese : .english
    }
}

nonisolated enum DictationProblem: Error, Equatable, Sendable {
    case microphoneDenied
    case speechDenied
    case unavailable
    case interrupted
    case failed
}

nonisolated struct DictationUpdate: Equatable, Sendable {
    var text: String
    var endsSegment: Bool
}

nonisolated protocol DictationEngine: Sendable {
    func prepare(_ language: DictationLanguage) async throws(DictationProblem)
    func start(_ language: DictationLanguage) async throws(DictationProblem) -> AsyncThrowingStream<DictationUpdate, any Error>
    func stop() async
}

nonisolated struct TranscriptBuilder: Equatable, Sendable {
    private(set) var segments: [String] = []
    private(set) var current = ""

    var text: String { (segments + [current]).reduce("") { Self.join($0, $1) } }

    mutating func apply(_ update: DictationUpdate) {
        let next = update.text.trimmingCharacters(in: .whitespacesAndNewlines)
        if startsOver(next) { closeSegment() }
        if current.isEmpty, let last = segments.last, continues(last, next) { segments.removeLast() }
        if !next.isEmpty { current = next }
        if update.endsSegment { closeSegment() }
    }

    private mutating func closeSegment() {
        if !current.isEmpty { segments.append(current) }
        current = ""
    }

    private func continues(_ last: String, _ next: String) -> Bool {
        if next.lowercased() == last.lowercased() { return true }
        guard last.count >= 6, next.count >= last.count else { return false }
        return next.lowercased().hasPrefix(last.lowercased().prefix(last.count * 2 / 3))
    }

    private func startsOver(_ next: String) -> Bool {
        guard !next.isEmpty, current.count >= 6, next.count * 2 < current.count else { return false }
        return next.prefix(2).lowercased() != current.prefix(2).lowercased()
    }

    static func join(_ first: String, _ second: String) -> String {
        guard !first.isEmpty else { return second }
        guard !second.isEmpty else { return first }
        guard let last = first.last, let start = second.first else { return first + second }
        if last.isWhitespace || start.isWhitespace || start.isPunctuation { return first + second }
        let isChinese = isHan(last) || isHan(start) || "，。！？、；：”）".contains(last)
        return isChinese ? first + second : first + " " + second
    }

    private static func isHan(_ character: Character) -> Bool {
        character.unicodeScalars.contains { (0x3400...0x9FFF).contains($0.value) }
    }
}

@Observable
final class DictationController {
    enum State: Equatable {
        case idle
        case preparing
        case listening
        case stopped(DictationProblem)
    }

    private(set) var state: State = .idle
    var language: DictationLanguage
    @ObservationIgnored private let engine: any DictationEngine
    @ObservationIgnored private var task: Task<Void, Never>?
    @ObservationIgnored private var teardown: Task<Void, Never>?
    @ObservationIgnored private var session: UUID?

    init(engine: any DictationEngine = DictationEngines.standard, language: DictationLanguage = .preferred(for: LanguageSwitch.locale)) {
        self.engine = engine
        self.language = language
    }

    nonisolated deinit {}

    var isBusy: Bool { state == .preparing || state == .listening }

    func start(after existing: String, onText: @escaping (String) -> Void) {
        guard !isBusy else { return }
        state = .preparing
        let session = UUID()
        self.session = session
        let language = language
        let previous = teardown
        task = Task {
            await previous?.value
            do {
                try Task.checkCancellation()
                try await engine.prepare(language)
                try Task.checkCancellation()
                let updates = try await engine.start(language)
                if Task.isCancelled {
                    await engine.stop()
                    return
                }
                move(session, to: .listening)
                var transcript = TranscriptBuilder()
                for try await update in updates {
                    transcript.apply(update)
                    if !transcript.text.isEmpty, self.session == session { onText(TranscriptBuilder.join(existing, transcript.text)) }
                }
                move(session, to: .idle)
            } catch is CancellationError {
                move(session, to: .idle)
            } catch let problem as DictationProblem {
                await engine.stop()
                move(session, to: .stopped(problem))
            } catch {
                await engine.stop()
                move(session, to: .stopped(.failed))
            }
        }
    }

    private func move(_ session: UUID, to next: State) {
        guard self.session == session else { return }
        state = next
    }

    func finish() async {
        guard isBusy, let session, let task else { return }
        await engine.stop()
        if self.session == session, state == .preparing {
            task.cancel()
        }
        await task.value
        if self.session == session, isBusy { state = .idle }
    }

    func cancel() {
        guard isBusy, let task else { return }
        session = nil
        self.task = nil
        task.cancel()
        state = .idle
        teardown = Task {
            await engine.stop()
            await task.value
        }
    }

    func clearProblem() {
        if case .stopped = state { state = .idle }
    }
}

enum DictationEngines {
    static var standard: any DictationEngine {
        #if DEBUG
        if let scripted = ScriptedDictation.fromLaunch { return scripted }
        #endif
        return SpeechDictation()
    }
}

#if DEBUG
nonisolated final class ScriptedDictation: DictationEngine, @unchecked Sendable {
    let problem: DictationProblem?
    let english: [DictationUpdate]
    let chinese: [DictationUpdate]
    let interval: Duration
    private let lock = NSLock()
    private var isStopped = false

    init(problem: DictationProblem? = nil, english: [DictationUpdate] = ScriptedDictation.sampleEnglish, chinese: [DictationUpdate] = ScriptedDictation.sampleChinese, interval: Duration = .milliseconds(250)) {
        self.problem = problem
        self.english = english
        self.chinese = chinese
        self.interval = interval
    }

    static let sampleEnglish = [
        DictationUpdate(text: "She chased", endsSegment: false),
        DictationUpdate(text: "She chased the red ball", endsSegment: false),
        DictationUpdate(text: "She chased the red ball and looked so happy", endsSegment: true)
    ]
    static let sampleChinese = [
        DictationUpdate(text: "她追着", endsSegment: false),
        DictationUpdate(text: "她追着红色的球跑", endsSegment: false),
        DictationUpdate(text: "她追着红色的球跑，特别开心", endsSegment: true)
    ]

    @MainActor static var fromLaunch: ScriptedDictation? {
        switch DebugLaunch.value("-MiagoDictation") {
        case "granted": ScriptedDictation()
        case "microphoneDenied": ScriptedDictation(problem: .microphoneDenied)
        case "speechDenied": ScriptedDictation(problem: .speechDenied)
        case "unavailable": ScriptedDictation(problem: .unavailable)
        default: nil
        }
    }

    func prepare(_ language: DictationLanguage) async throws(DictationProblem) {
        lock.withLock { isStopped = false }
        if let problem { throw problem }
    }

    func start(_ language: DictationLanguage) async throws(DictationProblem) -> AsyncThrowingStream<DictationUpdate, any Error> {
        let script = language == .english ? english : chinese
        let interval = interval
        return AsyncThrowingStream { continuation in
            let task = Task {
                for update in script {
                    try? await Task.sleep(for: interval)
                    if self.lock.withLock({ self.isStopped }) { break }
                    continuation.yield(update)
                }
                while !self.lock.withLock({ self.isStopped }), !Task.isCancelled {
                    try? await Task.sleep(for: .milliseconds(40))
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    func stop() async {
        lock.withLock { isStopped = true }
    }
}
#endif
