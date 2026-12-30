import XCTest

final class OnboardingUITests: XCTestCase {
    private let timeout: TimeInterval = 15

    override func setUp() {
        super.setUp()
        continueAfterFailure = false
    }

    @MainActor
    private func launch(_ extra: [String] = []) -> XCUIApplication {
        let app = XCUIApplication()
        app.launchArguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"] + extra
        app.launch()
        return app
    }

    @MainActor
    private func tab(_ name: String, in app: XCUIApplication) -> XCUIElement {
        let inBar = app.tabBars.buttons[name]
        return inBar.exists ? inBar : app.buttons[name].firstMatch
    }

    @MainActor
    private func tap(_ identifier: String, in app: XCUIApplication, file: StaticString = #filePath, line: UInt = #line) {
        let element = app.descendants(matching: .any).matching(identifier: identifier).firstMatch
        XCTAssertTrue(element.waitForExistence(timeout: timeout), "Missing \(identifier)", file: file, line: line)
        element.tap()
    }

    @MainActor
    private func exists(_ identifier: String, in app: XCUIApplication) -> Bool {
        app.descendants(matching: .any).matching(identifier: identifier).firstMatch.waitForExistence(timeout: timeout)
    }

    @MainActor
    private func labelled(containing text: String, in app: XCUIApplication) -> Bool {
        let predicate = NSPredicate(format: "label CONTAINS %@", text)
        return app.descendants(matching: .any).matching(predicate).firstMatch.exists
    }

    @MainActor
    private func typeName(_ name: String, in app: XCUIApplication) {
        let field = app.textFields["onboarding.name"]
        XCTAssertTrue(field.waitForExistence(timeout: timeout))
        field.tap()
        field.typeText(name + "\n")
    }

    @MainActor
    private func supplyPhoto(in app: XCUIApplication) {
        tap("onboarding.addPet", in: app)
        tap("onboarding.chooseLibrary", in: app)
    }

    @MainActor
    func testFirstRunAddPetBySkippingPhoto() {
        let app = launch()
        tap("onboarding.addPet", in: app)
        tap("onboarding.skipPhoto", in: app)
        tap("onboarding.species.dog", in: app)
        typeName("Biscuit", in: app)
        tap("onboarding.continue", in: app)
        XCTAssertTrue(exists("onboarding.turnOnReminders", in: app))
        tap("onboarding.notNow", in: app)
        XCTAssertTrue(tab("Today", in: app).waitForExistence(timeout: timeout))
        XCTAssertFalse(app.buttons["onboarding.addPet"].exists)
        XCTAssertFalse(app.buttons["onboarding.notNow"].exists)
    }

    @MainActor
    func testDetailsRequireSpeciesAndName() {
        let app = launch()
        tap("onboarding.addPet", in: app)
        tap("onboarding.skipPhoto", in: app)
        tap("onboarding.continue", in: app)
        XCTAssertTrue(app.staticTexts["Choose cat or dog to continue."].waitForExistence(timeout: timeout))
        tap("onboarding.species.cat", in: app)
        tap("onboarding.continue", in: app)
        XCTAssertTrue(app.staticTexts["Enter your pet’s name."].waitForExistence(timeout: timeout))
        XCTAssertFalse(app.buttons["onboarding.notNow"].exists)
    }

    @MainActor
    func testClosingWithEnteredDetailsAsksBeforeDiscarding() {
        let app = launch()
        tap("onboarding.addPet", in: app)
        tap("onboarding.skipPhoto", in: app)
        typeName("Biscuit", in: app)
        app.tapBack()
        tap("onboarding.close", in: app)
        let discard = app.buttons["Discard"].firstMatch
        XCTAssertTrue(discard.waitForExistence(timeout: timeout))
        discard.tap()
        XCTAssertTrue(app.buttons["onboarding.addPet"].waitForExistence(timeout: timeout))
        XCTAssertFalse(app.buttons["onboarding.close"].exists)
    }

    @MainActor
    func testPreparingPathEndsOnPreparingChecklist() {
        let app = launch()
        tap("onboarding.preparing", in: app)
        tap("onboarding.preparing.start", in: app)
        XCTAssertTrue(app.staticTexts["Choose cat or dog to continue."].waitForExistence(timeout: timeout))
        tap("onboarding.preparing.dog", in: app)
        tap("onboarding.preparing.start", in: app)
        XCTAssertTrue(app.navigationBars["Preparing for a pet"].waitForExistence(timeout: timeout))
        XCTAssertTrue(app.descendants(matching: .any)["preparing.progress"].firstMatch.waitForExistence(timeout: timeout))
        XCTAssertFalse(app.buttons["onboarding.preparing.start"].exists)
        app.tapBack()
        let journey = tab("Journey", in: app)
        XCTAssertTrue(journey.waitForExistence(timeout: timeout))
        XCTAssertTrue(journey.isSelected)
    }

