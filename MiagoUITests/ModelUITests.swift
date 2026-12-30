import XCTest

final class ModelUITests: XCTestCase {
    override func setUp() {
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ arguments: [String]) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US", "-MiagoSeed", "audit", "-MiagoPet", "Mochi"] + arguments
        app.launch()
        return app
    }

    @MainActor
    private func text(_ label: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label == %@", label)).firstMatch
    }

    @MainActor
    private func textContaining(_ fragment: String, in app: XCUIApplication) -> XCUIElement {
        app.staticTexts.matching(NSPredicate(format: "label CONTAINS %@", fragment)).firstMatch
    }

    @MainActor
    private func item(_ identifier: String, in app: XCUIApplication) -> XCUIElement {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch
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
    private func type(_ value: String, into field: XCUIElement, in app: XCUIApplication) {
        scrollTo(field, in: app)
        field.tap()
        field.typeText(value)
    }

    @MainActor
    func testHealthCheckIsExplainedInPlainWordsAndLabelled() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "assessmentResult"])
        XCTAssertTrue(text("AI view and advice", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(text("AI-generated · Siri AI", in: app).exists)
        XCTAssertTrue(textContaining("Weight has crept up", in: app).exists)
        XCTAssertTrue(textContaining("vet warnings and findings come from the guideline rules", in: app).exists)
        XCTAssertTrue(item("assessment.guidance", in: app).exists)
    }

    @MainActor
    func testWithoutAModelTheResultStillShowsAndOffersSetup() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "assessmentResult", "-MiagoModel", "off"])
        XCTAssertTrue(text("AI is off", in: app).waitForExistence(timeout: 15))
        XCTAssertFalse(text("AI view and advice", in: app).exists)
        XCTAssertTrue(app.buttons["assessment.share"].exists)
        app.buttons["model.setUp"].tap()
        XCTAssertTrue(app.buttons["model.use.siri"].waitForExistence(timeout: 10))
        XCTAssertTrue(textContaining("Not available on this iPhone", in: app).exists)
    }

    @MainActor
    func testProviderFailureLeavesTheFindingsAndOffersRetry() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "assessmentResult", "-MiagoModel", "fail", "-MiagoModelProvider", "selected"])
        XCTAssertTrue(text("Couldn’t get the AI view", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(textContaining("You’re offline. My provider needs a connection", in: app).exists)
        XCTAssertTrue(app.buttons["model.retry"].exists)
        XCTAssertTrue(app.buttons["assessment.share"].exists)
    }

    @MainActor
    func testAProviderIsNotUsedBeforeTheOwnerAgrees() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "assessmentResult", "-MiagoModelProvider", "unconsented"])
        XCTAssertTrue(text("AI is off", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(textContaining("My provider needs your agreement", in: app).exists)
        XCTAssertFalse(text("AI view and advice", in: app).exists)
        app.buttons["model.setUp"].tap()
        XCTAssertTrue(text("Miago will send this to api.example.com", in: app).waitForExistence(timeout: 10))
        let agree = app.buttons["consent.agree"]
        scrollTo(agree, in: app)
        agree.tap()
        XCTAssertTrue(text("AI view and advice", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(text("AI-generated · My provider", in: app).exists)
    }

    @MainActor
    func testAddingAProviderValidatesTestsAndAsksForConsent() {
        let app = launch(["-MiagoOpen", "settingsModel"])
        let add = app.buttons["model.provider.add"]
        XCTAssertTrue(add.waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["model.use.siri"].isSelected)
        add.tap()
        let name = app.textFields["provider.name"]
        XCTAssertTrue(name.waitForExistence(timeout: 10))
        app.buttons["Save"].firstMatch.tap()
        XCTAssertTrue(text("Give this provider a name", in: app).waitForExistence(timeout: 5))
        XCTAssertTrue(text("Enter the provider’s address", in: app).exists)
        type("Home model", into: name, in: app)
        type("http://api.example.test/v1", into: app.textFields["provider.address"], in: app)
        XCTAssertTrue(text("The address must start with https://", in: app).waitForExistence(timeout: 5))
        let address = app.textFields["provider.address"]
        address.tap()
        address.typeText(String(repeating: XCUIKeyboardKey.delete.rawValue, count: 40))
        address.typeText("https://api.example.test/v1")
        type("test-model", into: app.textFields["provider.model"], in: app)
        type("test-key-value", into: app.secureTextFields["provider.key"], in: app)
        let test = app.buttons["provider.test"]
        scrollTo(test, in: app)
        test.tap()
        let passed = text("Connected", in: app)
        scrollTo(passed, in: app)
        XCTAssertTrue(passed.waitForExistence(timeout: 10))
        app.buttons["Save"].firstMatch.tap()
        XCTAssertTrue(text("Miago will send this to api.example.test", in: app).waitForExistence(timeout: 10))
        XCTAssertTrue(textContaining("Never: this model is set to text only", in: app).exists)
        let agree = app.buttons["consent.agree"]
        scrollTo(agree, in: app)
        agree.tap()
        let chosen = app.buttons["model.use.provider"]
        XCTAssertTrue(chosen.waitForExistence(timeout: 10))
        XCTAssertTrue(chosen.isSelected)
        XCTAssertFalse(app.buttons["model.use.siri"].isSelected)
        XCTAssertTrue(textContaining("api.example.test · test-model", in: app).exists)
    }

    @MainActor
    func testDecliningConsentKeepsSiriSelected() {
        let app = launch(["-MiagoOpen", "settingsModel", "-MiagoModelProvider", "unconsented"])
        let provider = app.buttons["model.use.provider"]
        XCTAssertTrue(provider.waitForExistence(timeout: 15))
        app.buttons["model.use.siri"].tap()
        XCTAssertTrue(app.buttons["model.use.siri"].isSelected)
        provider.tap()
        let notNow = app.buttons["consent.notNow"]
        XCTAssertTrue(notNow.waitForExistence(timeout: 10))
        scrollTo(notNow, in: app)
        notNow.tap()
        XCTAssertTrue(app.buttons["model.use.siri"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["model.use.siri"].isSelected)
        XCTAssertFalse(provider.isSelected)
    }

    @MainActor
    func testRemovingAProviderGoesBackToSiri() {
        let app = launch(["-MiagoOpen", "settingsModel", "-MiagoModelProvider", "selected"])
        let edit = app.buttons["model.provider.edit"]
        XCTAssertTrue(edit.waitForExistence(timeout: 15))
        XCTAssertTrue(app.buttons["model.use.provider"].isSelected)
        edit.tap()
        let remove = app.buttons["provider.remove"]
        XCTAssertTrue(app.textFields["provider.name"].waitForExistence(timeout: 10))
        scrollTo(remove, in: app)
        remove.tap()
        let confirm = app.buttons["Remove"]
        XCTAssertTrue(confirm.waitForExistence(timeout: 5))
        confirm.tap()
        XCTAssertTrue(app.buttons["model.use.siri"].waitForExistence(timeout: 10))
        XCTAssertTrue(app.buttons["model.use.siri"].isSelected)
        XCTAssertFalse(app.buttons["model.use.provider"].exists)
        XCTAssertFalse(app.buttons["model.provider.edit"].exists)
    }

    @MainActor
    func testAskMiagoAnswersWithRecordAndSource() {
        let app = launch(["-MiagoTab", "health"])
        let entry = app.buttons["health.askMiago"]
        scrollTo(entry, in: app)
        entry.tap()
        let field = app.textFields["ask.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["ask.send"].isEnabled)
        field.tap()
        field.typeText("Is it normal that Mochi sleeps more in winter?")
        app.buttons["ask.send"].tap()
        XCTAssertTrue(textContaining("Many adult cats sleep a little more", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(text("Is it normal that Mochi sleeps more in winter?", in: app).exists)
        XCTAssertTrue(text("AI-generated · Siri AI", in: app).exists)
        XCTAssertTrue(text("From Mochi’s record", in: app).exists)
        XCTAssertTrue(text("Sources", in: app).exists)
        XCTAssertFalse(item("ask.warning", in: app).exists)
    }

    @MainActor
    func testAWarningSignIsAnsweredByTheRulesNotTheModel() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "askMiago"])
        let field = app.textFields["ask.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText("Mochi keeps straining in the litter box but nothing comes out")
        app.buttons["ask.send"].tap()
        XCTAssertTrue(text("This can be an emergency", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(textContaining("If this is happening now, see a vet now", in: app).exists)
        XCTAssertTrue(textContaining("warning-sign rules, not from the AI model", in: app).exists)
        XCTAssertFalse(textContaining("AI-generated", in: app).exists)
        let open = app.buttons["ask.symptomCheck"]
        scrollTo(open, in: app)
        open.tap()
        XCTAssertTrue(app.navigationBars["Symptom check"].waitForExistence(timeout: 10) || text("Symptom check", in: app).waitForExistence(timeout: 5))
    }

    @MainActor
    func testWarningSignsAreAnsweredEvenWithoutAModel() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "askMiago", "-MiagoModel", "off"])
        let field = app.textFields["ask.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        XCTAssertTrue(text("AI is off", in: app).exists)
        field.tap()
        field.typeText("He can't pee")
        app.buttons["ask.send"].tap()
        XCTAssertTrue(text("This can be an emergency", in: app).waitForExistence(timeout: 15))
    }

    @MainActor
    func testMedicineAndDoseWordingIsLeftOutOfAnAnswer() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "askMiago", "-MiagoModel", "dose"])
        let field = app.textFields["ask.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText("How often should I brush her?")
        app.buttons["ask.send"].tap()
        XCTAssertTrue(textContaining("Brush her about once a week", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(text("Part of this answer was left out", in: app).exists)
        XCTAssertFalse(textContaining("ibuprofen", in: app).exists)
        XCTAssertFalse(textContaining("5 mg", in: app).exists)
    }

    @MainActor
    func testAskMiagoActsAtOnceAndCanUndo() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "askMiago"])
        let field = app.textFields["ask.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText("Log 4.4 kg for Mochi")
        app.buttons["ask.send"].tap()
        XCTAssertTrue(text("Logged weight for Mochi", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(textContaining("4.4 kg", in: app).exists)
        let undo = app.buttons["ask.undo"]
        scrollTo(undo, in: app)
        undo.tap()
        XCTAssertTrue(item("ask.undone", in: app).waitForExistence(timeout: 10))
        XCTAssertFalse(app.buttons["ask.undo"].exists)
    }

    @MainActor
    func testOpeningAnActivityShowsThePetItChanged() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "askMiago"])
        let field = app.textFields["ask.field"]
        XCTAssertTrue(field.waitForExistence(timeout: 15))
        field.tap()
        field.typeText("Log 12.3 kg for Biscuit")
        app.buttons["ask.send"].tap()
        XCTAssertTrue(text("Logged weight for Biscuit", in: app).waitForExistence(timeout: 15))
        let open = app.buttons["ask.open"]
        scrollTo(open, in: app)
        open.tap()
        XCTAssertTrue(item("weight.latest", in: app).waitForExistence(timeout: 10))
        XCTAssertTrue(textContaining("12.3 kg", in: app).waitForExistence(timeout: 10))
    }

    @MainActor
    func testSymptomResultShowsTheWarningAndAnAIViewBeneathIt() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "symptomCheck"])
        let sign = app.buttons["symptom.littleOrNoUrine"]
        XCTAssertTrue(sign.waitForExistence(timeout: 15))
        scrollTo(sign, in: app)
        sign.tap()
        let check = app.buttons["symptom.check"]
        XCTAssertTrue(check.waitForExistence(timeout: 5))
        check.tap()
        XCTAssertTrue(text("See a vet now", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(text("AI view and advice", in: app).waitForExistence(timeout: 15))
        XCTAssertTrue(text("AI-generated · Siri AI", in: app).exists)
        XCTAssertLessThan(text("See a vet now", in: app).frame.minY, text("AI view and advice", in: app).frame.minY)
    }

    @MainActor
    func testCaptionDraftFillsTheFieldForEditing() {
        let app = launch(["-MiagoOpen", "sheet:addMemory"])
        let draft = app.buttons["draft.caption"]
        XCTAssertTrue(draft.waitForExistence(timeout: 15))
        scrollTo(draft, in: app)
        draft.tap()
        XCTAssertTrue(textContaining("Drafted by Siri AI", in: app).waitForExistence(timeout: 15))
        let caption = item("memory.caption", in: app)
        XCTAssertEqual(caption.value as? String, "First afternoon in the new window seat. She watched the birds for an hour.")
        XCTAssertEqual(app.buttons["draft.caption"].label, "Draft again")
    }

    @MainActor
    func testDraftingIsHiddenWithoutAModel() {
        let app = launch(["-MiagoOpen", "sheet:addMemory", "-MiagoModel", "off"])
        XCTAssertTrue(item("memory.caption", in: app).waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["draft.caption"].exists)
    }

    @MainActor
    func testVetNoteDraftIsAddedOnlyWhenTheOwnerChooses() {
        let app = launch(["-MiagoTab", "health", "-MiagoOpen", "vetSummary"])
        let draft = app.buttons["vetSummary.draft"]
        XCTAssertTrue(draft.waitForExistence(timeout: 15))
        let reason = item("vetSummary.reason", in: app)
        let before = reason.value as? String
        draft.tap()
        XCTAssertTrue(textContaining("Straining in the litter box", in: app).waitForExistence(timeout: 15))
        XCTAssertEqual(reason.value as? String, before)
        app.buttons["vetSummary.draft.use"].tap()
        XCTAssertTrue(app.buttons["vetSummary.draft"].waitForExistence(timeout: 10))
        XCTAssertTrue((reason.value as? String)?.contains("Straining in the litter box") == true)
    }

    @MainActor
    func testBreedSecondOpinionIsOnlyFetchedWhenAsked() {
        let app = launch(["-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "result", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match"])
        let ask = app.buttons["breed.secondOpinion.ask"]
        XCTAssertTrue(ask.waitForExistence(timeout: 20))
        XCTAssertFalse(text("Second opinion", in: app).exists)
        scrollTo(ask, in: app)
        ask.tap()
        let title = text("Second opinion", in: app)
        XCTAssertTrue(title.waitForExistence(timeout: 15))
        XCTAssertTrue(textContaining("can’t rule out a mix", in: app).exists || textContaining("can't rule out a mix", in: app).exists)
        XCTAssertTrue(textContaining("You decide the breed", in: app).exists)
    }

    @MainActor
    func testSetupOffersAProviderOnceWhenThereIsNoModel() {
        let app = launch(["-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "modelSetup", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match", "-MiagoModel", "off"])
        XCTAssertTrue(text("Siri AI isn’t available on this iPhone", in: app).waitForExistence(timeout: 25))
        XCTAssertTrue(app.buttons["onboarding.addProvider"].exists)
        let skip = app.buttons["onboarding.modelNotNow"]
        scrollTo(skip, in: app)
        skip.tap()
        XCTAssertTrue(app.buttons["Today"].waitForExistence(timeout: 15))
        XCTAssertFalse(app.buttons["onboarding.modelNotNow"].exists)
    }
}
