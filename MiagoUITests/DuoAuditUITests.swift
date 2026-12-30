import XCTest

final class DuoAuditUITests: XCTestCase {
    private struct Screen {
        let name: String
        let arguments: [String]
        var seed: String? = "audit"
        var taps: [String] = []
    }

    private static let screens: [Screen] = [
        Screen(name: "welcome", arguments: [], seed: nil),
        Screen(name: "today-mochi", arguments: ["-MiagoPet", "Mochi"]),
        Screen(name: "today-biscuit", arguments: ["-MiagoPet", "Biscuit"]),
        Screen(name: "today-sunny", arguments: ["-MiagoPet", "Sunny"]),
        Screen(name: "today-luna", arguments: ["-MiagoPet", "Luna"]),
        Screen(name: "health", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health"]),
        Screen(name: "health-weight", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "weight"]),
        Screen(name: "health-bodycondition", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "bodyCondition"]),
        Screen(name: "health-symptomcheck", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "symptomCheck"]),
        Screen(name: "health-symptomresult", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "symptomResult"]),
        Screen(name: "health-assessmentresult", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "assessmentResult"]),
        Screen(name: "health-records", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "records"]),
        Screen(name: "health-vetsummary", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "vetSummary"]),
        Screen(name: "health-log", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "healthLog"]),
        Screen(name: "care-medical", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "care"]),
        Screen(name: "care-snacks", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "care", "-MiagoCareSegment", "snacks"]),
        Screen(name: "care-routine", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "care", "-MiagoCareSegment", "routine"]),
        Screen(name: "care-treatment", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "care", "-MiagoOpen", "treatmentDetail"]),
        Screen(name: "care-vaccineplan", arguments: ["-MiagoPet", "Biscuit", "-MiagoTab", "care", "-MiagoOpen", "vaccinePlan"]),
        Screen(name: "care-foods", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "care", "-MiagoOpen", "foodsToAvoid"]),
        Screen(name: "journey-mochi", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "journey"]),
        Screen(name: "journey-sunny", arguments: ["-MiagoPet", "Sunny", "-MiagoTab", "journey"]),
        Screen(name: "journey-stage-juvenile", arguments: ["-MiagoPet", "Biscuit", "-MiagoTab", "journey", "-MiagoOpen", "stage:juvenile"]),
        Screen(name: "journey-stage-adult", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "journey", "-MiagoOpen", "stage:adult"]),
        Screen(name: "journey-stage-senior", arguments: ["-MiagoPet", "Sunny", "-MiagoTab", "journey", "-MiagoOpen", "stage:senior"]),
        Screen(name: "journey-preparing", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "journey", "-MiagoOpen", "preparing"]),
        Screen(name: "journey-welcomehome", arguments: ["-MiagoPet", "Biscuit", "-MiagoTab", "journey", "-MiagoOpen", "welcomeHome"]),
        Screen(name: "journey-memories", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "journey", "-MiagoOpen", "memories"]),
        Screen(name: "journey-seniorcheckin", arguments: ["-MiagoPet", "Sunny", "-MiagoTab", "journey", "-MiagoOpen", "seniorCheckIn"]),
        Screen(name: "journey-comfortcare", arguments: ["-MiagoPet", "Sunny", "-MiagoTab", "journey", "-MiagoOpen", "comfortCare"]),
        Screen(name: "journey-goodbye", arguments: ["-MiagoPet", "Sunny", "-MiagoTab", "journey", "-MiagoOpen", "sayingGoodbye"]),
        Screen(name: "journey-remembrance", arguments: ["-MiagoPet", "Luna", "-MiagoTab", "journey", "-MiagoOpen", "remembrance"]),
        Screen(name: "journey-qol", arguments: ["-MiagoPet", "Sunny", "-MiagoTab", "journey", "-MiagoOpen", "qualityOfLifeTools"]),
        Screen(name: "journey-petloss", arguments: ["-MiagoPet", "Sunny", "-MiagoTab", "journey", "-MiagoOpen", "petLossSupport"]),
        Screen(name: "journey-inmemory", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "journey", "-MiagoOpen", "inMemory"]),
        Screen(name: "profile", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "petProfile"]),
        Screen(name: "settings", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "settings"]),
        Screen(name: "settings-ai", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "settingsAI"]),
        Screen(name: "settings-references", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "settingsReferences"]),
        Screen(name: "settings-notifications", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "settingsNotifications"]),
        Screen(name: "settings-data", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "settingsData"]),
        Screen(name: "settings-disclaimer", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "healthDisclaimer"]),
        Screen(name: "settings-licences", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "licences"]),
        Screen(name: "sheet-petswitcher", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:petSwitcher"]),
        Screen(name: "sheet-quicklog", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:quickLog"]),
        Screen(name: "sheet-logweight", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:logWeight"]),
        Screen(name: "sheet-logdose", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:logDose"]),
        Screen(name: "sheet-addtreatment", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addTreatment"]),
        Screen(name: "sheet-addsnack", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addSnack"]),
        Screen(name: "sheet-reminderdetail", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:reminderDetail"]),
        Screen(name: "sheet-editroutine", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:editRoutine"]),
        Screen(name: "sheet-logactivity", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:logActivity"]),
        Screen(name: "sheet-lognote", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:logNote"]),
        Screen(name: "sheet-addmemory", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addMemory"]),
        Screen(name: "sheet-dayentry", arguments: ["-MiagoPet", "Sunny", "-MiagoOpen", "sheet:dayEntry"]),
        Screen(name: "sheet-adddocument", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addDocument"]),
        Screen(name: "sheet-language", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:language"]),
        Screen(name: "onboarding-addphoto", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet"]),
        Screen(name: "onboarding-result-match", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "result", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match"]),
        Screen(name: "onboarding-result-mixed", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "result", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "mixed"]),
        Screen(name: "onboarding-result-unclear", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "result", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "unclear"]),
        Screen(name: "onboarding-details", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "details", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match"]),
        Screen(name: "onboarding-notifications", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "notifications", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match", "-MiagoOnboardingNotifications", "ask"]),
        Screen(name: "onboarding-details-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "result", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match"], taps: ["Use Pembroke Welsh Corgi"]),
        Screen(name: "onboarding-skip-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet"], taps: ["Skip and choose"]),
        Screen(name: "onboarding-limits-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "result", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match"], taps: ["How suggestions work"]),
        Screen(name: "settings-ai-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "settings"], taps: ["AI and privacy"]),
        Screen(name: "health-records-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health"], taps: ["Vaccines and treatments", "FPV"]),
        Screen(name: "onboarding-preparing", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPetPreparing"]),
        Screen(name: "settings-model", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "settingsModel", "-MiagoModelProvider", "listed"]),
        Screen(name: "sheet-addprovider", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addProvider"]),
        Screen(name: "sheet-editprovider", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:editProvider", "-MiagoModelProvider", "selected"]),
        Screen(name: "sheet-providerconsent", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:providerConsent", "-MiagoModelProvider", "unconsented"]),
        Screen(name: "ask-start", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "askMiago"]),
        Screen(name: "ask-answer-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "askMiago"], taps: ["What should Mochi weigh?"]),
        Screen(name: "ask-off", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "askMiago", "-MiagoModel", "off"]),
        Screen(name: "health-assessmentresult-off", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "assessmentResult", "-MiagoModel", "off"]),
        Screen(name: "health-assessmentresult-failed", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "assessmentResult", "-MiagoModel", "fail", "-MiagoModelProvider", "selected"]),
        Screen(name: "health-vetsummary-draft-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "health", "-MiagoOpen", "vetSummary"], taps: ["Draft a note"]),
        Screen(name: "sheet-addmemory-draft-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addMemory"], taps: ["Draft a caption"]),
        Screen(name: "onboarding-secondopinion-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "result", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match"], taps: ["Ask for a second opinion"]),
        Screen(name: "onboarding-modelsetup", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addPet", "-MiagoOnboardingStep", "modelSetup", "-MiagoOnboardingPhoto", "SampleCorgi", "-MiagoBreedOutcome", "match", "-MiagoModel", "off"]),
        Screen(name: "ask-tab", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "ask"]),
        Screen(name: "ask-tab-off", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "ask", "-MiagoModel", "off"]),
        Screen(name: "ask-action-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "ask"], taps: ["@ask:Log 4.4 kg"]),
        Screen(name: "dock-menu-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "today"], taps: ["#dock.menu"]),
        Screen(name: "settings-model-off", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "settingsModel", "-MiagoModel", "off"]),
        Screen(name: "welcome-ai-off", arguments: ["-MiagoModel", "off"], seed: nil),
        Screen(name: "today-figure", arguments: ["-MiagoPet", "Mochi", "-MiagoTab", "today", "-MiagoFigure", "-MiagoDayPhase", "day"]),
        Screen(name: "figure-room", arguments: ["-MiagoPet", "Mochi", "-MiagoFigure", "-MiagoOpen", "petFigure", "-MiagoDayPhase", "evening"]),
        Screen(name: "figure-invite", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "petFigure"]),
        Screen(name: "sheet-makefigure", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:makeFigure"]),
        Screen(name: "sheet-makefigure-ready-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:makeFigure"], taps: ["Use this photo"]),
        Screen(name: "sheet-addmemory-nomic-nav", arguments: ["-MiagoPet", "Mochi", "-MiagoOpen", "sheet:addMemory", "-MiagoDictation", "microphoneDenied"], taps: ["Speak instead of typing"])
    ]

    private struct Geometry {
        var width: CGFloat = 0
        var height: CGFloat = 0
        var leading: CGFloat = 0
        var trailing: CGFloat = 0
        var top: CGFloat = 0
        var bottom: CGFloat = 0
        var fold: CGRect?

        init(_ label: String) {
            func number(_ prefix: String, in text: String) -> CGFloat? {
                guard let range = text.range(of: prefix) else { return nil }
                let digits = text[range.upperBound...].prefix { $0.isNumber || $0 == "-" }
                return Double(digits).map { CGFloat($0) }
            }
            if let sizeRange = label.range(of: "size ") {
                let rest = label[sizeRange.upperBound...]
                let parts = rest.prefix { $0 != " " }.split(separator: "x")
                if parts.count == 2 {
                    width = CGFloat(Double(parts[0]) ?? 0)
                    height = CGFloat(Double(parts[1]) ?? 0)
                }
            }
            if let safeRange = label.range(of: "safe ") {
                let rest = String(label[safeRange.upperBound...])
                top = number("t", in: rest) ?? 0
                leading = number(" l", in: rest) ?? 0
                bottom = number(" b", in: rest) ?? 0
                trailing = number(" r", in: rest) ?? 0
            }
            if let foldRange = label.range(of: "fold x") {
                let rest = "x" + String(label[foldRange.upperBound...])
                if let x = number("x", in: rest), let y = number(" y", in: rest), let w = number(" w", in: rest), let h = number(" h", in: rest) {
                    fold = CGRect(x: x, y: y, width: w, height: h)
                }
            }
        }
    }

    @MainActor
    func testAuditEveryScreenInEveryOrientation() throws {
        guard let outputName = ProcessInfo.processInfo.environment["MIAGO_AUDIT"] else {
            throw XCTSkip("Run on demand with MIAGO_AUDIT set to a label for this fold state")
        }
        let only = ProcessInfo.processInfo.environment["MIAGO_AUDIT_ONLY"].flatMap { $0.isEmpty ? nil : Set($0.split(separator: ",").map(String.init)) }
        let language = ProcessInfo.processInfo.environment["MIAGO_AUDIT_LANGUAGE"] ?? "en"
        var report = "audit \(outputName) language \(language)\n"
        for screen in Self.screens where only == nil || only?.contains(screen.name) == true {
            let app = XCUIApplication()
            var arguments = ["-MiagoInMemory", "-MiagoGeometryProbeHidden", "-AppleLanguages", "(\(language))", "-AppleLocale", language == "en" ? "en_US" : "zh_CN"]
            if let category = ProcessInfo.processInfo.environment["MIAGO_AUDIT_TEXT_SIZE"], !category.isEmpty {
                arguments += ["-UIPreferredContentSizeCategoryName", category]
            }
            if let seed = screen.seed {
                arguments += ["-MiagoSeed", seed]
            }
            app.launchArguments = arguments + screen.arguments
            app.launchEnvironment["MIAGO_PET_ANALYSIS"] = FigureFixtures.analysis
            app.launch()
            guard app.wait(for: .runningForeground, timeout: 25) else {
                report += "\(screen.name) | launch failed\n"
                continue
            }
            Thread.sleep(forTimeInterval: 2.0)
            for label in screen.taps {
                if label.hasPrefix("@ask:") {
                    let field = app.textFields["ask.field"]
                    if field.waitForExistence(timeout: 10) {
                        field.tap()
                        field.typeText(String(label.dropFirst(5)))
                        app.buttons["ask.send"].tap()
                        if !app.descendants(matching: .any)["ask.undo"].waitForExistence(timeout: 20) {
                            report += "\(screen.name) | no Undo after \(label)\n"
                        }
                        Thread.sleep(forTimeInterval: 1.5)
                    } else {
                        report += "\(screen.name) | missing ask field\n"
                    }
                    continue
                }
                let button = label.hasPrefix("#")
                    ? app.buttons[String(label.dropFirst())].firstMatch
                    : app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
                if button.waitForExistence(timeout: 5) {
                    button.tap()
                    Thread.sleep(forTimeInterval: 1.5)
                } else {
                    report += "\(screen.name) | missing button \(label)\n"
                }
            }
            let screens = XCUIScreen.screens
            let screenIndex = ProcessInfo.processInfo.environment["MIAGO_AUDIT_SCREEN"].flatMap { Int($0) } ?? 0
            let attachment = XCTAttachment(screenshot: screens[min(screenIndex, screens.count - 1)].screenshot())
            attachment.name = "audit-\(outputName)-\(screen.name)"
            attachment.lifetime = .keepAlways
            add(attachment)
            report += "\(screen.name) | screens \(XCUIScreen.screens.count) | " + inspect(app) + "\n"
            app.terminate()
        }
        let attachment = XCTAttachment(string: report)
        attachment.name = "audit-report-\(outputName)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    func testDumpHierarchy() throws {
        guard let name = ProcessInfo.processInfo.environment["MIAGO_DUMP"] else {
            throw XCTSkip("Run on demand with MIAGO_DUMP set to a screen name")
        }
        guard let screen = Self.screens.first(where: { $0.name == name }) else {
            throw XCTSkip("Unknown screen")
        }
        let app = XCUIApplication()
        var arguments = ["-MiagoInMemory", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
        if let seed = screen.seed {
            arguments += ["-MiagoSeed", seed]
        }
        app.launchArguments = arguments + screen.arguments
        app.launchEnvironment["MIAGO_PET_ANALYSIS"] = FigureFixtures.analysis
        app.launch()
        XCTAssertTrue(app.wait(for: .runningForeground, timeout: 25))
        Thread.sleep(forTimeInterval: 2.0)
        let taps = ProcessInfo.processInfo.environment["MIAGO_DUMP_TAPS"].flatMap { $0.isEmpty ? nil : $0.split(separator: "|").map(String.init) } ?? screen.taps
        for label in taps {
            if label == "@wheel" {
                let wheel = app.pickerWheels.element(boundBy: 0)
                if wheel.waitForExistence(timeout: 5) {
                    let digits = (wheel.value as? String ?? "").prefix { $0.isNumber }
                    let hour = Int(digits) ?? 0
                    wheel.adjust(toPickerWheelValue: String(hour > 1 ? hour - 1 : hour + 1))
                }
                Thread.sleep(forTimeInterval: 1.0)
                continue
            }
            if label.hasPrefix("@dismissThenSave") {
                let pause = Double(label.split(separator: ":").last ?? "0") ?? 0
                app.buttons["PopoverDismissRegion"].tap()
                _ = app.pickerWheels.element(boundBy: 0).waitForNonExistence(timeout: 5)
                if pause > 0 { Thread.sleep(forTimeInterval: pause) }
                app.buttons["Save"].tap()
                Thread.sleep(forTimeInterval: 3.0)
                continue
            }
            if label == "@time" {
                app.datePickers["routine.time"].tap()
                Thread.sleep(forTimeInterval: 1.0)
                continue
            }
            if label.hasPrefix("@drag:") {
                let x = Double(label.dropFirst(6)) ?? 0.3
                let start = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.6))
                let end = app.windows.firstMatch.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.3))
                start.press(forDuration: 0.05, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.3)
                Thread.sleep(forTimeInterval: 1.0)
                continue
            }
            if label == "@scrollViewSwipe" {
                app.scrollViews.firstMatch.swipeUp(velocity: .slow)
                Thread.sleep(forTimeInterval: 1.0)
                continue
            }
            if label == "@windowSwipe" {
                app.windows.firstMatch.swipeUp(velocity: .slow)
                Thread.sleep(forTimeInterval: 1.0)
                continue
            }
            if label.hasPrefix("@lift:") {
                let target = app.descendants(matching: .any).matching(identifier: String(label.dropFirst(6))).firstMatch
                app.liftClearOfBottomBar(target)
                target.waitUntilSettled()
                continue
            }
            if label == "@swipeUp" {
                app.swipeUp(velocity: .slow)
                Thread.sleep(forTimeInterval: 1.0)
                continue
            }
            let byIdentifier = app.descendants(matching: .any).matching(identifier: label).firstMatch
            let byLabel = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
            if byIdentifier.exists {
                byIdentifier.tap()
            } else if byLabel.waitForExistence(timeout: 5) {
                byLabel.tap()
            }
            Thread.sleep(forTimeInterval: 1.5)
        }
        let attachment = XCTAttachment(string: app.debugDescription)
        attachment.name = "audit-report-dump"
        attachment.lifetime = .keepAlways
        add(attachment)
        for (index, display) in XCUIScreen.screens.enumerated() {
            let shot = XCTAttachment(screenshot: display.screenshot())
            shot.name = "audit-dump-\(name)-s\(index)"
            shot.lifetime = .keepAlways
            add(shot)
        }
    }

    @MainActor
    func testLivePostureChanges() throws {
        guard let outputName = ProcessInfo.processInfo.environment["MIAGO_LIVE"] else {
            throw XCTSkip("Run on demand with MIAGO_LIVE set while the posture is changed from the host")
        }
        let wanted = ProcessInfo.processInfo.environment["MIAGO_AUDIT_ONLY"].flatMap { $0.isEmpty ? nil : $0.split(separator: ",").map(String.init) } ?? ["care-medical"]
        let transitions = ProcessInfo.processInfo.environment["MIAGO_LIVE_STEPS"].flatMap { Int($0) } ?? 4
        var report = "live \(outputName)\n"
        for name in wanted {
            guard let screen = Self.screens.first(where: { $0.name == name }) else { continue }
            let app = XCUIApplication()
            var arguments = ["-MiagoInMemory", "-MiagoGeometryProbeHidden", "-AppleLanguages", "(en)", "-AppleLocale", "en_US"]
            if let seed = screen.seed {
                arguments += ["-MiagoSeed", seed]
            }
            app.launchArguments = arguments + screen.arguments
            app.launchEnvironment["MIAGO_PET_ANALYSIS"] = FigureFixtures.analysis
            app.launch()
            guard app.wait(for: .runningForeground, timeout: 25) else { continue }
            Thread.sleep(forTimeInterval: 2.0)
            for label in screen.taps {
                let button = app.buttons.matching(NSPredicate(format: "label BEGINSWITH %@", label)).firstMatch
                if button.waitForExistence(timeout: 5) {
                    button.tap()
                    Thread.sleep(forTimeInterval: 1.5)
                }
            }
            let nameField = app.textFields["onboarding.name"]
            if nameField.exists {
                nameField.tap()
                nameField.typeText("Pepper")
            }
            var last = windowSignature(app)
            capture(app, name: "live-\(outputName)-\(screen.name)-0", into: &report, note: last)
            for step in 1...transitions {
                let deadline = Date().addingTimeInterval(150)
                var current = last
                while Date() < deadline {
                    Thread.sleep(forTimeInterval: 1.0)
                    current = windowSignature(app)
                    if current != last { break }
                }
                if current == last {
                    report += "\(screen.name) | step \(step) | no change\n"
                    break
                }
                Thread.sleep(forTimeInterval: 2.5)
                last = windowSignature(app)
                capture(app, name: "live-\(outputName)-\(screen.name)-\(step)", into: &report, note: last)
            }
            app.terminate()
        }
        let attachment = XCTAttachment(string: report)
        attachment.name = "audit-report-\(outputName)"
        attachment.lifetime = .keepAlways
        add(attachment)
    }

    @MainActor
    private func windowSignature(_ app: XCUIApplication) -> String {
        let frame = app.windows.firstMatch.frame
        let activeScreen = XCUIScreen.screens.count
        return "\(Int(frame.width))x\(Int(frame.height))/\(activeScreen)/\(XCUIDevice.shared.orientation.rawValue)"
    }

    @MainActor
    private func capture(_ app: XCUIApplication, name: String, into report: inout String, note: String) {
        let attachment = XCTAttachment(screenshot: app.surface.screenshot())
        attachment.name = "audit-\(name)"
        attachment.lifetime = .keepAlways
        add(attachment)
        let field = app.textFields["onboarding.name"]
        let value = field.exists ? " name=\(field.value as? String ?? "")" : ""
        report += "\(name) | \(note)\(value) | " + inspect(app) + "\n"
    }

    @MainActor
    private func inspect(_ app: XCUIApplication) -> String {
        guard let snapshot = try? app.snapshot() else { return "no snapshot" }
        var probeLabel = ""
        var elements: [(type: XCUIElement.ElementType, frame: CGRect, label: String, identifier: String, inBar: Bool)] = []
        func walk(_ node: XCUIElementSnapshot, inBar: Bool) {
            let barTypes: Set<XCUIElement.ElementType> = [.navigationBar, .tabBar, .toolbar, .statusBar, .keyboard]
            let nowInBar = inBar || barTypes.contains(node.elementType)
            if node.identifier == "debug.geometry" {
                probeLabel = node.label
            } else if [.button, .staticText, .textField, .switch, .image, .segmentedControl, .slider, .textView].contains(node.elementType), node.frame.width > 1, node.frame.height > 1 {
                elements.append((node.elementType, node.frame, node.label, node.identifier, nowInBar))
            }
            for child in node.children {
                walk(child, inBar: nowInBar)
            }
        }
        walk(snapshot, inBar: false)
        let window = app.windows.firstMatch.frame
        let geometry = Geometry(probeLabel)
        var problems: [String] = []
        let tabNames: Set<String> = ["Today", "Health", "Care", "Journey", "今天", "健康", "照护", "旅程"]
        let contentMinX = geometry.leading
        let contentMaxX = window.width - geometry.trailing
        for element in elements where !element.inBar {
            if tabNames.contains(element.label) && element.type == .button { continue }
            let frame = element.frame
            let visibleVertically = frame.maxY > 0 && frame.minY < window.height
            guard visibleVertically else { continue }
            let name = element.identifier.isEmpty ? String(element.label.prefix(28)) : element.identifier
            if frame.minX < -1 || frame.maxX > window.width + 1 {
                problems.append("offscreen[\(name) x\(Int(frame.minX))-\(Int(frame.maxX))]")
            } else if element.type != .image, geometry.trailing > 20, frame.maxX > contentMaxX + 1, frame.minX < window.width {
                problems.append("understrip[\(name) maxX\(Int(frame.maxX))>\(Int(contentMaxX))]")
            } else if element.type != .image, geometry.leading > 20, frame.minX < contentMinX - 1 {
                problems.append("understrip[\(name) minX\(Int(frame.minX))<\(Int(contentMinX))]")
            }
            if let fold = geometry.fold, fold.height > fold.width, element.type != .image {
                let band = CGRect(x: geometry.leading + fold.midX - 12, y: 0, width: 24, height: window.height)
                if frame.minX < band.minX, frame.maxX > band.maxX {
                    problems.append("acrossfold[\(name) x\(Int(frame.minX))-\(Int(frame.maxX))]")
                }
            }
            if [.button, .switch, .textField].contains(element.type), frame.width < 28 || frame.height < 28 {
                problems.append("small[\(name) \(Int(frame.width))x\(Int(frame.height))]")
            }
        }
        let summary = "window \(Int(window.width))x\(Int(window.height)) probe{\(probeLabel)} elements \(elements.count)"
        let unique = Array(Set(problems)).sorted().prefix(14)
        return summary + " | " + (unique.isEmpty ? "ok" : unique.joined(separator: " "))
    }
}
