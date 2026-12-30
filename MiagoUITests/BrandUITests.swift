import XCTest

final class BrandUITests: XCTestCase {
    @MainActor
    private func attach(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testWelcomeShowsTheLogoLockup() {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["onboarding.addPet"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Miago"].firstMatch.exists || app.otherElements["Miago"].firstMatch.exists)
        attach("brand-welcome")
    }

    @MainActor
    func testSettingsShowsTheLogoLockup() {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample", "-MiagoOpen", "settings"]
        app.launch()
        let version = app.descendants(matching: .any)["settings.version"].firstMatch
        XCTAssertTrue(version.waitForExistence(timeout: 20))
        app.surface.swipeUp()
        XCTAssertTrue(app.descendants(matching: .any).matching(NSPredicate(format: "label == 'Miago'")).firstMatch.waitForExistence(timeout: 5))
        attach("brand-settings")
    }

    @MainActor
    func testHomeScreenIcon() {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
        XCUIDevice.shared.press(.home)
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        let icon = springboard.icons["Miago"].firstMatch
        if !icon.waitForExistence(timeout: 8) {
            app.terminate()
            _ = icon.waitForExistence(timeout: 8)
        }
        attach("brand-home-screen")
        XCTAssertTrue(icon.exists)
    }
}
