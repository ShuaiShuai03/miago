import Foundation
import MiagoKit
import Testing
@testable import Miago

@MainActor
@Suite struct CareMedicalTests {
    private let calendar = Calendar.current

    private func date(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 0, _ minute: Int = 0) -> Date {
        calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour, minute: minute)) ?? .distantPast
    }

    private var mochiProfile: PetProfile {
        PetProfile(species: .cat, sex: .female, isNeutered: true, birthDate: date(2023, 10, 26), weightKg: 4.6, region: .mainlandChina, lifestyle: .indoors)
    }

    private let fleaID = UUID()
    private let dewormID = UUID()
    private let coreID = UUID()
    private let rabiesID = UUID()

    private func flea(extraLogs: [DoseRecord] = []) -> CareCourse {
        var logs: [DoseRecord] = []
        for month in 1...11 where month != 6 {
            let scheduled = date(2026, month, 26, 8)
            let given = month == 10 ? date(2026, 10, 29, 9) : date(2026, month, 26, 9)
            logs.append(DoseRecord(scheduledDate: scheduled, status: .given, givenAt: given))
        }
        let schedule = TreatmentSchedule(id: fleaID, kind: .parasite, frequency: .monthly, startDate: date(2026, 1, 26, 8), minutesOfDay: [480])
        return CareCourse(id: fleaID, name: "Flea and tick treatment", summary: "Spot-on · 1 pipette", form: "Spot-on", course: TreatmentCourse(schedule: schedule, logs: logs + extraLogs))
    }

    private var deworming: CareCourse {
        let schedule = TreatmentSchedule(id: dewormID, kind: .parasite, frequency: Frequency(unit: .month, interval: 3), startDate: date(2027, 1, 15, 9), minutesOfDay: [540])
        return CareCourse(id: dewormID, name: "Deworming", summary: "Tablet", form: "Tablet", course: TreatmentCourse(schedule: schedule))
    }

    private var coreVaccine: CareCourse {
        let given = date(2026, 3, 12, 10)
        let schedule = TreatmentSchedule(id: coreID, kind: .vaccine, frequency: .once, startDate: given, minutesOfDay: [600])
        return CareCourse(id: coreID, name: "FPV, FHV and FCV", summary: "Vaccine · City Paws", clinic: "City Paws", vaccineType: .coreCombination, course: TreatmentCourse(schedule: schedule, logs: [DoseRecord(scheduledDate: given, status: .given, givenAt: given)]))
    }

    private var rabies: CareCourse {
        let given = date(2026, 3, 12, 10)
        let schedule = TreatmentSchedule(id: rabiesID, kind: .vaccine, frequency: .yearly, startDate: given, minutesOfDay: [600])
        return CareCourse(id: rabiesID, name: "Rabies", summary: "Vaccine · City Paws", clinic: "City Paws", vaccineType: .rabies, course: TreatmentCourse(schedule: schedule, logs: [DoseRecord(scheduledDate: given, status: .given, givenAt: given)]))
    }

    private func mochiSections(now: Date, fleaLogs: [DoseRecord] = [], recentLimit: Int = CareMedical.recentLimit, includesSchedule: Bool = true) -> CareMedicalSections {
        let records = [VaccineRecord(type: .coreCombination, date: date(2026, 3, 12, 10)), VaccineRecord(type: .rabies, date: date(2026, 3, 12, 10))]
        let steps = Vaccines.plan(profile: mochiProfile, records: records, now: now, calendar: calendar).steps
        return CareMedical.sections(
            courses: [flea(extraLogs: fleaLogs), deworming, coreVaccine, rabies],
            vaccineSteps: steps,
            includesSchedule: includesSchedule,
            recentLimit: recentLimit,
            now: now,
            calendar: calendar
        )
    }

    @Test func mochiHasOneTreatmentDueToday() {
        let sections = mochiSections(now: date(2026, 12, 26, 9, 41))
        #expect(sections.hasTreatments)
        #expect(sections.today.count == 1)
        #expect(sections.today.first?.course.id == fleaID)
        #expect(sections.today.first?.occurrence.scheduledDate == date(2026, 12, 26, 8))
        #expect(sections.today.first?.occurrence.state == .due)
        #expect(sections.today.first?.emphasis == CareDoseEmphasis.none)
        #expect(sections.pendingCount == 1)
        #expect(sections.overdueCount == 0)
        #expect(CareMedical.bannerTitle(sections, comfortCare: false) == "1 treatment due today")
    }

    @Test func aDoseLaterTodayIsStillListedUnderToday() {
        let sections = mochiSections(now: date(2026, 12, 26, 6, 30))
        #expect(sections.today.map(\.occurrence.state) == [.upcoming])
        #expect(sections.pendingCount == 1)
        #expect(CareMedical.bannerTitle(sections, comfortCare: false) == "1 treatment due today")
    }

    @Test func comingUpIsOrderedByDateAndAddsTheNextVaccinePlanStep() {
        let sections = mochiSections(now: date(2026, 12, 26, 9, 41))
        #expect(sections.comingUp.map(\.id) == [
            "course.\(dewormID.uuidString)",
            "course.\(fleaID.uuidString)",
            "course.\(rabiesID.uuidString)",
            "step.core.adultBooster.1"
        ])
        #expect(sections.comingUp.map(\.date) == [date(2027, 1, 15, 9), date(2027, 1, 26, 8), date(2027, 3, 12, 10), date(2029, 3, 12)])
    }

    @Test func anOwnerEnteredVaccineScheduleReplacesThePlanStepOfTheSameType() {
        let sections = mochiSections(now: date(2026, 12, 26, 9, 41))
        let rabiesRows = sections.comingUp.filter { row in
            switch row.item {
            case .course(let course): course.vaccineType == .rabies && course.kind == .vaccine
            case .vaccineStep(let step): step.vaccine == .rabies
            }
        }
        #expect(rabiesRows.count == 1)
    }

    @Test func planStepsAppearOnlyForVaccineTypesThatHaveALoggedDose() {
        let now = date(2026, 12, 27, 9, 41)
        let puppy = PetProfile(species: .dog, sex: .male, birthDate: date(2026, 7, 27), weightKg: 7.8, region: .mainlandChina, lifestyle: .both)
        let records = [VaccineRecord(type: .coreCombination, date: date(2026, 9, 8, 10)), VaccineRecord(type: .coreCombination, date: date(2026, 10, 6, 10))]
        let plan = Vaccines.plan(profile: puppy, records: records, now: now, calendar: calendar)
        #expect(plan.steps.contains { $0.vaccine == .rabies && $0.state == .dueNow })
        let sections = CareMedical.sections(courses: [], vaccineSteps: plan.steps, now: now, calendar: calendar)
        #expect(sections.comingUp.map(\.id) == ["step.core.series.3"])

        let none = Vaccines.plan(profile: puppy, records: [], now: now, calendar: calendar)
        #expect(CareMedical.sections(courses: [], vaccineSteps: none.steps, now: now, calendar: calendar).comingUp.isEmpty)
    }

    @Test func recentlyShowsTheLatestResolvedDosesIncludingTheLateAndMissedOnes() {
        let short = mochiSections(now: date(2026, 12, 26, 9, 41))
        #expect(short.recent.count == CareMedical.recentLimit)
        #expect(short.recent.map(\.occurrence.state) == [.given, .givenLate(daysLate: 3), .given, .given])
        #expect(short.recent.map(\.occurrence.scheduledDate) == [date(2026, 11, 26, 8), date(2026, 10, 26, 8), date(2026, 9, 26, 8), date(2026, 8, 26, 8)])

        let long = mochiSections(now: date(2026, 12, 26, 9, 41), recentLimit: 8)
        #expect(Array(long.recent.map(\.occurrence.state).prefix(7)) == [.given, .givenLate(daysLate: 3), .given, .given, .given, .missed, .given])
        #expect(long.recent.first { $0.occurrence.state == .missed }?.emphasis == .missed)
    }

    @Test func aDoseFromAnEarlierDayComesFirstAndIsMarkedOverdue() {
        let sections = mochiSections(now: date(2026, 12, 27, 9, 41))
        #expect(sections.today.count == 1)
        #expect(sections.today.first?.emphasis == .overdue(days: 1))
        #expect(sections.today.first?.occurrence.scheduledDate == date(2026, 12, 26, 8))
        #expect(sections.overdueCount == 1)
        #expect(CareMedical.bannerTitle(sections, comfortCare: false) == "1 treatment overdue")
    }

    @Test func loggingTheDueDoseMovesItToRecently() {
        let now = date(2026, 12, 26, 9, 50)
        let given = DoseRecord(scheduledDate: date(2026, 12, 26, 8), status: .given, givenAt: date(2026, 12, 26, 9, 45))
        let sections = mochiSections(now: now, fleaLogs: [given])
        #expect(sections.today.isEmpty)
        #expect(CareMedical.bannerTitle(sections, comfortCare: false) == "Nothing due today")
        #expect(sections.recent.first?.occurrence.state == .given)
        #expect(sections.recent.first?.occurrence.scheduledDate == date(2026, 12, 26, 8))

        let skipped = DoseRecord(scheduledDate: date(2026, 12, 26, 8), status: .skipped, skipReason: .ranOut)
        let afterSkip = mochiSections(now: now, fleaLogs: [skipped])
        #expect(afterSkip.today.isEmpty)
        #expect(afterSkip.recent.first?.occurrence.state == .skipped)
        #expect(afterSkip.recent.first?.occurrence.skipReason == .ranOut)
    }

    @Test func aMissedDoseTodayIsListedBeforeTheOneThatIsDue() {
        let id = UUID()
        let schedule = TreatmentSchedule(id: id, kind: .medicine, frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2), startDate: date(2026, 12, 25, 8), minutesOfDay: [480, 1200], isComfortCare: true)
        let course = CareCourse(id: id, name: "Pain relief", summary: "1 tablet", course: TreatmentCourse(schedule: schedule))
        let sections = CareMedical.sections(courses: [course], vaccineSteps: [], now: date(2026, 12, 26, 21), calendar: calendar)
        #expect(sections.today.map(\.occurrence.state) == [.missed, .due])
        #expect(sections.today.map(\.emphasis) == [.missed, .none])
        #expect(sections.pendingCount == 1)
        #expect(sections.recent.map(\.occurrence.state) == [.missed, .missed])
        #expect(sections.comingUp.first?.date == date(2026, 12, 27, 8))
        #expect(CareMedical.bannerTitle(sections, comfortCare: true) == "1 comfort medicine due today")
        #expect(CareText.badge(for: .missed, gentle: true).text == "Not logged")
        #expect(CareText.badge(for: .missed, gentle: false).text == "Missed")
    }

    @Test func aRememberedPetKeepsHistoryWithoutASchedule() {
        let sections = mochiSections(now: date(2026, 12, 26, 9, 41), recentLimit: 20, includesSchedule: false)
        #expect(sections.today.isEmpty)
        #expect(sections.comingUp.isEmpty)
        #expect(sections.recent.count == 12)
        #expect(sections.recent.allSatisfy { $0.occurrence.state.isResolved })
    }

    @Test func noTreatmentsGivesTheEmptyState() {
        let sections = CareMedical.sections(courses: [], vaccineSteps: [], now: date(2026, 12, 26, 9, 41), calendar: calendar)
        #expect(!sections.hasTreatments)
        #expect(sections.today.isEmpty && sections.comingUp.isEmpty && sections.recent.isEmpty)
        #expect(CareMedical.bannerTitle(sections, comfortCare: false) == "Nothing due today")
    }

    @Test func doseStripMarksCoverEveryState() {
        let given = CareDoseStrip.mark(for: .given)
        #expect(given.symbol == "checkmark" && given.tone == .ok && given.isFilled && given.label == "given")
        let late = CareDoseStrip.mark(for: .givenLate(daysLate: 3))
        #expect(late.symbol == "circle.fill" && late.tone == .caution && late.isFilled && late.label == "given 3 days late")
        #expect(CareDoseStrip.mark(for: .givenLate(daysLate: 1)).label == "given 1 day late")
        let missed = CareDoseStrip.mark(for: .missed)
        #expect(missed.symbol == "xmark" && missed.tone == .caution && !missed.isFilled && missed.label == "missed")
        let skipped = CareDoseStrip.mark(for: .skipped)
        #expect(skipped.symbol == "minus" && skipped.tone == .neutral && skipped.label == "skipped")
        let due = CareDoseStrip.mark(for: .due)
        #expect(due.symbol == "circle" && due.tone == .medical && due.isFilled && due.label == "due")
        let upcoming = CareDoseStrip.mark(for: .upcoming)
        #expect(upcoming.symbol == "circle" && upcoming.tone == .medical && !upcoming.isFilled && upcoming.label == "coming up")
    }

    @Test func doseStripForMochiEndsWithTheLateAndDueDoses() {
        let now = date(2026, 12, 26, 9, 41)
        let course = flea().course
        let occurrences = TreatmentScheduling.lastOccurrences(schedule: course.schedule, logs: course.logs, count: 6, now: now, calendar: calendar)
        #expect(occurrences.map { CareDoseStrip.mark(for: $0.state).symbol } == ["checkmark", "checkmark", "checkmark", "circle.fill", "checkmark", "circle"])
        #expect(occurrences.map { CareDoseStrip.label(for: $0, frequency: course.schedule.frequency) } == occurrences.map { CareFmt.month($0.scheduledDate) })
        let yearStart = date(2026, 1, 1)
        let adherence = TreatmentScheduling.adherence(schedule: course.schedule, logs: course.logs, from: yearStart, to: now, now: now, calendar: calendar)
        #expect(CareDoseStrip.adherenceSentence(adherence) == "9 of 11 doses on time this year.")
        let summary = CareDoseStrip.summary(occurrences, frequency: course.schedule.frequency)
        #expect(summary.contains("given 3 days late"))
        #expect(summary.hasSuffix("due"))
    }

    @Test func adherenceSentenceHandlesNoneAndOne() {
        let none = AdherenceSummary(from: .distantPast, to: .now, givenOnTime: 0, givenLate: 0, skipped: 0, skippedOnVetAdvice: 0, missed: 0, pending: 1)
        #expect(CareDoseStrip.adherenceSentence(none) == "No doses to count yet this year.")
        let one = AdherenceSummary(from: .distantPast, to: .now, givenOnTime: 1, givenLate: 0, skipped: 0, skippedOnVetAdvice: 0, missed: 0, pending: 0)
        #expect(CareDoseStrip.adherenceSentence(one) == "1 of 1 dose on time this year.")
    }

    @Test func theLogSheetResolvesWhichDoseItAppliesTo() {
        let course = flea().course
        let due = date(2026, 12, 26, 8)
        #expect(CareDoseTarget.resolve(course: course, requested: due, now: date(2026, 12, 26, 9, 41), calendar: calendar) == due)
        #expect(CareDoseTarget.resolve(course: course, requested: date(2026, 12, 26, 9, 41), now: date(2026, 12, 26, 9, 41), calendar: calendar) == due)
        #expect(CareDoseTarget.resolve(course: course, requested: date(2026, 12, 27, 13), now: date(2026, 12, 27, 13), calendar: calendar) == due)
        #expect(CareDoseTarget.resolve(course: course, requested: date(2026, 10, 26, 8), now: date(2026, 12, 26, 9, 41), calendar: calendar) == date(2026, 10, 26, 8))
        let early = date(2026, 12, 26, 6)
        #expect(CareDoseTarget.resolve(course: course, requested: early, now: early, calendar: calendar) == due)
        let idle = date(2026, 12, 20, 12)
        #expect(CareDoseTarget.resolve(course: deworming.course, requested: idle, now: idle, calendar: calendar) == idle)
    }

    @Test func theLogSheetNamesTheScheduledTimeItAppliesTo() {
        let now = date(2026, 12, 27, 9, 41)
        let today = CareDoseTarget.statusText(state: .due, target: date(2026, 12, 27, 8), givenAt: nil, now: now, calendar: calendar)
        #expect(today == "Due today, \(CareFmt.time(date(2026, 12, 27, 8)))")
        let overdue = CareDoseTarget.statusText(state: .due, target: date(2026, 12, 26, 8), givenAt: nil, now: now, calendar: calendar)
        #expect(overdue == "Was due yesterday, \(CareFmt.time(date(2026, 12, 26, 8)))")
        let missed = CareDoseTarget.statusText(state: .missed, target: date(2026, 12, 26, 8), givenAt: nil, now: now, calendar: calendar)
        #expect(missed.hasPrefix("Was due yesterday"))
    }

    @Test func treatmentStatusDescribesDueOverdueAndStopped() {
        let course = flea().course
        let due = TreatmentStatus.make(course: course, kind: .parasite, clinic: "", readOnly: false, now: date(2026, 12, 26, 9, 41), calendar: calendar)
        #expect(due.title == "Due today, \(CareFmt.time(date(2026, 12, 26, 8)))")
        #expect(due.message.hasPrefix("Last given"))
        #expect(due.message.hasSuffix("30 days ago."))
        #expect(due.tone == .medical)
        let overdue = TreatmentStatus.make(course: course, kind: .parasite, clinic: "", readOnly: false, now: date(2026, 12, 28, 9, 41), calendar: calendar)
        #expect(overdue.title.hasPrefix("Overdue since"))
        #expect(overdue.tone == .caution)
        var stopped = course
        stopped.schedule.isActive = false
        let paused = TreatmentStatus.make(course: stopped, kind: .parasite, clinic: "", readOnly: false, now: date(2026, 12, 26, 9, 41), calendar: calendar)
        #expect(paused.title == "Stopped")
        let next = TreatmentStatus.make(course: deworming.course, kind: .parasite, clinic: "", readOnly: false, now: date(2026, 12, 26, 9, 41), calendar: calendar)
        #expect(next.title.hasPrefix("Next due"))
        #expect(next.message == "No dose logged yet.")
    }

    @Test func rabiesBasisThatNeedsVerificationIsWordedAsALocalRule() {
        let basis = VaccineBasis.rabiesMainlandChinaDogs(firstDoseAtMonths: 3, boosterEveryYears: 1)
        #expect(CareVaccineText.basisNeedsLocalCheck(basis))
        #expect(CareVaccineText.basis(basis).contains("check your local rule"))
        #expect(!CareVaccineText.basis(basis).contains("3"))
        let step = VaccineStep(id: "rabies.first", kind: .rabiesFirstDose, vaccine: .rabies, doseNumber: 1, state: .dueNow, dueWindow: DateWindow(earliest: date(2026, 10, 27)), basis: basis, references: [.chinaAnimalEpidemicPreventionLaw])
        #expect(VaccineStepBadge.make(for: step)?.text == "Check now")
        #expect(CareVaccineText.timing(step, now: date(2026, 12, 26), calendar: calendar) == "May be due now")
        let ask = VaccineStep(id: "core.firstBooster", kind: .coreFirstBooster, vaccine: .coreCombination, state: .askVet, discussFrom: date(2026, 12, 1), basis: .coreFirstBooster(considerFromWeeks: 26), references: [.wsava2024Vaccination])
        #expect(CareVaccineText.timing(ask, now: date(2026, 12, 26), calendar: calendar) == nil)
        #expect(CareVaccineText.title(ask, species: .dog).hasPrefix("Ask your vet"))
    }
}
