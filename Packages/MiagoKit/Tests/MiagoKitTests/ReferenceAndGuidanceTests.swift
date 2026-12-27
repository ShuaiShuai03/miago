import Foundation
import Testing
@testable import MiagoKit

@Suite struct ReferenceTests {
    @Test func libraryIsCompleteAndWellFormed() {
        #expect(ReferenceLibrary.all.count == ReferenceID.allCases.count)
        #expect(Set(ReferenceLibrary.all.map(\.id)).count == ReferenceLibrary.all.count)
        #expect(Set(ReferenceLibrary.all.map(\.url)).count == ReferenceLibrary.all.count)
        for reference in ReferenceLibrary.all {
            #expect(!reference.title.isEmpty)
            #expect(!reference.publisher.isEmpty)
            #expect(!reference.topics.isEmpty)
            #expect(reference.url.scheme == "https" || reference.url.scheme == "http")
            #expect(reference.url.host?.contains(".") == true)
            if let year = reference.year { #expect((2009...2026).contains(year)) }
            #expect(ReferenceLibrary.reference(reference.id) == reference)
        }
    }

    @Test func everyTopicHasReferences() {
        #expect(ReferenceLibrary.grouped.map(\.topic) == ReferenceTopic.allCases)
        for group in ReferenceLibrary.grouped {
            #expect(!group.references.isEmpty)
            #expect(group.references == ReferenceLibrary.references(for: group.topic))
        }
        #expect(ReferenceLibrary.references(for: .breedSuggestions).map(\.id) == [.voith2013, .gunter2018])
        #expect(ReferenceLibrary.reference(.chinaAnimalEpidemicPreventionLaw).url.absoluteString == "https://fgs.moa.gov.cn/flfg/202104/t20210425_6366545.htm")
        #expect(ReferenceLibrary.references([.wsavaDental, .capc]).map(\.year) == [2026, 2025])
    }

    @Test func noTelephoneNumbersAreShipped() {
        let digitRuns = ReferenceLibrary.all.flatMap { [$0.title, $0.publisher] }.joined(separator: " ")
        #expect(!digitRuns.contains("888"))
        #expect(!digitRuns.contains("855"))
        #expect(!digitRuns.contains("426"))
    }

    @Test func ruleCatalogListsEveryRuleWithItsStatus() {
        #expect(RuleCatalog.all.map(\.id) == RuleID.allCases)
        #expect(RuleCatalog.entry(.restingEnergy)?.values == [70, 0.75])
        #expect(RuleCatalog.entry(.restingEnergy)?.status == .verified)
        #expect(RuleCatalog.entry(.treatAllowance)?.values == [0.10])
        #expect(RuleCatalog.entry(.idealBodyConditionCat)?.status == .conflictResolved)
        #expect(RuleCatalog.entry(.weeklyWeightLossRate)?.status == .needsConfirmation)
        #expect(RuleCatalog.entry(.rabiesMainlandChinaDogs)?.status == .notInVerifiedSet)
        #expect(RuleCatalog.entry(.waterIntake)?.values.isEmpty == true)
        #expect(Set(RuleCatalog.entries(with: .productDefault).map(\.id)) == [.ownerCheckScoreMapping, .triageEscalationDefaults, .routineDefaults, .assessmentWindows])
        for entry in RuleCatalog.all where entry.status == .verified || entry.status == .conflictResolved {
            #expect(!entry.references.isEmpty)
            #expect(!entry.verifiedRows.isEmpty)
        }
    }
}

@Suite struct ParasiteGuidanceTests {
    let calendar = Fixture.utc
    let now = Fixture.now

    @Test func factsAreWellFormed() {
        #expect(Set(ParasiteGuidance.allFacts.map(\.id)).count == ParasiteGuidance.allFacts.count)
        for fact in ParasiteGuidance.allFacts {
            #expect(fact.followsProductLabel)
            #expect(fact.id.hasPrefix(fact.source.rawValue + "." + fact.species.rawValue))
            switch fact.source {
            case .esccap: #expect(fact.reference == .esccapGL1 || fact.reference == .esccapGL3)
            case .capc: #expect(fact.reference == .capc)
            case .troccap: #expect(fact.reference == (fact.species == .dog ? .troccapCanine : .troccapFeline))
            }
        }
    }

