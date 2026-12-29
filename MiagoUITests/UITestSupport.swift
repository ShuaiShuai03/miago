import XCTest

enum FigureFixtures {
    static let folder = URL(fileURLWithPath: #filePath)
        .deletingLastPathComponent().deletingLastPathComponent()
        .appendingPathComponent("Tools/PetFigure/Fixtures")
    static var analysis: String { folder.appendingPathComponent("analysis").path }
    static func photo(_ name: String) -> String { folder.appendingPathComponent("photos/\(name).jpg").path }
}

extension XCUIApplication {
    @MainActor
    func tapBack(file: StaticString = #filePath, line: UInt = #line) {
        let strip = buttons.matching(identifier: "BackButton")
        _ = strip.firstMatch.waitForExistence(timeout: 3)
        for index in 0..<strip.count {
            let candidate = strip.element(boundBy: index)
            if candidate.isHittable {
                candidate.tap()
                return
            }
        }
        let inBar = navigationBars.buttons.element(boundBy: 0)
        XCTAssertTrue(inBar.waitForExistence(timeout: 5), "No back button found", file: file, line: line)
        inBar.tap()
    }
}

extension XCUIElement {
    @MainActor
    func waitUntilSettled(timeout: TimeInterval = 5) {
        guard exists else { return }
        var last = frame
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            Thread.sleep(forTimeInterval: 0.3)
            let current = frame
            if current == last { return }
            last = current
        }
    }
}

extension XCUIElement {
    @MainActor
    func waitUntilStill(for quiet: TimeInterval = 1.5, timeout: TimeInterval = 8) {
        guard exists else { return }
        var last = frame
        var stillSince = Date()
        let deadline = Date().addingTimeInterval(timeout)
        while Date() < deadline {
            Thread.sleep(forTimeInterval: 0.2)
            let current = frame
            if current != last {
                last = current
                stillSince = Date()
            } else if Date().timeIntervalSince(stillSince) >= quiet {
                return
            }
        }
    }
}

extension XCUIApplication {
    @MainActor
    var surface: XCUIElement {
        windows.firstMatch
    }

    @MainActor
    func liftClearOfBottomBar(_ element: XCUIElement) {
        var attempts = 0
        var stalled = 0
        while element.exists, attempts < 20 {
            let before = element.frame
            let height = frame.height
            let direction: CGFloat
            if before.minY < height * 0.18 {
                direction = 1
            } else if before.maxY > height * 0.7 {
                direction = -1
            } else {
                return
            }
            let x: CGFloat = stalled == 0 ? 0.35 : 0.22
            let start = surface.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.5))
            let end = surface.coordinate(withNormalizedOffset: CGVector(dx: x, dy: 0.5 + direction * 0.18))
            start.press(forDuration: 0.1, thenDragTo: end, withVelocity: .slow, thenHoldForDuration: 0.2)
            element.waitUntilSettled()
            attempts += 1
            if element.frame == before {
                stalled += 1
                if stalled > 2 { return }
            } else {
                stalled = 0
            }
        }
    }
}

extension XCUIApplication {
    @MainActor
    func dismissPopover(thenTouch harmless: XCUIElement) {
        let region = buttons["PopoverDismissRegion"]
        if region.waitForExistence(timeout: 3) {
            region.tap()
        }
        _ = pickerWheels.firstMatch.waitForNonExistence(timeout: 5)
        let lingering = descendants(matching: .any).matching(identifier: "PopoverDismissRegion").firstMatch
        if lingering.waitForExistence(timeout: 1), pickerWheels.count == 0, harmless.exists {
            harmless.tap()
        }
    }
}

extension XCUIApplication {
    @MainActor
    func openFromDock(_ identifier: String, file: StaticString = #filePath, line: UInt = #line) {
        let menu = buttons.matching(identifier: "dock.menu").firstMatch
        XCTAssertTrue(menu.waitForExistence(timeout: 10), "No dock menu", file: file, line: line)
        menu.tap()
        let item = buttons.matching(identifier: identifier).firstMatch
        XCTAssertTrue(item.waitForExistence(timeout: 5), "No \(identifier) in the dock menu", file: file, line: line)
        item.tap()
    }
}
