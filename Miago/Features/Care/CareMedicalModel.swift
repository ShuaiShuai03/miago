import Foundation
import MiagoKit

struct CareCourse: Identifiable, Hashable {
    var id: UUID
    var name: String
    var summary: String
    var form: String = ""
    var clinic: String = ""
    var vaccineType: VaccineType = .other
    var course: TreatmentCourse

    var kind: TreatmentKind { course.schedule.kind }
}

extension Treatment {
    @MainActor
    var displayName: String {
        name.isEmpty ? kind.label : name
    }

    @MainActor
    var careCourse: CareCourse {
        CareCourse(
            id: id,
            name: displayName,
            summary: CareText.treatmentSummary(self),
            form: form,
            clinic: clinic,
            vaccineType: vaccineType,
            course: course
        )
    }
}

enum CareDoseEmphasis: Hashable {
    case none
    case overdue(days: Int)
    case missed
}

struct CareDoseRow: Identifiable, Hashable {
    var course: CareCourse
    var occurrence: DoseOccurrence
    var emphasis: CareDoseEmphasis = .none

    var id: String { occurrence.id }

    var isPending: Bool {
        occurrence.state == .due || occurrence.state == .upcoming
    }

    var isOverdue: Bool {
        if case .overdue = emphasis { return true }
        return false
    }
}

enum CareUpcomingItem: Hashable {
    case course(CareCourse)
    case vaccineStep(VaccineStep)
}

struct CareUpcomingRow: Identifiable, Hashable {
    var id: String
    var date: Date
    var item: CareUpcomingItem
}

struct CareMedicalSections: Hashable {
    var today: [CareDoseRow] = []
    var comingUp: [CareUpcomingRow] = []
    var recent: [CareDoseRow] = []
    var other: [CareCourse] = []
    var hasTreatments = false

    var pendingCount: Int { today.filter(\.isPending).count }
    var overdueCount: Int { today.filter(\.isOverdue).count }
}

enum CareMedical {
    static let recentLimit = 4
    static let comingUpLimit = 6
    static let historyDepth = 6

    static func sections(
        courses: [CareCourse],
        vaccineSteps: [VaccineStep],
        includesSchedule: Bool = true,
        recentLimit: Int = CareMedical.recentLimit,
        now: Date,
        calendar: Calendar
    ) -> CareMedicalSections {
        let startOfToday = calendar.startOfDay(for: now)
        let endOfToday = CareFmt.endOfDay(now, calendar: calendar)
        var sections = CareMedicalSections()
        sections.hasTreatments = !courses.isEmpty
        var todayIDs = Set<String>()

        for course in courses {
            let schedule = course.course.schedule
            let logs = course.course.logs
            if includesSchedule, schedule.isActive {
                let todays = TreatmentScheduling.occurrences(schedule: schedule, logs: logs, in: DateInterval(start: startOfToday, end: endOfToday), now: now, calendar: calendar)
                for occurrence in todays where !occurrence.isUnscheduled {
                    switch occurrence.state {
                    case .due, .upcoming:
                        sections.today.append(CareDoseRow(course: course, occurrence: occurrence))
                        todayIDs.insert(occurrence.id)
                    case .missed:
                        sections.today.append(CareDoseRow(course: course, occurrence: occurrence, emphasis: .missed))
                        todayIDs.insert(occurrence.id)
                    case .given, .givenLate, .skipped:
                        break
                    }
                }
                if let due = TreatmentScheduling.nextDue(schedule: schedule, logs: logs, now: now, calendar: calendar), due.state == .due, due.scheduledDate < startOfToday {
                    let days = max(1, due.daysOverdue ?? CareFmt.daysBetween(due.scheduledDate, now, calendar: calendar))
                    sections.today.append(CareDoseRow(course: course, occurrence: due, emphasis: .overdue(days: days)))
                    todayIDs.insert(due.id)
                }
                if let next = TreatmentScheduling.nextScheduledDate(for: schedule, after: endOfToday, calendar: calendar) {
                    let isLogged = logs.contains { abs($0.scheduledDate.timeIntervalSince(next)) < TreatmentScheduling.exactMatchToleranceSeconds }
                    if !isLogged {
                        sections.comingUp.append(CareUpcomingRow(id: "course.\(course.id.uuidString)", date: next, item: .course(course)))
                    }
                }
            }
            let last = TreatmentScheduling.lastOccurrences(schedule: schedule, logs: logs, count: max(historyDepth, recentLimit), now: now, calendar: calendar)
            for occurrence in last where occurrence.state.isResolved && !todayIDs.contains(occurrence.id) {
                if !includesSchedule, occurrence.state == .missed { continue }
                sections.recent.append(CareDoseRow(course: course, occurrence: occurrence, emphasis: occurrence.state == .missed ? .missed : .none))
            }
        }

        if includesSchedule {
            var coveredTypes = Set<VaccineType>()
            for row in sections.comingUp {
                if case .course(let course) = row.item, course.kind == .vaccine { coveredTypes.insert(course.vaccineType) }
            }
            let loggedTypes = Set(vaccineSteps.filter { $0.state == .done }.map(\.vaccine))
            for step in vaccineSteps {
                guard step.state == .upcoming || step.state == .dueNow || step.state == .overdue else { continue }
                guard let window = step.dueWindow, loggedTypes.contains(step.vaccine), !coveredTypes.contains(step.vaccine) else { continue }
                coveredTypes.insert(step.vaccine)
                sections.comingUp.append(CareUpcomingRow(id: "step.\(step.id)", date: window.earliest, item: .vaccineStep(step)))
            }
        }

        sections.today.sort { lhs, rhs in
            let left = rank(lhs.emphasis)
            let right = rank(rhs.emphasis)
            if left != right { return left < right }
            if lhs.occurrence.scheduledDate != rhs.occurrence.scheduledDate { return lhs.occurrence.scheduledDate < rhs.occurrence.scheduledDate }
            return lhs.id < rhs.id
        }
        sections.comingUp.sort { lhs, rhs in
            lhs.date != rhs.date ? lhs.date < rhs.date : lhs.id < rhs.id
        }
        sections.comingUp = Array(sections.comingUp.prefix(comingUpLimit))
        sections.recent.sort { lhs, rhs in
            lhs.occurrence.scheduledDate != rhs.occurrence.scheduledDate ? lhs.occurrence.scheduledDate > rhs.occurrence.scheduledDate : lhs.id < rhs.id
        }
        sections.recent = Array(sections.recent.prefix(recentLimit))

        var shown = Set(sections.today.map(\.course.id)).union(sections.recent.map(\.course.id))
        for row in sections.comingUp {
            if case .course(let course) = row.item { shown.insert(course.id) }
        }
        sections.other = courses.filter { !shown.contains($0.id) }
        return sections
    }

