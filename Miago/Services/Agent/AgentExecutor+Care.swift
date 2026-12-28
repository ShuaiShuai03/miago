import Foundation
import MiagoKit
import SwiftData

extension AgentExecutor {
    private static func defaultMinutes(_ count: Int) -> [Int] {
        switch count {
        case 1: [480]
        case 2: [480, 1200]
        case 3: [480, 840, 1200]
        case 4: [480, 720, 960, 1200]
        default: (0..<count).map { $0 * (1440 / count) }
        }
    }

    private func requestedFrequency(_ action: AgentAction, current: Frequency?) -> Frequency? {
        let unit = action.text("every").flatMap(FrequencyUnit.init(rawValue:))
        let interval = action.integer("interval")
        let times = action.integer("times_per_day")
        guard unit != nil || interval != nil || times != nil else { return nil }
        return Frequency(
            unit: unit ?? current?.unit ?? .day,
            interval: min(max(interval ?? (unit == nil ? current?.interval ?? 1 : 1), 1), 120),
            timesPerDay: min(max(times ?? (unit == nil ? current?.timesPerDay ?? 1 : 1), 1), 12)
        )
    }

    private func statedMinutes(_ action: AgentAction) -> [Int] {
        [action.minuteOfDay("time"), action.minuteOfDay("second_time")].compactMap { $0 }
    }

    private func checkAmount(_ amount: Double, unit: String) throws {
        guard DoseGuard.states(amount: amount, unit: unit, in: message) else {
            throw AgentRefusal(String(localized: "Miago only records a medicine dose exactly as you state it, with its amount and unit."), link: .sheet(.addTreatment(nil)))
        }
    }

    private func checkStated(_ text: String) throws {
        guard message.localizedCaseInsensitiveContains(text) else {
            throw AgentRefusal(String(localized: "Write the medicine’s name yourself, exactly as on its label."), link: .sheet(.addTreatment(nil)))
        }
    }

    private func checkNotMedicine(_ texts: [String?], pet: Pet) throws {
        let known = (pet.treatments ?? []).filter(\.isDosed).map(\.name)
        if texts.compactMap({ $0 }).contains(where: { DoseGuard.namesMedicine($0, known: known) }) {
            throw AgentRefusal(String(localized: "That sounds like a medicine. Ask to add it as a medicine, with its name and how often."), link: .sheet(.addTreatment(.medicine)))
        }
    }

    private func treatmentDetail(_ treatment: Treatment) -> String {
        let parts = [treatment.doseSummary, treatment.frequency.label, treatment.minutesOfDay.map { Fmt.time(minuteOfDay: $0) }.joined(separator: ", ")]
        return parts.filter { !$0.isEmpty }.joined(separator: " · ")
    }

    private func treatmentItem(_ action: AgentAction) throws -> (Treatment, Pet) {
        try item(action, { pet in (pet.treatments ?? []).sorted { ($0.isActive ? 0 : 1, $0.createdAt) < ($1.isActive ? 0 : 1, $1.createdAt) } }, newest: { $0.max { $0.createdAt < $1.createdAt } }, names: { [$0.name] })
    }

