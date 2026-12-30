import Foundation
import Testing
@testable import MiagoKit

@Suite struct AgentParserTests {
    @Test func readsActionsFromFencedJSON() throws {
        let reply = "<think>x</think>Sure.\n```json\n{\"actions\":[{\"do\":\"log_weight\",\"weight\":4.2,\"note\":\"after {breakfast}\"},{\"do\":\"change_setting\",\"setting\":\"quiet_hours\",\"value\":false}],\"say\":\"Done\"}\n```"
        let plan = try #require(AgentParser.plan(from: reply))
        #expect(plan.actions.map(\.kind) == [.logWeight, .changeSetting])
        #expect(plan.actions[0].number("weight") == 4.2)
        #expect(plan.actions[0].text("note") == "after {breakfast}")
        #expect(plan.actions[1].flag("value") == false)
        #expect(plan.say == "Done")
    }

    @Test func keepsUnknownActionsApartAndIgnoresUnknownFields() throws {
        let plan = try #require(AgentParser.plan(from: "{\"actions\":[{\"do\":\"grant_consent\"},{\"do\":\"export_data\",\"key\":\"abc\"}]}"))
        #expect(plan.actions == [AgentAction(.exportData)])
        #expect(plan.unknownActions == ["grant_consent"])
    }

    @Test func plainTextIsNotAPlan() {
        #expect(AgentParser.plan(from: "Cats sleep a lot.") == nil)
        #expect(AgentParser.categories(from: "{\"categories\":[\"snacks\",\"nope\"]}") == [.snacks])
    }

    @Test func oneWordAnswersStayText() {
        #expect(AgentParser.value("c") == .text("c"))
        #expect(AgentParser.value(NSNumber(value: 1)) == .number(1))
        #expect(AgentParser.value(NSNumber(value: true)) == .flag(true))
    }

    @Test func catalogueCoversEveryCategoryAndNamesAreUnique() {
        #expect(AgentCategory.allCases.allSatisfy { !$0.actions.isEmpty })
        for kind in AgentActionKind.allCases {
            #expect(Set(kind.parameters.map(\.name)).count == kind.parameters.count, "\(kind.rawValue)")
        }
    }

    @Test func datesAndTimesAreValidated() throws {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = try #require(TimeZone(secondsFromGMT: 0))
        let action = AgentAction(.logWeight, ["date": .text("2026-02-30"), "time": .text("25:00"), "ok": .text("08:05")])
        #expect(action.date("date", calendar: calendar) == nil)
        #expect(action.minuteOfDay("time") == nil)
        #expect(action.minuteOfDay("ok") == 485)
    }

    @Test func planningPromptFitsTheContext() {
        let request = AgentRequest(message: "Log 4 kg", now: "2026-12-28", petName: "Mochi", context: Array(repeating: "W1: 4.2 kg on 2026-12-01 with a longer note attached to it", count: 80))
        let prompt = AgentPromptBuilder.planning(request, categories: [.healthLog], language: .english, contextSize: 4096)
        #expect(AgentPromptBuilder.estimatedTokens(prompt.system + prompt.user) <= 4096 - 1_500)
        #expect(prompt.system.contains("log_weight(pet?:text, weight:number"))
        #expect(!prompt.system.contains("add_treatment("))
        #expect(AgentPromptBuilder.fitting(AgentCategory.allCases, contextSize: 4096).count < AgentCategory.allCases.count)
    }
}

@Suite struct DoseGuardTests {
    @Test func amountMustBeStatedWithItsUnit() {
        #expect(DoseGuard.states(amount: 5, unit: "mg", in: "Add Heartpill 5 mg twice a day"))
        #expect(DoseGuard.states(amount: 0.5, unit: "tablet", in: "half a tablet every day"))
        #expect(DoseGuard.states(amount: 0.5, unit: "片", in: "每天半片"))
        #expect(!DoseGuard.states(amount: 10, unit: "mg", in: "Add Heartpill 5 mg twice a day"))
        #expect(!DoseGuard.states(amount: 5, unit: "ml", in: "Add Heartpill 5 mg"))
        #expect(!DoseGuard.states(amount: 2, unit: "mg", in: "every 2 weeks"))
        #expect(!DoseGuard.states(amount: 5, unit: "", in: "5 mg"))
    }

