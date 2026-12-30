import XCTest

final class DockWindowUITests: XCTestCase {
    @MainActor
    private func launch(seed: String = "sample") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-MiagoSeed", seed, "-MiagoPet", "Mochi", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForExistence(timeout: 20))
        return app
    }

    @MainActor
    private func pause() {
        Thread.sleep(forTimeInterval: 1.5)
    }

    @MainActor
    func testPetWindowClosesByButtonSwipeAndChoice() {
        let app = launch()
        let row = app.buttons["petSwitcher.pet.Biscuit"]
        app.openFromDock("today.petChip")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        pause()
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 10))
        pause()

        app.openFromDock("today.petChip")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        pause()
        let title = app.navigationBars["Your pets"]
        title.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.2))
            .press(forDuration: 0.05, thenDragTo: app.surface.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssertTrue(row.waitForNonExistence(timeout: 10))
        pause()

        app.openFromDock("today.petChip")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        pause()
        row.tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 10))
        pause()
        XCTAssertTrue(app.staticTexts["today.greeting"].label.contains("Biscuit"))
    }

    @MainActor
    func testPetWindowClosesByTappingOutside() {
        let app = launch()
        let row = app.buttons["petSwitcher.pet.Biscuit"]
        app.openFromDock("today.petChip")
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        pause()
        app.surface.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.1)).tap()
        XCTAssertTrue(row.waitForNonExistence(timeout: 10))
        pause()
    }

    @MainActor
    func testPetProfileOpensAfterTheWindowCloses() {
        let app = launch()
        app.openFromDock("today.petChip")
        let profile = app.buttons["petSwitcher.profile"]
        XCTAssertTrue(profile.waitForExistence(timeout: 10))
        pause()
        profile.tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10))
        pause()
        app.tapBack()
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testInMemoryOpensAfterTheWindowCloses() {
        let app = launch(seed: "audit")
        app.openFromDock("today.petChip")
        let remembered = app.buttons["petSwitcher.inMemory"]
        XCTAssertTrue(remembered.waitForExistence(timeout: 10))
        if !remembered.isHittable { app.surface.swipeUp() }
        pause()
        remembered.tap()
        XCTAssertTrue(app.navigationBars["In memory"].waitForExistence(timeout: 10))
        app.tapBack()
        XCTAssertTrue(app.navigationBars["Journey"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testAddAnotherPetOpensAfterTheWindowCloses() {
        let app = launch()
        app.openFromDock("today.petChip")
        let add = app.buttons["petSwitcher.add"]
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        pause()
        add.tap()
        XCTAssertTrue(add.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.textFields.firstMatch.waitForExistence(timeout: 10) || app.buttons["onboarding.skipPhoto"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testLanguageWindowClosesByButton() {
        let app = launch()
        let option = app.buttons["language.option.en"]
        app.openFromDock("language.button")
        XCTAssertTrue(option.waitForExistence(timeout: 10))
        pause()
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(option.waitForNonExistence(timeout: 10))
        pause()
    }
}
