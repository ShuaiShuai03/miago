import XCTest

final class GeometrySweepUITests: XCTestCase {
    @MainActor
    func testRecordGeometryWhileDeviceIsHandled() throws {
        guard ProcessInfo.processInfo.environment["MIAGO_SWEEP_SECONDS"] != nil || UserDefaults.standard.string(forKey: "MiagoSweepSeconds") != nil else {
            throw XCTSkip("Run on demand with a person folding and rotating the device")
        }
        let seconds = Double(ProcessInfo.processInfo.environment["MIAGO_SWEEP_SECONDS"] ?? UserDefaults.standard.string(forKey: "MiagoSweepSeconds") ?? "90") ?? 90
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample", "-MiagoGeometryProbe"]
        app.launch()
        let readout = app.staticTexts["debug.geometry"]
        XCTAssertTrue(readout.waitForExistence(timeout: 20))
        var seen: [String] = []
        var log = ""
        let end = Date().addingTimeInterval(seconds)
        while Date() < end {
            let value = readout.exists ? readout.label : "readout missing"
            if seen.last != value {
                seen.append(value)
                let orientation = XCUIDevice.shared.orientation.rawValue
                log += "\(seen.count): \(value) orientation:\(orientation)\n"
                Thread.sleep(forTimeInterval: 1.2)
                let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
                shot.name = "state-\(seen.count)"
                shot.lifetime = .keepAlways
                add(shot)
                let tabs = ["Today", "Health", "Care", "Journey"].map { name -> String in
                    let button = app.buttons[name].firstMatch
                    return button.exists ? "\(name) \(button.frame)" : "\(name) missing"
                }
                log += "   tabs: \(tabs.joined(separator: " | "))\n"
            }
            Thread.sleep(forTimeInterval: 0.4)
        }
        let attachment = XCTAttachment(string: log)
        attachment.name = "sweep-log"
        attachment.lifetime = .keepAlways
        add(attachment)
        XCTAssertFalse(seen.isEmpty)
    }
}
