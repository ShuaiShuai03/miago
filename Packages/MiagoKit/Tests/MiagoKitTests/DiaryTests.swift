import Foundation
import Testing
@testable import MiagoKit

private let calendar: Calendar = {
    var calendar = Calendar(identifier: .gregorian)
    calendar.timeZone = TimeZone(identifier: "Asia/Shanghai")!
    return calendar
}()

private func day(_ year: Int, _ month: Int, _ day: Int, _ hour: Int = 12) -> Date {
    calendar.date(from: DateComponents(year: year, month: month, day: day, hour: hour))!
}

private func after(_ days: Int, _ date: Date) -> Date {
    calendar.date(byAdding: .day, value: days, to: date)!
}

struct DiaryPromptTests {
    private let start = day(2026, 3, 2)

    @Test(arguments: [PetStatus.active, .comfortCare, .remembered])
    func promptChangesEveryDayAndStaysTheSameWithinADay(status: PetStatus) {
        let context = DiaryContext(status: status, species: .cat, entryDates: [day(2026, 3, 1)], seed: 5)
        for offset in 0..<8 {
            let today = after(offset, start)
            let one = DiaryPromptEngine.prompt(for: context, on: today, calendar: calendar)
            #expect(one == DiaryPromptEngine.prompt(for: context, on: today.addingTimeInterval(6 * 3600), calendar: calendar))
            #expect(one != DiaryPromptEngine.prompt(for: context, on: after(1, today), calendar: calendar))
        }
    }

    @Test func activeLogsStillChangeThePromptEachDay() {
        let activities = (0..<10).map { DiaryActivity(kind: .walk, date: after($0, start)) }
        let context = DiaryContext(species: .dog, activities: activities, entryDates: [after(-1, start)], seed: 2)
        for offset in 1..<9 {
            let today = DiaryPromptEngine.prompt(for: context, on: after(offset, start), calendar: calendar)
            let tomorrow = DiaryPromptEngine.prompt(for: context, on: after(offset + 1, start), calendar: calendar)
            #expect(today != tomorrow)
        }
    }

    @Test func usesRecentRecords() {
        func prompt(_ change: (inout DiaryContext) -> Void) -> DiaryPrompt {
            var context = DiaryContext(species: .dog, entryDates: [after(-1, start)])
            change(&context)
            return DiaryPromptEngine.prompt(for: context, on: start, calendar: calendar)
        }
        #expect(prompt { $0.activities = [DiaryActivity(kind: .walk, date: start)] } == .afterActivity(.walk))
        #expect(prompt { $0.lastVetDate = start } == .afterVet)
        #expect(prompt { $0.lastWeightDate = start } == .afterWeighing)
        #expect(prompt { $0.lastSnackDate = start } == .afterSnack)
        let empty = DiaryContext(species: .dog)
        let two = [start, after(1, start)].map { DiaryPromptEngine.prompt(for: empty, on: $0, calendar: calendar) }
        #expect(two.contains(.firstEntry))
        #expect(prompt { $0.entryDates = [after(-20, start)] } == .welcomeBack(days: 20))
        #expect(prompt { $0.homeDate = after(-2, start) } == .firstDaysHome(day: 3))
        #expect(prompt { $0.birthDate = day(2023, 3, 2) } == .birthday(years: 3))
        #expect(prompt { $0.homeDate = day(2024, 3, 2) } == .homeAnniversary(years: 2))
    }

    @Test func leapDayBirthdayIsKeptInOrdinaryYears() {
        let context = DiaryContext(species: .cat, birthDate: day(2024, 2, 29))
        #expect(DiaryPromptEngine.prompt(for: context, on: day(2026, 2, 28), calendar: calendar) == .birthday(years: 2))
        #expect(DiaryPromptEngine.prompt(for: context, on: day(2028, 2, 28), calendar: calendar) != .birthday(years: 4))
        #expect(DiaryPromptEngine.prompt(for: context, on: day(2028, 2, 29), calendar: calendar) == .birthday(years: 4))
    }

    @Test func gentleStagesNeverGetCheerfulPrompts() {
        for offset in 0..<30 {
            let date = after(offset, start)
            let remembered = DiaryContext(status: .remembered, species: .cat, birthDate: date, activities: [DiaryActivity(kind: .play, date: date)])
            #expect(DiaryPromptEngine.remembrance.contains(DiaryPromptEngine.prompt(for: remembered, on: date, calendar: calendar)))
            let comfort = DiaryContext(status: .comfortCare, species: .cat, activities: [DiaryActivity(kind: .play, date: date)])
            #expect(DiaryPromptEngine.comfort.contains(DiaryPromptEngine.prompt(for: comfort, on: date, calendar: calendar)))
        }
    }
}

struct DiaryMoodTests {
    @Test(arguments: [
        ("We played fetch and she was so happy", DiaryMood.joyful),
        ("今天在公园疯跑，特别开心", .joyful),
        ("He threw up twice and I'm worried", .worried),
        ("她今天没胃口，一直躲起来，我很担心", .worried),
        ("She slept in the sunny spot all afternoon", .calm),
        ("晒太阳，睡了一下午", .calm),
        ("Found a new box and sniffed every corner", .curious),
        ("第一次看到小鸟，好奇地盯了好久", .curious),
        ("Curled up on my lap and purred", .tender),
        ("一直贴着我呼噜", .tender),
        ("", .calm),
        ("Tuesday", .calm)
    ])
    func readsMood(text: String, mood: DiaryMood) {
        #expect(DiaryMoodReader.mood(of: text) == mood)
    }

    @Test func negationTurnsTheMeaningRound() {
        #expect(DiaryMoodReader.mood(of: "She was not happy today") == .worried)
        #expect(DiaryMoodReader.mood(of: "她今天不开心") == .worried)
        #expect(DiaryMoodReader.mood(of: "Not sick any more") == .calm)
        #expect(DiaryMoodReader.mood(of: "今天特别开心") == .joyful)
        #expect(DiaryMoodReader.mood(of: "她终于不担心了") == .calm)
    }

    @Test func partsOfOtherWordsDoNotCount() {
        #expect(DiaryMoodReader.mood(of: "The painting was orange") == .calm)
        #expect(DiaryMoodReader.mood(of: "Transport crate arrived") == .calm)
    }
}

struct DiaryLookbackTests {
    private let today = day(2026, 6, 15)

    private func kinds(_ dates: [Date]) -> [DiaryLookbackKind] {
        DiaryLookbackEngine.find(dates.map { (UUID(), $0) }, on: today, calendar: calendar).map(\.kind)
    }

    @Test func findsTheSameTimeInEarlierYears() {
        #expect(kinds([day(2025, 6, 15), day(2024, 6, 13), day(2023, 6, 18)]) == [.years(1), .years(2), .years(3)])
        #expect(kinds([day(2025, 6, 10), day(2025, 7, 15), today, day(2026, 6, 14)]).isEmpty)
    }

    @Test func offersMonthsForNewDiaries() {
        #expect(kinds([day(2026, 5, 15), day(2026, 3, 15), day(2025, 12, 15), day(2026, 5, 14)]) == [.months(1), .months(3), .months(6)])
    }

    @Test func worksAcrossNewYear() {
        let result = DiaryLookbackEngine.find([(UUID(), day(2025, 12, 31))], on: day(2027, 1, 2), calendar: calendar)
        #expect(result.map(\.kind) == [.years(1)])
    }
}
