import Foundation
import MiagoKit
import SwiftData
import UIKit

enum SampleData {
    static func seed(_ name: String, into context: ModelContext, now: Date = .now) {
        switch name {
        case "audit":
            let mochi = makeMochi(now: now)
            let biscuit = makeBiscuit(now: now)
            let sunny = makeSunny(now: now)
            let luna = makeSunny(now: now)
            luna.name = "Luna"
            luna.status = .remembered
            luna.passedDate = day(-40, 12, 0, from: now)
            for (index, pet) in [mochi, biscuit, sunny, luna].enumerated() {
                pet.sortIndex = index
                context.insert(pet)
            }
            let check = SymptomCheckRecord(date: day(0, 9, 0, from: now), symptomIDs: ["vomiting"], duration: .today, urgency: .monitor)
            check.followUpDate = day(1, 9, 0, from: now)
            check.pet = mochi
            context.insert(check)
            let report = HealthAssessment.run(input: mochi.assessmentInput(), now: now, calendar: calendar)
            if let payload = try? report.encoded() {
                let record = AssessmentRecord(date: now, payload: payload, watchCount: report.counts.watch + report.counts.urgent, onTrackCount: report.counts.onTrack, missingCount: report.counts.notEnoughData)
                record.pet = mochi
                context.insert(record)
            }
        case "sample":
            let mochi = makeMochi(now: now)
            let biscuit = makeBiscuit(now: now)
            let sunny = makeSunny(now: now)
            for (index, pet) in [mochi, biscuit, sunny].enumerated() {
                pet.sortIndex = index
                context.insert(pet)
            }
        case "puppy":
            context.insert(makeBiscuit(now: now))
        case "senior":
            context.insert(makeSunny(now: now))
        case "cat":
            context.insert(makeMochi(now: now))
        default:
            break
        }
        try? context.save()
    }

    private static let calendar = Calendar.current

