import Foundation
import MiagoKit
import SwiftData
import Testing
@testable import Miago

@MainActor
enum HealthTestSupport {
    static func makeStore() throws -> (ModelContainer, AppSettings) {
        let schema = Schema(MiagoSchema.models)
        let configuration = ModelConfiguration("HealthTests-\(UUID().uuidString)", schema: schema, isStoredInMemoryOnly: true, cloudKitDatabase: .none)
        let container = try ModelContainer(for: schema, configurations: [configuration])
        let defaults = try #require(UserDefaults(suiteName: "miago.tests.health.\(UUID().uuidString)"))
        return (container, AppSettings(defaults: defaults))
    }

    static var calendar: Calendar { .current }

    static func evening(_ offset: Int = 0) -> Date {
        let start = calendar.startOfDay(for: Date(timeIntervalSince1970: 1_798_000_000))
        let day = calendar.date(byAdding: .day, value: offset, to: start) ?? start
        return calendar.date(bySettingHour: 18, minute: 0, second: 0, of: day) ?? day
    }

    static func at(_ offset: Int, _ hour: Int, _ minute: Int = 0) -> Date {
        let start = calendar.startOfDay(for: evening())
        let day = calendar.date(byAdding: .day, value: offset, to: start) ?? start
        return calendar.date(bySettingHour: hour, minute: minute, second: 0, of: day) ?? day
    }

    static func samplePets(in context: ModelContext) throws -> [Pet] {
        SampleData.seed("sample", into: context, now: evening())
        return try context.fetch(FetchDescriptor<Pet>(sortBy: [SortDescriptor(\.sortIndex)]))
    }

    static let leakTokens: [String] = {
        var tokens: [String] = []
        tokens += FindingID.allCases.map(\.rawValue)
        tokens += FindingStatus.allCases.map(\.rawValue)
        tokens += AssessmentDataSource.allCases.map(\.rawValue)
        tokens += DataPointKind.allCases.map(\.rawValue)
        tokens += DataUnit.allCases.map(\.rawValue)
        tokens += SuggestedAction.allCases.map(\.rawValue)
        tokens += FindingCaveat.allCases.map(\.rawValue)
        tokens += AlternativeRangeKind.allCases.map(\.rawValue)
        tokens += NoThresholdReason.allCases.map(\.rawValue)
        tokens += EnergyFactorRule.allCases.map(\.rawValue)
        tokens += SymptomID.allCases.map(\.rawValue)
        tokens += ReferenceID.allCases.map(\.rawValue)
        tokens += RibFeel.allCases.map(\.rawValue)
        tokens += WaistView.allCases.map(\.rawValue)
        tokens += TummyView.allCases.map(\.rawValue)
        tokens += SymptomDuration.allCases.map(\.rawValue)
        tokens += VaccineStepKind.allCases.map(\.rawValue)
        return tokens.filter { token in token.contains { $0.isUppercase } }
    }()

    static func problems(in text: String, allowing allowed: [String] = ["iPhone"]) -> [String] {
        var found: [String] = []
        if text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty { found.append("empty") }
        for token in leakTokens where text.contains(token) { found.append(token) }
        let camel = /\b[a-z]+[A-Z][A-Za-z]*\b/
        for match in text.matches(of: camel) where !allowed.contains(String(match.output)) {
            found.append(String(match.output))
        }
        if text.contains("Optional(") { found.append("optional") }
        return found
    }
}

@MainActor
@Suite struct HealthFindingTextTests {
    private func texts(for finding: Finding, context: FindingContext) -> [String] {
        var all = [
            FindingText.title(finding, context: context),
            FindingText.summary(finding, context: context),
            FindingText.source(finding),
            FindingText.statusLabel(finding.status)
        ]
        for point in finding.evidence {
            let row = FindingText.dataRow(point, context: context)
            all.append(row.title)
            all.append(row.value)
            if let detail = row.detail { all.append(detail) }
        }
        for step in finding.method {
            let line = FindingText.method(step, context: context)
            all.append(line.text)
            if let formula = line.formula { all.append(formula) }
        }
        for action in finding.actions {
            let copy = FindingText.action(action, context: context)
            all.append(copy.title)
            all.append(copy.detail)
        }
        for caveat in finding.caveats {
            all.append(FindingText.caveat(caveat, context: context))
        }
        for range in finding.alternativeRanges {
            let copy = FindingText.alternative(range, context: context)
            all.append(copy.title)
            all.append(copy.detail)
        }
        return all
    }

