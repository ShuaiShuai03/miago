import Foundation
import Testing
@testable import MiagoKit

@Suite struct TriageTests {
    let now = Fixture.now
    let maleCat = PetProfile(species: .cat, sex: .male, isNeutered: true, birthDate: Fixture.date(2023, 10, 3))
    let femaleCat = PetProfile(species: .cat, sex: .female, birthDate: Fixture.date(2023, 10, 3))
    let dog = PetProfile(species: .dog, sex: .male, birthDate: Fixture.date(2021, 6, 1))

    @Test func catalogIsWellFormed() {
        #expect(Set(SymptomCatalog.all.map(\.id)).count == SymptomCatalog.all.count)
        #expect(SymptomCatalog.all.count == SymptomID.allCases.count)
        #expect(SymptomCatalog.symptom(rawID: "vomiting")?.id == .vomiting)
        #expect(SymptomCatalog.symptom(rawID: "notASymptom") == nil)
        for symptom in SymptomCatalog.all {
            #expect(!symptom.species.isEmpty)
            for rule in symptom.rules {
                #expect(!rule.references.isEmpty)
                #expect(rule.urgency != .monitor)
            }
        }
        let groups = SymptomCatalog.grouped(for: .cat)
        #expect(groups.map(\.group) == SymptomGroup.allCases)
        #expect(groups.allSatisfy { !$0.symptoms.isEmpty })
        #expect(!SymptomCatalog.symptoms(for: .cat).contains { $0.id == .unproductiveRetching })
        #expect(!SymptomCatalog.symptoms(for: .dog).contains { $0.id == .lilyContact })
        #expect(SymptomCatalog.symptom(.difficultyBreathing).isUrgentOnItsOwn(for: .dog))
        #expect(SymptomCatalog.symptom(.strainingToUrinate).isUrgentOnItsOwn(for: .cat))
        #expect(!SymptomCatalog.symptom(.strainingToUrinate).isUrgentOnItsOwn(for: .dog))
        #expect(!SymptomCatalog.symptom(.notEating).isUrgentOnItsOwn(for: .cat))
        #expect(!SymptomCatalog.symptom(.vomiting).isUrgentOnItsOwn(for: .cat))
    }

    @Test func singleUrgentSignDominates() {
        let result = Triage.evaluate(symptoms: [.vomiting, .itchingOrScratching, .difficultyBreathing], duration: .today, profile: dog, now: now)
        #expect(result.urgency == .emergency)
        #expect(result.drivers.first?.symptom == .difficultyBreathing)
        #expect(result.drivers.first?.reason == .breathingDistress)
        #expect(result.drivers.first?.references == [.aahaRespiratoryDistress])
        #expect(result.escalationSigns.isEmpty)
        #expect(result.followUpAfterHours == nil)
        #expect(result.references.contains(.aahaRespiratoryDistress))
        #expect(!result.isDiagnosis)
    }

    @Test func urgentSignsAreNeverDowngradedByOtherAnswers() {
        for species in Species.allCases {
            let profile = PetProfile(species: species, sex: .female, birthDate: Fixture.date(2020, 1, 1))
            let mild = SymptomCatalog.symptoms(for: species).filter { $0.rules.isEmpty }.map(\.id)
            for urgent in SymptomCatalog.urgentSigns(for: species) {
                for duration in SymptomDuration.allCases {
                    #expect(Triage.evaluate(symptoms: [urgent], duration: duration, profile: profile, now: now).urgency == .emergency)
                    #expect(Triage.evaluate(symptoms: mild + [urgent], duration: duration, profile: profile, now: now).urgency == .emergency)
                    #expect(Triage.evaluate(symptoms: [urgent] + mild, duration: duration, profile: profile, now: now).urgency == .emergency)
                }
            }
        }
    }

    @Test func singleMildSignTodayIsMonitoredWithAFollowUp() {
        let result = Triage.evaluate(symptomIDs: ["vomiting"], duration: .today, profile: maleCat, now: now)
        #expect(result.urgency == .monitor)
        #expect(result.drivers == [TriageDriver(symptom: .vomiting, urgency: .monitor, reason: .singleSignNoticedToday, references: [])])
        #expect(result.followUpAfterHours == 24)
        #expect(result.followUpDate == Fixture.date(2026, 12, 28, 12))
        #expect(result.escalationSigns.contains(.strainingToUrinate))
        #expect(result.escalationSigns.contains(.difficultyBreathing))
        #expect(!result.escalationSigns.contains(.unproductiveRetching))
        let canine = Triage.evaluate(symptoms: [.vomiting], duration: .today, profile: dog, now: now)
        #expect(Array(canine.escalationSigns.prefix(2)) == [.unproductiveRetching, .swollenBelly])
        #expect(Set(canine.escalationSigns) == Set(SymptomCatalog.urgentSigns(for: .dog)))
        #expect(result.escalationConditions.contains(.anyEscalationSignAppears))
        #expect(result.escalationConditions.contains(.signStillPresentAtFollowUp(hours: 24)))
        #expect(!result.references.isEmpty)
    }

