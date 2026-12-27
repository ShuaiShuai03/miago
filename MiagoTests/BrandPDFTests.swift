import Foundation
import PDFKit
import Testing
import UIKit
@testable import Miago

@MainActor
@Suite struct BrandPDFTests {
    @Test func lockupFitsBesideTheFooterText() {
        let size = BrandPDF.lockupSize(height: 14)
        #expect(size.height == 14)
        #expect(size.width > 40)
        #expect(size.width < 90)
    }

    @Test func lockupDrawsTheWordmarkIntoAPDF() throws {
        let bounds = CGRect(x: 0, y: 0, width: 300, height: 100)
        let data = UIGraphicsPDFRenderer(bounds: bounds).pdfData { context in
            context.beginPage()
            BrandPDF.drawLockup(trailing: 280, bottom: 80)
        }
        let document = try #require(PDFDocument(data: data))
        #expect(document.string?.contains("Miago") == true)
    }
}