    private func check(_ pet: Pet, settings: AppSettings, now: Date) -> AssessmentReport {
        let report = HealthAssessment.run(input: pet.assessmentInput(), now: now, calendar: HealthTestSupport.calendar)
        let context = FindingContext(pet: pet, settings: settings)
        #expect(!report.findings.isEmpty)
        for finding in report.findings {
            for text in texts(for: finding, context: context) {
                let problems = HealthTestSupport.problems(in: text, allowing: ["iPhone", pet.name])
                #expect(problems.isEmpty, "\(pet.name) \(finding.id.rawValue): “\(text)” → \(problems)")
            }
        }
        for text in [FindingText.headline(report, context: context), FindingText.dataSources(report.dataSources, context: context)] {
            let problems = HealthTestSupport.problems(in: text)
            #expect(problems.isEmpty, "\(pet.name): “\(text)” → \(problems)")
        }
        return report
    }

    @Test func everyFindingForTheSamplePetsHasWording() throws {
        let (container, settings) = try HealthTestSupport.makeStore()
        let pets = try HealthTestSupport.samplePets(in: container.mainContext)
        #expect(pets.map(\.name) == ["Mochi", "Biscuit", "Sunny"])
        for pet in pets {
            _ = check(pet, settings: settings, now: HealthTestSupport.evening())
        }
    }

    @Test func emptyPetsGetWordingForEveryFinding() throws {
        let (container, settings) = try HealthTestSupport.makeStore()
        let context = container.mainContext
        let cat = Pet(name: "Pip", species: .cat)
        let dog = Pet(name: "Rex", species: .dog)
        context.insert(cat)
        context.insert(dog)
        try context.save()
        for pet in [cat, dog] {
            let report = check(pet, settings: settings, now: HealthTestSupport.evening())
            #expect(report.counts.notEnoughData == report.findings.count)
            #expect(FindingText.headline(report, context: FindingContext(pet: pet, settings: settings)) == "Not enough has been logged yet to say much.")
            #expect(FindingText.dataSources(report.dataSources, context: FindingContext(pet: pet, settings: settings)) == "From their profile only")
        }
    }

    @Test func mochiFindingsReadAsDesigned() throws {
        let (container, settings) = try HealthTestSupport.makeStore()
        let pets = try HealthTestSupport.samplePets(in: container.mainContext)
        let mochi = try #require(pets.first { $0.name == "Mochi" })
        let report = HealthAssessment.run(input: mochi.assessmentInput(), now: HealthTestSupport.evening(), calendar: HealthTestSupport.calendar)
        let context = FindingContext(pet: mochi, settings: settings)

        let body = try #require(report.finding(.bodyCondition))
        #expect(body.status == .watch)
        #expect(FindingText.title(body, context: context) == "Weight about 10% above ideal")
        #expect(FindingText.summary(body, context: context) == "4.6 kg at a body condition of 6 of 9. Estimated ideal is about 4.2 kg.")
        #expect(FindingText.source(body).hasPrefix("2021 AAHA Nutrition and Weight Management Guidelines for Dogs and Cats"))

        let treats = try #require(report.finding(.treats))
        #expect(treats.status == .watch)
        #expect(FindingText.title(treats, context: context) == "Treats over the allowance on 4 of 7 days")
        #expect(FindingText.summary(treats, context: context) == "The highest day was 40 kcal against an allowance of about 26 kcal a day.")

        let medicines = try #require(report.finding(.medicines))
        #expect(medicines.references.isEmpty)
        #expect(FindingText.source(medicines) == "From the schedule you entered")

        let water = try #require(report.finding(.water))
        #expect(water.status == .notEnoughData)
        #expect(FindingText.title(water, context: context) == "Water not logged")

        let trend = try #require(report.finding(.weightTrend))
        #expect(FindingText.title(trend, context: context) == "Weight trending up")
        #expect(medicines.status == .onTrack)
        #expect(FindingText.title(medicines, context: context) == "Medicines given on schedule")
        #expect(report.findings.filter { $0.status == .watch }.prefix(2).map(\.id) == [.bodyCondition, .treats])
        #expect(FindingText.headline(report, context: context) == "Weight is above ideal and treats were over the allowance on 4 of the last 7 days.")
        #expect(FindingText.dataSources(report.dataSources, context: context).hasPrefix("From her profile, 3 weights"))

        let methodLines = body.method.map { FindingText.method($0, context: context) }
        #expect(methodLines.contains { $0.formula == "6 of 9 → about 10% over" })
        #expect(methodLines.contains { $0.formula == "4.6 kg ÷ 1.10 = about 4.2 kg ideal" })
    }