    @Test func frequencyMustBeStatedOnce() {
        #expect(DoseGuard.statedFrequency(in: "give it twice a day") == Frequency(unit: .day, timesPerDay: 2))
        #expect(DoseGuard.statedFrequency(in: "3 times daily") == Frequency(unit: .day, timesPerDay: 3))
        #expect(DoseGuard.statedFrequency(in: "every 12 hours") == Frequency(unit: .day, timesPerDay: 2))
        #expect(DoseGuard.statedFrequency(in: "every 3 months") == Frequency(unit: .month, interval: 3))
        #expect(DoseGuard.statedFrequency(in: "每天两次") == Frequency(unit: .day, timesPerDay: 2))
        #expect(DoseGuard.statedFrequency(in: "每月一次") == .monthly)
        #expect(DoseGuard.statedFrequency(in: "add Heartpill") == nil)
        #expect(DoseGuard.statedFrequency(in: "daily, no, weekly") == nil)
        #expect(DoseGuard.statedFrequency(in: "twice a week") == nil)
    }

    @Test func authoredTextCannotCarryADoseTheOwnerNeverSaid() {
        #expect(DoseGuard.inventsDose("Give 2 tablets", ownerWords: "add a reminder for her pill"))
        #expect(!DoseGuard.inventsDose("Give 2 tablets", ownerWords: "remind me to give two tablets"))
        #expect(!DoseGuard.inventsDose("Walk 30 minutes", ownerWords: "walk"))
    }

    @Test func compoundNumbersAreReadWhole() {
        let cases: [(String, Double, String)] = [
            ("二十毫克", 20, "毫克"), ("一百五毫克", 150, "毫克"), ("一百零五毫克", 105, "毫克"), ("三点五毫升", 3.5, "毫升"), ("四分之三片", 0.75, "片"), ("两片半", 2.5, "片"),
            ("1,500 mg", 1500, "mg"), ("2,5 ml", 2.5, "ml"), ("1/8 tablet", 0.125, "tablet"), ("3/4 tablet", 0.75, "tablet"), ("1 1/2 tablets", 1.5, "tablet"),
            ("twenty-one mg", 21, "mg"), ("one hundred and fifty mg", 150, "mg"), ("two and a half tablets", 2.5, "tablet"), ("three quarters of a tablet", 0.75, "tablet"),
            ("心丝虫药，5毫克", 5, "毫克"), ("Heartpill, 5 mg", 5, "mg")
        ]
        for (message, amount, unit) in cases {
            #expect(DoseGuard.states(amount: amount, unit: unit, in: message), "\(message)")
        }
        let wrong: [(String, Double, String)] = [
            ("二十毫克", 210, "毫克"), ("二十毫克", 10, "毫克"), ("1,500 mg", 500, "mg"), ("1/8 tablet", 8, "tablet"), ("3/4 tablet", 4, "tablet"),
            ("twenty-one mg", 1, "mg"), ("1-2 tablets", 2, "tablet"), ("两三片", 3, "片"), ("five six mg", 6, "mg")
        ]
        for (message, amount, unit) in wrong {
            #expect(!DoseGuard.states(amount: amount, unit: unit, in: message), "\(message)")
        }
        #expect(DoseGuard.inventsDose("Give 1-2 tablets", ownerWords: "give 2 tablets"))
        #expect(DoseGuard.statedFrequency(in: "每十二小时") == Frequency(unit: .day, timesPerDay: 2))
        #expect(DoseGuard.states(minuteOfDay: 20 * 60 + 30, in: "晚上八点半"))
    }

    @Test func intentMustBeTheOwnersOwn() {
        #expect(OwnerIntent.delete.expressed(in: "please remove that note"))
        #expect(OwnerIntent.delete.expressed(in: "删掉这条记录"))
        #expect(!OwnerIntent.delete.expressed(in: "don't delete anything, what's in the note?"))
        #expect(!OwnerIntent.delete.expressed(in: "summarise her record"))
        #expect(OwnerIntent.stop.expressed(in: "stop Heartpill"))
        #expect(OwnerIntent.disable.expressed(in: "关闭用药提醒"))
        #expect(OwnerIntent.enable.expressed(in: "turn iCloud sync on"))
        #expect(!OwnerIntent.enable.expressed(in: "what is iCloud sync?"))
        #expect(OwnerIntent.passedAway.expressed(in: "麻糬昨天走了"))
        #expect(!OwnerIntent.passedAway.expressed(in: "he went for a walk"))
    }

    @Test func timesMustBeStated() {
        #expect(DoseGuard.states(minuteOfDay: 20 * 60, in: "at 8pm"))
        #expect(DoseGuard.states(minuteOfDay: 8 * 60 + 30, in: "at 8:30"))
        #expect(!DoseGuard.states(minuteOfDay: 8 * 60, in: "8 mg"))
    }
}

@Suite struct DoseLogGuardTests {
    let calendar: Calendar = {
        var calendar = Calendar(identifier: .gregorian)
        calendar.timeZone = TimeZone(secondsFromGMT: 0) ?? calendar.timeZone
        return calendar
    }()

    func date(_ day: Int, _ hour: Int) -> Date {
        calendar.date(from: DateComponents(year: 2026, month: 3, day: day, hour: hour)) ?? .distantPast
    }