    @Test func europeUsesEsccapRiskGroups() {
        let indoorCat = PetProfile(species: .cat, birthDate: Fixture.date(2022, 1, 1), region: .europe, lifestyle: .indoors)
        let guidance = ParasiteGuidance.guidance(for: indoorCat, now: now, calendar: calendar)
        #expect(guidance.regionalSource == .esccap)
        #expect(!guidance.regionalSourceIsApproximateFit)
        #expect(guidance.ageGroup == .adult)
        #expect(guidance.recommendation == .discussRegionalGuidanceWithVet)
        #expect(guidance.facts.contains { $0.id == "esccap.cat.adult.worms.groupA" && $0.schedule == .timesPerYear(low: 1, high: 2) })
        #expect(!guidance.facts.contains { $0.id == "esccap.cat.adult.worms.groupB" })
        #expect(guidance.facts.contains { $0.target == .heartworm && $0.schedule == .monthlyThroughMosquitoSeason(plusDaysAfter: 30) })
        #expect(guidance.facts.allSatisfy { $0.source == .esccap && $0.species == .cat })
        #expect(guidance.otherSourceFacts.contains { $0.source == .capc })
        #expect(guidance.sourcesDisagree)

        let outdoorDog = PetProfile(species: .dog, birthDate: Fixture.date(2022, 1, 1), region: .europe, lifestyle: .both)
        let dogFacts = ParasiteGuidance.guidance(for: outdoorDog, now: now, calendar: calendar).facts
        #expect(dogFacts.contains { $0.id == "esccap.dog.adult.worms.groupB" && $0.schedule == .timesPerYear(low: 4, high: 4) && !$0.needsReviewBeforeUse })
        #expect(dogFacts.filter { $0.needsReviewBeforeUse }.map(\.id) == ["esccap.dog.adult.worms.groupC", "esccap.dog.adult.tapeworms.groupC", "esccap.dog.adult.worms.groupD", "esccap.dog.adult.tapeworms.groupD"])
        #expect(!dogFacts.contains { $0.id == "esccap.dog.adult.worms.groupA" })
        #expect(dogFacts.contains { $0.schedule == .atLeastTimesPerYear(4) && $0.condition == .riskUnknown })
    }

    @Test func otherRegionsUseTheirOwnSourceOrAskTheVet() {
        let usDog = PetProfile(species: .dog, birthDate: Fixture.date(2022, 1, 1), region: .unitedStates)
        let us = ParasiteGuidance.guidance(for: usDog, now: now, calendar: calendar)
        #expect(us.regionalSource == .capc)
        #expect(us.facts.contains { $0.target == .broadSpectrum && $0.schedule == .yearRound })
        #expect(us.facts.contains { $0.schedule == .timesPerYear(low: 4, high: 4) && $0.condition == .whenYearRoundControlIsNotKept })

        let puppy = PetProfile(species: .dog, birthDate: Fixture.date(2026, 11, 15), region: .mainlandChina)
        let china = ParasiteGuidance.guidance(for: puppy, now: now, calendar: calendar)
        #expect(china.regionalSource == .troccap)
        #expect(china.regionalSourceIsApproximateFit)
        #expect(china.ageGroup == .juvenile)
        #expect(china.facts.contains { $0.schedule == .everyWeeks(2) && $0.startsAtWeeks == 2 && $0.endsAt == .ageInWeeks(8) })
        #expect(china.facts.contains { $0.target == .heartworm && $0.schedule == .accordingToProductLabel && $0.startsAtWeeks == 6 })
        #expect(china.references.first == .troccapCanine)

        let elsewhere = PetProfile(species: .cat, region: .other)
        let other = ParasiteGuidance.guidance(for: elsewhere, now: now, calendar: calendar)
        #expect(other.regionalSource == nil)
        #expect(other.facts.isEmpty)
        #expect(other.recommendation == .askVet)
        #expect(!other.ageWasKnown)
        #expect(Set(other.otherSourceFacts.map(\.source)) == Set(ParasiteSource.allCases))
        let kittenStarts = ParasiteGuidance.allFacts.filter { $0.species == .cat && $0.ageGroup == .juvenile && $0.schedule == .everyWeeks(2) && $0.condition == .always }
        #expect(Set(kittenStarts.map { "\($0.source.rawValue):\($0.startsAtWeeks ?? 0)" }) == ["esccap:3", "capc:2", "troccap:3"])
    }
}

@Suite struct ComfortCareTests {
    let calendar = Fixture.utc
    let now = Fixture.now

