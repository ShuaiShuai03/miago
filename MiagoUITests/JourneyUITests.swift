import XCTest

final class JourneyUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(pet: String? = nil, open route: String? = nil, extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        var arguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "sample", "-MiagoTab", "journey"]
        if let pet { arguments += ["-MiagoPet", pet] }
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
    private func scrollTo(_ element: XCUIElement, in app: XCUIApplication) {
        var attempts = 0
        while !(element.exists && element.isHittable) && attempts < 10 {
            app.surface.swipeUp(velocity: .slow)
            attempts += 1
        }
        element.waitUntilSettled()
        app.liftClearOfBottomBar(element)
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
    private func goBack(in app: XCUIApplication) {
        app.tapBack()
    }

    @MainActor
    func testJourneyShowsTheTimelineWithAdultNowAndOpensTheAdultGuide() {
        let app = launch(pet: "Mochi")
        let story = app.buttons["journey.story"]
        XCTAssertTrue(story.waitForExistence(timeout: 20))
        XCTAssertTrue(story.label.contains("Mochi’s story"), story.label)
        XCTAssertTrue(story.label.contains("Three years together"), story.label)

        let stageCard = element("journey.stageGuide", in: app)
        XCTAssertTrue(stageCard.exists)
        XCTAssertEqual(stageCard.label, "Adult guide")

        let adult = app.buttons["journey.step.adult"]
        scrollTo(adult, in: app)
        XCTAssertTrue(adult.exists)
        XCTAssertEqual(adult.value as? String, "Now")
        XCTAssertTrue(adult.label.contains("Adult"), adult.label)
        XCTAssertTrue(adult.label.contains("1 to 10 years"), adult.label)
        XCTAssertEqual(app.buttons["journey.step.preparing"].value as? String, "Done")
        XCTAssertEqual(app.buttons["journey.step.welcomeHome"].value as? String, "Done")
        XCTAssertEqual(app.buttons["journey.step.juvenile"].value as? String, "Done")
        XCTAssertTrue(app.buttons["journey.step.juvenile"].label.contains("Kitten"))
        XCTAssertEqual(app.buttons["journey.step.senior"].value as? String, "Later")
        XCTAssertEqual(app.buttons["journey.step.comfortCare"].value as? String, "Later")
        XCTAssertEqual(app.buttons["journey.step.remembrance"].value as? String, "Later")
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'journey.step.'")).count, 7)

        adult.tap()
        XCTAssertTrue(app.navigationBars["Adult years"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["Why adult now"].exists)
        let why = element("stageGuide.why", in: app)
        XCTAssertTrue(why.label.contains("Cats are counted as adults from 1 year"), why.label)
        XCTAssertTrue(why.label.contains("2021 AAHA/AAFP Feline Life Stage Guidelines"), why.label)
        XCTAssertTrue(app.staticTexts["Easy to miss"].exists)
        let checkUp = app.buttons["stageGuide.action.checkUp"]
        scrollTo(checkUp, in: app)
        XCTAssertTrue(checkUp.label.contains("A check-up at least once a year"), checkUp.label)
        XCTAssertEqual(checkUp.value as? String, "Not done")
        checkUp.tap()
        XCTAssertTrue(waitForValue(of: checkUp, toEqual: "Done"))
        XCTAssertFalse(app.buttons["stageGuide.startCheckIn"].exists)
    }

    @MainActor
    func testQuietRowsExplainThemselvesInsteadOfOpening() {
        let app = launch(pet: "Mochi")
        let remembrance = app.buttons["journey.step.remembrance"]
        XCTAssertTrue(app.buttons["journey.story"].waitForExistence(timeout: 20))
        scrollTo(remembrance, in: app)
        remembrance.tap()
        let explanation = element("journey.step.remembrance.explanation", in: app)
        XCTAssertTrue(explanation.waitForExistence(timeout: 5))
        XCTAssertTrue(explanation.label.contains("There is nothing to do here now."), explanation.label)
        XCTAssertFalse(app.navigationBars["Remembrance"].exists)
        XCTAssertTrue(app.navigationBars["Journey"].exists)
    }

    @MainActor
    func testAddingAMemoryShowsItInTheStory() {
        let app = launch(pet: "Mochi", open: "memories")
        XCTAssertTrue(app.navigationBars["Mochi’s story"].waitForExistence(timeout: 20))
        let card = NSPredicate(format: "identifier == 'memories.card' AND label CONTAINS 'Third birthday' AND label CONTAINS 'Milestone'")
        XCTAssertTrue(app.buttons.matching(card).firstMatch.exists)
        XCTAssertTrue(app.staticTexts["2026"].exists)
        XCTAssertTrue(app.buttons["memories.share"].isEnabled)

        app.buttons["memories.add"].tap()
        let caption = app.textFields["memory.caption"]
        XCTAssertTrue(caption.waitForExistence(timeout: 10))
        let save = app.buttons["Save"]
        XCTAssertFalse(save.isEnabled)
        caption.tap()
        caption.typeText("Sunbathing on the sill")
        XCTAssertTrue(save.isEnabled)
        save.tap()

        let added = app.buttons.matching(NSPredicate(format: "identifier == 'memories.card' AND label CONTAINS 'Sunbathing on the sill'")).firstMatch
        XCTAssertTrue(added.waitForExistence(timeout: 10))

        added.tap()
        let detail = element("memory.detail", in: app)
        XCTAssertTrue(detail.waitForExistence(timeout: 10))
        XCTAssertTrue(detail.label.contains("Sunbathing on the sill"), detail.label)
        app.buttons["memory.delete"].tap()
        let confirm = app.buttons["Delete"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(added.waitForNonExistence(timeout: 10))
        XCTAssertTrue(app.buttons.matching(card).firstMatch.waitForExistence(timeout: 5))
    }

    @MainActor
    func testWelcomeHomeTickPersistsAndFinishUpdatesTheJourney() {
        let app = launch(pet: "Biscuit")
        let card = app.buttons["journey.welcomeCard"]
        XCTAssertTrue(card.waitForExistence(timeout: 20))
        XCTAssertTrue(card.label.contains("7 of 9 done"), card.label)
        XCTAssertEqual(element("journey.stageGuide", in: app).label, "Puppy guide")
        card.tap()

        XCTAssertTrue(app.navigationBars["First 30 days"].waitForExistence(timeout: 10))
        let progress = element("welcome.progress", in: app)
        XCTAssertTrue(progress.label.contains("7 of 9 done"), progress.label)
        XCTAssertTrue(element("welcome.pet", in: app).label.contains("Came home"))
        XCTAssertEqual(app.buttons["welcome.item.quietSpace"].value as? String, "Done")

        let routine = app.buttons["welcome.item.dailyRoutine"]
        scrollTo(routine, in: app)
        XCTAssertEqual(routine.value as? String, "Not done")
        XCTAssertTrue(app.buttons["welcome.item.finalVaccine"].label.contains("Final puppy vaccine"))
        routine.tap()
        XCTAssertTrue(waitForValue(of: routine, toEqual: "Done"))

        goBack(in: app)
        XCTAssertTrue(waitForLabel(of: card, toContain: "8 of 9 done"), card.label)
        card.tap()
        XCTAssertTrue(app.navigationBars["First 30 days"].waitForExistence(timeout: 10))
        XCTAssertTrue(element("welcome.progress", in: app).label.contains("8 of 9 done"))
        scrollTo(routine, in: app)
        XCTAssertEqual(routine.value as? String, "Done")

        let finish = app.buttons["welcome.finish"]
        XCTAssertEqual(finish.label, "Finish and move to Puppy")
        finish.tap()
        XCTAssertTrue(app.navigationBars["Journey"].waitForExistence(timeout: 10))
        XCTAssertTrue(card.waitForNonExistence(timeout: 10))
        let welcomeStep = app.buttons["journey.step.welcomeHome"]
        scrollTo(welcomeStep, in: app)
        XCTAssertEqual(welcomeStep.value as? String, "Done")
        XCTAssertEqual(app.buttons["journey.step.juvenile"].value as? String, "Now")
        welcomeStep.tap()
        XCTAssertTrue(app.navigationBars["First 30 days"].waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["welcome.finish"].exists)
        XCTAssertTrue(element("welcome.progress", in: app).label.contains("finished"))
    }

    @MainActor
    func testPreparingPetTicksItemsAndComesHome() {
        let app = launch(extra: ["-MiagoJourneyPreparing"])
        let lead = element("journey.preparingProgress", in: app)
        XCTAssertTrue(lead.waitForExistence(timeout: 20))
        XCTAssertTrue(lead.label.contains("0 of 9 ready"), lead.label)
        XCTAssertEqual(app.buttons["journey.step.preparing"].value as? String, "Now")
        app.buttons["journey.openPreparing"].tap()

        XCTAssertTrue(app.navigationBars["Preparing for a pet"].waitForExistence(timeout: 10))
        let progress = element("preparing.progress", in: app)
        XCTAssertTrue(progress.label.contains("0 of 9 ready"), progress.label)
        XCTAssertTrue(progress.label.contains("No rush"), progress.label)
        let roles = app.buttons["preparing.item.agreeRoles"]
        let budget = app.buttons["preparing.item.budget"]
        XCTAssertTrue(budget.label.contains("Vet bills are the top worry owners report. Plan a buffer."), budget.label)
        roles.tap()
        budget.tap()
        XCTAssertTrue(waitForValue(of: budget, toEqual: "Done"))
        XCTAssertTrue(waitForLabel(of: progress, toContain: "2 of 9 ready"), progress.label)
        roles.tap()
        XCTAssertTrue(waitForLabel(of: progress, toContain: "1 of 9 ready"), progress.label)
        roles.tap()
        XCTAssertTrue(waitForLabel(of: progress, toContain: "2 of 9 ready"), progress.label)

        let setup = app.buttons["preparing.item.homeSetup"]
        scrollTo(setup, in: app)
        XCTAssertTrue(setup.label.contains("For one cat, two boxes in separate places."), setup.label)
        app.surface.swipeDown(velocity: .fast)
        app.surface.swipeDown(velocity: .fast)
        app.buttons["Dog"].tap()
        scrollTo(setup, in: app)
        XCTAssertFalse(setup.label.contains("boxes"), setup.label)
        XCTAssertTrue(setup.label.contains("quiet corner"), setup.label)

        app.buttons["preparing.petIsHome"].tap()
        let confirm = app.buttons["preparing.arrival.confirm"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["When did they come home?"].exists)
        confirm.tap()

        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10))
        XCTAssertTrue(element("profile.header", in: app).waitForExistence(timeout: 10))
        XCTAssertTrue(element("profile.header", in: app).label.contains("Dog"))
        goBack(in: app)

        XCTAssertTrue(app.navigationBars["Journey"].waitForExistence(timeout: 10))
        XCTAssertFalse(lead.exists)
        let stageCard = element("journey.stageGuide", in: app)
        XCTAssertTrue(stageCard.waitForExistence(timeout: 10))
        XCTAssertEqual(stageCard.label, "First 30 days")
        XCTAssertTrue(app.staticTexts["Welcome home"].firstMatch.exists)
        let preparing = app.buttons["journey.step.preparing"]
        scrollTo(preparing, in: app)
        XCTAssertEqual(preparing.value as? String, "Done")
        XCTAssertEqual(app.buttons["journey.step.welcomeHome"].value as? String, "Now")
    }

    @MainActor
    func testComfortCareShowsTheDiaryAndAHardDayChangesTheCounts() {
        let app = launch(pet: "Sunny", open: "comfortCare")
        XCTAssertTrue(app.navigationBars["Comfort care"].waitForExistence(timeout: 20))
        XCTAssertTrue(element("comfort.petCard", in: app).label.contains("Sunny, 13"))
        XCTAssertTrue(element("comfort.pausedBanner", in: app).label.contains("Routine reminders are paused"))
        let hard = element("comfort.diary.hard", in: app)
        let good = element("comfort.diary.good", in: app)
        let mixed = element("comfort.diary.mixed", in: app)
        XCTAssertTrue(hard.waitForExistence(timeout: 10))
        XCTAssertEqual(good.label, "8 good")
        XCTAssertEqual(mixed.label, "3 mixed")
        XCTAssertEqual(hard.label, "2 hard")
        XCTAssertTrue(element("comfort.diary.dots", in: app).label.contains("In the last 14 days: 8 good, 3 mixed and 2 hard."))

        let today = app.buttons["comfort.dayEntry"]
        scrollTo(today, in: app)
        XCTAssertEqual(today.label, "How was today?")
        today.tap()
        let hardCard = app.buttons["dayEntry.rating.hard"]
        XCTAssertTrue(hardCard.waitForExistence(timeout: 10))
        XCTAssertTrue(app.staticTexts["How was Sunny’s day?"].exists)
        XCTAssertTrue(app.buttons["dayEntry.rating.good"].label.contains("Mostly herself"))
        let save = app.buttons["Save"]
        XCTAssertFalse(save.isEnabled)
        hardCard.tap()
        app.buttons["dayEntry.hard.restless"].tap()
        XCTAssertTrue(save.isEnabled)
        save.tap()

        XCTAssertTrue(waitForLabel(of: hard, toContain: "3 hard"), hard.label)
        XCTAssertEqual(good.label, "8 good")
        XCTAssertEqual(mixed.label, "3 mixed")
        XCTAssertTrue(waitForLabel(of: today, toContain: "Change today’s entry"), today.label)

        today.tap()
        XCTAssertTrue(hardCard.waitForExistence(timeout: 10))
        XCTAssertTrue(hardCard.isSelected)
        app.buttons["dayEntry.rating.mixed"].tap()
        save.tap()
        XCTAssertTrue(waitForLabel(of: mixed, toContain: "4 mixed"), mixed.label)
        XCTAssertEqual(hard.label, "2 hard")

        let dose = app.buttons["comfort.logDose"]
        scrollTo(dose, in: app)
        XCTAssertTrue(dose.exists)
        XCTAssertTrue(app.staticTexts["As prescribed by Dr Lin"].firstMatch.exists)
        let loved = app.buttons.matching(identifier: "comfort.loved.chip")
        scrollTo(app.buttons["comfort.loved.add"], in: app)
        XCTAssertEqual(loved.count, 3)
    }

    @MainActor
    func testSeniorCheckInShowsWhatIsNewSinceLastTime() {
        let app = launch(pet: "Sunny", open: "seniorCheckIn")
        XCTAssertTrue(app.navigationBars["Senior check-in"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["Tick anything new or worse for Sunny."].exists)
        let stairs = app.buttons["seniorCheckIn.item.slowerOnStairs"]
        XCTAssertEqual(stairs.value as? String, "Not done")
        stairs.tap()
        let restless = app.buttons["seniorCheckIn.item.restlessAtNight"]
        scrollTo(restless, in: app)
        restless.tap()
        XCTAssertTrue(waitForValue(of: restless, toEqual: "Done"))
        let banner = app.staticTexts["Your observations, not a clinical score"]
        scrollTo(banner, in: app)
        XCTAssertTrue(banner.exists)
        XCTAssertEqual(app.descendants(matching: .any).matching(identifier: "seniorCheckIn.history").count, 1)

        app.buttons["seniorCheckIn.save"].tap()
        let saved = element("seniorCheckIn.saved", in: app)
        XCTAssertTrue(saved.waitForExistence(timeout: 10))
        XCTAssertTrue(saved.label.contains("Check-in saved"), saved.label)
        XCTAssertTrue(app.staticTexts["New since last time"].exists)
        let new = element("seniorCheckIn.new.restlessAtNight", in: app)
        XCTAssertTrue(new.exists)
        XCTAssertEqual(new.label, "Restless or pacing at night")
        XCTAssertFalse(element("seniorCheckIn.new.slowerOnStairs", in: app).exists)
        XCTAssertEqual(element("seniorCheckIn.continuing.slowerOnStairs", in: app).label, "Slower on stairs")
        let share = app.buttons["seniorCheckIn.share"]
        scrollTo(share, in: app)
        XCTAssertTrue(share.exists)
        XCTAssertTrue(app.staticTexts["Share with your vet"].exists)
    }

    @MainActor
    func testSayingGoodbyeLeadsToRemembranceAndTheProfileCanUndoIt() {
        let app = launch(pet: "Sunny", open: "sayingGoodbye")
        XCTAssertTrue(app.staticTexts["When the time comes"].waitForExistence(timeout: 20))
        let sentence = element("goodbye.diarySentence", in: app)
        XCTAssertEqual(sentence.label, "In the last 14 days: 8 good, 3 mixed and 2 hard. The hard days were both this week.")
        XCTAssertTrue(app.staticTexts["Take your time. Nothing here is urgent."].exists)

        let passed = app.buttons["goodbye.passedAway"]
        XCTAssertEqual(passed.label, "Sunny has passed away")
        passed.tap()
        let alert = app.alerts.firstMatch
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        XCTAssertTrue(alert.staticTexts["Mark that Sunny has passed away?"].exists)
        XCTAssertTrue(alert.staticTexts["Her reminders will stop. Her records and photos stay, and you can undo this in her profile."].exists)
        alert.buttons["Not yet"].tap()
        XCTAssertTrue(passed.waitForExistence(timeout: 5))
        XCTAssertFalse(element("remembrance.hero", in: app).exists)

        passed.tap()
        XCTAssertTrue(alert.waitForExistence(timeout: 5))
        alert.buttons["Yes"].tap()

        let hero = element("remembrance.hero", in: app)
        XCTAssertTrue(hero.waitForExistence(timeout: 10))
        XCTAssertTrue(hero.label.contains("Sunny"), hero.label)
        XCTAssertTrue(hero.label.contains("thirteen years together"), hero.label)
        let banner = element("remembrance.banner", in: app)
        XCTAssertTrue(banner.label.contains("Sunny’s reminders have stopped"), banner.label)
        XCTAssertTrue(banner.label.contains("Her records, photos and diary are kept for as long as you want them."), banner.label)
        XCTAssertTrue(app.staticTexts["Her story"].exists)
        XCTAssertTrue(app.buttons["remembrance.writeNote"].label.contains("Write a note to Sunny"))

        goBack(in: app)
        let card = element("journey.remembranceCard", in: app)
        XCTAssertTrue(card.waitForExistence(timeout: 10))
        XCTAssertFalse(element("journey.comfortCard", in: app).exists)
        XCTAssertFalse(passed.exists)

        app.buttons["Today"].tap()
        XCTAssertTrue(app.buttons["Today"].isSelected)
        XCTAssertFalse(app.staticTexts["Pain relief"].exists)
        XCTAssertFalse(app.staticTexts.matching(NSPredicate(format: "label CONTAINS 'Sunny’s day'")).firstMatch.exists)
        app.buttons["Journey"].tap()

        XCTAssertTrue(card.waitForExistence(timeout: 10))
        let profile = app.buttons["journey.petProfile"]
        scrollTo(profile, in: app)
        profile.tap()
        let undo = app.buttons["profile.undoRemembrance"]
        XCTAssertTrue(app.navigationBars["Profile"].waitForExistence(timeout: 10))
        scrollTo(undo, in: app)
        undo.tap()
        let undoAlert = app.alerts.firstMatch
        XCTAssertTrue(undoAlert.waitForExistence(timeout: 5))
        undoAlert.buttons["Undo"].tap()
        XCTAssertTrue(undo.waitForNonExistence(timeout: 10))
        goBack(in: app)

        XCTAssertTrue(element("journey.comfortCard", in: app).waitForExistence(timeout: 10))
        XCTAssertFalse(card.exists)
        let comfortStep = app.buttons["journey.step.comfortCare"]
        scrollTo(comfortStep, in: app)
        XCTAssertEqual(comfortStep.value as? String, "Now")
    }

    @MainActor
    func testSupportScreensLinkOutToPublisherPages() {
        let app = launch(pet: "Sunny", open: "qualityOfLifeTools")
        XCTAssertTrue(app.navigationBars["Quality-of-life tools"].waitForExistence(timeout: 20))
        XCTAssertTrue(app.staticTexts["These belong to their publishers"].exists)
        let first = app.buttons["qualityOfLife.tool.lapOfLove"]
        XCTAssertTrue(first.exists)
        XCTAssertTrue(first.label.contains("Lap of Love Veterinary Hospice"), first.label)
        XCTAssertTrue(first.label.contains("www.lapoflove.com"), first.label)
        XCTAssertEqual(app.buttons.matching(NSPredicate(format: "identifier BEGINSWITH 'qualityOfLife.tool.'")).count, 7)
    }
}
