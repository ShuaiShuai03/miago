import AVFoundation
import Foundation
import Testing
@testable import Miago

struct TranscriptBuilderTests {
    private func text(_ updates: [(String, Bool)]) -> String {
        var builder = TranscriptBuilder()
        for (text, ends) in updates { builder.apply(DictationUpdate(text: text, endsSegment: ends)) }
        return builder.text
    }

    @Test func growsWhileSpeakingAndJoinsSegments() {
        #expect(text([("She", false), ("She ran", false), ("She ran fast", true), ("Then she slept", true)]) == "She ran fast Then she slept")
        #expect(text([("她跑得很快", true), ("然后睡着了", true)]) == "她跑得很快然后睡着了")
    }

    @Test func keepsEarlierWordsWhenTheRecogniserStartsOver() {
        #expect(text([("She chased the ball all day", false), ("Later", false), ("Later she slept", true)]) == "She chased the ball all day Later she slept")
    }

    @Test func doesNotRepeatASegmentThatIsReportedTwice() {
        #expect(text([("She ran fast today", true), ("She ran fast today", true)]) == "She ran fast today")
        #expect(text([("She ran fast today", true), ("She ran fast today and jumped", true)]) == "She ran fast today and jumped")
    }

    @Test func correctionsReplaceTheCurrentWords() {
        #expect(text([("Mocha ate", false), ("Mochi ate", false), ("Mochi ate fish", true)]) == "Mochi ate fish")
    }

    @Test func continuesAfterTypedText() {
        #expect(TranscriptBuilder.join("Today Mochi ", "ran") == "Today Mochi ran")
        #expect(TranscriptBuilder.join("Today", "ran") == "Today ran")
        #expect(TranscriptBuilder.join("今天", "很开心") == "今天很开心")
        #expect(TranscriptBuilder.join("Good", ", really") == "Good, really")
        #expect(TranscriptBuilder.join("", "Hi") == "Hi")
    }
}

@MainActor
struct DictationControllerTests {
    private func wait(_ condition: @MainActor () -> Bool) async {
        for _ in 0..<200 where !condition() { try? await Task.sleep(for: .milliseconds(20)) }
    }

    private final class Box { var text = "" }

    @Test(arguments: [(DictationLanguage.english, "Today She chased the red ball and looked so happy"), (.simplifiedChinese, "Today她追着红色的球跑，特别开心")])
    func turnsSpeechIntoTextLive(language: DictationLanguage, expected: String) async {
        let box = Box()
        var seen: [String] = []
        let controller = DictationController(engine: ScriptedDictation(interval: .milliseconds(5)), language: language)
        controller.start(after: "Today") { text in
            box.text = text
            seen.append(text)
        }
        #expect(controller.isBusy)
        await wait { box.text == expected }
        #expect(box.text == expected)
        #expect(seen.count == 3)
        #expect(controller.state == .listening)
        await controller.finish()
        #expect(controller.state == .idle)
        #expect(box.text == expected)
    }

    @Test(arguments: [DictationProblem.microphoneDenied, .speechDenied, .unavailable])
    func refusalKeepsTheTextAndCanBeTriedAgain(problem: DictationProblem) async {
        let box = Box()
        box.text = "Typed"
        let controller = DictationController(engine: ScriptedDictation(problem: problem), language: .english)
        controller.start(after: box.text) { box.text = $0 }
        await wait { controller.state == .stopped(problem) }
        #expect(controller.state == .stopped(problem))
        #expect(box.text == "Typed")
        #expect(!controller.isBusy)
        controller.start(after: box.text) { box.text = $0 }
        #expect(controller.state == .preparing)
        await wait { controller.state == .stopped(problem) }
    }

    @Test func typingTakesOverFromSpeaking() async {
        let box = Box()
        let controller = DictationController(engine: ScriptedDictation(interval: .milliseconds(30)), language: .english)
        controller.start(after: "") { box.text = $0 }
        await wait { !box.text.isEmpty }
        controller.cancel()
        box.text = "My own words"
        try? await Task.sleep(for: .milliseconds(200))
        #expect(box.text == "My own words")
        #expect(controller.state == .idle)
    }

