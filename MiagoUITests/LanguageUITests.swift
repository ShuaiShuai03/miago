import XCTest

final class LanguageUITests: XCTestCase {
    @MainActor
    func testSwitchingLanguageFromTheHomeScreen() {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-MiagoSeed", "sample", "-MiagoPet", "Mochi", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["Today"].waitForExistence(timeout: 20))
        let language = app.buttons["language.button"].firstMatch
        XCTAssertTrue(language.waitForExistence(timeout: 10))
        language.tap()
        let chinese = app.buttons["language.option.zh-Hans"].firstMatch
        XCTAssertTrue(chinese.waitForExistence(timeout: 10))
        chinese.tap()
        XCTAssertTrue(app.buttons["今天"].waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["健康"].exists)
        XCTAssertFalse(app.staticTexts["Needs attention"].exists)
        let shot = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        shot.name = "language-chinese"
        shot.lifetime = .keepAlways
        add(shot)
        app.buttons["language.button"].firstMatch.tap()
        let english = app.buttons["language.option.en"].firstMatch
        XCTAssertTrue(english.waitForExistence(timeout: 10))
        english.tap()
        XCTAssertTrue(app.buttons["Today"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["今天"].exists)
    }

    @MainActor
    func testWelcomeScreenOffersLanguage() {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        app.launch()
        XCTAssertTrue(app.buttons["onboarding.addPet"].waitForExistence(timeout: 20))
        app.buttons["language.button"].firstMatch.tap()
        let chinese = app.buttons["language.option.zh-Hans"].firstMatch
        XCTAssertTrue(chinese.waitForExistence(timeout: 10))
        chinese.tap()
        XCTAssertTrue(app.buttons["onboarding.addPet"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.staticTexts["Care for every chapter of their life"].exists)
    }
}