    func applyTreatment(_ action: AgentAction) throws -> AgentActivity {
        switch action.kind {
        case .addTreatment:
            return try addTreatment(action)
        case .editTreatment:
            return try editTreatment(action)
        case .deleteTreatment:
            let (treatment, pet) = try treatmentItem(action)
            let name = treatment.name
            context.delete(treatment)
            return .done(String(localized: "Deleted \(name) for \(pet.name)"), String(localized: "Its dose records were deleted too."))
        case .logDose:
            let (treatment, pet) = try treatmentItem(action)
            let requested = action.text("date") == nil ? nil : try day(action)
            let scheduled: Date
            switch DoseLogGuard.scheduledDate(schedule: treatment.schedule, logs: treatment.doseRecords, day: requested, now: now, calendar: calendar) {
            case .success(let date): scheduled = date
            case .failure(.notActive): throw AgentRefusal(String(localized: "\(treatment.name) is stopped, so no dose can be logged."), link: .route(.treatmentDetail(treatment.id)))
            case .failure(.alreadyLogged): throw AgentRefusal(String(localized: "This dose of \(treatment.name) is already logged. Miago won’t log it twice."), link: .route(.treatmentDetail(treatment.id)))
            case .failure(.nothingDue): throw AgentRefusal(String(localized: "No dose of \(treatment.name) is due, so nothing was logged."), link: .route(.treatmentDetail(treatment.id)))
            }
            let status = action.text("status").flatMap(DoseStatus.init(rawValue:)) ?? .given
            let givenAt = calendar.isDate(scheduled, inSameDayAs: now) ? now : scheduled
            CareActions.logDose(for: treatment, scheduled: scheduled, status: status, givenAt: givenAt, skipReason: action.text("skip_reason").flatMap(SkipReason.init(rawValue:)), note: action.text("note") ?? "", in: context, now: now, calendar: calendar)
            let title = status == .given ? String(localized: "Logged \(treatment.name) as given to \(pet.name)") : String(localized: "Logged \(treatment.name) as skipped for \(pet.name)")
            return .done(title, Fmt.dayAndTime(scheduled, now: now), link: .route(.treatmentDetail(treatment.id)))
        case .editDose:
            return try editDose(action)
        case .deleteDose:
            let (dose, pet) = try doseItem(action)
            let detail = "\(dose.treatment?.name ?? "") · \(Fmt.dayAndTime(dose.scheduledDate, now: now))"
            context.delete(dose)
            return .done(String(localized: "Deleted a dose record for \(pet.name)"), detail)
        default:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        }
    }

    private func doseItem(_ action: AgentAction) throws -> (DoseLog, Pet) {
        try item(action, { pet in (pet.treatments ?? []).flatMap { $0.doses ?? [] }.sorted { $0.scheduledDate > $1.scheduledDate } }, names: { [$0.treatment?.name ?? "", AgentRecords.day($0.scheduledDate)] })
    }

    private func editDose(_ action: AgentAction) throws -> AgentActivity {
        let (dose, pet) = try doseItem(action)
        guard let treatment = dose.treatment else { throw AgentRefusal(String(localized: "Miago couldn’t tell which entry you mean.")) }
        let link = AgentLink.route(.treatmentDetail(treatment.id))
        let status = action.text("status").flatMap(DoseStatus.init(rawValue:)) ?? dose.status
        let skipReason = action.text("skip_reason").flatMap(SkipReason.init(rawValue:)) ?? dose.skipReason
        let note = action.text("note") ?? dose.note
        var givenAt = dose.givenAt ?? (status == .given ? dose.scheduledDate : nil)
        let minute = action.minuteOfDay("time")
        if minute != nil || action.text("date") != nil {
            if let minute, !DoseGuard.states(minuteOfDay: minute, in: message) {
                throw AgentRefusal(String(localized: "State the time the dose was given, or change it yourself."), link: link)
            }
            let base = givenAt ?? dose.scheduledDate
            let day = action.text("date") == nil ? base : try day(action)
            let moved = Fmt.date(on: day, minuteOfDay: minute ?? Fmt.minuteOfDay(base, calendar: calendar), calendar: calendar)
            guard moved <= now else { throw AgentRefusal(String(localized: "That date is in the future.")) }
            givenAt = moved
        }
        let unchanged = status == dose.status && note == dose.note
            && (status == .given ? givenAt == dose.givenAt : skipReason == dose.skipReason)
        guard !unchanged else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
        CareActions.logDose(for: treatment, scheduled: dose.scheduledDate, status: status, givenAt: givenAt, skipReason: skipReason, note: note, in: context, now: now, calendar: calendar)
        let state = status == .given ? String(localized: "Given \(Fmt.dayAndTime(givenAt ?? dose.scheduledDate, now: now))") : String(localized: "Skipped")
        return .done(String(localized: "Changed a dose record for \(pet.name)"), "\(treatment.name) · \(state)", link: link)
    }

