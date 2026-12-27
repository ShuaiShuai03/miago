import Foundation
import MiagoKit

enum TodayDayPart: Equatable, Sendable {
    case morning
    case afternoon
    case evening
}

struct TodayItemDetail: Equatable, Sendable {
    var frequency: Frequency?
    var durationMinutes: Int = 0
    var completedAt: Date?
    var kcal: Double?
}

struct TodayCounts: Equatable, Sendable {
    var doses = 0
    var vaccines = 0
    var overdueVaccines = 0
    var careTasks = 0
    var snacks = 0
    var completed = 0

    init(plan: TodayPlan) {
        for item in plan.needsAttention + plan.todaysCare where !item.isDone {
            switch item.kind {
            case .dose:
                doses += 1
            case .vaccine:
                vaccines += 1
                if item.isOverdue { overdueVaccines += 1 }
            case .routine, .symptomFollowUp, .dayDiary:
                careTasks += 1
            case .snack:
                snacks += 1
            }
        }
        completed = plan.completed.count + (plan.needsAttention + plan.todaysCare).filter(\.isDone).count
    }

    var remaining: Int { doses + vaccines + careTasks + snacks }
}

enum TodayText {
    static func dayPart(_ date: Date, calendar: Calendar) -> TodayDayPart {
        switch calendar.component(.hour, from: date) {
        case 5..<12: .morning
        case 12..<17: .afternoon
        default: .evening
        }
    }

    static func greeting(name: String, now: Date, calendar: Calendar) -> String {
        let trimmed = name.trimmingCharacters(in: .whitespacesAndNewlines)
        switch (dayPart(now, calendar: calendar), trimmed.isEmpty) {
        case (.morning, true): return String(localized: "Good morning")
        case (.afternoon, true): return String(localized: "Good afternoon")
        case (.evening, true): return String(localized: "Good evening")
        case (.morning, false): return String(localized: "Good morning, \(trimmed)")
        case (.afternoon, false): return String(localized: "Good afternoon, \(trimmed)")
        case (.evening, false): return String(localized: "Good evening, \(trimmed)")
        }
    }

    static func countWord(_ count: Int) -> String {
        switch count {
        case 0: String(localized: "no")
        case 1: String(localized: "one")
        case 2: String(localized: "two")
        case 3: String(localized: "three")
        case 4: String(localized: "four")
        case 5: String(localized: "five")
        case 6: String(localized: "six")
        case 7: String(localized: "seven")
        case 8: String(localized: "eight")
        case 9: String(localized: "nine")
        case 10: String(localized: "ten")
        default: count.formatted(.number.locale(LanguageSwitch.locale))
        }
    }

    static func sentenceCased(_ text: String) -> String {
        guard let first = text.first else { return text }
        return String(first).localizedUppercase + text.dropFirst()
    }

    static func summary(plan: TodayPlan, status: PetStatus, now: Date, calendar: Calendar) -> String {
        let counts = TodayCounts(plan: plan)
        switch status {
        case .preparing:
            return String(localized: "No rush. Get ready before they arrive.")
        case .remembered:
            return String(localized: "Always part of the family.")
        case .comfortCare:
            return comfortSummary(counts)
        case .active:
            return activeSummary(counts, plan: plan, now: now, calendar: calendar)
        }
    }

