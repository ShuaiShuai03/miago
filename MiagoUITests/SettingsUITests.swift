import XCTest

final class SettingsUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(open route: String, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample", "-MiagoOpen", route] + extra
        app.launch()
        return app
    }

    @MainActor
    private func waitForLabel(of element: XCUIElement, toContain text: String, timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func waitForValue(of element: XCUIElement, toEqual value: String, timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func flip(_ toggle: XCUIElement) {
        let inner = toggle.switches.firstMatch
        if inner.exists {
            inner.tap()
        } else {
            toggle.coordinate(withNormalizedOffset: CGVector(dx: 0.92, dy: 0.5)).tap()
        }
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        var attempts = 0
        while !(element.exists && element.isHittable) && attempts < 8 {
            app.surface.swipeUp(velocity: .slow)
            attempts += 1
        }
        element.waitUntilSettled()
        app.liftClearOfBottomBar(element)
    }

    @MainActor
    private func brightness(of app: XCUIApplication) -> Double {
        XCUIScreen.screens.map { brightness(of: $0.screenshot().image.cgImage) }.max() ?? -1
    }

    private func brightness(of image: CGImage?) -> Double {
        guard let image else { return -1 }
        let side = 24
        var pixels = [UInt8](repeating: 0, count: side * side * 4)
        guard let context = CGContext(
            data: &pixels, width: side, height: side, bitsPerComponent: 8, bytesPerRow: side * 4,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return -1 }
        context.draw(image, in: CGRect(x: 0, y: 0, width: side, height: side))
        var total = 0.0
        for index in stride(from: 0, to: pixels.count, by: 4) {
            total += 0.2126 * Double(pixels[index]) + 0.7152 * Double(pixels[index + 1]) + 0.0722 * Double(pixels[index + 2])
        }
        return total / Double(side * side) / 255
    }

    @MainActor
    func testAppearanceChoiceIsShownAndApplied() {
        let app = launch(open: "settings")
        let appearance = app.buttons["settings.appearance"]
        XCTAssertTrue(appearance.waitForExistence(timeout: 20))
        XCTAssertTrue(appearance.label.contains("System"), appearance.label)

        appearance.tap()
        let dark = app.buttons["Dark"]
        XCTAssertTrue(dark.waitForExistence(timeout: 5))
        dark.tap()
        XCTAssertTrue(waitForLabel(of: appearance, toContain: "Dark"), appearance.label)
        XCTAssertTrue(dark.waitForNonExistence(timeout: 5))
        let darkBrightness = brightness(of: app)
        XCTAssertLessThan(darkBrightness, 0.35)

        appearance.tap()
        let light = app.buttons["Light"]
        XCTAssertTrue(light.waitForExistence(timeout: 5))
        light.tap()
        XCTAssertTrue(waitForLabel(of: appearance, toContain: "Light"), appearance.label)
        XCTAssertTrue(light.waitForNonExistence(timeout: 5))
        let lightBrightness = brightness(of: app)
        XCTAssertGreaterThan(lightBrightness, 0.65)
    }

    @MainActor
    func testUnitsChoiceIsShown() {
        let app = launch(open: "settings")
        let units = app.buttons["settings.units"]
        XCTAssertTrue(units.waitForExistence(timeout: 20))
        XCTAssertTrue(units.label.contains("kg, kcal"), units.label)

        units.tap()
        let pounds = app.buttons["lb, kcal"]
        XCTAssertTrue(pounds.waitForExistence(timeout: 5))
        pounds.tap()
        XCTAssertTrue(waitForLabel(of: units, toContain: "lb, kcal"), units.label)

        XCTAssertTrue(app.buttons["settings.pets"].label.contains("3"))
        XCTAssertTrue(app.staticTexts["Miago is free, has no ads and needs no account."].exists)
    }

    @MainActor
    func testNotificationSettingToggles() {
        let app = launch(open: "settingsNotifications")
        let medical = app.switches["settings.notifications.medical"]
        let timeSensitive = app.switches["settings.notifications.timeSensitive"]
        XCTAssertTrue(medical.waitForExistence(timeout: 20))
        XCTAssertEqual(medical.value as? String, "1")
        XCTAssertTrue(timeSensitive.isEnabled)

        flip(medical)
        XCTAssertTrue(waitForValue(of: medical, toEqual: "0"))
        XCTAssertFalse(timeSensitive.isEnabled)

        flip(medical)
        XCTAssertTrue(waitForValue(of: medical, toEqual: "1"))
        XCTAssertTrue(timeSensitive.isEnabled)

        let snacks = app.switches["settings.notifications.snacks"]
        flip(snacks)
        XCTAssertTrue(waitForValue(of: snacks, toEqual: "0"))
        XCTAssertEqual(medical.value as? String, "1")
    }

    @MainActor
    func testStartingComfortCareChangesTheRow() {
        let app = launch(open: "petProfile")
        XCTAssertTrue(app.staticTexts["Mochi"].waitForExistence(timeout: 20) || app.otherElements["profile.header"].waitForExistence(timeout: 5))
        let row = app.buttons["profile.comfortCare"]
        scrollTo(row, in: app)
        XCTAssertTrue(row.exists)
        XCTAssertTrue(row.label.contains("Start comfort care"), row.label)

        row.tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(row.label.contains("Start comfort care"), row.label)

        row.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Start comfort care"].tap()
        XCTAssertTrue(waitForLabel(of: row, toContain: "End comfort care"), row.label)
    }

    @MainActor
    func testDeleteAllDataEndsOnTheWelcomeScreen() {
        let app = launch(open: "settingsData")
        let delete = app.buttons["settings.data.deleteAll"]
        XCTAssertTrue(delete.waitForExistence(timeout: 20))

        delete.tap()
        let warning = app.alerts["Delete all data?"]
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        warning.buttons["Cancel"].tap()
        XCTAssertTrue(warning.waitForNonExistence(timeout: 5))
        XCTAssertTrue(delete.exists)

        delete.tap()
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        warning.buttons["Continue"].tap()
        let final = app.alerts["Delete everything now?"]
        XCTAssertTrue(final.waitForExistence(timeout: 5))
        final.buttons["Cancel"].tap()
        XCTAssertTrue(final.waitForNonExistence(timeout: 5))
        XCTAssertTrue(delete.exists)

        delete.tap()
        XCTAssertTrue(warning.waitForExistence(timeout: 5))
        warning.buttons["Continue"].tap()
        XCTAssertTrue(final.waitForExistence(timeout: 5))
        final.buttons["Delete everything"].tap()

        XCTAssertTrue(delete.waitForNonExistence(timeout: 10))
        XCTAssertFalse(app.navigationBars["Data and export"].exists)
        XCTAssertFalse(app.buttons["Today"].exists)
        XCTAssertFalse(app.buttons["Journey"].exists)
        XCTAssertEqual(app.state, .runningForeground)
    }

    @MainActor
    func testEditingNameAndMicrochipUpdatesTheProfile() {
        let app = launch(open: "petProfile")
        let edit = app.buttons["profile.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 20))
        edit.tap()
        let name = app.textFields["profile.edit.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        name.tap()
        name.typeText(" Bean")
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Mochi Bean"].waitForExistence(timeout: 5))

        let microchip = app.buttons["profile.microchip"]
        scrollTo(microchip, in: app)
        XCTAssertTrue(microchip.label.contains("Add"), microchip.label)
        microchip.tap()
        let field = app.textFields["profile.microchip.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.typeText("900123456789012")
        app.buttons["Save"].tap()
        XCTAssertTrue(waitForLabel(of: microchip, toContain: "900123456789012"), microchip.label)

        let remove = app.buttons["profile.remove"]
        scrollTo(remove, in: app)
        XCTAssertTrue(remove.label.contains("Remove Mochi Bean"), remove.label)
    }

    @MainActor
    func testRemovingAPetAsksFirstAndLeavesTheProfile() {
        let app = launch(open: "petProfile")
        let remove = app.buttons["profile.remove"]
        XCTAssertTrue(app.buttons["profile.edit"].waitForExistence(timeout: 20))
        scrollTo(remove, in: app)
        XCTAssertTrue(remove.exists)

        remove.tap()
        let alert = app.alerts["Remove Mochi?"]
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", "export a backup first")).firstMatch.exists)
        alert.buttons["Cancel"].tap()
        XCTAssertTrue(alert.waitForNonExistence(timeout: 5))
        XCTAssertTrue(remove.exists)

        remove.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Remove Mochi"].tap()
        XCTAssertTrue(remove.waitForNonExistence(timeout: 10))
        XCTAssertFalse(app.navigationBars["Profile"].exists)
        XCTAssertEqual(app.state, .runningForeground)
    }
}