    private func addTreatment(_ action: AgentAction) throws -> AgentActivity {
        let pet = try pet(action)
        guard let kind = action.text("kind").flatMap(TreatmentKind.init(rawValue:)) else {
            throw AgentRefusal(String(localized: "Tell me if this is a medicine, parasite care, a vaccine or a vet visit."), link: .sheet(.addTreatment(nil)))
        }
        let vaccine = action.text("vaccine").flatMap(VaccineType.init(rawValue:)) ?? .other
        let fallbackName = kind == .vetVisit ? String(localized: "Vet visit") : kind == .vaccine ? String(localized: "Vaccine") : ""
        let name = action.text("name") ?? fallbackName
        guard !name.isEmpty else { throw AgentRefusal(String(localized: "Tell me the name of the treatment."), link: .sheet(.addTreatment(kind))) }
        let isDosed = kind == .medicine || kind == .parasite
        if isDosed { try checkStated(name) }
        if (pet.treatments ?? []).contains(where: { $0.isActive && $0.kind == kind && $0.name.localizedCaseInsensitiveCompare(name) == .orderedSame }) {
            throw AgentRefusal(String(localized: "\(name) is already on \(pet.name)’s schedule. Ask to change it instead."))
        }
        let amount = action.number("amount")
        let unit = action.text("unit") ?? ""
        if amount != nil || !unit.isEmpty {
            guard let amount else {
                throw AgentRefusal(String(localized: "Miago only records a medicine dose exactly as you state it, with its amount and unit."), link: .sheet(.addTreatment(kind)))
            }
            try checkAmount(amount, unit: unit)
        }
        let requested = requestedFrequency(action, current: nil)
        let stated = DoseGuard.statedFrequency(in: message)
        if !isDosed {
            try checkNotMedicine([action.text("name"), action.text("note"), action.text("form")], pet: pet)
            if amount != nil || !unit.isEmpty { try checkNotMedicine(["medicine"], pet: pet) }
            if let often = requested ?? stated, often.unit == .day || often.unit == .week {
                guard stated == often, let given = action.text("name") else {
                    throw AgentRefusal(String(localized: "A daily or weekly reminder needs the name and how often, in your own words."), link: .sheet(.addTreatment(kind)))
                }
                try checkStated(given)
            }
        }
        let frequency: Frequency
        if isDosed {
            guard let stated, requested == nil || requested == stated else {
                throw AgentRefusal(String(localized: "Tell me how often to give it, for example “twice a day”, or add it yourself."), link: .sheet(.addTreatment(kind)))
            }
            frequency = stated
        } else {
            frequency = requested ?? stated ?? .once
        }
        let start = try future(action, "start") ?? now
        let treatment = Treatment(kind: kind, name: name, frequency: frequency, startDate: calendar.startOfDay(for: start))
        treatment.vaccineType = vaccine
        if let amount {
            treatment.doseAmount = amount
            treatment.doseUnit = unit
        }
        treatment.form = action.text("form") ?? ""
        treatment.withFood = action.flag("with_food") ?? false
        let times = statedMinutes(action).filter { DoseGuard.states(minuteOfDay: $0, in: message) }
        let count = frequency.unit == .day ? frequency.timesPerDay : 1
        treatment.minutesOfDay = times.count == count ? times.sorted() : Self.defaultMinutes(count)
        treatment.endDate = try future(action, "end")
        treatment.note = action.text("note") ?? ""
        treatment.prescriber = action.text("prescriber") ?? ""
        treatment.clinic = action.text("clinic") ?? ""
        if isDosed, action.flag("time_sensitive") == false { try requireIntent(.disable) }
        treatment.isTimeSensitive = action.flag("time_sensitive") ?? true
        treatment.isComfortCare = pet.status == .comfortCare && treatment.isDosed
        treatment.pet = pet
        context.insert(treatment)
        return .done(String(localized: "Added \(name) for \(pet.name)"), treatmentDetail(treatment), link: .route(.treatmentDetail(treatment.id)))
    }

