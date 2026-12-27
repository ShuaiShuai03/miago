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
}