    @Test func everyStatusOfEveryFindingHasWordingEvenWithoutEvidence() {
        let context = FindingContext(petName: "Pip", species: .cat, sex: .unknown, weightUnit: .kilograms)
        for id in FindingID.allCases {
            for status in FindingStatus.allCases {
                let finding = Finding(id: id, topic: .weight, status: status, evidence: [], method: [], references: [], actions: [])
                for text in [FindingText.title(finding, context: context), FindingText.summary(finding, context: context)] {
                    let problems = HealthTestSupport.problems(in: text, allowing: ["iPhone", "Pip"])
                    #expect(problems.isEmpty, "\(id.rawValue) \(status.rawValue): “\(text)” → \(problems)")
                }
            }
        }
    }

    @Test func everyVocabularyCaseHasWording() {
        let context = FindingContext(petName: "Pip", species: .dog, sex: .male, weightUnit: .pounds)
        let date = HealthTestSupport.evening()
        var texts: [String] = []
        for kind in DataPointKind.allCases {
            for value in [DataValue.number(4.6), .count(3), .date(date), .code("unexpectedCode")] {
                for unit in [nil] + DataUnit.allCases.map(Optional.some) {
                    let row = FindingText.dataRow(DataPoint(kind: kind, value: value, unit: unit, date: date), context: context)
                    texts += [row.title, row.value, row.detail ?? "ok"]
                }
            }
        }
        for action in SuggestedAction.allCases {
            let copy = FindingText.action(action, context: context)
            texts += [copy.title, copy.detail]
            #expect(!copy.icon.isEmpty)
        }
        for caveat in FindingCaveat.allCases {
            texts.append(FindingText.caveat(caveat, context: context))
        }
        for kind in AlternativeRangeKind.allCases {
            let copy = FindingText.alternative(AlternativeRange(kind: kind, low: 4, high: 5, unit: nil, reference: .aaha2021Nutrition), context: context)
            texts += [copy.title, copy.detail]
        }
        for source in AssessmentDataSource.allCases {
            texts.append(FindingText.method(.missingData(source), context: context).text)
            let item = FindingText.missingItem(source)
            texts += [item.title, item.summary]
        }
        for reason in NoThresholdReason.allCases {
            texts.append(FindingText.method(.noThresholdApplied(reason), context: context).text)
        }
        for rule in EnergyFactorRule.allCases {
            let line = FindingText.method(.dailyEnergy(rule: rule, factorLow: 1.2, factorHigh: 1.4, kcalLow: 264, kcalHigh: 308), context: context)
            texts += [line.text, line.formula ?? ""]
        }
        let steps: [MethodStep] = [
            .ownerCheckMappedToScore(ribsPoints: 1, waistPoints: 1, tummyPoints: 1, score: 6),
            .recordedScoreUsed(score: 7),
            .scoreComparedToIdeal(score: 6, idealLow: 4, idealHigh: 5, overIdealFrom: 6),
            .percentOverIdeal(pointsAboveIdeal: 1, percentPerPoint: 10, percent: 10),
            .idealWeightEstimated(currentKg: 4.6, percentOverIdeal: 10, idealKg: 4.18),
            .weightChange(fromKg: 4.3, toKg: 4.6, days: 59, percent: 6.98, percentPerWeek: 0.83),
            .lossRateCompared(percentPerWeek: 2.4, guidelineLow: 0.5, guidelineHigh: 2),
            .spanTooShortForRate(days: 3, minimumDays: 14),
            .restingEnergy(weightKg: 4.6, coefficient: 70, exponent: 0.75, kcal: 220),
            .treatAllowance(fractionOfDailyEnergy: 0.1, kcal: 26.4, upperKcal: 30.8),
            .snackDaysCompared(daysOver: 4, daysLogged: 7, windowDays: 7, allowanceKcal: 26.4),
            .vaccinePlanBuilt(done: 2, dueNow: 0, overdue: 0, upcoming: 1, askVet: 2),
            .parasiteGuidanceListed(source: nil, facts: 0),
            .parasiteGuidanceListed(source: .esccap, facts: 3),
            .parasiteGuidanceListed(source: .capc, facts: 3),
            .parasiteGuidanceListed(source: .troccap, facts: 3),
            .dosesCounted(givenOnTime: 5, givenLate: 1, skipped: 0, missed: 1, overdueNow: 0, windowDays: 30),
            .dosesScheduled(courses: 2, scheduled: 8, notYetDue: 1, skippedOnVetAdvice: 1, windowDays: 30),
            .latestSymptomCheck(urgency: .sameDay, daysAgo: 2, signs: 2),
            .intakeLogsCounted(lessDays: 1, normalDays: 5, moreDays: 0, windowDays: 7),
            .brushingDaysCounted(days: 2, windowDays: 7, idealDays: 7)
        ]
        for step in steps {
            let line = FindingText.method(step, context: context)
            texts.append(line.text)
            if let formula = line.formula { texts.append(formula) }
        }
        for status in FindingStatus.allCases {
            texts += [FindingText.statusLabel(status), FindingText.countChip(status, count: 2)]
            #expect(!FindingText.symbol(status).isEmpty)
        }
        for text in texts {
            let problems = HealthTestSupport.problems(in: text, allowing: ["iPhone", "Pip"])
            #expect(problems.isEmpty, "“\(text)” → \(problems)")
        }
        #expect(FindingText.dataRow(DataPoint(kind: .latestWeight, value: .number(4.6), unit: .kilograms), context: context).value == "10.1 lb")
    }

