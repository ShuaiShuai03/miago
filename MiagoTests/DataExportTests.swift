import Foundation
import MiagoKit
import SwiftData
import Testing
@testable import Miago

@MainActor
struct DataExportTests {
    private let fixedNow = Date(timeIntervalSince1970: 1_798_000_000)

    private func makeContainer() throws -> ModelContainer {
        let schema = Schema(MiagoSchema.models)
        let configuration = ModelConfiguration("DataExportTests-\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        return try ModelContainer(for: schema, configurations: [configuration])
    }

    private func makeSeededContainer() throws -> ModelContainer {
        let container = try makeContainer()
        SampleData.seed("sample", into: container.mainContext)
        addFullyPopulatedPet(to: container.mainContext)
        try container.mainContext.save()
        return container
    }

    private func date(_ offset: TimeInterval) -> Date {
        Date(timeIntervalSince1970: 1_700_000_000 + offset)
    }

    @discardableResult
    private func addFullyPopulatedPet(to context: ModelContext) -> Pet {
        let pet = Pet(name: "Pixel", species: .cat, status: .remembered)
        pet.breedIDs = ["Q100", "Q200"]
        pet.breedSource = .photoSuggestion
        pet.isMixedBreed = true
        pet.sex = .male
        pet.isNeutered = true
        pet.birthDate = date(-400_000_000)
        pet.birthDateIsEstimated = true
        pet.region = .europe
        pet.lifestyle = .outdoors
        pet.microchip = "900123456789012"
        pet.vetName = "Dr Okafor"
        pet.vetClinic = "Harbour Vets"
        pet.vetPhone = "+44 20 7946 0000"
        pet.insurance = "Policy 42-A"
        pet.photo = Data([0xFF, 0xD8, 0x00, 0x01, 0x7F, 0x80])
        pet.homeDate = date(-390_000_000)
        pet.statusBeforeRemembranceRaw = PetStatus.comfortCare.rawValue
        pet.passedDate = date(-1_000)
        pet.createdAt = date(0.123)
        pet.sortIndex = 7
        pet.preparingDone = ["bed", "bowl"]
        pet.welcomeDone = ["vetCheck"]
        pet.welcomeFinished = true
        pet.lovedThings = ["Sunbeams", "猫薄荷"]
        pet.foodNote = "Wet food, \"twice\" daily\nNo fish"
        context.insert(pet)

        let weight = WeightEntry(date: date(10), kilograms: 5.25, note: "Vet scale")
        context.insert(weight)
        weight.pet = pet

        let body = BodyConditionEntry(date: date(20), ribs: .cannotFeel, waist: .none, tummy: .levelOrHanging, score: 8)
        context.insert(body)
        body.pet = pet

        let event = HealthEvent(date: date(30), kind: .water, title: "Drank a lot", detail: "After play")
        event.symptomIDs = ["thirst", "panting"]
        event.level = .more
        event.amountMillilitres = 312.5
        event.photo = Data([1, 2, 3, 4, 5])
        context.insert(event)
        event.pet = pet

        let check = SymptomCheckRecord(date: date(40), symptomIDs: ["vomiting", "lethargy"], duration: .twoToThreeDays, urgency: .sameDay)
        check.followUpDate = date(50)
        check.followUpDone = true
        context.insert(check)
        check.pet = pet

        let assessment = AssessmentRecord(date: date(60), payload: Data("{\"findings\":[1,2]}".utf8), watchCount: 2, onTrackCount: 5, missingCount: 1)
        context.insert(assessment)
        assessment.pet = pet

        let document = PetDocument(date: date(70), title: "Vaccination card", image: Data([9, 8, 7]))
        context.insert(document)
        document.pet = pet

        let treatment = Treatment(kind: .medicine, name: "Thyroid tablets", frequency: Frequency(unit: .day, interval: 2, timesPerDay: 3), startDate: date(80))
        treatment.vaccineType = .rabies
        treatment.doseAmount = 0.5
        treatment.doseUnit = "tablet"
        treatment.form = "Tablet"
        treatment.withFood = true
        treatment.minutesOfDay = [420, 780, 1260]
        treatment.endDate = date(90_000)
        treatment.isActive = false
        treatment.isTimeSensitive = false
        treatment.prescriber = "Dr Okafor"
        treatment.clinic = "Harbour Vets"
        treatment.note = "Hide in a treat"
        treatment.isComfortCare = true
        treatment.createdAt = date(81.5)
        context.insert(treatment)
        treatment.pet = pet

        let dose = DoseLog(scheduledDate: date(100), status: .skipped, givenAt: date(101), loggedAt: date(102))
        dose.skipReason = .refused
        dose.note = "Spat it out"
        dose.wasEdited = true
        context.insert(dose)
        dose.treatment = treatment

        let snack = SnackItem(name: "Salmon bites", kcalPerPiece: 2.5, kcalSourceNote: "from the pack")
        snack.pieceName = "bite"
        snack.createdAt = date(110)
        context.insert(snack)
        snack.pet = pet

        let plan = SnackPlanItem(title: "Lunch treat", minuteOfDay: 735, approxKcal: 7.5, snackName: "Salmon bites")
        plan.isEnabled = false
        plan.notify = false
        context.insert(plan)
        plan.pet = pet

        let snackLog = SnackLog(date: date(120), name: "Salmon bites", pieces: 3, kcal: 7.5, planItemID: plan.id)
        context.insert(snackLog)
        snackLog.pet = pet

        let routine = RoutineReminder(kind: .custom, frequency: Frequency(unit: .month, interval: 2, timesPerDay: 1), minuteOfDay: 615, weekday: 4, durationMinutes: 25)
        routine.customTitle = "Clean the fountain"
        routine.adaptsToLog = false
        routine.notify = false
        routine.isEnabled = false
        routine.snoozedUntil = date(130)
        routine.wasSuggested = true
        routine.suggestionReasonRaw = "longCoat"
        routine.createdAt = date(131)
        context.insert(routine)
        routine.pet = pet

        let activity = ActivityLog(date: date(140), kind: .bathing, durationMinutes: 12, customTitle: "Quick rinse")
        activity.note = "Hated it"
        context.insert(activity)
        activity.pet = pet

        let memory = Memory(date: date(150), caption: "A letter to Pixel", photo: Data([4, 4, 4, 4]), isMilestone: true, isLetter: true)
        memory.moodRaw = "tender"
        memory.promptID = "thankYou"
        context.insert(memory)
        memory.pet = pet

        let day = DayEntry(date: date(160), rating: .hard, goodTags: ["purred"], hardTags: ["notEating", "hiding"], note: "Quiet day")
        context.insert(day)
        day.pet = pet

        let checkIn = SeniorCheckIn(date: date(170), itemIDs: ["slowerOnStairs", "sleepingMore"])
        context.insert(checkIn)
        checkIn.pet = pet

        let figure = PetFigure(createdAt: date(175), recipe: Data([7, 7]), coat: Data([8, 8, 8]), photoMark: "a1b2")
        context.insert(figure)
        figure.pet = pet

        let orphan = ActivityLog(date: date(180), kind: .walk, durationMinutes: 30)
        orphan.note = "No pet attached"
        context.insert(orphan)
        return pet
    }

    private func counts(in context: ModelContext) throws -> [BackupKind: Int] {
        func count<Model: PersistentModel>(_ type: Model.Type) throws -> Int {
            try context.fetchCount(FetchDescriptor<Model>())
        }
        return [
            .pet: try count(Pet.self),
            .weightEntry: try count(WeightEntry.self),
            .bodyConditionEntry: try count(BodyConditionEntry.self),
            .healthEvent: try count(HealthEvent.self),
            .symptomCheckRecord: try count(SymptomCheckRecord.self),
            .assessmentRecord: try count(AssessmentRecord.self),
            .petDocument: try count(PetDocument.self),
            .treatment: try count(Treatment.self),
            .doseLog: try count(DoseLog.self),
            .snackItem: try count(SnackItem.self),
            .snackLog: try count(SnackLog.self),
            .snackPlanItem: try count(SnackPlanItem.self),
            .routineReminder: try count(RoutineReminder.self),
            .activityLog: try count(ActivityLog.self),
            .memory: try count(Memory.self),
            .dayEntry: try count(DayEntry.self),
            .seniorCheckIn: try count(SeniorCheckIn.self),
            .petFigure: try count(PetFigure.self)
        ]
    }

    private func snapshot(_ context: ModelContext) throws -> BackupArchive {
        byID(try DataExport.makeArchive(context: context, now: fixedNow))
    }

    private func byID(_ archive: BackupArchive) -> BackupArchive {
        var sorted = archive
        sorted.pets.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.weightEntries.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.bodyConditionEntries.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.healthEvents.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.symptomCheckRecords.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.assessmentRecords.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.petDocuments.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.treatments.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.doseLogs.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.snackItems.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.snackLogs.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.snackPlanItems.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.routineReminders.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.activityLogs.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.memories.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.dayEntries.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.seniorCheckIns.sort { $0.id.uuidString < $1.id.uuidString }
        sorted.petFigures.sort { $0.id.uuidString < $1.id.uuidString }
        return sorted
    }

    private func pet(named name: String, in context: ModelContext) throws -> Pet {
        try #require(try context.fetch(FetchDescriptor<Pet>()).first { $0.name == name })
    }

    private func rewritten(_ data: Data, _ change: (inout [String: Any]) -> Void) throws -> Data {
        var object = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        change(&object)
        return try JSONSerialization.data(withJSONObject: object)
    }

    @Test func everyModelHasABackupKind() {
        #expect(BackupKind.allCases.count == MiagoSchema.models.count)
        let kinds = Set(BackupKind.allCases.map { ObjectIdentifier($0.modelType) })
        let models = Set(MiagoSchema.models.map { ObjectIdentifier($0) })
        #expect(kinds == models)
        #expect(Set(BackupKind.allCases.map(\.archiveKey)).count == BackupKind.allCases.count)
    }

    @Test func backupCoversEveryStoredFieldOfEveryModel() throws {
        let container = try makeContainer()
        let context = container.mainContext
        addFullyPopulatedPet(to: context)
        try context.save()

        let data = try DataExport.makeBackup(context: context)
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])
        let schema = Schema(MiagoSchema.models)