    private static func activeSummary(_ counts: TodayCounts, plan: TodayPlan, now: Date, calendar: Calendar) -> String {
        guard counts.remaining > 0 else {
            return counts.completed > 0 ? String(localized: "All done for today.") : String(localized: "Nothing is planned for today.")
        }
        if counts.vaccines > 0, counts.doses == 0 {
            return vaccineSummary(counts, plan: plan, now: now, calendar: calendar)
        }
        let medical = counts.doses + counts.vaccines
        let treatments = medical == 1 ? String(localized: "one treatment") : String(localized: "\(countWord(medical)) treatments")
        let tasks = counts.careTasks == 1 ? String(localized: "one care task") : String(localized: "\(countWord(counts.careTasks)) care tasks")
        if medical > 0, counts.careTasks > 0 {
            return sentenceCased(String(localized: "\(treatments) and \(tasks) left today."))
        }
        if medical > 0 {
            return sentenceCased(String(localized: "\(treatments) left today."))
        }
        if counts.careTasks > 0 {
            return sentenceCased(String(localized: "\(tasks) left today."))
        }
        return counts.snacks == 1
            ? String(localized: "Just a planned treat left today.")
            : String(localized: "Just \(countWord(counts.snacks)) planned treats left today.")
    }

    private static func vaccineSummary(_ counts: TodayCounts, plan: TodayPlan, now: Date, calendar: Calendar) -> String {
        if counts.overdueVaccines > 0 {
            return counts.vaccines == 1 ? String(localized: "A vaccine is overdue.") : String(localized: "Vaccines are overdue.")
        }
        guard counts.vaccines == 1 else { return String(localized: "Vaccines are due.") }
        let due = (plan.needsAttention + plan.todaysCare).first { item in
            if case .vaccine = item.kind { return !item.isDone }
            return false
        }?.dueDate
        guard let due else { return String(localized: "A vaccine is due.") }
        if calendar.isDate(due, inSameDayAs: now) { return String(localized: "A vaccine is due today.") }
        if calendar.isDate(due, equalTo: now, toGranularity: .weekOfYear) { return String(localized: "A vaccine is due this week.") }
        return String(localized: "A vaccine is due.")
    }

    private static func comfortSummary(_ counts: TodayCounts) -> String {
        guard counts.remaining > 0 else {
            return counts.completed > 0 ? String(localized: "Everything for today is done.") : String(localized: "Nothing is due today.")
        }
        let others = counts.careTasks + counts.vaccines + counts.snacks
        if counts.doses == 0 {
            return String(localized: "A moment to note how today went, whenever you are ready.")
        }
        if others == 0 {
            return counts.doses == 1
                ? String(localized: "One dose still to give today.")
                : sentenceCased(String(localized: "\(countWord(counts.doses)) doses still to give today."))
        }
        return counts.doses == 1
            ? String(localized: "One dose still to give, and a note about the day when you are ready.")
            : sentenceCased(String(localized: "\(countWord(counts.doses)) doses still to give, and a note about the day when you are ready."))
    }