    @Test func diarySummaryCountsDays() {
        let entries = [
            DayRatingSample(date: Fixture.daysAgo(0, hour: 11), rating: .hard, hardTags: ["troubleGettingUp", "restless"]),
            DayRatingSample(date: Fixture.daysAgo(0, hour: 21), rating: .good),
            DayRatingSample(date: Fixture.daysAgo(1, hour: 21), rating: .mixed, goodTags: ["ateWell"], hardTags: ["troubleGettingUp"]),
            DayRatingSample(date: Fixture.daysAgo(2, hour: 9), rating: .good),
            DayRatingSample(date: Fixture.daysAgo(2, hour: 21), rating: .hard, hardTags: ["troubleGettingUp"]),
            DayRatingSample(date: Fixture.daysAgo(5, hour: 21), rating: .hard),
            DayRatingSample(date: Fixture.daysAgo(12, hour: 21), rating: .good, goodTags: ["ateWell", "ateWell"]),
            DayRatingSample(date: Fixture.daysAgo(20, hour: 21), rating: .hard),
            DayRatingSample(date: Fixture.daysAgo(29, hour: 21), rating: .good, goodTags: ["sleptWell"]),
            DayRatingSample(date: Fixture.daysAgo(30, hour: 21), rating: .hard),
            DayRatingSample(date: Fixture.daysAgo(45, hour: 21), rating: .hard)
        ]
        let summary = ComfortCare.diarySummary(entries: entries.shuffled(), now: now, calendar: calendar)
        #expect(summary.windowDays == 30)
        #expect(summary.loggedDays == 7)
        #expect(summary.goodDays == 2)
        #expect(summary.mixedDays == 1)
        #expect(summary.hardDays == 4)
        #expect(summary.hardDaysInLastSeven == 3)
        #expect(summary.hardDaysEarlierInWindow == 1)
        #expect(summary.loggedDaysInLastSeven == 4)
        #expect(summary.hardDaysClusterInLastSeven)
        #expect(summary.lastEntryDate == Fixture.daysAgo(0, hour: 11))
        #expect(summary.hardTagCounts == [TagCount(tag: "troubleGettingUp", days: 3), TagCount(tag: "restless", days: 1)])
        #expect(summary.goodTagCounts == [TagCount(tag: "ateWell", days: 2), TagCount(tag: "sleptWell", days: 1)])
        #expect(!summary.isClinicalScore)
    }

    @Test func hardDaysSpreadEvenlyAreNotACluster() {
        let spread = [3, 8, 13, 18, 23].map { DayRatingSample(date: Fixture.daysAgo($0), rating: .hard) }
        let even = ComfortCare.diarySummary(entries: spread, now: now, calendar: calendar)
        #expect(even.hardDays == 5)
        #expect(even.hardDaysInLastSeven == 1)
        #expect(!even.hardDaysClusterInLastSeven)
        let none = ComfortCare.diarySummary(entries: [DayRatingSample(date: Fixture.daysAgo(1), rating: .good)], now: now, calendar: calendar)
        #expect(!none.hardDaysClusterInLastSeven)
        #expect(none.hardDays == 0)
        let weekOnly = ComfortCare.diarySummary(entries: [DayRatingSample(date: Fixture.daysAgo(1), rating: .hard)], windowDays: 7, now: now, calendar: calendar)
        #expect(!weekOnly.hardDaysClusterInLastSeven)
        let empty = ComfortCare.diarySummary(entries: [], now: now, calendar: calendar)
        #expect(empty.loggedDays == 0)
        #expect(empty.lastEntryDate == nil)
    }

    @Test func seniorCheckInCatalog() {
        #expect(ComfortCare.seniorCheckInItems.map(\.id) == SeniorCheckInItemID.allCases)
        #expect(SeniorCheckInItemID(rawValue: "slowerOnStairs") == .slowerOnStairs)
        let groups = ComfortCare.seniorCheckInGroups(for: .cat)
        #expect(groups.map(\.group) == [.moving, .sleepAndAwareness, .eatingAndDrinking])
        #expect(groups.allSatisfy { !$0.items.isEmpty })
        #expect(groups.flatMap(\.items).count == ComfortCare.seniorCheckInItems.count)
        #expect(ComfortCare.hardDayTags.contains("troubleGettingUp"))
        #expect(ComfortCare.goodDayTags.contains("ateWell"))
        #expect(Set(ComfortCare.goodDayTags).isDisjoint(with: Set(ComfortCare.hardDayTags)))
    }

    @Test func seniorCheckInComparisonFindsWhatIsNew() throws {
        let previous = SeniorCheckInSample(date: Fixture.daysAgo(31, hour: 18), itemIDs: ["slowerOnStairs", "sleepingMore"])
        let current = SeniorCheckInSample(date: Fixture.daysAgo(0, hour: 10), itemIDs: ["drinkingMore", "slowerOnStairs", "stiffAfterRest"])
        let comparison = ComfortCare.compare(current: current, previous: previous, calendar: calendar)
        #expect(comparison.newItems == ["stiffAfterRest", "drinkingMore"])
        #expect(comparison.continuingItems == ["slowerOnStairs"])
        #expect(comparison.resolvedItems == ["sleepingMore"])
        #expect(comparison.daysSincePrevious == 31)
        #expect(!comparison.isFirstCheckIn)
        #expect(!comparison.isClinicalScore)
        let first = ComfortCare.compare(current: current, previous: nil, calendar: calendar)
        #expect(first.isFirstCheckIn)
        #expect(first.newItems.isEmpty)
        #expect(first.daysSincePrevious == nil)
        let latest = try #require(ComfortCare.compareLatest(checkIns: [current, previous], calendar: calendar))
        #expect(latest == comparison)
        #expect(ComfortCare.compareLatest(checkIns: [], calendar: calendar) == nil)
    }
}