    private func editTreatment(_ action: AgentAction) throws -> AgentActivity {
        let (treatment, pet) = try treatmentItem(action)
        let link = AgentLink.route(.treatmentDetail(treatment.id))
        if !treatment.isDosed {
            try checkNotMedicine([action.text("name"), action.text("note"), action.text("form")], pet: pet)
        }
        if let name = action.text("name"), name != treatment.name {
            if treatment.isDosed { try checkStated(name) }
            treatment.name = name
        }
        let amount = action.number("amount")
        let unit = action.text("unit")
        if (amount != nil && amount != treatment.doseAmount) || (unit != nil && unit != treatment.doseUnit) {
            let newAmount = amount ?? treatment.doseAmount
            let newUnit = unit ?? treatment.doseUnit
            try checkAmount(newAmount, unit: newUnit)
            treatment.doseAmount = newAmount
            treatment.doseUnit = newUnit
        }
        if let frequency = requestedFrequency(action, current: treatment.frequency), frequency != treatment.frequency {
            if treatment.isDosed || frequency.unit == .day || frequency.unit == .week, DoseGuard.statedFrequency(in: message) != frequency {
                throw AgentRefusal(String(localized: "Miago only changes how often a medicine is given when you state it."), link: link)
            }
            treatment.frequency = frequency
            let count = frequency.unit == .day ? frequency.timesPerDay : 1
            if treatment.minutesOfDay.count != count {
                treatment.minutesOfDay = Self.defaultMinutes(count)
            }
        }
        let times = statedMinutes(action).sorted()
        if !times.isEmpty, times != treatment.minutesOfDay {
            if treatment.isDosed {
                let count = treatment.frequency.unit == .day ? treatment.frequency.timesPerDay : 1
                guard times.count == count, times.allSatisfy({ treatment.minutesOfDay.contains($0) || DoseGuard.states(minuteOfDay: $0, in: message) }) else {
                    throw AgentRefusal(String(localized: "State every time of day this medicine is given, or change it yourself."), link: link)
                }
            }
            treatment.minutesOfDay = times
        }
        if let form = action.text("form") { treatment.form = form }
        if let withFood = action.flag("with_food") { treatment.withFood = withFood }
        if let start = try future(action, "start").map({ calendar.startOfDay(for: $0) }) {
            if treatment.isDosed, start > calendar.startOfDay(for: now), start > treatment.startDate { try requireIntent(.stop) }
            treatment.startDate = start
        }
        if let end = try future(action, "end") {
            if treatment.isDosed, treatment.endDate.map({ end < $0 }) ?? true { try requireIntent(.stop) }
            treatment.endDate = end
        }
        if let note = action.text("note") { treatment.note = note }
        if let prescriber = action.text("prescriber") { treatment.prescriber = prescriber }
        if let clinic = action.text("clinic") { treatment.clinic = clinic }
        if let sensitive = action.flag("time_sensitive") {
            if treatment.isDosed, !sensitive, treatment.isTimeSensitive { try requireIntent(.disable) }
            treatment.isTimeSensitive = sensitive
        }
        if let active = action.flag("active") {
            if !active, treatment.isActive, treatment.isDosed { try requireIntent(.stop) }
            treatment.isActive = active
        }
        guard context.hasChanges else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
        let title = treatment.isActive ? String(localized: "Changed \(treatment.name) for \(pet.name)") : String(localized: "Stopped \(treatment.name) for \(pet.name)")
        return .done(title, treatmentDetail(treatment), link: link)
    }