        for kind in BackupKind.allCases {
            let entityName = Schema.entityName(for: kind.modelType)
            let entity = try #require(schema.entities.first { $0.name == entityName })
            var expected = Set(entity.attributes.map(\.name))
            for relationship in entity.relationships where relationship.isToOneRelationship {
                expected.insert(relationship.name)
            }
            let records = try #require(json[kind.archiveKey] as? [[String: Any]], "missing \(kind.archiveKey)")
            let first = try #require(records.first, "no \(kind.archiveKey) exported")
            #expect(Set(first.keys) == expected, "\(entityName) fields differ from its backup record")
        }
    }

    @Test func backupIsASelfContainedVersionedDocument() throws {
        let container = try makeSeededContainer()
        let context = container.mainContext
        let data = try DataExport.makeBackup(context: context, now: fixedNow)
        let json = try #require(try JSONSerialization.jsonObject(with: data) as? [String: Any])

        #expect(json["formatVersion"] as? Int == 2)
        #expect(json["exportedAt"] as? String == "2026-12-23T04:26:40.000Z")
        let app = try #require(json["app"] as? [String: Any])
        #expect(app["name"] as? String == "Miago")
        #expect(app["version"] as? String == Bundle.main.infoDictionary?["CFBundleShortVersionString"] as? String)
        #expect(app["build"] as? String == Bundle.main.infoDictionary?["CFBundleVersion"] as? String)

        let mochi = try pet(named: "Mochi", in: context)
        let mochiPhoto = try #require(mochi.photo)
        #expect(mochiPhoto.count > 1_000)
        let pets = try #require(json["pets"] as? [[String: Any]])
        let exported = try #require(pets.first { $0["name"] as? String == "Mochi" })
        #expect(exported["id"] as? String == mochi.id.uuidString)
        let base64 = try #require(exported["photo"] as? String)
        #expect(Data(base64Encoded: base64) == mochiPhoto)

        let weights = try #require(json["weightEntries"] as? [[String: Any]])
        #expect(weights.allSatisfy { $0["pet"] is String })
        let activities = try #require(json["activityLogs"] as? [[String: Any]])
        #expect(activities.filter { $0["pet"] == nil }.count == 1)
    }

    @Test func backupFilenameUsesTheLocalDay() throws {
        let components = DateComponents(calendar: .current, timeZone: .current, year: 2026, month: 12, day: 27, hour: 23, minute: 30)
        let late = try #require(components.date)
        #expect(DataExport.backupFilename(for: late) == "Miago-backup-2026-12-27.json")
    }

    @Test func roundTripRestoresEveryModelAndField() throws {
        let source = try makeSeededContainer()
        let sourceContext = source.mainContext
        let data = try DataExport.makeBackup(context: sourceContext, now: fixedNow)
        let exported = byID(try BackupCoding.archive(from: data))

        let target = try makeContainer()
        let targetContext = target.mainContext
        let summary = try DataExport.restore(from: data, into: targetContext, mode: .merge)

        let sourceCounts = try counts(in: sourceContext)
        let targetCounts = try counts(in: targetContext)
        #expect(targetCounts == sourceCounts)
        for kind in BackupKind.allCases {
            #expect((sourceCounts[kind] ?? 0) > 0, "seed has no \(kind.rawValue)")
            #expect(summary.added[kind] == sourceCounts[kind])
            #expect(summary.alreadyPresent[kind] == 0)
        }
        #expect(summary.petsAdded == 4)
        #expect(summary.addedPetNames == ["Mochi", "Biscuit", "Sunny", "Pixel"])
        #expect(summary.totalAdded == sourceCounts.values.reduce(0, +))
        #expect(summary.exportedAt == fixedNow)

        #expect(try snapshot(targetContext) == exported)

        let original = try snapshot(sourceContext)
        #expect(exported.pets.map(\.id) == original.pets.map(\.id))
        #expect(exported.doseLogs.map(\.id) == original.doseLogs.map(\.id))
        #expect(exported.treatments.map(\.id) == original.treatments.map(\.id))
        for (restored, initial) in zip(exported.treatments, original.treatments) {
            #expect(abs(restored.createdAt.timeIntervalSince(initial.createdAt)) < 0.002)
            #expect(restored.startDate == initial.startDate)
            #expect(restored.name == initial.name)
        }

        let mochi = try pet(named: "Mochi", in: targetContext)
        let sourceMochi = try pet(named: "Mochi", in: sourceContext)
        #expect(mochi.id == sourceMochi.id)
        #expect(mochi.species == .cat)
        #expect(mochi.sex == .female)
        #expect(mochi.isNeutered)
        #expect(mochi.region == .mainlandChina)
        #expect(mochi.vetClinic == "City Paws")
        #expect(mochi.photo == sourceMochi.photo)
        #expect(mochi.weights?.count == 3)
        #expect(mochi.latestWeight?.kilograms == 4.6)
        #expect(mochi.latestBodyCondition?.score == 6)
        #expect(mochi.treatments?.count == 4)
        #expect(mochi.snackItems?.count == 3)
        #expect(mochi.snackPlan?.count == 2)
        #expect(mochi.snackLogs?.count == sourceMochi.snackLogs?.count)
        #expect(mochi.routines?.count == 6)
        #expect(mochi.activities?.count == 5)
        #expect(mochi.healthEvents?.count == 8)
        #expect(mochi.memories?.count == 3)
        #expect(mochi.memories?.compactMap(\.photo).count == 3)
        let flea = try #require(mochi.treatments?.first { $0.kind == .parasite && $0.frequency == .monthly })
        #expect(flea.doses?.count == 10)
        #expect(flea.doses?.allSatisfy { $0.treatment === flea } == true)
        #expect(flea.prescriber == "Dr Lin")
        let plannedLog = try #require(mochi.snackLogs?.first { $0.planItemID != nil })
        #expect(mochi.snackPlan?.contains { $0.id == plannedLog.planItemID } == true)

        let biscuit = try pet(named: "Biscuit", in: targetContext)
        #expect(biscuit.species == .dog)
        #expect(biscuit.breedIDs == ["Q38783"])
        #expect(biscuit.breedSource == .owner)
        #expect(biscuit.welcomeDone.count == 7)

        let sunny = try pet(named: "Sunny", in: targetContext)
        #expect(sunny.status == .comfortCare)
        #expect(sunny.lovedThings.count == 3)
        #expect(sunny.dayEntries?.count == 14)
        #expect(sunny.seniorCheckIns?.first?.itemIDs == ["slowerOnStairs"])
        #expect(sunny.treatments?.first?.isComfortCare == true)
        #expect(sunny.treatments?.first?.minutesOfDay == [480, 1200])
        #expect(sunny.treatments?.first?.doses?.count == 29)

        let pixel = try pet(named: "Pixel", in: targetContext)
        #expect(pixel.status == .remembered)
        #expect(pixel.statusBeforeRemembranceRaw == PetStatus.comfortCare.rawValue)
        #expect(pixel.breedIDs == ["Q100", "Q200"])
        #expect(pixel.breedSource == .photoSuggestion)
        #expect(pixel.isMixedBreed)
        #expect(pixel.birthDate == date(-400_000_000))
        #expect(pixel.birthDateIsEstimated)
        #expect(pixel.lifestyle == .outdoors)
        #expect(pixel.microchip == "900123456789012")
        #expect(pixel.vetPhone == "+44 20 7946 0000")
        #expect(pixel.insurance == "Policy 42-A")
        #expect(pixel.photo == Data([0xFF, 0xD8, 0x00, 0x01, 0x7F, 0x80]))
        #expect(pixel.homeDate == date(-390_000_000))
        #expect(pixel.passedDate == date(-1_000))
        #expect(abs(pixel.createdAt.timeIntervalSince(date(0.123))) < 0.002)
        #expect(pixel.sortIndex == 7)
        #expect(pixel.preparingDone == ["bed", "bowl"])
        #expect(pixel.welcomeFinished)
        #expect(pixel.lovedThings == ["Sunbeams", "猫薄荷"])
        #expect(pixel.foodNote == "Wet food, \"twice\" daily\nNo fish")

        #expect(pixel.weights?.first?.note == "Vet scale")
        #expect(pixel.bodyConditions?.first?.ribsRaw == RibFeel.cannotFeel.rawValue)
        #expect(pixel.bodyConditions?.first?.tummyRaw == TummyView.levelOrHanging.rawValue)
        let event = try #require(pixel.healthEvents?.first)
        #expect(event.kind == .water)
        #expect(event.level == .more)
        #expect(event.amountMillilitres == 312.5)
        #expect(event.symptomIDs == ["thirst", "panting"])
        #expect(event.photo == Data([1, 2, 3, 4, 5]))
        let check = try #require(pixel.symptomChecks?.first)
        #expect(check.duration == .twoToThreeDays)
        #expect(check.urgency == .sameDay)
        #expect(check.followUpDate == date(50))
        #expect(check.followUpDone)
        let assessment = try #require(pixel.assessments?.first)
        #expect(assessment.payload == Data("{\"findings\":[1,2]}".utf8))
        #expect(assessment.watchCount == 2)
        #expect(assessment.onTrackCount == 5)
        #expect(assessment.missingCount == 1)
        #expect(pixel.documents?.first?.title == "Vaccination card")
        #expect(pixel.documents?.first?.image == Data([9, 8, 7]))
        let treatment = try #require(pixel.treatments?.first)
        #expect(treatment.frequency == Frequency(unit: .day, interval: 2, timesPerDay: 3))
        #expect(treatment.vaccineType == .rabies)
        #expect(treatment.doseAmount == 0.5)
        #expect(treatment.withFood)
        #expect(treatment.endDate == date(90_000))
        #expect(!treatment.isActive)
        #expect(!treatment.isTimeSensitive)
        #expect(treatment.note == "Hide in a treat")
        #expect(treatment.createdAt == date(81.5))
        let dose = try #require(treatment.doses?.first)
        #expect(dose.status == .skipped)
        #expect(dose.skipReason == .refused)
        #expect(dose.givenAt == date(101))
        #expect(dose.loggedAt == date(102))
        #expect(dose.wasEdited)
        #expect(pixel.snackItems?.first?.pieceName == "bite")
        #expect(pixel.snackPlan?.first?.isEnabled == false)
        #expect(pixel.snackLogs?.first?.planItemID == pixel.snackPlan?.first?.id)
        let routine = try #require(pixel.routines?.first)
        #expect(routine.customTitle == "Clean the fountain")
        #expect(routine.frequency == Frequency(unit: .month, interval: 2))
        #expect(routine.weekday == 4)
        #expect(routine.snoozedUntil == date(130))
        #expect(!routine.adaptsToLog)
        #expect(routine.suggestionReasonRaw == "longCoat")
        #expect(pixel.activities?.first?.kind == .bathing)
        #expect(pixel.activities?.first?.note == "Hated it")
        #expect(pixel.memories?.first?.isLetter == true)
        #expect(pixel.dayEntries?.first?.hardTags == ["notEating", "hiding"])
        #expect(pixel.seniorCheckIns?.first?.itemIDs == ["slowerOnStairs", "sleepingMore"])

        let orphans = try targetContext.fetch(FetchDescriptor<ActivityLog>()).filter { $0.pet == nil }
        #expect(orphans.count == 1)
        #expect(orphans.first?.note == "No pet attached")
    }

    @Test func mergingTheSameBackupTwiceCreatesNoDuplicates() throws {
        let source = try makeSeededContainer()
        let data = try DataExport.makeBackup(context: source.mainContext, now: fixedNow)
        let total = try DataExport.objectCount(in: source.mainContext)

        let target = try makeContainer()
        let context = target.mainContext
        try DataExport.restore(from: data, into: context, mode: .merge)
        let afterFirst = try snapshot(context)

        let preview = try DataExport.preview(of: data, in: context, mode: .merge)
        #expect(preview.isEmpty)
        let second = try DataExport.restore(from: data, into: context, mode: .merge)
        #expect(second == preview)
        #expect(second.totalAdded == 0)
        #expect(second.totalAlreadyPresent == total)
        #expect(second.addedPetNames.isEmpty)
        #expect(try snapshot(context) == afterFirst)
        #expect(try DataExport.objectCount(in: context) == total)

        let intoSource = try DataExport.restore(from: data, into: source.mainContext, mode: .merge)
        #expect(intoSource.totalAdded == 0)
        #expect(try DataExport.objectCount(in: source.mainContext) == total)
    }

    @Test func mergeAddsOnlyWhatIsMissingAndKeepsLocalEdits() throws {
        let container = try makeSeededContainer()
        let context = container.mainContext
        let data = try DataExport.makeBackup(context: context, now: fixedNow)
        let before = try counts(in: context)

        let biscuit = try pet(named: "Biscuit", in: context)
        let biscuitID = biscuit.id
        context.delete(biscuit)
        let mochi = try pet(named: "Mochi", in: context)
        let removedWeight = try #require(mochi.latestWeight)
        let removedWeightID = removedWeight.id
        context.delete(removedWeight)
        mochi.name = "Mochi-chan"
        try context.save()
        #expect(try counts(in: context)[.pet] == 3)

        let preview = try DataExport.preview(of: data, in: context, mode: .merge)
        #expect(preview.petsAdded == 1)
        #expect(preview.addedPetNames == ["Biscuit"])
        #expect(try counts(in: context)[.pet] == 3)

        let summary = try DataExport.restore(from: data, into: context, mode: .merge)
        #expect(summary == preview)
        #expect(summary.added[.weightEntry] == 4)
        #expect(try counts(in: context) == before)

        let renamed = try pet(named: "Mochi-chan", in: context)
        #expect(renamed.weights?.contains { $0.id == removedWeightID } == true)
        #expect(renamed.weights?.count == 3)
        let restored = try pet(named: "Biscuit", in: context)
        #expect(restored.id == biscuitID)
        #expect(restored.weights?.count == 3)
        #expect(restored.treatments?.count == 3)
        #expect(restored.treatments?.reduce(0) { $0 + ($1.doses?.count ?? 0) } == 5)
    }

    @Test func replaceModeClearsExistingData() throws {
        let source = try makeSeededContainer()
        let data = try DataExport.makeBackup(context: source.mainContext, now: fixedNow)
        let exported = byID(try BackupCoding.archive(from: data))

        let target = try makeContainer()
        let context = target.mainContext
        SampleData.seed("senior", into: context)
        let stray = WeightEntry(date: date(5), kilograms: 1)
        context.insert(stray)
        try context.save()
        let existing = try DataExport.objectCount(in: context)
        let oldSunnyID = try pet(named: "Sunny", in: context).id

        let summary = try DataExport.restore(from: data, into: context, mode: .replace)
        #expect(summary.mode == .replace)
        #expect(summary.removed == existing)
        #expect(summary.totalAlreadyPresent == 0)
        #expect(summary.totalAdded == (try DataExport.objectCount(in: source.mainContext)))
        #expect(try snapshot(context) == exported)
        let pets = try context.fetch(FetchDescriptor<Pet>())
        #expect(pets.count == 4)
        #expect(!pets.contains { $0.id == oldSunnyID })

        let again = try DataExport.restore(from: data, into: context, mode: .replace)
        #expect(again.removed == summary.totalAdded)
        #expect(try snapshot(context) == exported)
    }

    @Test(arguments: [ImportMode.merge, ImportMode.replace])
    func corruptInputThrowsAndLeavesTheStoreUnchanged(mode: ImportMode) throws {
        let source = try makeSeededContainer()
        let valid = try DataExport.makeBackup(context: source.mainContext, now: fixedNow)

        let target = try makeContainer()
        let context = target.mainContext
        SampleData.seed("cat", into: context)
        let before = try snapshot(context)

        let brokenRecord = try rewritten(valid) { object in
            var doses = object["doseLogs"] as? [[String: Any]] ?? []
            doses[doses.count - 1]["scheduledDate"] = "yesterday"
            object["doseLogs"] = doses
        }
        let missingSection = try rewritten(valid) { $0["treatments"] = nil }
        let wrongShape = try rewritten(valid) { $0["pets"] = ["Mochi", "Biscuit"] }
        let inputs: [Data] = [
            Data(),
            Data("not a backup".utf8),
            Data("[1, 2, 3]".utf8),
            Data("{\"formatVersion\": 1}".utf8),
            Data("{\"formatVersion\": \"one\"}".utf8),
            valid.prefix(valid.count / 2),
            brokenRecord,
            missingSection,
            wrongShape
        ]
        for input in inputs {
            #expect(throws: DataExportError.unreadable) {
                try DataExport.restore(from: input, into: context, mode: mode)
            }
            #expect(throws: DataExportError.unreadable) {
                try DataExport.preview(of: input, in: context, mode: mode)
            }
            #expect(try snapshot(context) == before)
            #expect(!context.hasChanges)
        }
    }

    @Test(arguments: [ImportMode.merge, ImportMode.replace])
    func unknownFormatVersionThrowsAndLeavesTheStoreUnchanged(mode: ImportMode) throws {
        let source = try makeSeededContainer()
        let valid = try DataExport.makeBackup(context: source.mainContext, now: fixedNow)

        let target = try makeContainer()
        let context = target.mainContext
        SampleData.seed("cat", into: context)
        let before = try snapshot(context)

        let newer = try rewritten(valid) { $0["formatVersion"] = 3 }
        #expect(throws: DataExportError.newerFormat(found: 3, supported: 2)) {
            try DataExport.restore(from: newer, into: context, mode: mode)
        }
        let newerWithUnknownShape = Data("{\"formatVersion\": 99, \"animals\": []}".utf8)
        #expect(throws: DataExportError.newerFormat(found: 99, supported: 2)) {
            try DataExport.restore(from: newerWithUnknownShape, into: context, mode: mode)
        }
        let zero = try rewritten(valid) { $0["formatVersion"] = 0 }
        #expect(throws: DataExportError.unsupportedFormat(found: 0)) {
            try DataExport.restore(from: zero, into: context, mode: mode)
        }
        #expect(try snapshot(context) == before)
        #expect(DataExportError.newerFormat(found: 3, supported: 2).errorDescription?.contains("newer version") == true)
    }

    @Test(arguments: [ImportMode.merge, ImportMode.replace])
    func backupFromVersionOneStillRestores(mode: ImportMode) throws {
        let source = try makeSeededContainer()
        let current = try DataExport.makeBackup(context: source.mainContext, now: fixedNow)
        let old = try rewritten(current) { json in
            json["formatVersion"] = 1
            json["petFigures"] = nil
            let memories = json["memories"] as? [[String: Any]] ?? []
            json["memories"] = memories.map { $0.filter { $0.key != "moodRaw" && $0.key != "promptID" } }
        }
        let target = try makeContainer()
        try DataExport.restore(from: old, into: target.mainContext, mode: mode)
        var expected = try counts(in: source.mainContext)
        expected[.petFigure] = 0
        #expect(try counts(in: target.mainContext) == expected)
        let restored = try target.mainContext.fetch(FetchDescriptor<Memory>())
        let originals = try source.mainContext.fetch(FetchDescriptor<Memory>())
        #expect(Set(restored.map(\.caption)) == Set(originals.map(\.caption)))
        #expect(restored.allSatisfy { $0.moodRaw.isEmpty && $0.promptID.isEmpty })
    }

    @Test func versionTwoBackupMustCarryItsFigures() throws {
        let source = try makeSeededContainer()
        let current = try DataExport.makeBackup(context: source.mainContext, now: fixedNow)
        let broken = try rewritten(current) { $0["petFigures"] = nil }
        #expect(throws: DataExportError.unreadable) { try BackupCoding.archive(from: broken) }
    }

    @Test func eraseAllDeletesEveryObject() throws {
        let container = try makeSeededContainer()
        let context = container.mainContext
        #expect(try DataExport.objectCount(in: context) > 100)
        try DataExport.eraseAll(in: context)
        #expect(try DataExport.objectCount(in: context) == 0)
        #expect(try counts(in: context).values.allSatisfy { $0 == 0 })
        let empty = try DataExport.makeBackup(context: context, now: fixedNow)
        let summary = try DataExport.restore(from: empty, into: context, mode: .merge)
        #expect(summary.isEmpty)
    }
}
