import XCTest

final class DiaryUITests: XCTestCase {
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
        while !(element.exists && element.isHittable), attempts < 14 {
            app.surface.swipeUp(velocity: .slow)
            attempts += 1
        }
        element.waitUntilSettled()
        app.liftClearOfBottomBar(element)
    }

    @MainActor
    private func waitForValue(_ element: XCUIElement, containing text: String) {
        let found = expectation(for: NSPredicate(format: "value CONTAINS %@", text), evaluatedWith: element)
        wait(for: [found], timeout: 15)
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
    func testWritingFromTodayMakesThePetReact() {
        let app = launch(["-MiagoFigure"])
        let write = app.buttons["today.diaryWrite"]
        XCTAssertTrue(app.buttons["today.openFigure"].waitForExistence(timeout: 30))
        scrollTo(write, in: app)
        keepScreenshot("diary-1-today-card", of: app)
        write.tap()
        let prompt = element("diary.prompt", in: app)
        XCTAssertTrue(prompt.waitForExistence(timeout: 10))
        XCTAssertTrue(prompt.label.contains("Mochi"), prompt.label)
        let opening = app.buttons["diary.opening"].firstMatch
        XCTAssertTrue(opening.exists)
        keepScreenshot("diary-2-prompt", of: app)
        opening.tap()
        let field = app.textFields["memory.caption"]
        XCTAssertFalse((field.value as? String ?? "").isEmpty)
        field.typeText("we played and she was so happy")
        app.buttons["Save"].firstMatch.tap()
        let reaction = element("diary.reaction", in: app)
        XCTAssertTrue(reaction.waitForExistence(timeout: 15))
        XCTAssertEqual(reaction.label, "Mochi is happy with you")
        let ready = expectation(for: NSPredicate(format: "value == 'Ready'"), evaluatedWith: element("figure.stage", in: app))
        wait(for: [ready], timeout: 30)
        Thread.sleep(forTimeInterval: 0.6)
        keepScreenshot("diary-3-reaction", of: app)
        app.buttons["diary.done"].tap()
        let page = element("today.diaryPage", in: app)
        XCTAssertTrue(page.waitForExistence(timeout: 10))
        XCTAssertTrue(page.label.contains("we played and she was so happy"), page.label)
    }

    @MainActor
    private func dictate(language: String, words: String, extra: String, shot: String) {
        let app = launch(["-MiagoOpen", "sheet:addMemory", "-MiagoDictation", "granted"], language: language)
        let speak = app.buttons["diary.speak"]
        XCTAssertTrue(speak.waitForExistence(timeout: 20))
        speak.tap()
        let field = app.textFields["memory.caption"]
        waitForValue(field, containing: words)
        XCTAssertTrue(element("diary.dictationNote", in: app).exists)
        keepScreenshot(shot, of: app)
        speak.tap()
        XCTAssertTrue(element("diary.dictationNote", in: app).waitForNonExistence(timeout: 10))
        field.tap()
        field.typeText(extra)
        waitForValue(field, containing: extra)
        waitForValue(field, containing: words)
        app.buttons[language == "en" ? "Save" : "保存"].firstMatch.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 10))
        let page = element("today.diaryPage", in: app)
        scrollTo(page, in: app)
        XCTAssertTrue(page.label.contains(words), page.label)
        XCTAssertTrue(page.label.contains(extra), page.label)
    }

    @MainActor
    func testSpokenEnglishCanBeEditedBeforeSaving() {
        dictate(language: "en", words: "She chased the red ball and looked so happy", extra: "!", shot: "dictation-en")
    }

    @MainActor
    func testSpokenChineseCanBeEditedBeforeSaving() {
        dictate(language: "zh-Hans", words: "她追着红色的球跑，特别开心", extra: "2", shot: "dictation-zh")
    }

    @MainActor
    func testSpeakingAgainRightAfterTypingAddsTheNewWords() {
        let app = launch(["-MiagoOpen", "sheet:addMemory", "-MiagoDictation", "granted"])
        let speak = app.buttons["diary.speak"]
        XCTAssertTrue(speak.waitForExistence(timeout: 20))
        let field = app.textFields["memory.caption"]
        speak.tap()
        waitForValue(field, containing: "looked so happy")
        field.tap()
        field.typeText("!")
        XCTAssertTrue(element("diary.dictationNote", in: app).waitForNonExistence(timeout: 10))
        speak.tap()
        let spokenTwice = expectation(for: NSPredicate(format: "value LIKE %@", "*looked so happy*looked so happy*"), evaluatedWith: field)
        wait(for: [spokenTwice], timeout: 15)
        XCTAssertTrue((field.value as? String)?.contains("!") == true)
    }

    @MainActor
    func testRefusedPermissionsStillAllowTyping() {
        for problem in ["microphoneDenied", "speechDenied", "unavailable"] {
            let app = launch(["-MiagoOpen", "sheet:addMemory", "-MiagoDictation", problem])
            let speak = app.buttons["diary.speak"]
            XCTAssertTrue(speak.waitForExistence(timeout: 20))
            speak.tap()
            let banner = element("diary.dictationProblem", in: app)
            XCTAssertTrue(banner.waitForExistence(timeout: 10), problem)
            XCTAssertTrue(banner.label.contains("keep typing"), banner.label)
            XCTAssertEqual(app.buttons["diary.openSettings"].exists, problem != "unavailable")
            let field = app.textFields["memory.caption"]
            field.tap()
            field.typeText("Typed after \(problem)")
            app.buttons["Save"].firstMatch.tap()
            XCTAssertTrue(field.waitForNonExistence(timeout: 10))
        }
    }

    @MainActor
    func testLookingBackEditingAndDeletingAPage() {
        let app = launch(["-MiagoOpen", "memories"])
        let lookback = app.buttons["memories.lookback"].firstMatch
        XCTAssertTrue(lookback.waitForExistence(timeout: 20))
        XCTAssertTrue(lookback.label.contains("3 years ago"), lookback.label)
        keepScreenshot("diary-lookback", of: app)
        lookback.tap()
        let edit = app.buttons["memory.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 10))
        scrollTo(edit, in: app)
        edit.tap()
        let field = app.textFields["memory.caption"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertFalse(element("diary.prompt", in: app).exists)
        field.tap()
        field.typeText(" again")
        app.buttons["Save"].firstMatch.tap()
        let detail = element("memory.detail", in: app)
        XCTAssertTrue(detail.waitForExistence(timeout: 10))
        XCTAssertTrue(detail.label.contains("again"), detail.label)
        let delete = app.buttons["memory.delete"]
        scrollTo(delete, in: app)
        delete.tap()
        let confirm = app.buttons["Delete"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(lookback.waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testRealRecogniserStartsAndStopsWithoutLosingText() throws {
        guard ProcessInfo.processInfo.environment["MIAGO_LIVE_DICTATION"] != nil else {
            throw XCTSkip("Run on demand with MIAGO_LIVE_DICTATION set. It asks for the microphone and uses Apple's recogniser.")
        }
        let app = launch(["-MiagoOpen", "sheet:addMemory"])
        let field = app.textFields["memory.caption"]
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        field.typeText("Typed first")
        app.buttons["diary.speak"].tap()
        let springboard = XCUIApplication(bundleIdentifier: "com.apple.springboard")
        for _ in 0..<2 {
            let allow = springboard.buttons.matching(NSPredicate(format: "label IN {'Allow', 'OK'}")).firstMatch
            if allow.waitForExistence(timeout: 6) { allow.tap() }
        }
        let listening = element("diary.dictationNote", in: app)
        let problem = element("diary.dictationProblem", in: app)
        XCTAssertTrue(listening.waitForExistence(timeout: 15) || problem.exists)
        Thread.sleep(forTimeInterval: 4)
        keepScreenshot("dictation-live", of: app)
        if listening.exists { app.buttons["diary.speak"].tap() }
        XCTAssertTrue(listening.waitForNonExistence(timeout: 10))
        XCTAssertTrue((field.value as? String ?? "").hasPrefix("Typed first"))
        XCTAssertEqual(app.state, .runningForeground)
    }
}
