import CoreGraphics
import Testing
@testable import Miago

@Suite struct PageLayoutTests {
    @Test func flatWideLayoutSplitsEvenly() {
        let columns = PageLayout.columns(width: 669, margin: 16, fold: nil)
        #expect(columns.leading == columns.trailing)
        let total: CGFloat = columns.leading + columns.gutter + columns.trailing
        let expected: CGFloat = 669 - 32
        #expect(total == expected)
    }

    @Test func columnsStayOnTheirOwnSideOfAVerticalFold() {
        let fold = CGRect(x: 455.5, y: 0, width: 40, height: 635)
        let columns = PageLayout.columns(width: 867, margin: 16, fold: fold)
        #expect(16 + columns.leading <= fold.minX)
        #expect(16 + columns.leading + columns.gutter >= fold.maxX)
        let trailingEdge: CGFloat = 16 + columns.leading + columns.gutter + columns.trailing
        let expected: CGFloat = 867 - 16
        #expect(trailingEdge == expected)
    }

    @Test func inactiveZeroWidthFoldStillGetsAGutter() {
        let fold = CGRect(x: 475.5, y: 0, width: 0, height: 635)
        let columns = PageLayout.columns(width: 867, margin: 16, fold: fold)
        #expect(columns.gutter == PageLayout.minimumGutter)
        #expect(16 + columns.leading == 475.5 - PageLayout.minimumGutter / 2)
    }

    @Test func horizontalFoldDoesNotChangeColumns() {
        let fold = CGRect(x: 0, y: 400, width: 669, height: 40)
        let columns = PageLayout.columns(width: 669, margin: 16, fold: fold)
        #expect(columns == PageLayout.columns(width: 669, margin: 16, fold: nil))
    }

    @Test func foldTooCloseToAnEdgeIsIgnored() {
        let fold = CGRect(x: 60, y: 0, width: 40, height: 600)
        let columns = PageLayout.columns(width: 700, margin: 16, fold: fold)
        #expect(columns == PageLayout.columns(width: 700, margin: 16, fold: nil))
    }

    @Test func scrollContentSplitsNearTheMiddle() {
        #expect(ScreenScroll<Never>.splitIndex([false, false, false, false]) == 2)
        #expect(ScreenScroll<Never>.splitIndex([false, false, false]) == 2)
        #expect(ScreenScroll<Never>.splitIndex([false]) == 1)
        #expect(ScreenScroll<Never>.splitIndex([]) == 0)
    }

    @Test func aHeadingIsNeverSeparatedFromWhatFollows() {
        #expect(ScreenScroll<Never>.splitIndex([false, true, false, false]) == 3)
        #expect(ScreenScroll<Never>.splitIndex([true, false, true, false]) == 2)
        #expect(ScreenScroll<Never>.splitIndex([false, false, true, false]) == 2)
        #expect(ScreenScroll<Never>.splitIndex([false, true, true, false]) == 1)
    }
}

@Suite("Sheet height")
struct RoomyMediumDetentTests {
    @Test func shortScreensGetATallerMediumSheet() {
        #expect(RoomyMediumDetent.fraction(forMaximum: 640) == 0.8)
        #expect(RoomyMediumDetent.fraction(forMaximum: 620) == 0.8)
    }

    @Test func tallScreensKeepHalfHeight() {
        #expect(RoomyMediumDetent.fraction(forMaximum: 700) == 0.5)
        #expect(RoomyMediumDetent.fraction(forMaximum: 790) == 0.5)
    }
}