    static func joined(_ parts: [String?]) -> String {
        parts.compactMap { $0 }.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    static func whenPhrase(_ date: Date, calendar: Calendar) -> String {
        switch dayPart(date, calendar: calendar) {
        case .evening: String(localized: "This evening")
        case .morning, .afternoon: String(localized: "Around \(Fmt.time(date))")
        }
    }

    static func dueAgo(days: Int) -> String {
        days <= 1 ? String(localized: "Due yesterday") : String(localized: "Due \(days) days ago")
    }

    static func duration(minutes: Int) -> String? {
        minutes > 0 ? String(localized: "about \(minutes) min") : nil
    }

    static func timing(for item: ReminderItem, detail: TodayItemDetail = TodayItemDetail(), now: Date, calendar: Calendar) -> String {
        switch item.kind {
        case .dose: doseTiming(item, detail: detail, now: now, calendar: calendar)
        case .routine: routineTiming(item, detail: detail, now: now, calendar: calendar)
        case .snack: snackTiming(item, detail: detail, calendar: calendar)
        case .vaccine: vaccineTiming(item, now: now, calendar: calendar)
        case .symptomFollowUp: followUpTiming(item, now: now, calendar: calendar)
        case .dayDiary: item.isDone ? String(localized: "Noted today") : whenPhrase(item.dueDate, calendar: calendar)
        }
    }

    private static func repeatSuffix(_ frequency: Frequency?) -> String? {
        guard let frequency else { return nil }
        switch frequency.unit {
        case .once: return nil
        case .day: return frequency.interval == 1 ? nil : frequency.label.localizedLowercase
        case .week, .month, .year: return frequency.label.localizedLowercase
        }
    }

    private static func doseTiming(_ item: ReminderItem, detail: TodayItemDetail, now: Date, calendar: Calendar) -> String {
        let suffix = repeatSuffix(detail.frequency)
        switch item.doseState {
        case .given, .givenLate:
            return detail.completedAt.map { String(localized: "Given \(Fmt.time($0))") } ?? String(localized: "Given today")
        case .skipped:
            return String(localized: "Skipped today")
        case .missed:
            return joined([String(localized: "Missed at \(Fmt.time(item.dueDate))"), suffix])
        case .due, .upcoming, .none:
            break
        }
        if case .overdueDose(let daysOverdue, _, _) = item.reason, daysOverdue >= 1 {
            let overdue = daysOverdue == 1 ? String(localized: "Overdue since yesterday") : String(localized: "Overdue by \(daysOverdue) days")
            return joined([overdue, suffix])
        }
        if suffix == nil {
            return now >= item.dueDate ? String(localized: "Due since \(Fmt.time(item.dueDate))") : String(localized: "Due at \(Fmt.time(item.dueDate))")
        }
        let day = calendar.isDate(item.dueDate, inSameDayAs: now) ? String(localized: "Due today") : String(localized: "Due \(Fmt.relativeDay(item.dueDate, now: now, calendar: calendar).localizedLowercase)")
        return joined([day, suffix])
    }

    private static func routineTiming(_ item: ReminderItem, detail: TodayItemDetail, now: Date, calendar: Calendar) -> String {
        let progress = item.timesPlanned > 1 ? String(localized: "\(item.timesDone) of \(item.timesPlanned) done today") : nil
        if item.isDone {
            if let progress { return progress }
            return detail.completedAt.map { String(localized: "Done \(Fmt.time($0))") } ?? String(localized: "Done today")
        }
        let length = duration(minutes: detail.durationMinutes)
        if let progress { return joined([progress, length]) }
        if item.isOverdue {
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: item.originalDueDate), to: calendar.startOfDay(for: now)).day ?? 1
            return joined([dueAgo(days: days), length])
        }
        return joined([whenPhrase(item.dueDate, calendar: calendar), length])
    }

    private static func snackTiming(_ item: ReminderItem, detail: TodayItemDetail, calendar: Calendar) -> String {
        var planned: Double = 0
        if case .plannedSnack(_, let plannedKcal, _) = item.reason { planned = plannedKcal }
        if item.isDone {
            let given = detail.completedAt.map { String(localized: "Given \(Fmt.time($0))") } ?? String(localized: "Given today")
            let kcal = detail.kcal ?? planned
            return joined([given, kcal > 0 ? Fmt.kcal(kcal) : nil])
        }
        return joined([whenPhrase(item.dueDate, calendar: calendar), planned > 0 ? String(localized: "about \(Fmt.kcal(planned))") : nil])
    }

    private static func vaccineTiming(_ item: ReminderItem, now: Date, calendar: Calendar) -> String {
        if item.isOverdue { return String(localized: "Overdue") }
        if calendar.isDate(item.dueDate, inSameDayAs: now) { return String(localized: "Due today") }
        if calendar.isDate(item.dueDate, equalTo: now, toGranularity: .weekOfYear) { return String(localized: "Due this week") }
        return String(localized: "Due now")
    }

    private static func followUpTiming(_ item: ReminderItem, now: Date, calendar: Calendar) -> String {
        if item.isOverdue {
            let days = calendar.dateComponents([.day], from: calendar.startOfDay(for: item.dueDate), to: calendar.startOfDay(for: now)).day ?? 1
            return dueAgo(days: days)
        }
        return item.dueDate <= now ? String(localized: "Due now") : whenPhrase(item.dueDate, calendar: calendar)
    }
}
