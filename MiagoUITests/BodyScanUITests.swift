import XCTest

final class BodyScanUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ arguments: [String], language: String = "en") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(\(language))", "-AppleLocale", language == "en" ? "en_US" : "zh_CN", "-MiagoSeed", "audit", "-MiagoPet", "Mochi", "-MiagoTab", "today", "-MiagoDayPhase", "day"] + arguments
        app.launchEnvironment["MIAGO_PET_ANALYSIS"] = FigureFixtures.analysis
        app.launch()
        return app
    }

    @MainActor
    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        var attempts = 0
        while !(element.exists && element.isHittable), attempts < 10 {
            app.surface.swipeUp(velocity: .slow)
            attempts += 1
        }
        element.waitUntilSettled()
    }

    @MainActor
    private func keepScreenshot(_ name: String, of app: XCUIApplication) {
        let shot = app.screenshot()
        let attachment = XCTAttachment(screenshot: shot)
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
        if let folder = ProcessInfo.processInfo.environment["MIAGO_SHOTS"] {
            try? shot.pngRepresentation.write(to: URL(fileURLWithPath: folder).appendingPathComponent(name + ".png"))
        }
    }

    @MainActor
    private func openScanFromTheRoom(_ script: String, language: String = "en") -> XCUIApplication {
        let app = launch(["-MiagoFigure", "-MiagoOpen", "petFigure", "-MiagoScan", script], language: language)
        XCTAssertTrue(element("figure.line", in: app).waitForExistence(timeout: 30))
        app.buttons["figure.menu"].tap()
        let scan = app.buttons["figure.scan"]
        XCTAssertTrue(scan.waitForExistence(timeout: 5))
        scan.tap()
        return app
    }

    @MainActor
    func testScanFromTheRoomFitsTheBodyAndCanBeRemoved() {
        for language in ["en", "zh-Hans"] {
            let app = openScanFromTheRoom("granted", language: language)
            XCTAssertTrue(element("scan.hint", in: app).waitForExistence(timeout: 10))
            keepScreenshot("scan-\(language)-1-working", of: app)
            let use = app.buttons["scan.use"]
            XCTAssertTrue(use.waitForExistence(timeout: 90))
            keepScreenshot("scan-\(language)-2-result", of: app)
            scrollTo(use, in: app)
            use.tap()
            XCTAssertTrue(use.waitForNonExistence(timeout: 10))
            Thread.sleep(forTimeInterval: 2)
            keepScreenshot("scan-\(language)-3-room", of: app)
            app.buttons["figure.menu"].tap()
            let remove = app.buttons["figure.removeScan"]
            XCTAssertTrue(remove.waitForExistence(timeout: 5))
            remove.tap()
            XCTAssertTrue(remove.waitForNonExistence(timeout: 5))
            app.buttons["figure.menu"].tap()
            XCTAssertTrue(app.buttons["figure.scan"].waitForExistence(timeout: 5))
            XCTAssertFalse(remove.exists)
        }
    }

    @MainActor
    func testScanWhileMakingTheFigure() {
        let app = launch(["-MiagoOpen", "sheet:makeFigure", "-MiagoScan", "granted"])
        let start = app.buttons["figure.useThisPhoto"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        scrollTo(start, in: app)
        start.tap()
        XCTAssertTrue(element("figure.stage", in: app).waitForExistence(timeout: 60))
        let scan = app.buttons["figure.scan"]
        scrollTo(scan, in: app)
        keepScreenshot("scan-make-1-offer", of: app)
        scan.tap()
        let use = app.buttons["scan.use"]
        XCTAssertTrue(use.waitForExistence(timeout: 90))
        scrollTo(use, in: app)
        use.tap()
        XCTAssertTrue(use.waitForNonExistence(timeout: 10))
        XCTAssertTrue(element("figure.scanned", in: app).waitForExistence(timeout: 10))
        keepScreenshot("scan-make-2-measured", of: app)
        let keep = app.buttons["figure.keep"]
        scrollTo(keep, in: app)
        keep.tap()
        XCTAssertTrue(app.buttons["today.openFigure"].waitForExistence(timeout: 20))
    }

    @MainActor
    func testRefusedCameraAndUnsteadyScanLeaveTheFigureAlone() {
        let denied = openScanFromTheRoom("denied")
        XCTAssertTrue(denied.buttons["scan.settings"].waitForExistence(timeout: 10))
        keepScreenshot("scan-denied", of: denied)
        denied.buttons["scan.close"].tap()
        XCTAssertTrue(denied.buttons["scan.settings"].waitForNonExistence(timeout: 5))
        XCTAssertTrue(element("figure.line", in: denied).exists)
        let unsteady = openScanFromTheRoom("unsteady")
        XCTAssertTrue(unsteady.buttons["scan.again"].waitForExistence(timeout: 90))
        XCTAssertFalse(unsteady.buttons["scan.use"].exists)
        keepScreenshot("scan-unsteady", of: unsteady)
    }

    @MainActor
    func testScanFitsSidewaysAndWithLargeText() {
        let app = launch(["-MiagoFigure", "-MiagoOpen", "petFigure", "-MiagoScan", "granted", "-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityL"])
        XCTAssertTrue(element("figure.line", in: app).waitForExistence(timeout: 30))
        app.buttons["figure.menu"].tap()
        XCTAssertTrue(app.buttons["figure.scan"].waitForExistence(timeout: 5))
        app.buttons["figure.scan"].tap()
        let use = app.buttons["scan.use"]
        XCTAssertTrue(use.waitForExistence(timeout: 90))
        keepScreenshot("scan-large-text", of: app)
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        Thread.sleep(forTimeInterval: 2)
        keepScreenshot("scan-sideways", of: app)
        scrollTo(use, in: app)
        use.tap()
        XCTAssertTrue(use.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testWithoutAScannerNothingIsOffered() {
        let app = launch(["-MiagoFigure", "-MiagoOpen", "petFigure"])
        XCTAssertTrue(element("figure.line", in: app).waitForExistence(timeout: 30))
        app.buttons["figure.menu"].tap()
        XCTAssertTrue(app.buttons["figure.remake"].waitForExistence(timeout: 5))
        XCTAssertFalse(app.buttons["figure.scan"].exists)
    }
}
