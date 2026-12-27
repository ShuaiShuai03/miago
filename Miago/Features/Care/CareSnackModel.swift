import Foundation
import MiagoKit

enum CareSnackMissing: Hashable {
    case weight
    case birthDate
}

struct CareSnackAllowance: Hashable {
    var day: SnackDay
    var dailyKcal: Double
    var fractionOfDailyEnergy: Double
    var variationPercent: Double
    var daysOver: Int
    var windowDays: Int
}

enum CareSnackSummary: Hashable {
    case known(CareSnackAllowance)
    case missing([CareSnackMissing])

    var allowance: CareSnackAllowance? {
        if case .known(let allowance) = self { return allowance }
        return nil
    }
}

enum CareSnacks {
    static func summary(profile: PetProfile, weightKg: Double?, logs: [SnackDayTotal], now: Date, calendar: Calendar) -> CareSnackSummary {
        var missing: [CareSnackMissing] = []
        let estimate = Nutrition.energyEstimate(profile: profile, weightKg: weightKg, now: now, calendar: calendar)
        if estimate == nil { missing.append(.weight) }
        if profile.birthDate == nil { missing.append(.birthDate) }
        guard let estimate, missing.isEmpty else { return .missing(missing) }
        let allowance = Nutrition.treatAllowance(for: estimate)
        let today = calendar.startOfDay(for: now)
        let used = Nutrition.dailyTotals(logs, calendar: calendar).first { $0.day == today }?.kcal ?? 0
        let window = Nutrition.snackWindow(entries: logs, allowanceKcal: allowance.kcal, lastDays: AssessmentOptions.standard.snackWindowDays, now: now, calendar: calendar)
        return .known(CareSnackAllowance(
            day: Nutrition.snackDay(usedKcal: used, allowanceKcal: allowance.kcal, day: today),
            dailyKcal: estimate.dailyKcalLow,
            fractionOfDailyEnergy: allowance.fractionOfDailyEnergy,
            variationPercent: estimate.individualVariationPercent,
            daysOver: window.daysOver,
            windowDays: window.windowDays
        ))
    }

    static func headline(_ day: SnackDay) -> String {
        if day.isOver {
            let over = max(1, Int(day.overByKcal.rounded()))
            return String(localized: "\(over) kcal over today")
        }
        let left = Int(day.remainingKcal.rounded())
        if left == 0 { return String(localized: "At today’s allowance") }
        return String(localized: "\(left) kcal left today")
    }

    static func capSentence(_ allowance: CareSnackAllowance) -> String {
        String(localized: "Treats are capped at \(Fmt.percent(allowance.fractionOfDailyEnergy)) of about \(CareFmt.kcalNumber(allowance.dailyKcal)) kcal a day.")
    }

    static func sourceSentence(_ allowance: CareSnackAllowance) -> String {
        String(localized: "AAHA 2021; WSAVA 2011. Calories estimated from weight and life stage, and can vary by as much as \(Fmt.percent(allowance.variationPercent / 100)) between pets.")
    }

    static func ringCaption(_ day: SnackDay) -> String {
        String(localized: "of \(CareFmt.kcalNumber(day.allowanceKcal)) kcal")
    }

    static func ringAccessibility(_ day: SnackDay) -> String {
        String(localized: "\(CareFmt.kcalNumber(day.usedKcal)) of \(CareFmt.kcalNumber(day.allowanceKcal)) kcal used today")
    }

    static func windowNotice(_ allowance: CareSnackAllowance) -> String? {
        guard allowance.daysOver > 0 else { return nil }
        return String(localized: "Over the allowance on \(allowance.daysOver) of the last \(allowance.windowDays) days")
    }

    static func missingTitle(_ missing: [CareSnackMissing], petName: String) -> String {
        let needsWeight = missing.contains(.weight)
        let needsBirthDate = missing.contains(.birthDate)
        if needsWeight, needsBirthDate { return String(localized: "Add a weight and a birthday for \(petName)") }
        if needsWeight { return String(localized: "Add a weight for \(petName)") }
        return String(localized: "Add \(petName)’s birthday")
    }

    static func missingMessage(_ missing: [CareSnackMissing]) -> String {
        let needsWeight = missing.contains(.weight)
        let needsBirthDate = missing.contains(.birthDate)
        if needsWeight, needsBirthDate {
            return String(localized: "The treat allowance is worked out from weight and life stage. Both are missing, so Miago won’t guess.")
        }
        if needsWeight {
            return String(localized: "The treat allowance is worked out from weight and life stage. A weight is missing, so Miago won’t guess.")
        }
        return String(localized: "The treat allowance is worked out from weight and life stage. The birthday is missing, so Miago won’t guess.")
    }

    static func afterThis(usedKcal: Double, addedKcal: Double, allowanceKcal: Double?) -> String {
        let total = CareFmt.kcalNumber(usedKcal + addedKcal)
        guard let allowanceKcal else { return String(localized: "\(total) kcal") }
        return String(localized: "\(total) of \(CareFmt.kcalNumber(allowanceKcal)) kcal")
    }

    static func takesOver(usedKcal: Double, addedKcal: Double, allowanceKcal: Double?) -> Bool {
        guard let allowanceKcal, addedKcal > 0 else { return false }
        return Nutrition.snackDay(usedKcal: usedKcal + addedKcal, allowanceKcal: allowanceKcal).isOver
    }

    static func overTitle(petName: String, usedKcal: Double, addedKcal: Double, kcalPerPiece: Double, allowanceKcal: Double) -> String {
        let oneFewer = Nutrition.snackDay(usedKcal: usedKcal + addedKcal - kcalPerPiece, allowanceKcal: allowanceKcal)
        return oneFewer.isOver
            ? String(localized: "This takes \(petName) over today’s allowance")
            : String(localized: "This takes \(petName) just over today’s allowance")
    }

    static func overMessage(laterPlanTitle: String?) -> String {
        guard let laterPlanTitle, !laterPlanTitle.isEmpty else { return String(localized: "Fine now and then.") }
        return String(localized: "Fine now and then. You could skip “\(laterPlanTitle)” later today.")
    }
}
