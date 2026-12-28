import XCTest

final class LaunchTabUITests: XCTestCase {
    @MainActor
    private func launch(_ extra: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-MiagoLaunchDefault", "-MiagoSeed", "sample", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + extra
        app.launch()
        return app
    }

    @MainActor
    func testAskMiagoIsTheDefaultTabWhenTheModelIsReady() {
        let app = launch([])
        let ask = app.buttons["Ask Miago"].firstMatch
        XCTAssertTrue(ask.waitForExistence(timeout: 20))
        XCTAssertTrue(app.textFields["ask.field"].waitForExistence(timeout: 10))
        XCTAssertTrue(ask.isSelected)
    }

    @MainActor
    func testTodayIsTheDefaultTabWhenTheModelIsOff() {
        let app = launch(["-MiagoModel", "off"])
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.buttons["Today"].firstMatch.isSelected)
        app.buttons["Ask Miago"].firstMatch.tap()
        XCTAssertTrue(app.buttons["model.setUp"].waitForExistence(timeout: 10))
    }
}