    @Test func symptomAndRecordWordingCoversEveryCase() throws {
        var texts: [String] = []
        for species in Species.allCases {
            for id in SymptomID.allCases {
                texts.append(SymptomText.name(id, species: species))
            }
            texts.append(SymptomText.callNowBanner(petName: "Pip", species: species))
        }
        for group in SymptomGroup.allCases { texts.append(SymptomText.group(group)) }
        let reasons: [TriageReason] = [
            .possibleUrinaryBlockage(maleCatAtGreaterRisk: true), .possibleUrinaryBlockage(maleCatAtGreaterRisk: false), .possibleBloat,
            .breathingDistress, .catOpenMouthBreathing, .possibleInternalBleeding, .collapse, .toxinExposure, .lilyExposure,
            .prolongedSeizure(overMinutes: 5), .clusterSeizures(atLeast: 2, withinHours: 24), .heatstroke, .catNotEating(overHours: 24),
            .seizureInSeniorPet, .conservativeFloor, .persistsBeyondToday(duration: .twoToThreeDays), .persistsBeyondToday(duration: .longer),
            .severalSignsTogether(count: 3), .singleSignNoticedToday
        ]
        for reason in reasons {
            texts.append(SymptomText.explanation(reason, petName: "Pip"))
            for urgency in Urgency.allCases {
                texts.append(SymptomText.driverNote(TriageDriver(symptom: .vomiting, urgency: urgency, reason: reason, references: [])))
            }
        }
        let conditions: [EscalationCondition] = [.anyEscalationSignAppears, .anotherSignAppears, .signStillPresentAtFollowUp(hours: 24), .catStopsEatingForMoreThan(hours: 24)]
        for condition in conditions { texts.append(SymptomText.escalation(condition, petName: "Pip")) }
        for urgency in Urgency.allCases { texts.append(urgency.label) }
        for duration in SymptomDuration.allCases { texts += [duration.label, duration.sincePhrase] }

        let (container, _) = try HealthTestSupport.makeStore()
        let pets = try HealthTestSupport.samplePets(in: container.mainContext)
        for pet in pets {
            let plan = Vaccines.plan(profile: pet.profile, records: pet.vaccineRecords, now: HealthTestSupport.evening(), calendar: HealthTestSupport.calendar)
            let banner = RecordsText.nextBanner(plan, species: pet.species)
            texts += [RecordsText.status(plan), banner.title, banner.message]
            for step in plan.steps {
                texts += [RecordsText.basis(step.basis), RecordsText.question(step, petName: pet.name)]
            }
        }
        for text in texts {
            let problems = HealthTestSupport.problems(in: text, allowing: ["iPhone", "Pip"])
            #expect(problems.isEmpty, "“\(text)” → \(problems)")
        }
        #expect(SymptomText.name(.strainingToUrinate, species: .cat) == "Straining or crying in the litter box")
        #expect(SymptomText.name(.diarrhoea, species: .dog) == "Diarrhoea")
    }
}