    private static func rank(_ emphasis: CareDoseEmphasis) -> Int {
        switch emphasis {
        case .overdue: 0
        case .missed: 1
        case .none: 2
        }
    }

    static func bannerTitle(_ sections: CareMedicalSections, comfortCare: Bool) -> String {
        let pending = sections.pendingCount
        guard pending > 0 else {
            return comfortCare ? String(localized: "Nothing due right now") : String(localized: "Nothing due today")
        }
        if sections.overdueCount == pending {
            if comfortCare {
                return pending == 1 ? String(localized: "1 comfort medicine is waiting") : String(localized: "\(pending) comfort medicines are waiting")
            }
            return pending == 1 ? String(localized: "1 treatment overdue") : String(localized: "\(pending) treatments overdue")
        }
        if comfortCare {
            return pending == 1 ? String(localized: "1 comfort medicine due today") : String(localized: "\(pending) comfort medicines due today")
        }
        return pending == 1 ? String(localized: "1 treatment due today") : String(localized: "\(pending) treatments due today")
    }

    static func bannerMessage(comfortCare: Bool) -> String {
        comfortCare
            ? String(localized: "Comfort medicines still remind you. Snack and routine reminders are resting.")
            : String(localized: "Medical reminders are time-sensitive and kept separate from snacks.")
    }
}

struct CareDoseMark: Hashable {
    var symbol: String
    var tone: Tone
    var isFilled: Bool
    var label: String
}

enum CareDoseStrip {
    static func mark(for state: DoseState) -> CareDoseMark {
        switch state {
        case .given:
            CareDoseMark(symbol: "checkmark", tone: .ok, isFilled: true, label: String(localized: "given"))
        case .givenLate(let days):
            CareDoseMark(symbol: "circle.fill", tone: .caution, isFilled: true, label: days == 1 ? String(localized: "given 1 day late") : String(localized: "given \(days) days late"))
        case .missed:
            CareDoseMark(symbol: "xmark", tone: .caution, isFilled: false, label: String(localized: "missed"))
        case .skipped:
            CareDoseMark(symbol: "minus", tone: .neutral, isFilled: true, label: String(localized: "skipped"))
        case .due:
            CareDoseMark(symbol: "circle", tone: .medical, isFilled: true, label: String(localized: "due"))
        case .upcoming:
            CareDoseMark(symbol: "circle", tone: .medical, isFilled: false, label: String(localized: "coming up"))
        }
    }

    static func label(for occurrence: DoseOccurrence, frequency: Frequency) -> String {
        switch frequency.unit {
        case .month, .year:
            return CareFmt.month(occurrence.scheduledDate)
        case .day where frequency.timesPerDay > 1 && frequency.interval == 1:
            return CareFmt.hour(occurrence.scheduledDate)
        case .once, .day, .week:
            return CareFmt.dayNumber(occurrence.scheduledDate)
        }
    }

    static func spokenDate(for occurrence: DoseOccurrence, frequency: Frequency) -> String {
        switch frequency.unit {
        case .month, .year:
            return occurrence.scheduledDate.formatted(.dateTime.month(.wide))
        case .day where frequency.timesPerDay > 1 && frequency.interval == 1:
            return "\(CareFmt.dayMonth(occurrence.scheduledDate)) \(CareFmt.time(occurrence.scheduledDate))"
        case .once, .day, .week:
            return CareFmt.dayMonth(occurrence.scheduledDate)
        }
    }

    static func summary(_ occurrences: [DoseOccurrence], frequency: Frequency) -> String {
        Fmt.list(occurrences.map { "\(spokenDate(for: $0, frequency: frequency)) \(mark(for: $0.state).label)" })
    }

    static func adherenceSentence(_ summary: AdherenceSummary) -> String {
        guard summary.counted > 0 else {
            return String(localized: "No doses to count yet this year.")
        }
        return summary.counted == 1
            ? String(localized: "\(summary.givenOnTime) of 1 dose on time this year.")
            : String(localized: "\(summary.givenOnTime) of \(summary.counted) doses on time this year.")
    }
}
