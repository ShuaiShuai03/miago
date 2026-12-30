import XCTest
@testable import Miago

nonisolated final class PetThemeTests: XCTestCase {
    private func pixels(_ red: UInt8, _ green: UInt8, _ blue: UInt8) -> [UInt8] {
        Array([[UInt8]](repeating: [red, green, blue, 255], count: 64).joined())
    }

    @MainActor
    func testGreyAndBlackCoatsKeepTheDefaultAccent() {
        XCTAssertNil(PetSwatch(pixels: pixels(128, 128, 128), side: 8))
        XCTAssertNil(PetSwatch(pixels: pixels(10, 10, 12), side: 8))
        XCTAssertNil(PetSwatch(photo: nil))
        XCTAssertNil(PetSwatch(photo: Data([1, 2, 3])))
    }

    @MainActor
    func testAccentKeepsTextContrastForEveryHue() {
        let darkCard = PetSwatch.luminance(red: PetSwatch.darkCard.red, green: PetSwatch.darkCard.green, blue: PetSwatch.darkCard.blue)
        for degrees in stride(from: 0.0, to: 360, by: 5) {
            for saturation in [0.25, 0.6, 1.0] {
                let swatch = PetSwatch(hue: degrees / 360, saturation: saturation)
                let light = swatch.lightAccent
                let dark = swatch.darkAccent
                XCTAssertGreaterThanOrEqual(PetSwatch.contrast(1, PetSwatch.luminance(red: light.red, green: light.green, blue: light.blue)), 4.5, "\(degrees)")
                XCTAssertGreaterThanOrEqual(PetSwatch.contrast(darkCard, PetSwatch.luminance(red: dark.red, green: dark.green, blue: dark.blue)), 4.5, "\(degrees)")
            }
        }
    }

    @MainActor
    func testAccentNeverLandsOnTheCautionHue() {
        for degrees in stride(from: 0.0, to: 360, by: 0.5) {
            let result = PetSwatch(hue: degrees / 360, saturation: 0.6).hue * 360
            XCTAssertFalse(result >= 30 && result < 54, "\(degrees) became \(result)")
        }
        XCTAssertEqual(PetSwatch(hue: 40.0 / 360, saturation: 0.8).hue * 360, 24, accuracy: 0.01)
        XCTAssertEqual(PetSwatch(hue: 50.0 / 360, saturation: 0.8).hue * 360, 60, accuracy: 0.01)
    }

    @MainActor
    func testAccentNeverLandsOnTheUrgentOrMedicalHues() {
        for degrees in stride(from: 0.0, to: 360, by: 1) {
            let result = PetSwatch(hue: degrees / 360, saturation: 0.6).hue * 360
            XCTAssertTrue(result >= 13.9 && result < 325, "\(degrees) became \(result)")
            XCTAssertFalse(result >= 160 && result < 205, "\(degrees) became \(result)")
        }
    }

    @MainActor
    func testColouredPhotoGivesItsOwnHue() throws {
        let swatch = try XCTUnwrap(PetSwatch(pixels: pixels(40, 80, 220), side: 8))
        XCTAssertEqual(swatch.hue * 360, 227, accuracy: 2)
    }
}
