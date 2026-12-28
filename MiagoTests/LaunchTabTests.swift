import XCTest
@testable import Miago

nonisolated final class LaunchTabTests: XCTestCase {
    @MainActor
    func testAskIsChosenOnlyForAnOnboardedOwnerWithAReadyModel() {
        XCTAssertEqual(AppTab.atLaunch(hasOnboarded: true, isModelReady: true), .ask)
        XCTAssertEqual(AppTab.atLaunch(hasOnboarded: true, isModelReady: false), .today)
        XCTAssertEqual(AppTab.atLaunch(hasOnboarded: false, isModelReady: true), .today)
        XCTAssertEqual(AppTab.allCases.first, .ask)
    }

    @MainActor
    func testAskingForMiagoSelectsItsTabInsteadOfPushing() {
        let router = AppRouter()
        router.selectedTab = .health
        router.push(.askMiago)
        XCTAssertEqual(router.selectedTab, .ask)
        XCTAssertTrue(router.healthPath.isEmpty)
        XCTAssertTrue(router.askPath.isEmpty)
    }
}
