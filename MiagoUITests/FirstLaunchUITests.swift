import XCTest

final class FirstLaunchUITests: XCTestCase {
    private let timeout: TimeInterval = 15

    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + extra
        app.launch()
        return app
    }

    @MainActor
    private func item(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func reveal(_ element: XCUIElement, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Missing \(element)", file: file, line: line)
        var attempts = 0
        while !element.isHittable && attempts < 10 {
            app.surface.swipeUp(velocity: .slow)
            attempts += 1
        }
        element.waitUntilSettled()
        app.liftClearOfBottomBar(element)
    }

    @MainActor
    private func tap(_ identifier: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let element = item(identifier, in: app)
        reveal(element, in: app, file: file, line: line)
        element.tap()
    }

    @MainActor
    private func attach(_ name: String) {
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = name
        shot.lifetime = .keepAlways
        add(shot)
    }

    @MainActor
    private func addPetWithoutPhoto(in app: XCUIApplication) {
        app.buttons["onboarding.addPet"].tap()
        tap("onboarding.skipPhoto", in: app)
        tap("onboarding.species.dog", in: app)
        let field = app.textFields["onboarding.name"]
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        field.tap()
        field.typeText("Biscuit\n")
        tap("onboarding.continue", in: app)
        tap("onboarding.notNow", in: app)
    }

    @MainActor
    private func openModelSettings(in app: XCUIApplication) {
        app.openFromDock("today.settings")
        tap("settings.ai", in: app)
        tap("settings.ai.model", in: app)
    }

    @MainActor
    func testFirstScreenStatesAIAndOffersSiriOrAProvider() {
        let app = launch()
        XCTAssertTrue(item("onboarding.aiStatement", in: app).waitForExistence(timeout: timeout))
        XCTAssertTrue(app.buttons["onboarding.model.siri"].isSelected)
        XCTAssertTrue(app.buttons["onboarding.addPet"].exists)
        XCTAssertTrue(app.buttons["language.button"].exists)
        attach("first-launch")
        tap("onboarding.welcome.addProvider", in: app)
        XCTAssertTrue(app.textFields["provider.name"].waitForExistence(timeout: timeout))
    }

    @MainActor
    func testAProviderCanBeConfiguredFromTheFirstScreen() {
        let app = launch()
        tap("onboarding.welcome.addProvider", in: app)
        for (identifier, value) in [("provider.name", "Home model"), ("provider.address", "https://api.example.test/v1"), ("provider.model", "test-model")] {
            let field = app.textFields[identifier]
            reveal(field, in: app)
            field.tap()
            field.typeText(value)
        }
        app.buttons["Save"].firstMatch.tap()
        tap("consent.agree", in: app)
        let provider = app.buttons["onboarding.model.provider"]
        XCTAssertTrue(provider.waitForExistence(timeout: timeout))
        XCTAssertTrue(provider.isSelected)
        XCTAssertFalse(app.buttons["onboarding.model.siri"].isSelected)
    }

    @MainActor
    func testSkippedSetupStillWorksAndCanBeTurnedOnInSettings() {
        let app = launch(["-MiagoModel", "off"])
        tap("onboarding.skipAI", in: app)
        XCTAssertTrue(app.buttons["onboarding.useAI"].waitForExistence(timeout: timeout))
        XCTAssertFalse(app.buttons["onboarding.model.siri"].exists)
        attach("first-launch-skipped")
        addPetWithoutPhoto(in: app)
        XCTAssertTrue(item("dock.menu", in: app).waitForExistence(timeout: timeout))
        XCTAssertFalse(app.buttons["onboarding.modelNotNow"].exists)
        openModelSettings(in: app)
        let toggle = app.switches["model.aiEnabled"].firstMatch
        XCTAssertTrue(toggle.waitForExistence(timeout: timeout))
        XCTAssertEqual(toggle.value as? String, "0")
        XCTAssertFalse(app.buttons["model.use.siri"].isSelected)
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "1")
        XCTAssertTrue(app.buttons["model.use.siri"].isSelected)
        toggle.switches.firstMatch.tap()
        XCTAssertEqual(toggle.value as? String, "0")
    }

    @MainActor
    func testTurningAIOnOnTheFirstScreenUndoesSkipping() {
        let app = launch()
        tap("onboarding.skipAI", in: app)
        tap("onboarding.useAI", in: app)
        XCTAssertTrue(app.buttons["onboarding.model.siri"].waitForExistence(timeout: timeout))
        XCTAssertTrue(app.buttons["onboarding.model.siri"].isSelected)
    }

    @MainActor
    func testFirstScreenIsUsableAtTheLargestTextSize() {
        let app = launch(["-UIPreferredContentSizeCategoryName", "UICTContentSizeCategoryAccessibilityXXXL"])
        attach("first-launch-largest-text")
        tap("onboarding.skipAI", in: app)
        tap("onboarding.addPet", in: app)
        XCTAssertTrue(item("onboarding.skipPhoto", in: app).waitForExistence(timeout: timeout))
    }

    @MainActor
    func testFirstScreenWorksInLandscape() {
        XCUIDevice.shared.orientation = .landscapeLeft
        defer { XCUIDevice.shared.orientation = .portrait }
        let app = launch()
        XCTAssertTrue(item("onboarding.aiStatement", in: app).waitForExistence(timeout: timeout))
        attach("first-launch-landscape")
        tap("onboarding.skipAI", in: app)
        XCTAssertTrue(app.buttons["onboarding.useAI"].waitForExistence(timeout: timeout))
        tap("onboarding.addPet", in: app)
        XCTAssertTrue(item("onboarding.skipPhoto", in: app).waitForExistence(timeout: timeout))
    }
}