    @Test func speakingAgainRightAfterCancellingDeliversText() async {
        let box = Box()
        let controller = DictationController(engine: ScriptedDictation(interval: .milliseconds(5)), language: .english)
        controller.start(after: "Old") { box.text = $0 }
        await wait { controller.state == .listening }
        for round in 1...3 {
            controller.cancel()
            controller.start(after: "Round \(round)") { box.text = $0 }
        }
        await wait { box.text == "Round 3 She chased the red ball and looked so happy" }
        #expect(box.text == "Round 3 She chased the red ball and looked so happy")
        #expect(controller.state == .listening)
        await controller.finish()
        #expect(controller.state == .idle)
    }

    @Test func finishingACancelledSessionLeavesTheNextOneListening() async {
        let box = Box()
        let controller = DictationController(engine: ScriptedDictation(interval: .milliseconds(5)), language: .english)
        controller.start(after: "") { _ in }
        await wait { controller.state == .listening }
        let finishing = Task { await controller.finish() }
        await Task.yield()
        controller.cancel()
        controller.start(after: "Next") { box.text = $0 }
        await finishing.value
        await wait { box.text == "Next She chased the red ball and looked so happy" }
        #expect(box.text == "Next She chased the red ball and looked so happy")
        #expect(controller.state == .listening)
        await controller.finish()
    }

    @Test func languageFollowsTheAppLanguage() {
        #expect(DictationLanguage.preferred(for: Locale(identifier: "zh-Hans")) == .simplifiedChinese)
        #expect(DictationLanguage.preferred(for: Locale(identifier: "en_GB")) == .english)
    }
}

@MainActor
struct RecordingIsNeverKeptTests {
    private static let sources = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent().appendingPathComponent("Miago")

    private func files() -> Set<String> {
        let manager = FileManager.default
        let roots = [manager.temporaryDirectory, URL.documentsDirectory, URL.cachesDirectory, URL.applicationSupportDirectory]
        let audio: Set<String> = ["caf", "wav", "m4a", "aac", "mp3", "aiff", "pcm"]
        var found: Set<String> = []
        for root in roots {
            guard let list = manager.enumerator(at: root, includingPropertiesForKeys: nil) else { continue }
            for case let url as URL in list where audio.contains(url.pathExtension.lowercased()) { found.insert(url.path) }
        }
        return found
    }

    @Test func dictationLeavesNoAudioFile() async {
        let before = files()
        let controller = DictationController(engine: ScriptedDictation(interval: .milliseconds(5)), language: .english)
        controller.start(after: "") { _ in }
        try? await Task.sleep(for: .milliseconds(100))
        await controller.finish()
        #expect(files() == before)
    }

    @Test func theAppHasNoCodeThatCanWriteSoundToAFile() throws {
        let list = try #require(FileManager.default.enumerator(at: Self.sources, includingPropertiesForKeys: nil))
        var checked = 0
        for case let url as URL in list where url.pathExtension == "swift" {
            let text = try String(contentsOf: url, encoding: .utf8)
            checked += 1
            for name in ["AVAudioRecorder", "AVAudioFile", "AVAssetWriter", "ExtAudioFile", "SFSpeechURLRecognitionRequest", "AVCaptureAudioFileOutput"] {
                #expect(!text.contains(name), "\(url.lastPathComponent) uses \(name)")
            }
        }
        #expect(checked > 100)
    }

    @Test func permissionTextsExplainTheMicrophoneAndSpeech() throws {
        for key in ["NSMicrophoneUsageDescription", "NSSpeechRecognitionUsageDescription", "NSCameraUsageDescription"] {
            let english = try #require(Bundle.main.object(forInfoDictionaryKey: key) as? String)
            #expect(english.contains("Miago"))
            let path = try #require(Bundle.main.path(forResource: "zh-Hans", ofType: "lproj"))
            let chinese = try #require(Bundle(path: path)).localizedString(forKey: key, value: nil, table: "InfoPlist")
            #expect(chinese.unicodeScalars.contains { (0x4E00...0x9FFF).contains($0.value) })
        }
    }
}
