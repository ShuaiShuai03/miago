import AVFoundation
import Foundation
import os
import Speech

nonisolated final class SpeechDictation: DictationEngine, @unchecked Sendable {
    private let queue = DispatchQueue(label: "miago.dictation")
    private var engine: AVAudioEngine?
    private var recognizer: SFSpeechRecognizer?
    private var task: SFSpeechRecognitionTask?
    private var feed: AsyncThrowingStream<DictationUpdate, any Error>.Continuation?
    private var observers: [any NSObjectProtocol] = []
    private var isStopping = false
    private var generation = 0
    private var quietRestarts = 0
    private var localFailed = false
    private let sink = AudioSink()
    private let log = Logger(subsystem: "io.github.shuaishuai03.miago", category: "dictation")

    private final class AudioSink: @unchecked Sendable {
        private let lock = NSLock()
        private var request: SFSpeechAudioBufferRecognitionRequest?

        func use(_ next: SFSpeechAudioBufferRecognitionRequest?) {
            lock.withLock { request = next }
        }

        func append(_ buffer: AVAudioPCMBuffer) {
            lock.withLock { request?.append(buffer) }
        }

        func end() {
            lock.withLock { request?.endAudio() }
        }
    }

    func prepare(_ language: DictationLanguage) async throws(DictationProblem) {
        guard let recognizer = SFSpeechRecognizer(locale: language.locale) else { throw .unavailable }
        guard await AVAudioApplication.requestRecordPermission() else { throw .microphoneDenied }
        let status = await withCheckedContinuation { (continuation: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { continuation.resume(returning: $0) }
        }
        guard status == .authorized else { throw .speechDenied }
        guard recognizer.isAvailable else { throw .unavailable }
    }

    func start(_ language: DictationLanguage) async throws(DictationProblem) -> AsyncThrowingStream<DictationUpdate, any Error> {
        let (stream, continuation) = AsyncThrowingStream.makeStream(of: DictationUpdate.self)
        let result = await withCheckedContinuation { (reply: CheckedContinuation<DictationProblem?, Never>) in
            queue.async { reply.resume(returning: self.open(language, continuation)) }
        }
        if let result { throw result }
        return stream
    }

    func stop() async {
        await withCheckedContinuation { (reply: CheckedContinuation<Void, Never>) in
            queue.async {
                self.finishListening()
                reply.resume()
            }
        }
    }

    private func open(_ language: DictationLanguage, _ continuation: AsyncThrowingStream<DictationUpdate, any Error>.Continuation) -> DictationProblem? {
        close(nil)
        guard let recognizer = SFSpeechRecognizer(locale: language.locale), recognizer.isAvailable else { return .unavailable }
        let session = AVAudioSession.sharedInstance()
        do {
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
        } catch {
            report("audio session", error as NSError)
            return .failed
        }
        let engine = AVAudioEngine()
        let input = engine.inputNode
        let format = input.outputFormat(forBus: 0)
        guard format.sampleRate > 0, format.channelCount > 0 else {
            try? session.setActive(false, options: .notifyOthersOnDeactivation)
            return .unavailable
        }
        self.recognizer = recognizer
        self.engine = engine
        feed = continuation
        isStopping = false
        quietRestarts = 0
        localFailed = false
        let sink = sink
        input.installTap(onBus: 0, bufferSize: 1024, format: format) { buffer, _ in sink.append(buffer) }
        listen()
        engine.prepare()
        do {
            try engine.start()
        } catch {
            report("audio engine", error as NSError)
            close(nil)
            return .failed
        }
        watch()
        return nil
    }

    private func listen() {
        guard let recognizer else { return }
        generation += 1
        let current = generation
        let request = SFSpeechAudioBufferRecognitionRequest()
        request.shouldReportPartialResults = true
        request.addsPunctuation = true
        request.taskHint = .dictation
        request.requiresOnDeviceRecognition = recognizer.supportsOnDeviceRecognition && !localFailed
        sink.use(request)
        task = recognizer.recognitionTask(with: request) { [weak self] result, error in
            let update = result.map { DictationUpdate(text: $0.bestTranscription.formattedString, endsSegment: $0.isFinal || $0.speechRecognitionMetadata != nil) }
            let isFinal = result?.isFinal ?? false
            let failure = error as NSError?
            guard let self else { return }
            queue.async { self.handle(update, isFinal: isFinal, failure: failure, generation: current) }
        }
    }

    private func handle(_ update: DictationUpdate?, isFinal: Bool, failure: NSError?, generation: Int) {
        guard generation == self.generation, feed != nil else { return }
        if let update {
            quietRestarts = 0
            feed?.yield(update)
        }
        if isStopping {
            if isFinal || failure != nil { close(nil) }
            return
        }
        if isFinal {
            listen()
        } else if let failure {
            report("recogniser", failure)
            let heardNothing = failure.domain == "kAFAssistantErrorDomain" && [203, 1110, 216, 301].contains(failure.code)
            if failure.domain == "kLSRErrorDomain", !localFailed {
                localFailed = true
                listen()
                return
            }
            quietRestarts += 1
            if heardNothing, quietRestarts < 12 { listen() } else { close(heardNothing ? nil : .failed) }
        }
    }

    private func report(_ stage: String, _ error: NSError) {
        log.error("\(stage, privacy: .public) \(error.domain, privacy: .public) \(error.code)")
    }

    private func finishListening() {
        guard feed != nil, !isStopping else { return }
        isStopping = true
        stopAudio()
        sink.end()
        task?.finish()
        let current = generation
        queue.asyncAfter(deadline: .now() + 1.5) {
            if self.generation == current, self.isStopping { self.close(nil) }
        }
    }

    private func stopAudio() {
        guard let engine else { return }
        engine.inputNode.removeTap(onBus: 0)
        engine.stop()
        self.engine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }

    private func close(_ problem: DictationProblem?) {
        generation += 1
        stopAudio()
        sink.use(nil)
        task?.cancel()
        task = nil
        recognizer = nil
        for observer in observers { NotificationCenter.default.removeObserver(observer) }
        observers = []
        isStopping = false
        let feed = feed
        self.feed = nil
        if let problem { feed?.finish(throwing: problem) } else { feed?.finish() }
    }

    private func watch() {
        let center = NotificationCenter.default
        observers.append(center.addObserver(forName: AVAudioSession.interruptionNotification, object: nil, queue: nil) { [weak self] note in
            guard let raw = note.userInfo?[AVAudioSessionInterruptionTypeKey] as? UInt, AVAudioSession.InterruptionType(rawValue: raw) == .began else { return }
            guard let self else { return }
            queue.async { self.close(.interrupted) }
        })
        observers.append(center.addObserver(forName: .AVAudioEngineConfigurationChange, object: engine, queue: nil) { [weak self] _ in
            guard let self else { return }
            queue.async { self.finishListening() }
        })
    }
}
