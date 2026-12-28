import XCTest

final class HealthUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    override func tearDown() async throws {
        await MainActor.run {
            XCUIDevice.shared.orientation = .portrait
        }
    }

    @MainActor
    private func launch(open route: String? = nil, pet: String = "Mochi", extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        var arguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample", "-MiagoPet", pet, "-MiagoTab", "health"]
        if let route { arguments += ["-MiagoOpen", route] }
        app.launchArguments = arguments + extra
        app.launch()
        return app
    }

    @MainActor
    private func capture(_ name: String) {
        let attachment = XCTAttachment(screenshot: XCUIScreen.main.screenshot())
        attachment.name = name
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication, attempts: Int = 10) {
        var remaining = attempts
        while !(element.exists && element.isHittable) && remaining > 0 {
            app.surface.swipeUp(velocity: .slow)
            remaining -= 1
        }
        element.waitUntilSettled()
        app.liftClearOfBottomBar(element)
    }

    @MainActor
    private func nudgeIntoView(_ element: XCUIElement, in app: XCUIApplication, attempts: Int = 14) {
        var remaining = attempts
        while !(element.exists && element.isHittable) && remaining > 0 {
            let start = app.surface.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.55))
            let end = app.surface.coordinate(withNormalizedOffset: CGVector(dx: 0.3, dy: 0.35))
            start.press(forDuration: 0.05, thenDragTo: end)
            remaining -= 1
        }
        element.waitUntilSettled()
    }

    @MainActor
    private func bringClearOfBottomBar(_ element: XCUIElement, in app: XCUIApplication) {
        XCTAssertTrue(element.waitForExistence(timeout: 10))
        app.liftClearOfBottomBar(element)
    }

    @MainActor
    private func select(_ element: XCUIElement, in app: XCUIApplication) {
        bringClearOfBottomBar(element, in: app)
        element.waitUntilSettled()
        element.tap()
        let selected = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isSelected == true"), object: element)
        XCTAssertEqual(XCTWaiter().wait(for: [selected], timeout: 5), .completed, element.label)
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
    private func text(containing fragment: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.containing(NSPredicate(format: "label CONTAINS %@", fragment)).firstMatch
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
    func testLoggedWeightAppearsOnTheWeightScreen() {
        let app = launch(open: "weight")
        let latest = app.staticTexts["weight.latest"]
        XCTAssertTrue(latest.waitForExistence(timeout: 20))
        XCTAssertEqual(latest.label, "4.6 kg")
        XCTAssertEqual(app.buttons.matching(identifier: "weight.entry").count, 3)
        XCTAssertTrue(app.staticTexts["weight.ideal"].label.contains("4.2 kg"), app.staticTexts["weight.ideal"].label)
        let chart = app.descendants(matching: .any)["weight.chart"]
        XCTAssertTrue(chart.exists)
        XCTAssertTrue((chart.value as? String ?? "").contains("3 entries"), String(describing: chart.value))
        capture("weight")

        app.buttons["weight.log"].tap()
        let field = app.textFields["logWeight.weight"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        capture("log-weight")
        field.tap()
        field.typeText("4.8")
        let note = app.textFields["logWeight.note"]
        note.tap()
        note.typeText("Kitchen scale")
        app.buttons["Save"].tap()

        XCTAssertTrue(waitForLabel(of: latest, toContain: "4.8 kg"), latest.label)
        XCTAssertTrue(field.waitForNonExistence(timeout: 5))
        XCTAssertEqual(app.buttons.matching(identifier: "weight.entry").count, 4)
        let newest = app.buttons.matching(identifier: "weight.entry").element(boundBy: 0)
        scrollTo(newest, in: app)
        XCTAssertTrue(newest.label.contains("4.8 kg"), newest.label)
        XCTAssertTrue(newest.label.contains("Kitchen scale"), newest.label)
        capture("weight-after-log")
    }

    @MainActor
    func testUnusualWeightAsksBeforeSavingAndOutOfRangeIsBlocked() {
        let app = launch(open: "weight")
        XCTAssertTrue(app.buttons["weight.add"].waitForExistence(timeout: 20))
        app.buttons["weight.add"].tap()
        let field = app.textFields["logWeight.weight"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("460")
        XCTAssertTrue(text(containing: "Enter a weight between 0.1 and 120 kg.", in: app).waitForExistence(timeout: 5))
        capture("log-weight-invalid")
        app.buttons["Save"].waitUntilStill()
        app.buttons["Save"].tap()
        XCTAssertTrue(field.exists)

        field.typeText(XCUIKeyboardKey.delete.rawValue)
        XCTAssertTrue(text(containing: "Enter a weight between", in: app).waitForNonExistence(timeout: 5))
        app.buttons["Save"].waitUntilStill()
        app.buttons["Save"].tap()
        let keep = app.buttons["Save anyway"]
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        XCTAssertTrue(app.alerts.firstMatch.label.contains("46 kg"), app.alerts.firstMatch.label)
        capture("log-weight-unusual")
        app.buttons["Check the number"].tap()
        XCTAssertTrue(field.exists)
        XCTAssertEqual(app.staticTexts["weight.latest"].label, "4.6 kg")

        app.buttons["Save"].tap()
        XCTAssertTrue(keep.waitForExistence(timeout: 5))
        keep.tap()
        XCTAssertTrue(waitForLabel(of: app.staticTexts["weight.latest"], toContain: "46 kg"), app.staticTexts["weight.latest"].label)
    }

    @MainActor
    func testFailedWeightSaveKeepsTheEntryAndCanBeRetried() {
        let app = launch(open: "sheet:logWeight", extra: ["-MiagoFailWeightSave"])
        let field = app.textFields["logWeight.weight"]
        XCTAssertTrue(field.waitForExistence(timeout: 20))
        field.tap()
        field.typeText("4.7")
        app.buttons["Save"].tap()
        XCTAssertTrue(text(containing: "Couldn’t save", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(text(containing: "Your entry is still here", in: app).exists)
        XCTAssertEqual(field.value as? String, "4.7")
        capture("log-weight-save-failed")
        let retry = app.buttons["logWeight.tryAgain"]
        scrollTo(retry, in: app, attempts: 3)
        retry.tap()
        XCTAssertTrue(field.waitForNonExistence(timeout: 5))
        let tile = app.buttons["health.trend.weight"]
        XCTAssertTrue(waitForLabel(of: tile, toContain: "4.7 kg"), tile.label)
    }

    @MainActor
    func testSwipeDeletesAWeightAfterConfirmation() {
        let app = launch(open: "weight")
        let entries = app.buttons.matching(identifier: "weight.entry")
        XCTAssertTrue(entries.firstMatch.waitForExistence(timeout: 20))
        XCTAssertEqual(entries.count, 3)
        let first = entries.element(boundBy: 0)
        bringClearOfBottomBar(first, in: app)
        capture("weight-entries")
        let restingEdge = first.frame.maxX
        let deleteButtons = app.buttons.matching(identifier: "swipe.delete")
        XCTAssertEqual(deleteButtons.count, 3)
        for button in deleteButtons.allElementsBoundByIndex {
            XCTAssertGreaterThanOrEqual(button.frame.minX, restingEdge - 1, "delete actions start hidden past the row’s trailing edge")
        }
        first.swipeLeft()
        let revealed = XCTNSPredicateExpectation(predicate: NSPredicate { _, _ in
            deleteButtons.allElementsBoundByIndex.filter { $0.frame.maxX <= restingEdge + 1 }.count == 1
        }, object: nil)
        XCTAssertEqual(XCTWaiter().wait(for: [revealed], timeout: 5), .completed)
        capture("weight-swipe")
        let delete = deleteButtons.allElementsBoundByIndex.first { $0.frame.maxX <= restingEdge + 1 }
        XCTAssertNotNil(delete)
        delete?.tap()
        XCTAssertTrue(text(containing: "will be removed", in: app).waitForExistence(timeout: 5))
        XCTAssertEqual(entries.count, 3)
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "Delete", "swipe.delete")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        capture("weight-delete-confirm")
        confirm.tap()
        let predicate = NSPredicate(format: "count == 2")
        let expectation = XCTNSPredicateExpectation(predicate: predicate, object: entries)
        XCTAssertEqual(XCTWaiter().wait(for: [expectation], timeout: 5), .completed)
        app.surface.swipeDown()
        XCTAssertTrue(waitForLabel(of: app.staticTexts["weight.latest"], toContain: "4.5 kg"), app.staticTexts["weight.latest"].label)
    }

    @MainActor
    func testBodyConditionSaveUpdatesTheHealthCard() {
        let app = launch()
        let tile = app.buttons["health.trend.bodyCondition"]
        XCTAssertTrue(tile.waitForExistence(timeout: 20))
        scrollTo(tile, in: app)
        XCTAssertTrue(tile.label.contains("6 of 9"), tile.label)
        XCTAssertTrue(tile.label.contains("Slightly above ideal"), tile.label)
        capture("health")
        tile.tap()

        let ribs = app.buttons["bodyCondition.ribs.0"]
        XCTAssertTrue(ribs.waitForExistence(timeout: 10))
        XCTAssertEqual(ribs.label, "Easy to feel under a thin layer")
        XCTAssertTrue(app.buttons["bodyCondition.ribs.1"].isSelected)
        capture("body-condition")
        ribs.tap()
        let waist = app.buttons["bodyCondition.waist.0"]
        scrollTo(waist, in: app)
        waist.tap()
        let tummy = app.buttons["bodyCondition.tummy.0"]
        scrollTo(tummy, in: app)
        tummy.tap()
        let result = app.descendants(matching: .any)["bodyCondition.result"]
        scrollTo(result, in: app)
        XCTAssertTrue(waitForLabel(of: result, toContain: "About 5 on the 9-point scale"), result.label)
        XCTAssertTrue(result.label.contains("In the ideal range. Ideal for a cat is 5; 4 is lean and not a concern."), result.label)
        capture("body-condition-result")
        app.buttons["bodyCondition.save"].tap()

        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        XCTAssertTrue(waitForLabel(of: tile, toContain: "5 of 9"), tile.label)
        XCTAssertTrue(tile.label.contains("In the ideal range"), tile.label)
    }

    @MainActor
    func testUrgentSignWithMildSignsShowsSeeAVetNow() {
        let app = launch(open: "symptomCheck")
        let straining = app.buttons["symptom.strainingToUrinate"]
        XCTAssertTrue(straining.waitForExistence(timeout: 20))
        XCTAssertTrue(straining.label.contains("Straining or crying in the litter box"), straining.label)
        XCTAssertTrue(straining.label.contains("Urgent sign"), straining.label)
        XCTAssertTrue(app.descendants(matching: .any)["symptom.callNow"].label.contains("Call a vet now if Mochi"))
        XCTAssertFalse(app.buttons["symptom.check"].isEnabled)
        select(straining, in: app)
        capture("symptom-check")
        let vomiting = app.buttons["symptom.vomiting"]
        XCTAssertFalse(vomiting.label.contains("Urgent sign"), vomiting.label)
        select(vomiting, in: app)
        select(app.buttons["symptom.hiding"], in: app)
        capture("symptom-check-lower")
        app.buttons["symptom.check"].tap()

        let title = app.staticTexts["symptomResult.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.label, "See a vet now")
        XCTAssertTrue(text(containing: "blocked bladder", in: app).exists)
        XCTAssertTrue(text(containing: "Cornell Feline Health Center", in: app).exists)
        XCTAssertTrue(text(containing: "Urgent sign on its own", in: app).exists)
        XCTAssertTrue(app.buttons["symptomResult.addVetNumber"].exists)
        XCTAssertTrue(app.buttons["symptomResult.findVet"].label.contains("Find an emergency vet nearby"))
        XCTAssertFalse(app.buttons["symptomResult.worse"].exists)
        XCTAssertFalse(app.buttons["symptomResult.done"].exists)
        XCTAssertFalse(app.switches["symptomResult.followUp"].exists)
        capture("symptom-urgent")
        let brief = app.descendants(matching: .any)["symptomResult.brief"]
        scrollTo(brief, in: app)
        XCTAssertTrue(brief.label.hasPrefix("Mochi, female cat, 3 years, 4.6 kg."), brief.label)
        XCTAssertTrue(brief.label.contains("Straining or crying in the litter box, vomiting, hiding or very quiet, since today"), brief.label)
        XCTAssertTrue(brief.label.contains("Flea and tick treatment"), brief.label)
        XCTAssertTrue(text(containing: "not a diagnosis", in: app).exists)
        capture("symptom-urgent-lower")
    }

    @MainActor
    func testSingleMildSignTodayIsMonitoredWithAFollowUpThatCanBeTurnedOff() {
        let app = launch(open: "symptomCheck")
        let vomiting = app.buttons["symptom.vomiting"]
        XCTAssertTrue(vomiting.waitForExistence(timeout: 20))
        select(vomiting, in: app)
        app.buttons["symptom.check"].tap()

        let title = app.staticTexts["symptomResult.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.label, "Watch closely for 24 hours")
        XCTAssertTrue(text(containing: "See a vet sooner if", in: app).exists)
        XCTAssertTrue(text(containing: "It’s still there after 24 hours", in: app).exists)
        capture("symptom-monitor")
        let followUp = app.switches["symptomResult.followUp"]
        scrollTo(followUp, in: app)
        XCTAssertTrue(followUp.label.contains("Check in tomorrow at"), followUp.label)
        XCTAssertEqual(followUp.value as? String, "1")
        flip(followUp)
        XCTAssertTrue(waitForValue(of: followUp, toEqual: "0"))
        flip(followUp)
        XCTAssertTrue(waitForValue(of: followUp, toEqual: "1"))
        XCTAssertFalse(app.buttons["symptomResult.findVet"].exists)
        capture("symptom-monitor-lower")

        app.buttons["symptomResult.worse"].tap()
        XCTAssertTrue(vomiting.waitForExistence(timeout: 10))
        XCTAssertTrue(vomiting.isSelected)
        select(app.buttons["symptom.difficultyBreathing"], in: app)
        app.buttons["symptom.check"].tap()
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.label, "See a vet now")
        XCTAssertFalse(app.buttons["symptomResult.worse"].exists)
    }

    @MainActor
    func testHealthCheckRunsEndToEndAndExplainsAFinding() {
        let app = launch()
        let run = app.buttons["health.runCheck"]
        XCTAssertTrue(run.waitForExistence(timeout: 20))
        XCTAssertFalse(app.buttons["health.seeResults"].exists)
        run.tap()

        let header = app.descendants(matching: .any)["assessment.header"]
        XCTAssertTrue(header.waitForExistence(timeout: 15))
        XCTAssertTrue(header.label.contains("Mochi"), header.label)
        XCTAssertTrue(header.label.contains("From her profile, 3 weights"), header.label)
        XCTAssertTrue(text(containing: "Guidance, not a diagnosis", in: app).exists)
        XCTAssertTrue(app.staticTexts["To watch"].exists)
        capture("assessment-result")
        let finding = app.buttons["assessment.finding.bodyCondition"]
        scrollTo(finding, in: app)
        XCTAssertTrue(finding.label.contains("Weight about 10% above ideal"), finding.label)
        XCTAssertTrue(finding.label.contains("Estimated ideal is about 4.2 kg"), finding.label)
        capture("assessment-result-findings")
        finding.tap()

        let title = app.staticTexts["finding.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertEqual(title.label, "Weight about 10% above ideal")
        XCTAssertTrue(app.navigationBars["How we got this"].exists)
        XCTAssertTrue(app.staticTexts["Your data"].exists)
        capture("finding-detail")
        let formula = text(containing: "4.6 kg ÷ 1.10 = about 4.2 kg ideal", in: app)
        scrollTo(formula, in: app)
        XCTAssertTrue(formula.exists)
        XCTAssertTrue(text(containing: "6 of 9 → about 10% over", in: app).exists)
        let action = app.buttons["finding.action.keepTreatsWithinAllowance"]
        scrollTo(action, in: app)
        XCTAssertTrue(action.label.contains("Keep treats inside the allowance"), action.label)
        XCTAssertTrue(text(containing: "Another published range", in: app).exists)
        capture("finding-detail-lower")

        app.tapBack()
        XCTAssertTrue(header.waitForExistence(timeout: 10))
        app.tapBack()
        let seeResults = app.buttons["health.seeResults"]
        XCTAssertTrue(seeResults.waitForExistence(timeout: 10))
        XCTAssertFalse(text(containing: "Checking Mochi’s records", in: app).exists)
        let counts = app.descendants(matching: .any)["health.check.counts"]
        XCTAssertTrue(counts.label.contains("to watch"), counts.label)
        XCTAssertTrue(counts.label.contains("on track"), counts.label)
        XCTAssertTrue(app.staticTexts["health.check.summary"].label.contains("Weight is above ideal"), app.staticTexts["health.check.summary"].label)
        capture("health-after-check")
        seeResults.tap()
        XCTAssertTrue(header.waitForExistence(timeout: 10))
    }

    @MainActor
    func testRunningCheckShowsItsStepsAndCanBeCancelled() {
        let app = launch(extra: ["-MiagoSlowCheck"])
        let run = app.buttons["health.runCheck"]
        XCTAssertTrue(run.waitForExistence(timeout: 20))
        run.tap()
        XCTAssertTrue(text(containing: "Checking Mochi’s records", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(text(containing: "published veterinary guidance for an adult cat", in: app).exists)
        XCTAssertTrue(text(containing: "Runs on this iPhone. Nothing is uploaded.", in: app).exists)
        let first = app.descendants(matching: .any)["assessment.stage.0"]
        XCTAssertTrue(first.label.contains("Weight and body condition"), first.label)
        XCTAssertTrue(waitForValue(of: first, toEqual: "Done", timeout: 5))
        let last = app.descendants(matching: .any)["assessment.stage.3"]
        XCTAssertTrue(last.label.contains("Recent symptoms"), last.label)
        XCTAssertEqual(last.value as? String, "Waiting")
        capture("assessment-running")
        app.buttons["assessment.cancel"].tap()
        XCTAssertTrue(run.waitForExistence(timeout: 10))
        sleep(6)
        XCTAssertTrue(run.exists)
        XCTAssertFalse(app.buttons["health.seeResults"].exists)
        XCTAssertFalse(app.descendants(matching: .any)["assessment.header"].exists)
    }

    @MainActor
    func testRecordsSegmentsAndVetSummaryOpen() {
        let app = launch()
        let records = app.buttons["health.records"]
        XCTAssertTrue(records.waitForExistence(timeout: 20))
        scrollTo(records, in: app)
        XCTAssertTrue(records.label.contains("Up to date"), records.label)
        records.tap()

        XCTAssertTrue(text(containing: "FPV, FHV and FCV", in: app).waitForExistence(timeout: 10))
        XCTAssertTrue(text(containing: "Rabies", in: app).exists)
        XCTAssertTrue(app.buttons["records.next"].exists)
        capture("records-vaccines")
        let keepCopy = text(containing: "Keep your own copy", in: app)
        scrollTo(keepCopy, in: app)
        XCTAssertTrue(keepCopy.exists)
        XCTAssertTrue(app.buttons["records.addDocument"].exists)
        capture("records-documents")
        app.surface.swipeDown()
        app.surface.swipeDown()
        app.buttons["Treatments"].tap()
        XCTAssertTrue(text(containing: "Flea and tick treatment", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(text(containing: "Deworming", in: app).exists)
        XCTAssertFalse(text(containing: "FPV, FHV and FCV", in: app).exists)
        capture("records-treatments")
        app.buttons["Vet visits"].tap()
        XCTAssertTrue(text(containing: "No vet visits yet", in: app).waitForExistence(timeout: 5))
        capture("records-visits")

        app.tapBack()
        let summary = app.buttons["health.vetSummary"]
        XCTAssertTrue(summary.waitForExistence(timeout: 10))
        scrollTo(summary, in: app)
        summary.tap()
        let identity = app.descendants(matching: .any)["vetSummary.identity"]
        XCTAssertTrue(identity.waitForExistence(timeout: 10))
        XCTAssertTrue(identity.label.contains("Mochi"), identity.label)
        XCTAssertTrue(identity.label.contains("Cat · female, neutered · 3 years · 4.6 kg"), identity.label)
        XCTAssertTrue(text(containing: "Flea and tick treatment, monthly, last given", in: app).exists)
        XCTAssertTrue(text(containing: "Owner-recorded information.", in: app).exists)
        let share = app.buttons["vetSummary.share"]
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: share)
        XCTAssertEqual(XCTWaiter().wait(for: [enabled], timeout: 10), .completed)
        capture("vet-summary")
        let copy = app.buttons["vetSummary.copy"]
        copy.tap()
        XCTAssertTrue(waitForLabel(of: copy, toContain: "Copied"), copy.label)
    }

    @MainActor
    func testHealthLogFiltersEntries() {
        let app = launch(open: "healthLog")
        XCTAssertTrue(text(containing: "Vomited once", in: app).waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Today"].exists)
        XCTAssertTrue(text(containing: "Freeze-dried chicken", in: app).exists)
        capture("health-log")

        app.buttons["healthLog.filter.weight"].tap()
        XCTAssertTrue(text(containing: "4.6 kg", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(text(containing: "Body condition 6 of 9", in: app).exists)
        XCTAssertFalse(text(containing: "Freeze-dried chicken", in: app).exists)
        XCTAssertFalse(text(containing: "Vomited once", in: app).exists)
        capture("health-log-weight")

        app.buttons["healthLog.filter.symptoms"].tap()
        XCTAssertTrue(text(containing: "Vomited once", in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(text(containing: "4.6 kg", in: app).exists)

        app.buttons["healthLog.filter.food"].tap()
        XCTAssertTrue(text(containing: "Freeze-dried chicken", in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(text(containing: "Vomited once", in: app).exists)

        app.buttons["healthLog.filter.medical"].tap()
        XCTAssertTrue(text(containing: "Flea and tick treatment", in: app).waitForExistence(timeout: 5))
        XCTAssertFalse(text(containing: "Freeze-dried chicken", in: app).exists)
        capture("health-log-medical")

        app.buttons["healthLog.filter.all"].tap()
        XCTAssertTrue(text(containing: "Vomited once", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(app.buttons["healthLog.add"].exists)
    }

    @MainActor
    func testAddedDocumentIsListedAndOpensFullScreen() {
        let app = launch(open: "records")
        let add = app.buttons["records.addDocument"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        scrollTo(add, in: app)
        XCTAssertEqual(app.buttons.matching(identifier: "records.document").count, 0)
        add.tap()
        let title = app.textFields["addDocument.title"]
        XCTAssertTrue(title.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        capture("add-document")
        app.buttons["addDocument.choose"].tap()
        sleep(5)
        let firstPhoto = app.frame.width > 800 ? CGVector(dx: 0.22, dy: 0.47) : CGVector(dx: 0.17, dy: 0.43)
        app.surface.coordinate(withNormalizedOffset: firstPhoto).tap()
        let preview = app.descendants(matching: .any)["addDocument.preview"]
        XCTAssertTrue(preview.waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["Save"].isEnabled)
        title.tap()
        title.typeText("Vaccination booklet")
        let save = app.buttons["Save"]
        let enabled = XCTNSPredicateExpectation(predicate: NSPredicate(format: "isEnabled == true"), object: save)
        XCTAssertEqual(XCTWaiter().wait(for: [enabled], timeout: 15), .completed)
        capture("add-document-filled")
        save.waitUntilStill()
        save.tap()

        let row = app.buttons.matching(identifier: "records.document").firstMatch
        XCTAssertTrue(row.waitForExistence(timeout: 10))
        XCTAssertTrue(row.label.contains("Vaccination booklet"), row.label)
        capture("records-with-document")
        row.tap()
        XCTAssertTrue(app.images["document.image"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.navigationBars["Vaccination booklet"].exists)
        capture("document-viewer")
        app.buttons["document.delete"].tap()
        let confirm = app.buttons.matching(NSPredicate(format: "label == %@ AND identifier != %@", "Delete", "document.delete")).firstMatch
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(add.waitForExistence(timeout: 10))
        XCTAssertEqual(app.buttons.matching(identifier: "records.document").count, 0)
    }

    @MainActor
    func testShareButtonOffersTheVetSummaryPDF() {
        let app = launch()
        let share = app.buttons["health.share"]
        XCTAssertTrue(share.waitForExistence(timeout: 20))
        XCTAssertEqual(share.label, "Share the summary for your vet")
        share.tap()
        let sheet = app.otherElements["ActivityListView"]
        XCTAssertTrue(sheet.waitForExistence(timeout: 10))
        let name = app.otherElements["LP.CaptionBar.TopCaption"]
        XCTAssertTrue(name.waitForExistence(timeout: 5))
        XCTAssertEqual(name.label, "Miago-Mochi-summary")
        let kind = app.otherElements["LP.CaptionBar.BottomCaption"]
        XCTAssertTrue(kind.label.hasPrefix("PDF Document"), kind.label)
        capture("health-share")
    }

    @MainActor
    func testLandscapeKeepsTheMainControlsReachable() {
        let app = launch()
        XCTAssertTrue(app.buttons["health.runCheck"].waitForExistence(timeout: 20))
        XCUIDevice.shared.orientation = .landscapeLeft
        XCTAssertTrue(app.buttons["health.runCheck"].waitForExistence(timeout: 10))
        capture("landscape-health")
        nudgeIntoView(app.buttons["health.runCheck"], in: app)
        XCTAssertTrue(app.buttons["health.runCheck"].isHittable)
        let weight = app.buttons["health.trend.weight"]
        nudgeIntoView(weight, in: app)
        XCTAssertTrue(weight.isHittable)
        capture("landscape-health-trends")
        weight.tap()
        let log = app.buttons["weight.log"]
        XCTAssertTrue(log.waitForExistence(timeout: 10))
        XCTAssertTrue(log.isHittable)
        XCTAssertTrue(app.staticTexts["weight.latest"].exists)
        capture("landscape-weight")
        app.tapBack()
        let symptom = app.buttons["health.symptomCheck"]
        XCTAssertTrue(symptom.waitForExistence(timeout: 10))
        app.surface.swipeDown()
        nudgeIntoView(symptom, in: app)
        symptom.tap()
        let check = app.buttons["symptom.check"]
        XCTAssertTrue(check.waitForExistence(timeout: 10))
        XCTAssertTrue(check.isHittable)
        XCTAssertTrue(app.buttons["symptom.strainingToUrinate"].exists)
        capture("landscape-symptom")
    }

    @MainActor
    func testEmptyHealthOffersAFirstWeightOrASymptomCheck() {
        let app = launch(pet: "Biscuit", extra: ["-MiagoHealthEmpty"])
        XCTAssertTrue(app.staticTexts["Nothing logged yet"].waitForExistence(timeout: 20))
        XCTAssertTrue(text(containing: "Trends and health checks appear once", in: app).exists)
        XCTAssertFalse(app.buttons["health.runCheck"].exists)
        capture("health-empty")
        app.buttons["health.symptomInstead"].tap()
        XCTAssertTrue(app.buttons["symptom.unproductiveRetching"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["symptom.lilyContact"].exists)
        app.tapBack()
        app.buttons["health.logFirstWeight"].tap()
        let field = app.textFields["logWeight.weight"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText("7.9")
        app.buttons["Save"].tap()
        let tile = app.buttons["health.trend.weight"]
        XCTAssertTrue(tile.waitForExistence(timeout: 10))
        XCTAssertTrue(tile.label.contains("7.9 kg"), tile.label)
        XCTAssertFalse(app.staticTexts["Nothing logged yet"].exists)
    }
}