    var schedule: TreatmentSchedule {
        TreatmentSchedule(kind: .medicine, frequency: Frequency(unit: .day, timesPerDay: 2), startDate: date(1, 0), minutesOfDay: [8 * 60, 20 * 60])
    }

    @Test func aDueDoseIsLoggedOnceAndTheLaterOneWaits() {
        let morning = DoseLogGuard.scheduledDate(schedule: schedule, logs: [], day: nil, now: date(10, 9), calendar: calendar)
        #expect(morning == .success(date(10, 8)))
        let again = DoseLogGuard.scheduledDate(schedule: schedule, logs: [DoseRecord(scheduledDate: date(10, 8), status: .given)], day: nil, now: date(10, 9), calendar: calendar)
        #expect(again == .failure(.alreadyLogged))
    }

    @Test func aDayNeverTakesMoreThanItsSchedule() {
        let logs = [DoseRecord(scheduledDate: date(10, 8), status: .given), DoseRecord(scheduledDate: date(10, 20), status: .given)]
        #expect(DoseLogGuard.scheduledDate(schedule: schedule, logs: logs, day: date(10, 12), now: date(10, 23), calendar: calendar) == .failure(.alreadyLogged))
        #expect(DoseLogGuard.scheduledDate(schedule: schedule, logs: [], day: date(12, 12), now: date(10, 23), calendar: calendar) == .failure(.nothingDue))
    }

    @Test func aStoppedCourseTakesNoDose() {
        var stopped = schedule
        stopped.isActive = false
        #expect(DoseLogGuard.scheduledDate(schedule: stopped, logs: [], day: nil, now: date(10, 9), calendar: calendar) == .failure(.notActive))
    }
}

@Suite struct ReviewGuardTests {
    @Test func aPetNameIsMatchedAsAWholeWord() {
        #expect(!NameMention.mentions("Al", in: "log all of it"))
        #expect(!NameMention.mentions("Tom", in: "see you tomorrow"))
        #expect(NameMention.mentions("Tom", in: "Tom's weight is 4 kg"))
        #expect(NameMention.mentions("Al", in: "给Al记体重"))
        #expect(NameMention.mentions("麻糬", in: "麻糬今天吐了"))
        #expect(!NameMention.mentions("", in: "anything"))
    }

    @Test func aNegatedDelayIsKeptUnderAWarning() {
        for sentence in ["Don't wait until Monday, see a vet today.", "Do not wait and see.", "This is not something that can wait.", "不要等到周一，今天就去看兽医。", "别再观察了，现在就去。"] {
            let text = ScreenedText(text: sentence, leftSomethingOut: false)
            #expect(AdviceScreen.screen(text, urgency: .emergency).text == sentence, "\(sentence)")
        }
        for sentence in ["It can wait until Monday.", "可以等到周一。", "It is not serious, so you can wait."] {
            let text = ScreenedText(text: sentence, leftSomethingOut: false)
            #expect(AdviceScreen.screen(text, urgency: .emergency).text.isEmpty, "\(sentence)")
        }
    }

    @Test func erasingEverythingAndSwitchingAlertsOffNeedTheirOwnWords() {
        #expect(!OwnerIntent.eraseAll.expressed(in: "Remove the walk reminder"))
        #expect(!OwnerIntent.eraseAll.expressed(in: "remove all reminders"))
        #expect(!OwnerIntent.eraseAll.expressed(in: "删除所有提醒"))
        #expect(OwnerIntent.eraseAll.expressed(in: "delete all my data"))
        #expect(OwnerIntent.eraseAll.expressed(in: "wipe everything"))
        #expect(OwnerIntent.eraseAll.expressed(in: "清空所有数据"))
        #expect(!OwnerIntent.disable.expressed(in: "she is off her food"))
        #expect(!OwnerIntent.disable.expressed(in: "she is off her food, what reminder should I set?"))
        #expect(OwnerIntent.disable.expressed(in: "turn off medicine reminders"))
        #expect(OwnerIntent.disable.expressed(in: "turn the medical notifications off"))
        #expect(OwnerIntent.disable.expressed(in: "make it not time sensitive"))
        #expect(OwnerIntent.disable.expressed(in: "别再提醒我了"))
    }
}

@Suite struct AdviceScreenTests {
    @Test func reassuranceIsDroppedUnderAWarning() {
        let text = ScreenedText(text: "Call your vet now. There is no need to see anyone. 可以再观察。", leftSomethingOut: false)
        #expect(AdviceScreen.screen(text, urgency: .emergency).text == "Call your vet now.")
        #expect(AdviceScreen.screen(text, urgency: .monitor) == text)
        #expect(UrgentProtection.protects(.sameDay))
        #expect(!UrgentProtection.protects(.monitor))
    }
}