    @MainActor
    func testMatchResultLeadsToSavedPet() {
        let app = launch(["-MiagoBreedOutcome", "match", "-MiagoOnboardingPhoto", "SampleCorgi"])
        supplyPhoto(in: app)
        let use = app.buttons["onboarding.useBreed"]
        XCTAssertTrue(use.waitForExistence(timeout: timeout))
        XCTAssertTrue(use.label.hasPrefix("Use "))
        let title = app.staticTexts["onboarding.resultTitle"]
        XCTAssertTrue(title.label.hasPrefix("Looks most like a"))
        XCTAssertTrue(labelled(containing: "Strong match", in: app))
        XCTAssertTrue(exists("onboarding.mixOrNotSure", in: app))
        XCTAssertTrue(exists("onboarding.suggestionLimits", in: app))
        use.tap()
        XCTAssertTrue(app.textFields["onboarding.name"].waitForExistence(timeout: timeout))
        XCTAssertFalse(app.buttons["onboarding.species.dog"].exists)
        typeName("Biscuit", in: app)
        tap("onboarding.continue", in: app)
        tap("onboarding.notNow", in: app)
        XCTAssertTrue(tab("Today", in: app).waitForExistence(timeout: timeout))
    }

    @MainActor
    func testMixedResultRenders() {
        let app = launch(["-MiagoBreedOutcome", "mixed", "-MiagoOnboardingPhoto", "SampleCorgi"])
        supplyPhoto(in: app)
        XCTAssertTrue(exists("onboarding.saveMixed", in: app))
        XCTAssertEqual(app.staticTexts["onboarding.resultTitle"].label, "Probably a mixed breed")
        XCTAssertTrue(labelled(containing: "Possible", in: app))
        XCTAssertFalse(app.buttons["onboarding.useBreed"].exists)
        tap("onboarding.saveMixed", in: app)
        XCTAssertTrue(app.textFields["onboarding.name"].waitForExistence(timeout: timeout))
    }

    @MainActor
    func testUnclearResultLeavesBreedBlank() {
        let app = launch(["-MiagoBreedOutcome", "unclear", "-MiagoOnboardingPhoto", "SampleCorgi"])
        supplyPhoto(in: app)
        XCTAssertTrue(exists("onboarding.anotherPhoto", in: app))
        XCTAssertEqual(app.staticTexts["onboarding.resultTitle"].label, "We couldn’t get a clear look")
        XCTAssertTrue(app.staticTexts["Rather than guess, Miago is leaving the breed blank."].exists)
        XCTAssertFalse(app.buttons["onboarding.useBreed"].exists)
        XCTAssertFalse(app.buttons["onboarding.saveMixed"].exists)
        tap("onboarding.chooseBreed", in: app)
        XCTAssertTrue(exists("breedPicker.notSure", in: app))
        XCTAssertTrue(exists("breedPicker.mixed", in: app))
    }

    @MainActor
    func testFailedResultOffersRetryAndManualChoice() {
        let app = launch(["-MiagoBreedOutcome", "failed", "-MiagoOnboardingPhoto", "SampleCorgi"])
        supplyPhoto(in: app)
        XCTAssertTrue(exists("onboarding.retryAnalysis", in: app))
        XCTAssertEqual(app.staticTexts["onboarding.resultTitle"].label, "We couldn’t analyse this photo")
        tap("onboarding.retryAnalysis", in: app)
        XCTAssertTrue(exists("onboarding.retryAnalysis", in: app))
        XCTAssertTrue(exists("onboarding.chooseBreed", in: app))
    }

    @MainActor
    func testChooseFromLibraryUsesSystemPickerWithoutPermissionPrompt() throws {
        let app = launch(["-MiagoBreedOutcome", "mixed"])
        tap("onboarding.addPet", in: app)
        tap("onboarding.chooseLibrary", in: app)
        let photo = app.images.matching(identifier: "PXGGridLayout-Info").firstMatch
        guard photo.waitForExistence(timeout: timeout) else {
            throw XCTSkip("The simulator photo library is empty or the system picker changed; add media with simctl addmedia.")
        }
        photo.coordinate(withNormalizedOffset: CGVector(dx: 0.5, dy: 0.5)).tap()
        XCTAssertTrue(exists("onboarding.saveMixed", in: app))
    }

    @MainActor
    func testBreedPickerMixedChoiceReachesDetails() {
        let app = launch(["-MiagoBreedOutcome", "match", "-MiagoOnboardingPhoto", "SampleCorgi"])
        supplyPhoto(in: app)
        tap("onboarding.mixOrNotSure", in: app)
        tap("breedPicker.mixed", in: app)
        app.buttons["Done"].firstMatch.tap()
        XCTAssertTrue(app.textFields["onboarding.name"].waitForExistence(timeout: timeout))
        let breed = app.buttons["onboarding.breed"]
        XCTAssertTrue(breed.waitForExistence(timeout: timeout))
        XCTAssertTrue(breed.label.contains("Mixed breed"))
    }

    @MainActor
    func testIdentifyBreedForExistingPetDismissesOnConfirm() {
        let app = launch([
            "-MiagoSeed", "cat", "-MiagoOpen", "sheet:identifyBreed",
            "-MiagoBreedOutcome", "match", "-MiagoOnboardingPhoto", "SampleCorgi"
        ])
        tap("onboarding.chooseLibrary", in: app)
        XCTAssertTrue(exists("onboarding.useBreed", in: app))
        XCTAssertTrue(exists("identifyBreed.usePhoto", in: app))
        tap("onboarding.useBreed", in: app)
        XCTAssertTrue(tab("Today", in: app).waitForExistence(timeout: timeout))
        XCTAssertFalse(app.buttons["onboarding.useBreed"].exists)
    }
}
