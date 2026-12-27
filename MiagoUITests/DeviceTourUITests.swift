import XCTest

final class DeviceTourUITests: XCTestCase {
    @MainActor
    private func capture(_ name: String, arguments: [String]) {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample"] + arguments
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
        Thread.sleep(forTimeInterval: 2.0)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "tour-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
        app.terminate()
    }

    @MainActor
    func testTour() throws {
        guard let list = ProcessInfo.processInfo.environment["MIAGO_TOUR"] else {
            throw XCTSkip("Run on demand with MIAGO_TOUR set to a list of screens")
        }
        for entry in list.split(separator: ";") {
            let parts = entry.split(separator: "=", maxSplits: 1).map(String.init)
            guard parts.count == 2 else { continue }
            capture(parts[0], arguments: parts[1].split(separator: " ").map(String.init))
        }
    }
}