    func applySnack(_ action: AgentAction) throws -> AgentActivity {
        let snackLink = AgentLink.sheet(.addSnack(planItem: nil))
        func kcal() throws -> Double? {
            guard let value = action.number("kcal") else { return nil }
            guard value >= 0, value <= 2_000 else { throw AgentRefusal(String(localized: "That calorie figure doesn’t look right.")) }
            return value
        }
        func snackItem() throws -> (SnackItem, Pet) {
            try item(action, { $0.sortedSnackItems }, newest: { $0.max { $0.createdAt < $1.createdAt } }, names: { [$0.name] })
        }
        func planned() throws -> (SnackPlanItem, Pet) {
            try item(action, { $0.sortedSnackPlan }, newest: { _ in nil }, names: { [$0.title, $0.snackName, AgentRecords.time($0.minuteOfDay)] })
        }
        switch action.kind {
        case .addSnack:
            let pet = try pet(action)
            let value = try kcal() ?? 0
            let item = SnackItem(name: action.text("name") ?? "", kcalPerPiece: value, kcalSourceNote: value > 0 ? String(localized: "from the pack") : "")
            item.pieceName = action.text("piece") ?? ""
            item.pet = pet
            context.insert(item)
            return .done(String(localized: "Added a snack for \(pet.name)"), "\(item.name) · \(Fmt.kcal(value))")
        case .editSnack:
            let (item, pet) = try snackItem()
            if let name = action.text("name") { item.name = name }
            if let value = try kcal() { item.kcalPerPiece = value }
            if let piece = action.text("piece") { item.pieceName = piece }
            return .done(String(localized: "Changed a snack for \(pet.name)"), "\(item.name) · \(Fmt.kcal(item.kcalPerPiece))")
        case .deleteSnack:
            let (item, pet) = try snackItem()
            let name = item.name
            context.delete(item)
            return .done(String(localized: "Deleted a snack for \(pet.name)"), name)
        case .logSnack:
            let pet = try pet(action)
            let pieces = min(max(action.number("pieces") ?? 1, 0.25), 100)
            let wanted = action.text("item") ?? action.text("name") ?? ""
            let known = records.find(wanted, among: pet.sortedSnackItems, names: { [$0.name] })
            let name = known?.name ?? action.text("name") ?? ""
            guard let total = try kcal() ?? known.map({ max(0, $0.kcalPerPiece) * pieces }), !name.isEmpty else {
                throw AgentRefusal(String(localized: "Tell me the calories, or add the snack to the list first."), link: snackLink)
            }
            CareActions.logSnack(name: name, pieces: pieces, kcal: total, for: pet, in: context)
            return .done(String(localized: "Logged a snack for \(pet.name)"), "\(name) × \(Fmt.number(pieces, maxFraction: 2)) · \(Fmt.kcal(total))")
        case .deleteSnackLog:
            let (log, pet) = try item(action, { pet in (pet.snackLogs ?? []).sorted { $0.date > $1.date } }, names: { [$0.name, AgentRecords.day($0.date)] })
            let detail = "\(log.name) · \(Fmt.day(log.date))"
            context.delete(log)
            return .done(String(localized: "Deleted a snack entry for \(pet.name)"), detail)
        case .addPlannedSnack:
            let pet = try pet(action)
            guard let minute = action.minuteOfDay("time") else { throw AgentRefusal(String(localized: "Tell me what time to plan it for.")) }
            let item = SnackPlanItem(title: action.text("title") ?? String(localized: "Snack"), minuteOfDay: minute, approxKcal: try kcal() ?? 0, snackName: action.text("snack") ?? "")
            item.pet = pet
            context.insert(item)
            return .done(String(localized: "Planned a snack for \(pet.name)"), "\(item.title) · \(Fmt.time(minuteOfDay: minute))")
        case .editPlannedSnack:
            let (item, pet) = try planned()
            if let title = action.text("title") { item.title = title }
            if let minute = action.minuteOfDay("time") { item.minuteOfDay = minute }
            if let value = try kcal() { item.approxKcal = value }
            if let snack = action.text("snack") { item.snackName = snack }
            if let enabled = action.flag("enabled") { item.isEnabled = enabled }
            if let notify = action.flag("notify") { item.notify = notify }
            return .done(String(localized: "Changed a planned snack for \(pet.name)"), "\(item.title) · \(Fmt.time(minuteOfDay: item.minuteOfDay))")
        case .deletePlannedSnack:
            let (item, pet) = try planned()
            let detail = "\(item.title) · \(Fmt.time(minuteOfDay: item.minuteOfDay))"
            context.delete(item)
            return .done(String(localized: "Deleted a planned snack for \(pet.name)"), detail)
        default:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        }
    }

    private func routineDetail(_ routine: RoutineReminder) -> String {
        "\(routine.title) · \(routine.frequency.label) · \(Fmt.time(minuteOfDay: routine.minuteOfDay))"
    }

    private func routineItem(_ action: AgentAction) throws -> (RoutineReminder, Pet) {
        try item(action, { pet in (pet.routines ?? []).sorted { $0.createdAt < $1.createdAt } }, newest: { $0.max { $0.createdAt < $1.createdAt } }, names: { [$0.title, $0.kindRaw, $0.kind.label] })
    }

    private func configure(_ routine: RoutineReminder, with action: AgentAction) throws {
        if let title = action.text("title"), let pet = routine.pet ?? CurrentPet.resolve(pets, settings: settings) {
            try checkNotMedicine([title], pet: pet)
        }
        if routine.kind == .custom, let title = action.text("title") { routine.customTitle = title }
        if let frequency = requestedFrequency(action, current: routine.frequency) { routine.frequency = frequency }
        if let weekday = action.integer("weekday"), (1...7).contains(weekday) { routine.weekday = weekday }
        if routine.frequency.unit != .week { routine.weekday = nil }
        if let minute = action.minuteOfDay("time") { routine.minuteOfDay = minute }
        if let minutes = action.integer("minutes") { routine.durationMinutes = max(0, minutes) }
        if let notify = action.flag("notify") { routine.notify = notify }
        if let adapts = action.flag("adapts_to_log") { routine.adaptsToLog = adapts }
    }

