import XCTest

final class LaunchUITests: XCTestCase {
    @MainActor
    func testAppLaunchesWithSampleData() {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample", "-MiagoGeometryProbe"]
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 20))
        _ = app.buttons["Health"].waitForExistence(timeout: 10)
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = "launch"
        attachment.lifetime = .keepAlways
        add(attachment)
        let geometry = XCTAttachment(string: app.staticTexts["debug.geometry"].label)
        geometry.name = "geometry"
        geometry.lifetime = .keepAlways
        add(geometry)
        let tree = XCTAttachment(string: app.debugDescription)
        tree.name = "tree"
        tree.lifetime = .keepAlways
        add(tree)
        XCTAssertTrue(app.buttons["Health"].exists)
    }
}
