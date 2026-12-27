import Foundation
import MiagoKit
import Testing
@testable import Miago

@MainActor
@Suite struct CareSnackTests {
    private let calendar = Calendar.current

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    private var now: Date { date(2026, 12, 26, 14, 0) }

    private func profile(birthDate: Date? = nil, weightKg: Double? = nil, hasBirthDate: Bool = true) -> PetProfile {
        PetProfile(species: .cat, sex: .female, isNeutered: true, birthDate: hasBirthDate ? (birthDate ?? date(2023, 10, 26)) : nil, weightKg: weightKg, region: .mainlandChina, lifestyle: .indoors)
    }

    private func mochiLogs(today: [Double]) -> [SnackDayTotal] {
        var logs = today.map { SnackDayTotal(day: date(2026, 12, 26, 8, 10), kcal: $0) }
        for offset in 1...6 {
            let heavy = offset != 3 && offset != 6
            let day = date(2026, 12, 26 - offset, 8, 5)
            logs.append(SnackDayTotal(day: day, kcal: heavy ? 24 : 12))
            logs.append(SnackDayTotal(day: day, kcal: heavy ? 16 : 12))
        }
        return logs
    }

    private func allowance(today: [Double]) throws -> CareSnackAllowance {
        let summary = CareSnacks.summary(profile: profile(), weightKg: 4.6, logs: mochiLogs(today: today), now: now, calendar: calendar)
        return try #require(summary.allowance)
    }

    @Test func remainingAllowanceForMochi() throws {
        let allowance = try allowance(today: [12, 6])
        #expect(Int(allowance.day.usedKcal) == 18)
        #expect(Int(allowance.day.allowanceKcal.rounded()) == 26)
        #expect(!allowance.day.isOver)
        #expect(CareSnacks.headline(allowance.day) == "8 kcal left today")
        #expect(CareSnacks.ringCaption(allowance.day) == "of 26 kcal")
        #expect(CareSnacks.ringAccessibility(allowance.day) == "18 of 26 kcal used today")
        #expect(CareSnacks.capSentence(allowance) == "Treats are capped at 10% of about 264 kcal a day.")
        #expect(CareSnacks.sourceSentence(allowance) == "AAHA 2021; WSAVA 2011. Calories estimated from weight and life stage, and can vary by as much as 50% between pets.")
    }

    @Test func overTheAllowanceToday() throws {
        let allowance = try allowance(today: [12, 6, 12])
        #expect(allowance.day.isOver)
        #expect(CareSnacks.headline(allowance.day) == "4 kcal over today")
    }

    @Test func aTinyOverageStillSaysOver() {
        let day = Nutrition.snackDay(usedKcal: 26.6, allowanceKcal: 26.4)
        #expect(day.isOver)
        #expect(CareSnacks.headline(day) == "1 kcal over today")
    }

    @Test func exactlyAtTheAllowance() {
        let day = Nutrition.snackDay(usedKcal: 26.4, allowanceKcal: 26.4)
        #expect(!day.isOver)
        #expect(CareSnacks.headline(day) == "At today’s allowance")
    }

    @Test func sevenDayNoticeCountsTheDaysOver() throws {
        let allowance = try allowance(today: [12, 6])
        #expect(allowance.daysOver == 4)
        #expect(allowance.windowDays == 7)
        #expect(CareSnacks.windowNotice(allowance) == "Over the allowance on 4 of the last 7 days")
        let withToday = try self.allowance(today: [12, 6, 12])
        #expect(CareSnacks.windowNotice(withToday) == "Over the allowance on 5 of the last 7 days")
    }

    @Test func noNoticeWhenNoDayWasOver() throws {
        let summary = CareSnacks.summary(profile: profile(), weightKg: 4.6, logs: [SnackDayTotal(day: now, kcal: 10)], now: now, calendar: calendar)
        let allowance = try #require(summary.allowance)
        #expect(allowance.daysOver == 0)
        #expect(CareSnacks.windowNotice(allowance) == nil)
    }

    @Test func missingWeightIsNamedInsteadOfShowingNumbers() {
        let summary = CareSnacks.summary(profile: profile(), weightKg: nil, logs: mochiLogs(today: [12]), now: now, calendar: calendar)
        #expect(summary == .missing([.weight]))
        #expect(summary.allowance == nil)
        #expect(CareSnacks.missingTitle([.weight], petName: "Mochi") == "Add a weight for Mochi")
        #expect(CareSnacks.missingMessage([.weight]).contains("A weight is missing"))
    }

    @Test func missingBirthDateIsNamedInsteadOfShowingNumbers() {
        let summary = CareSnacks.summary(profile: profile(hasBirthDate: false), weightKg: 4.6, logs: [], now: now, calendar: calendar)
        #expect(summary == .missing([.birthDate]))
        #expect(CareSnacks.missingTitle([.birthDate], petName: "Mochi") == "Add Mochi’s birthday")
        #expect(CareSnacks.missingMessage([.birthDate]).contains("The birthday is missing"))
    }

    @Test func bothMissing() {
        let summary = CareSnacks.summary(profile: profile(hasBirthDate: false), weightKg: nil, logs: [], now: now, calendar: calendar)
        #expect(summary == .missing([.weight, .birthDate]))
        #expect(CareSnacks.missingTitle([.weight, .birthDate], petName: "Mochi") == "Add a weight and a birthday for Mochi")
    }

    @Test func addingASnackShowsTheTotalAfterIt() {
        #expect(CareSnacks.afterThis(usedKcal: 18, addedKcal: 12, allowanceKcal: 26.4) == "30 of 26 kcal")
        #expect(CareSnacks.afterThis(usedKcal: 18, addedKcal: 12, allowanceKcal: nil) == "30 kcal")
        #expect(CareSnacks.takesOver(usedKcal: 18, addedKcal: 12, allowanceKcal: 26.4))
        #expect(!CareSnacks.takesOver(usedKcal: 18, addedKcal: 6, allowanceKcal: 26.4))
        #expect(!CareSnacks.takesOver(usedKcal: 18, addedKcal: 12, allowanceKcal: nil))
        #expect(!CareSnacks.takesOver(usedKcal: 40, addedKcal: 0, allowanceKcal: 26.4))
    }

    @Test func overNoticeSaysJustOverOnlyWhenOnePieceFewerWouldFit() {
        let just = CareSnacks.overTitle(petName: "Mochi", usedKcal: 18, addedKcal: 12, kcalPerPiece: 6, allowanceKcal: 26.4)
        #expect(just == "This takes Mochi just over today’s allowance")
        let well = CareSnacks.overTitle(petName: "Mochi", usedKcal: 18, addedKcal: 24, kcalPerPiece: 6, allowanceKcal: 26.4)
        #expect(well == "This takes Mochi over today’s allowance")
        #expect(CareSnacks.overMessage(laterPlanTitle: "Evening treat") == "Fine now and then. You could skip “Evening treat” later today.")
        #expect(CareSnacks.overMessage(laterPlanTitle: nil) == "Fine now and then.")
    }

    @Test func piecesAndUnits() {
        #expect(CareFmt.pieces(1, unit: "") == "1 piece")
        #expect(CareFmt.pieces(2, unit: "") == "2 pieces")
        #expect(CareFmt.pieces(3, unit: "sticks") == "3 sticks")
        #expect(CareNumber.parse("6") == 6)
        #expect(CareNumber.parse(" 2.5 ") == 2.5)
        #expect(CareNumber.parse("") == nil)
        #expect(CareNumber.parse("abc") == nil)
    }
}