    func applyRoutine(_ action: AgentAction) throws -> AgentActivity {
        switch action.kind {
        case .addRoutine:
            let pet = try pet(action)
            guard let kind = action.text("kind").flatMap(RoutineKind.init(rawValue:)) else {
                throw AgentRefusal(String(localized: "Miago couldn’t tell which reminder this is."), link: .sheet(.editRoutine(nil)))
            }
            if kind == .custom, action.text("title") == nil {
                throw AgentRefusal(String(localized: "Give the reminder a name."), link: .sheet(.editRoutine(nil)))
            }
            let suggestion = ReminderEngine.suggestedRoutines(profile: pet.profile, status: pet.status, now: now, calendar: calendar).first { $0.kind == kind }
            let routine = RoutineReminder(kind: kind, frequency: suggestion?.frequency ?? .weekly, minuteOfDay: suggestion?.minuteOfDay ?? 1140, weekday: suggestion?.weekday, durationMinutes: suggestion?.durationMinutes ?? 0)
            try configure(routine, with: action)
            if routine.frequency.unit == .week, routine.weekday == nil { routine.weekday = calendar.component(.weekday, from: now) }
            routine.pet = pet
            context.insert(routine)
            return .done(String(localized: "Added a reminder for \(pet.name)"), routineDetail(routine), link: .sheet(.editRoutine(routine.id)))
        case .editRoutine:
            let (routine, pet) = try routineItem(action)
            try configure(routine, with: action)
            if let enabled = action.flag("enabled") {
                routine.isEnabled = enabled
                if enabled { routine.snoozedUntil = nil }
            }
            guard context.hasChanges else { throw AgentRefusal(String(localized: "There was nothing to change.")) }
            let title = routine.isEnabled ? String(localized: "Changed a reminder for \(pet.name)") : String(localized: "Turned off a reminder for \(pet.name)")
            return .done(title, routineDetail(routine), link: .sheet(.editRoutine(routine.id)))
        case .deleteRoutine:
            let (routine, pet) = try routineItem(action)
            let detail = routineDetail(routine)
            context.delete(routine)
            return .done(String(localized: "Deleted a reminder for \(pet.name)"), detail)
        case .markDone:
            let (routine, pet) = try routineItem(action)
            CareActions.markDone(routine, for: pet, in: context, now: now)
            return .done(String(localized: "Marked done for \(pet.name)"), routine.title)
        case .undoDone:
            let (routine, pet) = try routineItem(action)
            CareActions.undoDone(routine, for: pet, in: context, now: now, calendar: calendar)
            return .done(String(localized: "Marked not done for \(pet.name)"), routine.title)
        case .snoozeRoutine:
            let (routine, pet) = try routineItem(action)
            let base = try future(action, "until_date") ?? (action.minuteOfDay("until_time") == nil ? calendar.date(byAdding: .day, value: 1, to: now) ?? now : now)
            var until = Fmt.date(on: base, minuteOfDay: action.minuteOfDay("until_time") ?? routine.minuteOfDay, calendar: calendar)
            if until <= now { until = calendar.date(byAdding: .day, value: 1, to: until) ?? until }
            CareActions.snooze(routine, until: until, in: context)
            return .done(String(localized: "Snoozed a reminder for \(pet.name)"), "\(routine.title) · \(Fmt.dayAndTime(until, now: now))")
        case .suggestRoutines:
            let pet = try pet(action)
            let missing = pet.missingSuggestedRoutines(now: now, calendar: calendar)
            guard !missing.isEmpty else { throw AgentRefusal(String(localized: "\(pet.name) already has the suggested reminders.")) }
            CareActions.addSuggestedRoutines(to: pet, in: context, now: now, calendar: calendar)
            return .done(String(localized: "Added suggested reminders for \(pet.name)"), Fmt.list(missing.map(\.kind.label)))
        default:
            throw AgentRefusal(String(localized: "There was nothing to change."))
        }
    }
}
