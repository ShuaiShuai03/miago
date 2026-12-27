import XCTest

final class TestFlightInstallUITests: XCTestCase {
    @MainActor
    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "testflight-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testInstallFromTestFlight() throws {
        guard ProcessInfo.processInfo.environment["MIAGO_TESTFLIGHT_INSTALL"] != nil else {
            throw XCTSkip("Run on demand on a device that has the TestFlight app")
        }
        let testFlight = XCUIApplication(bundleIdentifier: "com.apple.TestFlight")
        testFlight.launch()
        XCTAssertTrue(testFlight.wait(for: .runningForeground, timeout: 30))
        Thread.sleep(forTimeInterval: 4)
        attach("opened")
        let tree = XCTAttachment(string: testFlight.debugDescription)
        tree.name = "testflight-tree"
        tree.lifetime = .keepAlways
        add(tree)
        let row = testFlight.descendants(matching: .any).matching(NSPredicate(format: "label CONTAINS[c] 'Miago'")).firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 30), "Miago is not listed in TestFlight yet")
        for title in ["Accept", "接受", "Install", "安装", "Update", "更新"] {
            let button = testFlight.buttons[title].firstMatch
            if button.waitForExistence(timeout: 3), button.isHittable {
                button.tap()
                Thread.sleep(forTimeInterval: 3)
                attach("after-\(title)")
            }
        }
        let open = testFlight.buttons.matching(NSPredicate(format: "label IN {'Open', '打开'}")).firstMatch
        XCTAssertTrue(open.waitForExistence(timeout: 240), "The build did not finish installing")
        attach("installed")
    }
}
