import XCTest

final class TestFlightInstallUITests: XCTestCase {
    private let appName = "Miago 喵狗"
    private let installTitles: Set<String> = ["Install", "Update", "安装", "更新"]
    private let openTitles: Set<String> = ["Open", "打开"]

    @MainActor
    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "testflight-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func rowButton(in testFlight: XCUIApplication) -> XCUIElement? {
        let label = testFlight.staticTexts[appName].firstMatch
        guard label.exists else { return nil }
        let labelFrame = label.frame
        return testFlight.buttons.allElementsBoundByIndex.first { button in
            let frame = button.frame
            return abs(frame.midY - labelFrame.midY) < 34 && frame.minX > labelFrame.minX && installTitles.union(openTitles).contains(button.label)
        }
    }

    @MainActor
    func testInstallMiagoOnly() throws {
        guard ProcessInfo.processInfo.environment["MIAGO_TESTFLIGHT_INSTALL"] != nil else {
            throw XCTSkip("Run on demand on a device that has the TestFlight app")
        }
        let testFlight = XCUIApplication(bundleIdentifier: "com.apple.TestFlight")
        var tapped = false
        let deadline = Date().addingTimeInterval(240)
        while Date() < deadline, !tapped {
            testFlight.terminate()
            testFlight.launch()
            XCTAssertTrue(testFlight.wait(for: .runningForeground, timeout: 30))
            XCTAssertTrue(testFlight.staticTexts[appName].firstMatch.waitForExistence(timeout: 30), "Miago is not listed in TestFlight")
            XCTAssertFalse(testFlight.alerts.firstMatch.exists, "An unexpected dialog is open in TestFlight")
            if let button = rowButton(in: testFlight), installTitles.contains(button.label) {
                attach("before-install")
                button.tap()
                tapped = true
            } else {
                Thread.sleep(forTimeInterval: 12)
            }
        }
        XCTAssertTrue(tapped, "Miago never offered Install; the development build may still be on the device")
        Thread.sleep(forTimeInterval: 3)
        attach("after-tap")
        XCTAssertFalse(testFlight.alerts.firstMatch.exists, "TestFlight asked a question after the tap; stopping without answering it")
        let finished = Date().addingTimeInterval(300)
        var isOpen = false
        while Date() < finished, !isOpen {
            if let button = rowButton(in: testFlight), openTitles.contains(button.label) {
                isOpen = true
            } else {
                Thread.sleep(forTimeInterval: 5)
            }
        }
        attach("installed")
        XCTAssertTrue(isOpen, "The build did not finish installing")
    }

    @MainActor
    func testCancelPendingDialog() throws {
        guard ProcessInfo.processInfo.environment["MIAGO_TESTFLIGHT_CANCEL"] != nil else {
            throw XCTSkip("Run on demand")
        }
        let testFlight = XCUIApplication(bundleIdentifier: "com.apple.TestFlight")
        testFlight.activate()
        XCTAssertTrue(testFlight.wait(for: .runningForeground, timeout: 30))
        let cancel = testFlight.alerts.buttons["Cancel"].firstMatch
        if cancel.waitForExistence(timeout: 5) {
            cancel.tap()
        }
        Thread.sleep(forTimeInterval: 2)
        attach("after-cancel")
        XCTAssertFalse(testFlight.alerts.firstMatch.exists)
    }
}