    private static func day(_ offset: Int, _ hour: Int = 9, _ minute: Int = 0, from now: Date) -> Date {
        let start = calendar.startOfDay(for: now)
        let shifted = calendar.date(byAdding: .day, value: offset, to: start) ?? start
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: shifted) ?? shifted
    }

    private static func years(_ value: Int, months: Int = 0, from now: Date) -> Date {
        let shifted = calendar.date(byAdding: DateComponents(year: -value, month: -months), to: now) ?? now
        return calendar.startOfDay(for: shifted)
    }

    private static func photo(_ asset: String) -> Data? {
        guard let image = UIImage(named: asset) else { return nil }
        return PhotoCodec.prepared(image, maxDimension: 1200)
    }

    private static func makeMochi(now: Date) -> Pet {
        let pet = Pet(name: "Mochi", species: .cat)
        pet.sex = .female
        pet.isNeutered = true
        pet.birthDate = years(3, months: 2, from: now)
        pet.homeDate = years(3, from: now)
        pet.region = .mainlandChina
        pet.lifestyle = .indoors
        pet.photo = photo("SampleMochi")
        pet.vetName = String(localized: "Dr Lin")
        pet.vetClinic = String(localized: "City Paws")
        pet.welcomeFinished = true
        pet.foodNote = String(localized: "Dry adult food twice daily")
        pet.weights = [
            WeightEntry(date: day(-60, 19, 30, from: now), kilograms: 4.3),
            WeightEntry(date: day(-28, 8, 15, from: now), kilograms: 4.5, note: String(localized: "After breakfast")),
            WeightEntry(date: day(-1, 19, 40, from: now), kilograms: 4.6)
        ]
        pet.bodyConditions = [BodyConditionEntry(date: day(-6, 10, 15, from: now), ribs: .needPressure, waist: .slight, tummy: .slightTuck, score: 6)]

        let fleaToday = day(0, 8, 0, from: now)
        let fleaStart = calendar.date(byAdding: .month, value: -11, to: fleaToday) ?? fleaToday
        let flea = Treatment(kind: .parasite, name: String(localized: "Flea and tick treatment"), frequency: .monthly, startDate: fleaStart)
        flea.doseAmount = 1
        flea.doseUnit = String(localized: "pipette")
        flea.form = String(localized: "Spot-on")
        flea.minutesOfDay = [480]
        flea.prescriber = String(localized: "Dr Lin")
        flea.clinic = String(localized: "City Paws")
        var fleaDoses: [DoseLog] = []
        for month in 0...10 {
            guard let scheduled = calendar.date(byAdding: .month, value: month, to: fleaStart) else { continue }
            if month == 4 { continue }
            let lateDays = month == 9 ? 3 : 0
            let given = calendar.date(byAdding: .day, value: lateDays, to: scheduled) ?? scheduled
            fleaDoses.append(DoseLog(scheduledDate: scheduled, status: .given, givenAt: calendar.date(byAdding: .hour, value: 1, to: given), loggedAt: given))
        }
        flea.doses = fleaDoses

        let deworm = Treatment(kind: .parasite, name: String(localized: "Deworming"), frequency: Frequency(unit: .month, interval: 3), startDate: day(20, 9, 0, from: now))
        deworm.doseUnit = String(localized: "tablet")
        deworm.form = String(localized: "Tablet")
        deworm.minutesOfDay = [540]

        let core = Treatment(kind: .vaccine, name: String(localized: "FPV, FHV and FCV"), frequency: .once, startDate: day(-289, 10, 0, from: now))
        core.vaccineType = .coreCombination
        core.clinic = String(localized: "City Paws")
        core.note = String(localized: "Booster")
        core.doses = [DoseLog(scheduledDate: core.startDate, status: .given, givenAt: core.startDate, loggedAt: core.startDate)]
        let rabies = Treatment(kind: .vaccine, name: String(localized: "Rabies"), frequency: .yearly, startDate: day(-289, 10, 0, from: now))
        rabies.vaccineType = .rabies
        rabies.clinic = String(localized: "City Paws")
        rabies.doses = [DoseLog(scheduledDate: rabies.startDate, status: .given, givenAt: rabies.startDate, loggedAt: rabies.startDate)]
        pet.treatments = [flea, deworm, core, rabies]

        let chicken = SnackItem(name: String(localized: "Freeze-dried chicken"), kcalPerPiece: 6, kcalSourceNote: String(localized: "from the pack"))
        let chew = SnackItem(name: String(localized: "Dental chew"), kcalPerPiece: 6, kcalSourceNote: String(localized: "from the pack"))
        let tuna = SnackItem(name: String(localized: "Tuna flakes"), kcalPerPiece: 4, kcalSourceNote: String(localized: "from the pack"))
        pet.snackItems = [chicken, chew, tuna]
        let morning = SnackPlanItem(title: String(localized: "Morning treat"), minuteOfDay: 480, approxKcal: 12, snackName: chicken.name)
        let evening = SnackPlanItem(title: String(localized: "Evening treat"), minuteOfDay: 1170, approxKcal: 10, snackName: tuna.name)
        pet.snackPlan = [morning, evening]
        var snackLogs = [
            SnackLog(date: day(0, 8, 10, from: now), name: chicken.name, pieces: 2, kcal: 12, planItemID: morning.id),
            SnackLog(date: day(0, 13, 30, from: now), name: chew.name, pieces: 1, kcal: 6)
        ]
        for offset in 1...6 {
            let heavy = offset != 3 && offset != 6
            snackLogs.append(SnackLog(date: day(-offset, 8, 5, from: now), name: chicken.name, pieces: heavy ? 4 : 2, kcal: heavy ? 24 : 12, planItemID: morning.id))
            snackLogs.append(SnackLog(date: day(-offset, 19, 35, from: now), name: tuna.name, pieces: heavy ? 4 : 3, kcal: heavy ? 16 : 12, planItemID: evening.id))
        }
        pet.snackLogs = snackLogs

        let brushing = RoutineReminder(kind: .brushing, frequency: .weekly, minuteOfDay: 1140, weekday: 7, durationMinutes: 5)
        let play = RoutineReminder(kind: .play, frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2), minuteOfDay: 1080, durationMinutes: 15)
        let nails = RoutineReminder(kind: .nailTrim, frequency: Frequency(unit: .week, interval: 3), minuteOfDay: 600, weekday: 1)
        let teeth = RoutineReminder(kind: .toothBrushing, frequency: .daily, minuteOfDay: 1260)
        let litter = RoutineReminder(kind: .litterBox, frequency: .daily, minuteOfDay: 450)
        let weigh = RoutineReminder(kind: .weighIn, frequency: Frequency(unit: .week, interval: 2), minuteOfDay: 1170)
        for routine in [brushing, play, nails, teeth, litter, weigh] { routine.wasSuggested = true }
        pet.routines = [brushing, play, nails, teeth, litter, weigh]
        pet.activities = [
            ActivityLog(date: day(-9, 19, 5, from: now), kind: .brushing, durationMinutes: 5),
            ActivityLog(date: day(-2, 18, 20, from: now), kind: .play, durationMinutes: 15),
            ActivityLog(date: day(-24, 10, 0, from: now), kind: .nailTrim),
            ActivityLog(date: day(0, 7, 35, from: now), kind: .litterBox),
            ActivityLog(date: day(-1, 21, 10, from: now), kind: .toothBrushing)
        ]

        let vomit = HealthEvent(date: day(0, 14, 10, from: now), kind: .symptom, title: String(localized: "Vomited once"), detail: String(localized: "Eating normally after"))
        vomit.symptomIDs = ["vomiting"]
        var events = [vomit]
        for offset in 0...6 {
            let appetite = HealthEvent(date: day(-offset, 8, 30, from: now), kind: .appetite)
            appetite.level = .normal
            events.append(appetite)
        }
        pet.healthEvents = events

        pet.memories = [
            Memory(date: years(3, from: now), caption: String(localized: "First day home"), photo: photo("SampleKitten"), isMilestone: true),
            Memory(date: day(-195, 16, 0, from: now), caption: String(localized: "Window watch"), photo: photo("SampleCat2")),
            Memory(date: day(-84, 12, 0, from: now), caption: String(localized: "Third birthday"), photo: photo("SampleMochi"), isMilestone: true)
        ]
        return pet
    }

    private static func makeBiscuit(now: Date) -> Pet {
        let pet = Pet(name: "Biscuit", species: .dog)
        pet.sex = .male
        pet.birthDate = years(0, months: 5, from: now)
        pet.homeDate = day(-32, 12, 0, from: now)
        pet.region = .mainlandChina
        pet.lifestyle = .both
        pet.photo = photo("SampleCorgi")
        pet.breedIDs = ["Q38783"]
        pet.breedSource = .owner
        pet.vetName = String(localized: "Dr Lin")
        pet.vetClinic = String(localized: "City Paws")
        pet.welcomeDone = ["quietSpace", "vetCheck", "keepFood", "startVaccines", "firstDeworming", "register", "firstWeighIn"]
        pet.weights = [
            WeightEntry(date: day(-30, 10, 0, from: now), kilograms: 6.1),
            WeightEntry(date: day(-14, 10, 0, from: now), kilograms: 7.0),
            WeightEntry(date: day(-2, 10, 0, from: now), kilograms: 7.8)
        ]
        let first = Treatment(kind: .vaccine, name: String(localized: "Puppy vaccine, first dose"), frequency: .once, startDate: day(-110, 10, 0, from: now))
        first.vaccineType = .coreCombination
        first.doses = [DoseLog(scheduledDate: first.startDate, status: .given, givenAt: first.startDate, loggedAt: first.startDate)]
        let second = Treatment(kind: .vaccine, name: String(localized: "Puppy vaccine, second dose"), frequency: .once, startDate: day(-82, 10, 0, from: now))
        second.vaccineType = .coreCombination
        second.doses = [DoseLog(scheduledDate: second.startDate, status: .given, givenAt: second.startDate, loggedAt: second.startDate)]
        let deworm = Treatment(kind: .parasite, name: String(localized: "Deworming"), frequency: .monthly, startDate: day(-88, 9, 0, from: now))
        deworm.doseUnit = String(localized: "tablet")
        deworm.form = String(localized: "Tablet")
        deworm.minutesOfDay = [540]
        deworm.doses = [-88, -58, -27].map { offset in
            let scheduled = day(offset, 9, 0, from: now)
            return DoseLog(scheduledDate: scheduled, status: .given, givenAt: scheduled, loggedAt: scheduled)
        }
        pet.treatments = [first, second, deworm]
        let training = SnackItem(name: String(localized: "Training treats"), kcalPerPiece: 3, kcalSourceNote: String(localized: "from the pack"))
        pet.snackItems = [training]
        pet.snackLogs = [SnackLog(date: day(0, 9, 15, from: now), name: training.name, pieces: 6, kcal: 19)]
        let walk = RoutineReminder(kind: .walk, frequency: Frequency(unit: .day, interval: 1, timesPerDay: 3), minuteOfDay: 750, durationMinutes: 20)
        let teeth = RoutineReminder(kind: .toothBrushing, frequency: .daily, minuteOfDay: 1230)
        let weigh = RoutineReminder(kind: .weighIn, frequency: Frequency(unit: .week, interval: 2), minuteOfDay: 600)
        pet.routines = [walk, teeth, weigh]
        pet.activities = [
            ActivityLog(date: day(0, 7, 40, from: now), kind: .walk, durationMinutes: 20),
            ActivityLog(date: day(-2, 20, 30, from: now), kind: .toothBrushing)
        ]
        pet.memories = [Memory(date: day(-32, 12, 0, from: now), caption: String(localized: "First day home"), photo: photo("SampleCorgi"), isMilestone: true)]
        return pet
    }

    private static func makeSunny(now: Date) -> Pet {
        let pet = Pet(name: "Sunny", species: .dog, status: .comfortCare)
        pet.sex = .female
        pet.isNeutered = true
        pet.birthDate = years(13, months: 1, from: now)
        pet.homeDate = years(13, from: now)
        pet.region = .mainlandChina
        pet.lifestyle = .both
        pet.photo = photo("SampleSunny")
        pet.breedIDs = ["Q38686"]
        pet.breedSource = .owner
        pet.vetName = String(localized: "Dr Lin")
        pet.vetClinic = String(localized: "City Paws")
        pet.welcomeFinished = true
        pet.lovedThings = [String(localized: "The river path"), String(localized: "Warm chicken"), String(localized: "Ear rubs")]
        pet.weights = [
            WeightEntry(date: day(-45, 10, 0, from: now), kilograms: 28.4),
            WeightEntry(date: day(-12, 10, 0, from: now), kilograms: 27.6)
        ]
        let pain = Treatment(kind: .medicine, name: String(localized: "Pain relief"), frequency: Frequency(unit: .day, interval: 1, timesPerDay: 2), startDate: day(-20, 8, 0, from: now))
        pain.minutesOfDay = [480, 1200]
        pain.doseUnit = String(localized: "tablet")
        pain.prescriber = String(localized: "Dr Lin")
        pain.isComfortCare = true
        var doses: [DoseLog] = []
        for offset in 1...14 {
            for hour in [8, 20] {
                let scheduled = day(-offset, hour, 0, from: now)
                doses.append(DoseLog(scheduledDate: scheduled, status: .given, givenAt: scheduled, loggedAt: scheduled))
            }
        }
        let morning = day(0, 8, 0, from: now)
        doses.append(DoseLog(scheduledDate: morning, status: .given, givenAt: morning, loggedAt: morning))
        pain.doses = doses
        pet.treatments = [pain]
        let ratings: [DayRating] = [.hard, .good, .hard, .mixed, .good, .good, .mixed, .good, .good, .good, .mixed, .good, .good, .good]
        pet.dayEntries = ratings.enumerated().map { index, rating in
            DayEntry(date: day(-(index + 1), 21, 0, from: now), rating: rating, goodTags: rating == .hard ? [] : ["ateWell"], hardTags: rating == .good ? [] : ["troubleGettingUp"])
        }
        pet.seniorCheckIns = [SeniorCheckIn(date: day(-31, 18, 0, from: now), itemIDs: ["slowerOnStairs"])]
        pet.memories = [
            Memory(date: years(13, from: now), caption: String(localized: "The day we met"), photo: photo("SampleSunny"), isMilestone: true),
            Memory(date: day(-200, 15, 0, from: now), caption: String(localized: "In the long grass"), photo: photo("SampleSunny"))
        ]
        return pet
    }
}