    @Test func persistenceAndSeveralSignsMeanSameDay() {
        let persistent = Triage.evaluate(symptoms: [.vomiting], duration: .twoToThreeDays, profile: dog, now: now)
        #expect(persistent.urgency == .sameDay)
        #expect(persistent.drivers.first?.reason == .persistsBeyondToday(duration: .twoToThreeDays))
        #expect(persistent.followUpAfterHours == nil)
        #expect(!persistent.escalationSigns.isEmpty)
        let several = Triage.evaluate(symptoms: [.vomiting, .lethargy], duration: .today, profile: dog, now: now)
        #expect(several.urgency == .sameDay)
        #expect(several.drivers.first?.reason == .severalSignsTogether(count: 2))
        let duplicate = Triage.evaluate(symptoms: [.vomiting, .vomiting], duration: .today, profile: dog, now: now)
        #expect(duplicate.urgency == .monitor)
        #expect(duplicate.symptoms == [.vomiting])
    }

    @Test func urinaryBlockageRuleIsSpecificToCats() {
        let male = Triage.evaluate(symptoms: [.strainingToUrinate], duration: .today, profile: maleCat, now: now)
        #expect(male.urgency == .emergency)
        #expect(male.drivers.first?.reason == .possibleUrinaryBlockage(maleCatAtGreaterRisk: true))
        #expect(male.drivers.first?.references == [.cornellFelineHealth, .internationalCatCareUrinary])
        let female = Triage.evaluate(symptoms: [.littleOrNoUrine], duration: .today, profile: femaleCat, now: now)
        #expect(female.urgency == .emergency)
        #expect(female.drivers.first?.reason == .possibleUrinaryBlockage(maleCatAtGreaterRisk: false))
        let canine = Triage.evaluate(symptoms: [.strainingToUrinate], duration: .today, profile: dog, now: now)
        #expect(canine.urgency == .sameDay)
        #expect(canine.drivers.first?.reason == .conservativeFloor)
    }

    @Test func bloatSignsAreUrgentForDogsAndNotOfferedForCats() {
        let retching = Triage.evaluate(symptoms: [.unproductiveRetching], duration: .today, profile: dog, now: now)
        #expect(retching.urgency == .emergency)
        #expect(retching.drivers.first?.reason == .possibleBloat)
        #expect(retching.references.contains(.msdManual))
        #expect(Triage.evaluate(symptoms: [.swollenBelly], duration: .today, profile: dog, now: now).urgency == .emergency)
        let feline = Triage.evaluate(symptoms: [.unproductiveRetching], duration: .today, profile: maleCat, now: now)
        #expect(feline.urgency == .monitor)
        #expect(feline.symptoms.isEmpty)
        #expect(feline.ignoredSymptomIDs == ["unproductiveRetching"])
        #expect(Triage.evaluate(symptoms: [.swollenBelly], duration: .today, profile: maleCat, now: now).urgency == .sameDay)
    }

    @Test func catNotEatingForMoreThanADayIsUrgent() {
        let today = Triage.evaluate(symptoms: [.notEating], duration: .today, profile: femaleCat, now: now)
        #expect(today.urgency == .monitor)
        #expect(today.escalationConditions.contains(.catStopsEatingForMoreThan(hours: 24)))
        let longer = Triage.evaluate(symptoms: [.notEating], duration: .twoToThreeDays, profile: femaleCat, now: now)
        #expect(longer.urgency == .emergency)
        #expect(longer.drivers.first?.reason == .catNotEating(overHours: 24))
        #expect(longer.drivers.first?.references == [.aahaSeniorPetHandout])
        let canine = Triage.evaluate(symptoms: [.notEating], duration: .twoToThreeDays, profile: dog, now: now)
        #expect(canine.urgency == .sameDay)
    }

    @Test func otherSpeciesSpecificAndSeizureRules() {
        #expect(Triage.evaluate(symptoms: [.lilyContact], duration: .today, profile: maleCat, now: now).urgency == .emergency)
        #expect(Triage.evaluate(symptoms: [.lilyContact], duration: .today, profile: dog, now: now).symptoms.isEmpty)
        #expect(Triage.evaluate(symptoms: [.openMouthBreathing], duration: .today, profile: femaleCat, now: now).drivers.first?.reason == .catOpenMouthBreathing)
        #expect(Triage.evaluate(symptoms: [.seizureOverFiveMinutes], duration: .today, profile: dog, now: now).drivers.first?.reason == .prolongedSeizure(overMinutes: 5))
        #expect(Triage.evaluate(symptoms: [.repeatedSeizures], duration: .today, profile: dog, now: now).drivers.first?.reason == .clusterSeizures(atLeast: 2, withinHours: 24))
        #expect(Triage.evaluate(symptoms: [.seizureBrief], duration: .today, profile: dog, now: now).urgency == .sameDay)
        #expect(Triage.evaluate(symptoms: [.ateSomethingToxic], duration: .today, profile: dog, now: now).references == [.avmaFirstAid, .aspcaPoison])
        #expect(Triage.evaluate(symptoms: [.overheating], duration: .today, profile: dog, now: now).urgency == .emergency)
        #expect(Triage.evaluate(symptoms: [.paleGums], duration: .today, profile: maleCat, now: now).drivers.first?.reason == .possibleInternalBleeding)
        #expect(Triage.evaluate(symptoms: [.collapse], duration: .today, profile: maleCat, now: now).drivers.first?.reason == .collapse)
        #expect(Triage.evaluate(symptoms: [.collapse], duration: .today, profile: dog, now: now).references == [.avmaFirstAid])
    }

