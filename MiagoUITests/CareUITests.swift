import XCTest

final class CareUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(pet: String = "Mochi", segment: String = "medical", open route: String? = nil, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        var arguments = [
            "-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample", "-MiagoNotificationStatus", "allowed",
            "-MiagoPet", pet, "-MiagoTab", "care", "-MiagoCareSegment", segment
        ]
        if let route { arguments += ["-MiagoOpen", route] }
        app.launchArguments = arguments + extra
        app.launch()
        return app
    }

    @MainActor
    private func element(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
    }

    @MainActor
    private func elements(_ identifier: String, in app: XCUIApplication) -> XCUIElementQuery {
        app.descendants(matching: .any).matching(identifier: identifier)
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
    private func row(_ identifier: String, containing text: String, in app: XCUIApplication) -> XCUIElement {
        elements(identifier, in: app).matching(NSPredicate(format: "label CONTAINS %@", text)).firstMatch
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
    private func flip(_ toggle: XCUIElement) {
        let inner = toggle.switches.firstMatch
        if inner.exists {
            inner.tap()
        } else {
            toggle.tap()
        }
    }

    @MainActor
    private func type(_ text: String, into field: XCUIElement) {
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        field.tap()
        field.typeText(text)
    }

    @MainActor
    func testLoggingTheDueFleaDoseMovesItToRecently() {
        let app = launch()
        let banner = element("care.medical.banner", in: app)
        XCTAssertTrue(banner.waitForExistence(timeout: 20))
        XCTAssertTrue(banner.label.contains("1 treatment"), banner.label)
        XCTAssertTrue(banner.label.contains("kept separate from snacks"), banner.label)

        let due = row("care.today.row", containing: "Flea and tick treatment", in: app)
        XCTAssertTrue(due.waitForExistence(timeout: 5))
        let wasOverdue = due.label.contains("Overdue")
        XCTAssertEqual(banner.label.contains("overdue"), wasOverdue, banner.label)

        app.buttons["care.today.logDose"].firstMatch.tap()
        let status = element("logDose.status", in: app)
        XCTAssertTrue(status.waitForExistence(timeout: 10))
        XCTAssertTrue(status.label.contains(wasOverdue ? "Was due" : "Due today"), status.label)
        XCTAssertTrue(app.navigationBars["Flea and tick treatment"].exists)
        let neverDouble = element("logDose.neverDouble", in: app)
        XCTAssertTrue(neverDouble.label.contains("Don’t give two to catch up"), neverDouble.label)

        app.buttons["logDose.given"].tap()
        XCTAssertTrue(app.buttons["logDose.given"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(waitForLabel(of: banner, toContain: "Nothing due today"), banner.label)
        XCTAssertFalse(row("care.today.row", containing: "Flea and tick treatment", in: app).exists)

        let recent = elements("care.recent.row", in: app).firstMatch
        XCTAssertTrue(recent.waitForExistence(timeout: 5))
        XCTAssertTrue(recent.label.contains("Flea and tick treatment"), recent.label)
        XCTAssertTrue(recent.label.contains(wasOverdue ? "Late" : "Given"), recent.label)
        if wasOverdue {
            XCTAssertTrue(recent.label.contains("Logged") && recent.label.contains("late"), recent.label)
        }
    }

    @MainActor
    func testSkippingADoseWithAReason() {
        let app = launch()
        let log = app.buttons["care.today.logDose"].firstMatch
        XCTAssertTrue(log.waitForExistence(timeout: 20))
        log.tap()

        let reason = app.buttons["logDose.skipReason.ranOut"]
        XCTAssertTrue(reason.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["logDose.skipReason.refused"].label.contains("She refused it"))
        reason.tap()
        XCTAssertTrue(reason.isSelected)
        type("Shop was closed", into: app.textFields["logDose.note"])
        app.buttons["logDose.skip"].tap()
        XCTAssertTrue(app.buttons["logDose.skip"].waitForNonExistence(timeout: 10))

        let banner = element("care.medical.banner", in: app)
        XCTAssertTrue(waitForLabel(of: banner, toContain: "Nothing due today"), banner.label)
        let recent = elements("care.recent.row", in: app).firstMatch
        XCTAssertTrue(recent.waitForExistence(timeout: 5))
        XCTAssertTrue(recent.label.contains("Flea and tick treatment"), recent.label)
        XCTAssertTrue(recent.label.contains("Skipped"), recent.label)
        XCTAssertTrue(recent.label.contains("Ran out"), recent.label)

        app.liftClearOfBottomBar(recent)
        recent.tap()
        let history = elements("treatment.history.row", in: app).firstMatch
        XCTAssertTrue(history.waitForExistence(timeout: 10))
        XCTAssertTrue(history.label.contains("Skipped"), history.label)
        XCTAssertTrue(history.label.contains("Shop was closed"), history.label)
    }

    @MainActor
    func testAddingADailyMedicineShowsItUnderTodayAndComingUp() {
        let app = launch()
        let add = app.buttons["care.addTreatment"]
        XCTAssertTrue(add.waitForExistence(timeout: 20))
        add.tap()

        let save = app.buttons["Save"]
        XCTAssertTrue(save.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["treatment.kind.medicine"].isSelected)
        save.tap()
        XCTAssertTrue(app.staticTexts["Enter the name on the label."].waitForExistence(timeout: 5))

        type("Thyroid tablets", into: app.textFields["treatment.name"])
        type("tablet", into: app.textFields["treatment.doseUnit"])
        save.tap()
        XCTAssertTrue(save.waitForNonExistence(timeout: 10))

        let today = row("care.today.row", containing: "Thyroid tablets", in: app)
        XCTAssertTrue(today.waitForExistence(timeout: 10))
        XCTAssertTrue(today.label.contains("1 tablet"), today.label)
        let banner = element("care.medical.banner", in: app)
        XCTAssertTrue(banner.label.contains("2 treatments"), banner.label)
        let upcoming = row("care.upcoming.row", containing: "Thyroid tablets", in: app)
        XCTAssertTrue(upcoming.exists)
        XCTAssertTrue(upcoming.label.contains("Scheduled"), upcoming.label)

        let logButtons = app.buttons.matching(identifier: "care.today.logDose").matching(NSPredicate(format: "label CONTAINS %@", "Thyroid tablets"))
        XCTAssertEqual(logButtons.count, 1)
        logButtons.firstMatch.tap()
        XCTAssertTrue(app.buttons["logDose.given"].waitForExistence(timeout: 10))
        app.buttons["logDose.given"].tap()
        XCTAssertTrue(app.buttons["logDose.given"].waitForNonExistence(timeout: 10))

        let recent = row("care.recent.row", containing: "Thyroid tablets", in: app)
        XCTAssertTrue(recent.waitForExistence(timeout: 10))
        XCTAssertTrue(recent.label.contains("Given"), recent.label)
        XCTAssertFalse(row("care.today.row", containing: "Thyroid tablets", in: app).exists)
        XCTAssertTrue(waitForLabel(of: banner, toContain: "1 treatment"), banner.label)
    }

    @MainActor
    func testTreatmentDetailShowsTheStripAndCanStopAndResume() {
        let app = launch()
        let due = row("care.today.row", containing: "Flea and tick treatment", in: app)
        XCTAssertTrue(due.waitForExistence(timeout: 20))
        due.tap()

        let header = element("treatment.header", in: app)
        XCTAssertTrue(header.waitForExistence(timeout: 10))
        XCTAssertTrue(header.label.contains("Spot-on · 1 pipette · every month"), header.label)
        let strip = element("treatment.strip", in: app)
        XCTAssertTrue(strip.exists)
        let doseHour = 9
        let expectedMark = Calendar.current.component(.hour, from: Date()) >= doseHour ? "due" : "coming up"
        XCTAssertTrue((strip.value as? String ?? "").contains(expectedMark), String(describing: strip.value))
        XCTAssertTrue(element("treatment.adherence", in: app).label.contains("on time this year"))
        XCTAssertTrue(element("treatment.labelNote", in: app).label.contains("Miago doesn’t suggest doses"))
        XCTAssertTrue(app.buttons["treatment.logDose"].exists)

        let stop = app.buttons["treatment.stop"]
        scrollTo(stop, in: app)
        XCTAssertTrue(element("treatment.guidelines", in: app).exists)
        stop.tap()
        let confirm = app.alerts.buttons["Stop"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()

        let resume = app.buttons["treatment.resume"]
        XCTAssertTrue(resume.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["treatment.logDose"].exists)
        XCTAssertTrue(waitForLabel(of: element("treatment.status", in: app), toContain: "Stopped"))
        resume.tap()
        XCTAssertTrue(app.buttons["treatment.stop"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["treatment.logDose"].waitForExistence(timeout: 10))
    }

    @MainActor
    func testLoggingASnackUpdatesTheAllowanceAndShowsTheOverNotice() {
        let app = launch(segment: "snacks")
        let headline = element("care.snacks.headline", in: app)
        XCTAssertTrue(headline.waitForExistence(timeout: 20))
        XCTAssertEqual(headline.label, "8 kcal left today")
        let ring = element("care.snacks.ring", in: app)
        XCTAssertEqual(ring.label, "18 of 26 kcal used today")
        let window = element("care.snacks.windowNotice", in: app)
        XCTAssertTrue(window.label.contains("Over the allowance on 4 of the last 7 days"), window.label)
        XCTAssertTrue(row("care.snacks.planned", containing: "Evening treat", in: app).exists)

        app.buttons["care.logSnack"].tap()
        let chicken = app.buttons.matching(identifier: "snack.item").matching(NSPredicate(format: "label CONTAINS %@", "Freeze-dried chicken")).firstMatch
        let selected = element("snack.selected", in: app)
        XCTAssertTrue(selected.waitForExistence(timeout: 10))
        if chicken.exists { chicken.tap() }
        XCTAssertTrue(waitForLabel(of: selected, toContain: "Freeze-dried chicken"), selected.label)
        XCTAssertTrue(selected.label.contains("6 kcal per piece · from the pack"), selected.label)
        let after = element("snack.afterThis", in: app)
        XCTAssertTrue(waitForLabel(of: after, toContain: "24 of 26 kcal"), after.label)
        XCTAssertFalse(element("snack.overNotice", in: app).exists)

        app.buttons["snack.plus"].tap()
        XCTAssertTrue(waitForLabel(of: after, toContain: "30 of 26 kcal"), after.label)
        XCTAssertTrue(element("snack.thisSnack", in: app).label.contains("12 kcal"))
        let notice = element("snack.overNotice", in: app)
        XCTAssertTrue(notice.waitForExistence(timeout: 5))
        XCTAssertTrue(notice.label.contains("This takes Mochi just over today’s allowance"), notice.label)

        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["snack.plus"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(waitForLabel(of: headline, toContain: "4 kcal over today"), headline.label)
        XCTAssertEqual(ring.label, "30 of 26 kcal used today")
        XCTAssertTrue(waitForLabel(of: window, toContain: "Over the allowance on 5 of the last 7 days"), window.label)
        XCTAssertEqual(elements("care.snacks.logged", in: app).count, 3)
    }

    @MainActor
    func testLoggingAPlannedSnackRemovesItFromPlanned() {
        let app = launch(segment: "snacks")
        let planned = row("care.snacks.planned", containing: "Evening treat", in: app)
        XCTAssertTrue(planned.waitForExistence(timeout: 20))
        XCTAssertTrue(planned.label.contains("Planned"), planned.label)
        XCTAssertTrue(planned.label.contains("about 10"), planned.label)
        scrollTo(planned, in: app)
        planned.tap()

        let selected = element("snack.selected", in: app)
        XCTAssertTrue(selected.waitForExistence(timeout: 10))
        XCTAssertTrue(selected.label.contains("Tuna flakes"), selected.label)
        XCTAssertTrue(element("snack.planned", in: app).label.contains("Evening treat"))
        app.buttons["Save"].tap()
        XCTAssertTrue(app.buttons["snack.plus"].waitForNonExistence(timeout: 10))
        XCTAssertTrue(planned.waitForNonExistence(timeout: 10))
        XCTAssertTrue(row("care.snacks.logged", containing: "Tuna flakes", in: app).exists)
    }

    @MainActor
    func testEditingTheSnackPlanAddsRemovesAndTogglesReminders() {
        let app = launch(segment: "snacks")
        let toggles = app.switches.matching(identifier: "care.snacks.planToggle")
        let edit = app.buttons["care.snacks.editPlan"]
        XCTAssertTrue(edit.waitForExistence(timeout: 20))
        XCTAssertEqual(toggles.count, 2)
        scrollTo(edit, in: app)
        let morning = toggles.matching(NSPredicate(format: "label CONTAINS %@", "Morning treat")).firstMatch
        XCTAssertTrue(morning.label.contains("quiet reminder"), morning.label)
        flip(morning)
        XCTAssertTrue(waitForLabel(of: morning, toContain: "no reminder"), morning.label)
        flip(morning)
        XCTAssertTrue(waitForLabel(of: morning, toContain: "quiet reminder"), morning.label)

        edit.tap()
        let add = app.buttons["care.plan.add"]
        XCTAssertTrue(app.buttons["Done"].waitForExistence(timeout: 10))
        XCTAssertEqual(app.textFields.matching(identifier: "care.plan.title").count, 2)
        scrollTo(add, in: app)
        add.tap()
        XCTAssertEqual(app.textFields.matching(identifier: "care.plan.title").count, 3)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 10))
        XCTAssertEqual(toggles.count, 3)
        XCTAssertTrue(row("care.snacks.planned", containing: "Snack", in: app).exists)

        edit.tap()
        let remove = app.buttons.matching(identifier: "care.plan.remove").firstMatch
        XCTAssertTrue(remove.waitForExistence(timeout: 10))
        scrollTo(remove, in: app)
        remove.tap()
        XCTAssertEqual(app.textFields.matching(identifier: "care.plan.title").count, 2)
        app.buttons["Done"].tap()
        XCTAssertTrue(app.buttons["Done"].waitForNonExistence(timeout: 10))
        XCTAssertEqual(toggles.count, 2)
        XCTAssertFalse(toggles.matching(NSPredicate(format: "label CONTAINS %@", "Morning treat")).firstMatch.exists)
    }

    @MainActor
    func testFoodsToAvoidListsSourcedItemsWithoutPhoneNumbers() {
        let app = launch(segment: "snacks", open: "foodsToAvoid")
        let urgent = element("foods.urgent", in: app)
        XCTAssertTrue(urgent.waitForExistence(timeout: 20))
        XCTAssertTrue(urgent.label.contains("If you think Mochi has eaten something toxic, call a vet now."), urgent.label)
        XCTAssertTrue(element("foods.item.chocolate", in: app).exists)
        XCTAssertTrue(element("foods.item.grapes", in: app).label.contains("kidneys"))
        XCTAssertTrue(element("foods.item.xylitol", in: app).exists)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label MATCHES %@", ".*[0-9]{3}[- ][0-9]{4}.*")).firstMatch.exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "People Foods to Avoid Feeding Your Pets")).firstMatch.exists)
    }

    @MainActor
    func testRoutineToggleEditTimeAndAddCustomReminder() {
        let app = launch(segment: "routine")
        let toggle = app.switches["care.routine.toggle.brushing"]
        XCTAssertTrue(toggle.waitForExistence(timeout: 20))
        let brushing = app.buttons["care.routine.row.brushing"]
        XCTAssertTrue(brushing.label.contains("Why: last logged 9 days ago"), brushing.label)
        XCTAssertTrue(waitForValue(of: toggle, toEqual: "1"))
        flip(toggle)
        XCTAssertTrue(waitForValue(of: toggle, toEqual: "0"))
        XCTAssertTrue(waitForLabel(of: brushing, toContain: "Turned off"), brushing.label)
        flip(toggle)
        XCTAssertTrue(waitForValue(of: toggle, toEqual: "1"))
        XCTAssertTrue(waitForLabel(of: brushing, toContain: "Why: last logged"), brushing.label)

        let before = brushing.label
        brushing.tap()
        XCTAssertTrue(app.navigationBars["Brushing"].waitForExistence(timeout: 10))
        XCTAssertTrue(element("routine.why", in: app).label.contains("Last logged 9 days ago"))
        let repeats = app.buttons["routine.repeats"]
        XCTAssertTrue(repeats.label.contains("Weekly"), repeats.label)
        let time = app.datePickers["routine.time"]
        XCTAssertTrue(time.exists)
        time.tap()
        let wheel = app.pickerWheels.element(boundBy: 0)
        XCTAssertTrue(wheel.waitForExistence(timeout: 5))
        let digits = (wheel.value as? String ?? "").prefix { $0.isNumber }
        let hour = Int(digits) ?? 0
        XCTAssertGreaterThan(hour, 0, String(describing: wheel.value))
        wheel.adjust(toPickerWheelValue: String(hour > 1 ? hour - 1 : hour + 1))
        app.dismissPopover(thenTouch: element("routine.why", in: app))
        XCTAssertTrue(wheel.waitForNonExistence(timeout: 5))
        app.buttons["Save"].waitUntilSettled()
        app.buttons["Save"].tap()
        XCTAssertTrue(app.navigationBars["Brushing"].waitForNonExistence(timeout: 10))
        XCTAssertNotEqual(brushing.label, before)
        XCTAssertTrue(brushing.label.contains("Weekly"), brushing.label)
        brushing.tap()
        XCTAssertTrue(app.navigationBars["Brushing"].waitForExistence(timeout: 10))
        let saved = app.datePickers["routine.time"]
        XCTAssertTrue(saved.exists)
        saved.tap()
        let savedWheel = app.pickerWheels.element(boundBy: 0)
        XCTAssertTrue(savedWheel.waitForExistence(timeout: 5))
        let savedHour = Int((savedWheel.value as? String ?? "").prefix { $0.isNumber }) ?? 0
        XCTAssertEqual(savedHour, hour > 1 ? hour - 1 : hour + 1)
        app.dismissPopover(thenTouch: element("routine.why", in: app))
        XCTAssertTrue(savedWheel.waitForNonExistence(timeout: 5))
        app.buttons["Close"].waitUntilSettled()
        app.buttons["Close"].tap()
        XCTAssertTrue(app.navigationBars["Brushing"].waitForNonExistence(timeout: 10))

        app.buttons["care.addReminder"].tap()
        let custom = app.buttons["routine.kind.custom"]
        XCTAssertTrue(custom.waitForExistence(timeout: 10))
        custom.tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(app.staticTexts["Give the reminder a name."].waitForExistence(timeout: 5))
        type("Clean the water fountain", into: app.textFields["routine.title"])
        app.buttons["Save"].tap()
        XCTAssertTrue(custom.waitForNonExistence(timeout: 10))
        let added = app.buttons["care.routine.row.custom"]
        XCTAssertTrue(added.waitForExistence(timeout: 10))
        XCTAssertTrue(added.label.contains("Clean the water fountain"), added.label)
        XCTAssertTrue(app.switches["care.routine.toggle.custom"].exists)
    }

    @MainActor
    func testQuietHoursRowShowsTheWindowAndMedicalException() {
        let app = launch(segment: "routine")
        let quiet = app.buttons["care.routine.quietHours"]
        XCTAssertTrue(quiet.waitForExistence(timeout: 20))
        XCTAssertTrue(quiet.label.contains("Medical reminders still come through"), quiet.label)
        scrollTo(quiet, in: app)
        quiet.tap()
        let enabled = app.switches["care.quietHours.enabled"]
        XCTAssertTrue(enabled.waitForExistence(timeout: 10))
        XCTAssertTrue(waitForValue(of: enabled, toEqual: "1"))
        flip(enabled)
        XCTAssertTrue(waitForValue(of: enabled, toEqual: "0"))
        app.buttons["Close"].tap()
        XCTAssertTrue(waitForLabel(of: quiet, toContain: "Quiet hours are off"), quiet.label)
    }

    @MainActor
    func testVaccinePlanForBiscuitShowsADueStepAndLoggingMarksItDone() {
        let app = launch(pet: "Biscuit", open: "vaccinePlan")
        let banner = element("vaccine.banner", in: app)
        XCTAssertTrue(banner.waitForExistence(timeout: 20))
        XCTAssertTrue(banner.label.contains("Your vet’s plan comes first"), banner.label)

        XCTAssertTrue(element("vaccine.step.core.series.1", in: app).label.contains("Done"))
        XCTAssertTrue(element("vaccine.step.core.series.2", in: app).label.contains("Done"))
        let rabies = element("vaccine.step.rabies.first", in: app)
        XCTAssertTrue(rabies.exists)
        XCTAssertTrue(rabies.label.contains("Check now"), rabies.label)
        XCTAssertTrue(rabies.label.contains("check your local rule"), rabies.label)
        let lepto = element("vaccine.step.leptospirosis", in: app)
        XCTAssertTrue(lepto.label.contains("Ask your vet"), lepto.label)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "2024 guidelines for the vaccination of dogs and cats")).firstMatch.exists)
        XCTAssertTrue(app.buttons.matching(NSPredicate(format: "label CONTAINS %@", "check your local rule")).firstMatch.exists)

        app.buttons["vaccine.log"].tap()
        let rabiesType = app.buttons["treatment.vaccineType.rabies"]
        XCTAssertTrue(rabiesType.waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["treatment.kind.vaccine"].isSelected)
        rabiesType.tap()
        app.buttons["Save"].tap()
        XCTAssertTrue(rabiesType.waitForNonExistence(timeout: 10))

        XCTAssertTrue(waitForLabel(of: rabies, toContain: "Done"), rabies.label)
        XCTAssertFalse(rabies.label.contains("Check now"), rabies.label)
        XCTAssertTrue(element("vaccine.step.rabies.booster.1", in: app).waitForExistence(timeout: 5))
    }
}
