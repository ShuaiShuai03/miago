import XCTest

final class TodayUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(pet: String) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample", "-MiagoPet", pet]
        app.launch()
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForExistence(timeout: 20))
        return app
    }

    @MainActor
    private func waitForValue(of element: XCUIElement, toEqual value: String, timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: "value == %@", value)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func waitForLabel(of element: XCUIElement, toContain text: String, timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func waitUntilHittable(_ element: XCUIElement, timeout: TimeInterval = 10) -> Bool {
        let predicate = NSPredicate(format: "exists == true AND hittable == true")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: element)
        return XCTWaiter().wait(for: [expectation], timeout: timeout) == .completed
    }

    @MainActor
    private func bringIntoView(_ element: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 10), "\(element) is missing")
        let window = app.windows.firstMatch
        var attempts = 0
        while attempts < 12 {
            let frame = element.frame
            let bounds = window.frame
            let lowerLimit = bounds.maxY - 150
            let upperLimit = bounds.minY + 110
            if element.isHittable, frame.midY < lowerLimit, frame.midY > upperLimit { return }
            let start = window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.6))
            if frame.midY >= lowerLimit {
                start.press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.35)))
            } else {
                start.press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.85)))
            }
            attempts += 1
        }
    }

    @MainActor
    private func tap(_ element: XCUIElement, in app: XCUIApplication) {
        bringIntoView(element, in: app)
        element.tap()
    }

    @MainActor
    func testTodayShowsGreetingAndSections() {
        let app = launch(pet: "Mochi")
        let greeting = app.staticTexts["today.greeting"]
        XCTAssertTrue(greeting.label.hasPrefix("Good "), greeting.label)
        XCTAssertTrue(greeting.label.hasSuffix(", Mochi"), greeting.label)
        XCTAssertTrue(app.staticTexts["today.stage"].label.contains("Adult"))
        XCTAssertFalse(app.staticTexts["today.summary"].label.isEmpty)
        XCTAssertTrue(app.staticTexts["Needs attention"].exists)
        XCTAssertTrue(app.staticTexts["Today’s care"].exists)
        XCTAssertTrue(app.buttons["today.item.Flea and tick treatment"].exists)
        XCTAssertTrue(app.buttons["today.item.Brushing"].exists)
        XCTAssertTrue(app.buttons["today.editRoutine"].exists)
        bringIntoView(app.buttons["today.treats"], in: app)
        XCTAssertTrue(app.buttons["today.treats"].label.contains("Treats today"))
        XCTAssertTrue(app.buttons["today.treats"].label.contains("kcal"))
        bringIntoView(app.buttons["today.quickLog.weight"], in: app)
        XCTAssertTrue(app.staticTexts["Quick log"].exists)
        for tile in ["weight", "snack", "symptom", "note"] {
            XCTAssertTrue(app.buttons["today.quickLog.\(tile)"].exists, tile)
        }
    }

    @MainActor
    func testMarkingRoutineDoneSurvivesTabSwitchAndCanBeUndone() {
        let app = launch(pet: "Mochi")
        let check = app.buttons["today.check.Nail trim"]
        XCTAssertTrue(check.waitForExistence(timeout: 10))
        XCTAssertEqual(check.value as? String, "Not done")

        tap(check, in: app)
        XCTAssertTrue(waitForValue(of: check, toEqual: "Done"), "\(String(describing: check.value))")

        app.buttons["Health"].tap()
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForNonExistence(timeout: 10))
        app.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForExistence(timeout: 10))
        XCTAssertEqual(check.value as? String, "Done")

        tap(check, in: app)
        XCTAssertTrue(waitForValue(of: check, toEqual: "Not done"), "\(String(describing: check.value))")
    }

    @MainActor
    func testDueDoseOpensDoseSheetWithoutCompletingIt() {
        let app = launch(pet: "Mochi")
        let check = app.buttons["today.check.Flea and tick treatment"]
        XCTAssertTrue(check.waitForExistence(timeout: 10))
        XCTAssertEqual(check.value as? String, "Not done")
        let chip = app.buttons["dock.menu"]
        XCTAssertTrue(chip.isHittable)

        tap(check, in: app)
        let covered = NSPredicate(format: "hittable == false")
        XCTAssertEqual(XCTWaiter().wait(for: [XCTNSPredicateExpectation(predicate: covered, object: chip)], timeout: 10), .completed)

        let window = app.windows.firstMatch
        window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.12))
            .press(forDuration: 0.05, thenDragTo: window.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.98)))
        XCTAssertTrue(waitUntilHittable(chip))
        XCTAssertEqual(check.value as? String, "Not done")
    }

    @MainActor
    func testQuickLogActivityAppearsAsDone() {
        let app = launch(pet: "Mochi")
        let brushing = app.buttons["today.check.Brushing"]
        XCTAssertTrue(brushing.waitForExistence(timeout: 10))
        XCTAssertEqual(brushing.value as? String, "Not done")

        tap(app.buttons["today.quickLogMore"], in: app)
        let activity = app.buttons["quickLog.activity"]
        XCTAssertTrue(activity.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Log for Mochi"].exists)
        if !activity.isHittable { app.surface.swipeUp() }
        XCTAssertTrue(waitUntilHittable(activity))
        activity.tap()

        let choice = app.buttons["logActivity.kind.brushing"]
        XCTAssertTrue(waitUntilHittable(choice))
        choice.tap()
        let save = app.buttons["Save"]
        XCTAssertTrue(save.isEnabled)
        save.tap()

        XCTAssertTrue(waitForValue(of: brushing, toEqual: "Done"), "\(String(describing: brushing.value))")
        XCTAssertTrue(app.buttons["today.item.Brushing"].label.contains("Done"))
    }

    @MainActor
    func testPetSwitcherSwitchesToBiscuit() {
        let app = launch(pet: "Mochi")
        XCTAssertFalse(app.buttons["today.item.Puppy vaccine"].exists)

        app.openFromDock("today.petChip")
        let biscuit = app.buttons["petSwitcher.pet.Biscuit"]
        XCTAssertTrue(waitUntilHittable(biscuit))
        XCTAssertTrue(app.buttons["petSwitcher.pet.Mochi"].isSelected)
        XCTAssertTrue(biscuit.label.contains("Puppy"), biscuit.label)
        biscuit.tap()

        let greeting = app.staticTexts["today.greeting"]
        XCTAssertTrue(waitForLabel(of: greeting, toContain: "Biscuit"), greeting.label)
        XCTAssertTrue(app.staticTexts["today.stage"].label.contains("Puppy"))
        XCTAssertTrue(app.buttons["today.item.Puppy vaccine"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["today.item.Walk"].exists)
        XCTAssertFalse(app.buttons["today.item.Flea and tick treatment"].exists)
    }

    @MainActor
    func testComfortCareShowsNoRoutineItems() {
        let app = launch(pet: "Sunny")
        XCTAssertTrue(app.staticTexts["Comfort plan"].exists)
        XCTAssertTrue(app.buttons["today.item.Pain relief"].firstMatch.exists)
        XCTAssertTrue(app.buttons["today.comfortCare"].exists)
        XCTAssertFalse(app.buttons["today.editRoutine"].exists)
        XCTAssertFalse(app.buttons["today.treats"].exists)

        let checks = app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH %@", "today.check."))
        let identifiers = Set(checks.allElementsBoundByIndex.map(\.identifier))
        XCTAssertFalse(identifiers.isEmpty)
        XCTAssertTrue(identifiers.isSubset(of: ["today.check.Pain relief", "today.check.How was Sunny’s day?"]), "\(identifiers)")
    }

    @MainActor
    func testPlannedSnackIsLoggedAndCountsTowardsTreats() {
        let app = launch(pet: "Mochi")
        let treats = app.buttons["today.treats"]
        XCTAssertTrue(treats.waitForExistence(timeout: 10))
        XCTAssertTrue(treats.label.contains("18 of"), treats.label)
        let check = app.buttons["today.check.Evening treat"]
        XCTAssertEqual(check.value as? String, "Not done")

        tap(check, in: app)
        XCTAssertTrue(waitForValue(of: check, toEqual: "Done"))
        XCTAssertTrue(waitForLabel(of: treats, toContain: "28 of"), treats.label)

        tap(check, in: app)
        XCTAssertTrue(waitForValue(of: check, toEqual: "Not done"))
        XCTAssertTrue(waitForLabel(of: treats, toContain: "18 of"), treats.label)
    }

    @MainActor
    func testReminderDetailExplainsAndMarksDone() {
        let app = launch(pet: "Mochi")
        let check = app.buttons["today.check.Tooth brushing"]
        XCTAssertTrue(check.waitForExistence(timeout: 10))
        XCTAssertEqual(check.value as? String, "Not done")

        tap(app.buttons["today.item.Tooth brushing"], in: app)
        XCTAssertTrue(app.staticTexts["Why you’re seeing this"].waitForExistence(timeout: 10))
        let why = app.staticTexts["reminderDetail.why"]
        XCTAssertTrue(why.label.hasPrefix("Last logged yesterday"), why.label)
        let markDone = app.buttons["reminderDetail.markDone"]
        XCTAssertTrue(waitUntilHittable(markDone))
        markDone.tap()

        XCTAssertTrue(waitForValue(of: check, toEqual: "Done"), "\(String(describing: check.value))")
        XCTAssertTrue(app.staticTexts["Why you’re seeing this"].waitForNonExistence(timeout: 10))
    }

    @MainActor
    func testReminderDetailEditsAreKeptAndSnoozeRemovesItFromToday() {
        let app = launch(pet: "Mochi")
        let item = app.buttons["today.item.Nail trim"]
        tap(item, in: app)
        let repeats = app.buttons["reminderDetail.repeats"]
        XCTAssertTrue(waitUntilHittable(repeats))
        XCTAssertTrue(repeats.label.contains("Every 3 weeks"), repeats.label)
        repeats.tap()
        let weekly = app.buttons["Weekly"]
        XCTAssertTrue(weekly.waitForExistence(timeout: 5))
        weekly.tap()
        XCTAssertTrue(waitForLabel(of: repeats, toContain: "Weekly"), repeats.label)
        XCTAssertTrue(app.buttons["reminderDetail.weekday"].waitForExistence(timeout: 5))
        app.buttons["Done"].tap()
        XCTAssertTrue(repeats.waitForNonExistence(timeout: 10))

        tap(item, in: app)
        XCTAssertTrue(waitUntilHittable(repeats))
        XCTAssertTrue(repeats.label.contains("Weekly"), repeats.label)
        app.buttons["reminderDetail.snooze"].tap()
        let tomorrow = app.buttons["Tomorrow"]
        XCTAssertTrue(tomorrow.waitForExistence(timeout: 5))
        tomorrow.tap()

        XCTAssertTrue(item.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["today.item.Brushing"].exists)
    }

    @MainActor
    func testTurningOffAReminderRemovesItAfterConfirming() {
        let app = launch(pet: "Mochi")
        let item = app.buttons["today.item.Play session"]
        tap(item, in: app)
        let turnOff = app.buttons["reminderDetail.turnOff"]
        XCTAssertTrue(turnOff.waitForExistence(timeout: 10))
        if !turnOff.isHittable { app.surface.swipeUp() }
        XCTAssertTrue(waitUntilHittable(turnOff))
        turnOff.tap()
        let confirm = app.buttons["Turn off"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        XCTAssertTrue(app.staticTexts["You can turn it back on in Care › Routine."].exists)
        confirm.tap()

        XCTAssertTrue(item.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["today.item.Nail trim"].exists)
    }

    @MainActor
    func testNoteNeedsContentBeforeSaving() {
        let app = launch(pet: "Mochi")
        tap(app.buttons["today.quickLog.note"], in: app)
        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertFalse(save.isEnabled)
        XCTAssertTrue(app.switches["logNote.addToStory"].exists || app.descendants(matching: .any)["logNote.addToStory"].exists)

        let field = app.descendants(matching: .any)["logNote.text"].firstMatch
        XCTAssertTrue(field.waitForExistence(timeout: 5))
        field.tap()
        field.typeText("Slept in the sun all afternoon")
        XCTAssertTrue(save.isEnabled)
        save.tap()

        XCTAssertTrue(save.waitForNonExistence(timeout: 10))
        XCTAssertTrue(waitUntilHittable(app.buttons["today.quickLog.note"]))
    }

    @MainActor
    func testHeaderControlsOpenProfileAndSettings() {
        let app = launch(pet: "Mochi")
        app.openFromDock("today.petChip")
        let profile = app.buttons["petSwitcher.profile"]
        XCTAssertTrue(waitUntilHittable(profile))
        XCTAssertFalse(app.buttons["petSwitcher.inMemory"].exists)
        profile.tap()
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10))
        app.tapBack()

        XCTAssertTrue(waitUntilHittable(app.buttons["dock.menu"]))
        app.openFromDock("today.settings")
        XCTAssertTrue(app.buttons["settings.appearance"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testEveryTabOffersTheDockMenuAndAskIsATab() {
        let app = launch(pet: "Mochi")
        for (tab, prefix) in [("Today", "today"), ("Health", "health"), ("Care", "care"), ("Journey", "journey"), ("Ask Miago", "ask")] {
            app.buttons[tab].firstMatch.tap()
            let menu = app.buttons.matching(identifier: "dock.menu").firstMatch
            XCTAssertTrue(waitUntilHittable(menu), tab)
            menu.tap()
            XCTAssertTrue(app.buttons["\(prefix).petChip"].waitForExistence(timeout: 5), tab)
            XCTAssertTrue(app.buttons["\(prefix).settings"].exists, tab)
            XCTAssertTrue(app.buttons["language.button"].exists, tab)
            app.buttons["\(prefix).petChip"].tap()
            let close = app.buttons["Close"].firstMatch
            XCTAssertTrue(waitUntilHittable(close), tab)
            close.tap()
            XCTAssertTrue(waitUntilHittable(menu), tab)
        }
        XCTAssertTrue(app.textFields["ask.field"].exists)
    }

    @MainActor
    func testTreatsCardAndEditLinkOpenTheCareTab() {
        let app = launch(pet: "Mochi")
        tap(app.buttons["today.treats"], in: app)
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Care"].isSelected)

        app.buttons["Today"].tap()
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForExistence(timeout: 10))
        tap(app.buttons["today.editRoutine"], in: app)
        XCTAssertTrue(app.staticTexts["today.greeting"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons["Care"].isSelected)
    }
}
