import XCTest

final class FigureUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ pet: String, _ arguments: [String], canReadPhotos: Bool = true, phase: String = "day") -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "audit", "-MiagoPet", pet, "-MiagoTab", "today", "-MiagoDayPhase", phase] + arguments
        if canReadPhotos { app.launchEnvironment["MIAGO_PET_ANALYSIS"] = FigureFixtures.analysis }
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
    private func waitUntilReady(_ stage: XCUIElement) {
        let ready = expectation(for: NSPredicate(format: "value == 'Ready'"), evaluatedWith: stage)
        wait(for: [ready], timeout: 40)
    }

    @MainActor
    private func makeFigure(pet: String, photo: String?, shot: String) {
        let app = launch(pet, ["-MiagoOpen", "sheet:makeFigure"] + (photo.map { ["-MiagoOnboardingPhoto", $0] } ?? []))
        let start = app.buttons[photo == nil ? "figure.useThisPhoto" : "figure.choosePhoto"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        scrollTo(start, in: app)
        start.tap()
        XCTAssertTrue(element("figure.progress", in: app).waitForExistence(timeout: 10))
        keepScreenshot("\(shot)-1-working", of: app)
        let stage = element("figure.stage", in: app)
        XCTAssertTrue(stage.waitForExistence(timeout: 60))
        waitUntilReady(stage)
        Thread.sleep(forTimeInterval: 1.2)
        keepScreenshot("\(shot)-2-ready", of: app)
        let keep = app.buttons["figure.keep"]
        scrollTo(keep, in: app)
        keep.tap()
        XCTAssertTrue(keep.waitForNonExistence(timeout: 20))
        let open = app.buttons["today.openFigure"]
        XCTAssertTrue(open.waitForExistence(timeout: 20))
        waitUntilReady(element("figure.stage", in: app))
        Thread.sleep(forTimeInterval: 1)
        keepScreenshot("\(shot)-3-today", of: app)
        open.tap()
        XCTAssertTrue(element("figure.line", in: app).waitForExistence(timeout: 10))
        waitUntilReady(element("figure.stage", in: app))
        Thread.sleep(forTimeInterval: 1)
        keepScreenshot("\(shot)-4-room", of: app)
        app.surface.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.36)).tap()
        Thread.sleep(forTimeInterval: 0.9)
        keepScreenshot("\(shot)-5-stroked", of: app)
    }

    @MainActor
    func testCatPhotoBecomesA3DPet() {
        makeFigure(pet: "Mochi", photo: nil, shot: "cat")
    }

    @MainActor
    func testDogPhotoBecomesA3DPet() {
        makeFigure(pet: "Biscuit", photo: nil, shot: "dog")
    }

    @MainActor
    func testBlackLabradorKeepsItsOwnCoat() {
        makeFigure(pet: "Sunny", photo: FigureFixtures.photo("labrador-black"), shot: "labrador-black")
    }

    @MainActor
    func testYellowLabradorKeepsItsOwnCoat() {
        makeFigure(pet: "Sunny", photo: FigureFixtures.photo("labrador-yellow"), shot: "labrador-yellow")
    }

    @MainActor
    func testUnsuitablePhotoIsExplainedAndThePhotoStays() {
        let app = launch("Mochi", ["-MiagoOpen", "sheet:makeFigure", "-MiagoOnboardingPhoto", "SampleCorgi"])
        let choose = app.buttons["figure.choosePhoto"]
        XCTAssertTrue(choose.waitForExistence(timeout: 20))
        scrollTo(choose, in: app)
        choose.tap()
        let problem = element("figure.problem", in: app)
        XCTAssertTrue(problem.waitForExistence(timeout: 30))
        XCTAssertTrue(problem.label.contains("This looks like a dog"), problem.label)
        XCTAssertTrue(app.buttons["figure.choosePhoto"].exists)
        keepScreenshot("problem-species", of: app)
        app.buttons["Close"].firstMatch.tap()
        XCTAssertTrue(problem.waitForNonExistence(timeout: 10))
        XCTAssertFalse(element("figure.stage", in: app).exists)
    }

    @MainActor
    func testWithoutPhotoAnalysisNothingChanges() {
        let app = launch("Mochi", ["-MiagoOpen", "sheet:makeFigure"], canReadPhotos: false)
        let start = app.buttons["figure.useThisPhoto"]
        XCTAssertTrue(start.waitForExistence(timeout: 20))
        scrollTo(start, in: app)
        start.tap()
        let problem = element("figure.problem", in: app)
        XCTAssertTrue(problem.waitForExistence(timeout: 30))
        XCTAssertTrue(problem.label.contains("isn’t available"), problem.label)
    }

    @MainActor
    func testRemovingTheFigureBringsThePhotoBack() {
        let app = launch("Mochi", ["-MiagoFigure", "-MiagoOpen", "petFigure"])
        XCTAssertTrue(element("figure.line", in: app).waitForExistence(timeout: 30))
        app.buttons["figure.menu"].tap()
        let remove = app.buttons["figure.remove"]
        XCTAssertTrue(remove.waitForExistence(timeout: 5))
        remove.tap()
        let confirm = app.buttons["Remove"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.buttons["figure.make"].waitForExistence(timeout: 10))
        app.tapBack()
        XCTAssertTrue(app.buttons["today.makeFigure"].waitForExistence(timeout: 10) || app.buttons["today.diaryWrite"].exists)
        XCTAssertFalse(app.buttons["today.openFigure"].exists)
    }

    @MainActor
    func testVoiceOverDescribesThePetThroughTheDay() {
        for (phase, words) in [("day", "sitting"), ("evening", "resting"), ("night", "asleep")] {
            let app = launch("Mochi", ["-MiagoFigure", "-MiagoOpen", "petFigure"], phase: phase)
            let stage = element("figure.stage", in: app)
            XCTAssertTrue(stage.waitForExistence(timeout: 30))
            XCTAssertTrue(stage.label.contains("Mochi in 3D"), stage.label)
            XCTAssertTrue(stage.label.contains(words), stage.label)
            waitUntilReady(stage)
            Thread.sleep(forTimeInterval: 1)
            keepScreenshot("phase-\(phase)", of: app)
        }
    }
}