    @Test func anySeizureInASeniorPetIsUrgent() {
        let calendar = Fixture.utc
        let seniorCat = PetProfile(species: .cat, sex: .female, birthDate: Fixture.date(2014, 5, 1))
        let seniorDog = PetProfile(species: .dog, birthDate: Fixture.date(2015, 1, 1), expectedLifespanYears: 12, breedIsVerified: true)
        for profile in [seniorCat, seniorDog] {
            #expect(Triage.isSenior(profile: profile, now: now, calendar: calendar))
            for duration in SymptomDuration.allCases {
                let result = Triage.evaluate(symptoms: [.seizureBrief], duration: duration, profile: profile, now: now, calendar: calendar)
                #expect(result.urgency == .emergency)
                #expect(result.drivers.first == TriageDriver(symptom: .seizureBrief, urgency: .emergency, reason: .seizureInSeniorPet, references: [.aahaSeniorPetHandout]))
                #expect(result.references == [.aahaSeniorPetHandout])
                #expect(result.seniorRulesApplied)
                #expect(result.followUpAfterHours == nil)
            }
            #expect(Triage.evaluate(symptoms: [.itchingOrScratching, .seizureBrief, .coughing], duration: .today, profile: profile, now: now, calendar: calendar).urgency == .emergency)
            #expect(Triage.evaluate(symptomIDs: ["seizureBrief"], duration: .today, profile: profile, now: now).urgency == .emergency)
            #expect(SymptomCatalog.urgentSigns(for: profile.species, isSenior: true).contains(.seizureBrief))
            #expect(!SymptomCatalog.urgentSigns(for: profile.species).contains(.seizureBrief))
            let mild = Triage.evaluate(symptoms: [.vomiting], duration: .today, profile: profile, now: now, calendar: calendar)
            #expect(mild.urgency == .monitor)
            #expect(mild.escalationSigns.contains(.seizureBrief))
        }
    }

    @Test func seizureRulesForPetsThatAreNotSenior() {
        let calendar = Fixture.utc
        let tenthBirthday = PetProfile(species: .cat, birthDate: Fixture.date(2016, 12, 27))
        let oldDogWithoutLifespan = PetProfile(species: .dog, birthDate: Fixture.date(2011, 1, 1))
        let photoBreedDog = PetProfile(species: .dog, birthDate: Fixture.date(2011, 1, 1), expectedLifespanYears: 9, breedIsVerified: false)
        let unknownAge = PetProfile(species: .cat)
        for profile in [maleCat, dog, tenthBirthday, oldDogWithoutLifespan, photoBreedDog, unknownAge] {
            #expect(!Triage.isSenior(profile: profile, now: now, calendar: calendar))
            let brief = Triage.evaluate(symptoms: [.seizureBrief], duration: .today, profile: profile, now: now, calendar: calendar)
            #expect(brief.urgency == .sameDay)
            #expect(brief.drivers.first?.reason == .conservativeFloor)
            #expect(!brief.seniorRulesApplied)
            #expect(Array(brief.escalationSigns.filter { [.seizureOverFiveMinutes, .repeatedSeizures].contains($0) }) == [.seizureOverFiveMinutes, .repeatedSeizures])
            #expect(!brief.escalationSigns.contains(.seizureBrief))
            #expect(brief.references.contains(.avmaFirstAid))
            #expect(Triage.evaluate(symptoms: [.seizureOverFiveMinutes], duration: .today, profile: profile, now: now, calendar: calendar).urgency == .emergency)
            #expect(Triage.evaluate(symptoms: [.repeatedSeizures], duration: .today, profile: profile, now: now, calendar: calendar).urgency == .emergency)
        }
        let dayAfter = Triage.evaluate(symptoms: [.seizureBrief], duration: .today, profile: tenthBirthday, now: Fixture.date(2026, 12, 28, 12), calendar: calendar)
        #expect(dayAfter.urgency == .emergency)
        #expect(SymptomRule(urgency: .emergency, reason: .seizureInSeniorPet, references: [.aahaSeniorPetHandout], seniorOnly: true).matches(species: .cat, duration: .today) == false)
        #expect(RuleCatalog.entry(.seniorSeizure)?.status == .notInVerifiedSet)
    }

    @Test func unknownIdentifiersAreReportedAndIgnored() {
        let result = Triage.evaluate(symptomIDs: ["madeUp", "vomiting", "collapse"], duration: .today, profile: dog, now: now)
        #expect(result.ignoredSymptomIDs == ["madeUp"])
        #expect(result.urgency == .emergency)
        let empty = Triage.evaluate(symptomIDs: [], duration: .today, profile: dog, now: now)
        #expect(empty.urgency == .monitor)
        #expect(empty.drivers.isEmpty)
    }
}
