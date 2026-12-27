import Foundation
import Testing
@testable import MiagoKit

@Test func ageInYearsUsesBirthDate() {
    let calendar = Calendar(identifier: .gregorian)
    let birth = calendar.date(from: DateComponents(year: 2023, month: 10, day: 3))!
    let now = calendar.date(from: DateComponents(year: 2026, month: 12, day: 26))!
    let profile = PetProfile(species: .cat, birthDate: birth)
    let years = profile.ageInYears(at: now, calendar: calendar)!
    #expect(abs(years - 3.23) < 0.02)
}
