import CoreGraphics
import Foundation
import MiagoKit
import SwiftData
import Testing
@testable import Miago

@MainActor
@Suite struct HealthVetSummaryTests {
    private func mochi() throws -> (ModelContainer, Pet, AppSettings) {
        let (container, settings) = try HealthTestSupport.makeStore()
        let pets = try HealthTestSupport.samplePets(in: container.mainContext)
        return (container, try #require(pets.first { $0.name == "Mochi" }), settings)
    }

    @Test func mochiSummaryHoldsTheRecordedFacts() throws {
        let (container, pet, settings) = try mochi()
        _ = container
        let now = HealthTestSupport.evening()
        let content = VetSummary.make(pet: pet, reason: "", now: now, settings: settings)

        #expect(content.petName == "Mochi")
        #expect(content.identity == "Cat · female, neutered · 3 years · 4.6 kg")
        #expect(content.reason.isEmpty)
        #expect(content.sections.map(\.kind) == [.lastThirtyDays, .treatments, .vaccines, .food])
        #expect(content.fileName == "Miago-Mochi-summary.pdf")
        #expect(content.photo == pet.photo)

        let recent = try #require(content.section(.lastThirtyDays))
        #expect(recent.title == "Last 30 days")
        #expect(recent.body.contains("Weight 4.5 kg on \(Fmt.day(HealthTestSupport.at(-28, 8, 15))) → 4.6 kg on \(Fmt.day(HealthTestSupport.at(-1, 19, 40)))."))
        #expect(recent.body.contains("Body condition 6 of 9 (owner scored, \(Fmt.day(HealthTestSupport.at(-6, 10, 15))))."))
        #expect(recent.body.contains("Symptoms noted: Vomited once (\(Fmt.day(HealthTestSupport.at(0, 14, 10))))."))

        let treatments = try #require(content.section(.treatments))
        #expect(treatments.body.contains("Flea and tick treatment, monthly, last given \(Fmt.fullDay(HealthTestSupport.at(-30, 9)))."))
        #expect(treatments.body.contains("Deworming, every 3 months, no dose logged yet."))

        let vaccines = try #require(content.section(.vaccines))
        let vaccineDay = Fmt.fullDay(HealthTestSupport.at(-289, 10))
        #expect(vaccines.body.contains("FPV, FHV and FCV, \(vaccineDay)."))
        #expect(vaccines.body.contains("Rabies, \(vaccineDay)."))

        let food = try #require(content.section(.food))
        #expect(food.body == "Dry adult food twice daily. Treats average 32 kcal a day over 7 days logged this week.")

        #expect(content.footer == "Prepared by the owner with Miago on \(Fmt.fullDay(now)). Owner-recorded information.")
    }

    @Test func reasonIsIncludedOnlyWhenGiven() throws {
        let (container, pet, settings) = try mochi()
        _ = container
        let now = HealthTestSupport.evening()
        let content = VetSummary.make(pet: pet, reason: "  Straining in the litter box since this morning.  ", now: now, settings: settings)
        #expect(content.sections.first?.kind == .reason)
        #expect(content.sections.first?.title == "Reason for visit")
        #expect(content.sections.first?.body == "Straining in the litter box since this morning.")
        #expect(VetSummary.suggestedReason(pet: pet, now: now).isEmpty)

        let check = SymptomCheckRecord(date: HealthTestSupport.at(0, 9), symptomIDs: ["strainingToUrinate", "notEating"], duration: .today, urgency: .emergency)
        check.pet = pet
        container.mainContext.insert(check)
        try container.mainContext.save()
        let suggested = VetSummary.suggestedReason(pet: pet, now: now)
        #expect(suggested == "Straining or crying in the litter box, not eating, since today (checked \(Fmt.day(HealthTestSupport.at(0, 9)))).")
        let withCheck = VetSummary.make(pet: pet, reason: suggested, now: now, settings: settings)
        #expect(try #require(withCheck.section(.lastThirtyDays)).body.contains("Straining or crying in the litter box, not eating (\(Fmt.day(HealthTestSupport.at(0, 9))), since today)"))
    }

    @Test func textVersionListsEverySection() throws {
        let (container, pet, settings) = try mochi()
        _ = container
        let content = VetSummary.make(pet: pet, reason: "Annual check-up", now: HealthTestSupport.evening(), settings: settings)
        let text = VetSummary.text(content)
        let lines = text.components(separatedBy: "\n")
        #expect(lines.first == "Mochi")
        #expect(lines.last == content.footer)
        for section in content.sections {
            #expect(lines.contains(section.title))
            #expect(lines.contains(section.body))
        }
        #expect(text.contains("Reason for visit\nAnnual check-up"))
    }

    @Test func pdfIsARealOnePageDocumentNamedAfterThePet() throws {
        let (container, pet, settings) = try mochi()
        _ = container
        let content = VetSummary.make(pet: pet, reason: "Annual check-up", now: HealthTestSupport.evening(), settings: settings)
        let data = VetSummary.pdf(content)
        #expect(data.count > 1_000)
        #expect(String(decoding: data.prefix(4), as: UTF8.self) == "%PDF")
        let provider = try #require(CGDataProvider(data: data as CFData))
        let document = try #require(CGPDFDocument(provider))
        #expect(document.numberOfPages == 1)
        let box = try #require(document.page(at: 1)).getBoxRect(.mediaBox)
        #expect(box.size == VetSummary.pageSize)

        let url = try VetSummary.writePDF(content)
        #expect(url.lastPathComponent == "Miago-Mochi-summary.pdf")
        #expect(String(decoding: try Data(contentsOf: url).prefix(4), as: UTF8.self) == "%PDF")
        #expect(VetSummary.fileName(petName: "Mr. Whiskers / 2") == "Miago-MrWhiskers2-summary.pdf")
        #expect(VetSummary.fileName(petName: "…") == "Miago-pet-summary.pdf")
    }

    @Test func petWithoutRecordsGetsPlainStatements() throws {
        let (container, settings) = try HealthTestSupport.makeStore()
        let pet = Pet(name: "Pip", species: .dog)
        container.mainContext.insert(pet)
        try container.mainContext.save()
        let content = VetSummary.make(pet: pet, reason: "", now: HealthTestSupport.evening(), settings: settings)
        #expect(content.identity == "Dog")
        #expect(content.section(.lastThirtyDays)?.body == "No weight recorded. No symptoms noted.")
        #expect(content.section(.treatments)?.body == "No current medicines recorded.")
        #expect(content.section(.vaccines)?.body == "No vaccines recorded.")
        #expect(content.section(.food)?.body == "No food note. No treats logged this week.")
        #expect(String(decoding: VetSummary.pdf(content).prefix(4), as: UTF8.self) == "%PDF")
    }
}
