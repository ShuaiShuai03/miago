import Foundation

public enum DiaryMood: String, Codable, CaseIterable, Sendable {
    case joyful
    case calm
    case curious
    case tender
    case worried
}

public struct DiaryActivity: Equatable, Sendable {
    public var kind: RoutineKind
    public var date: Date

    public init(kind: RoutineKind, date: Date) {
        self.kind = kind
        self.date = date
    }
}

public struct DiaryContext: Equatable, Sendable {
    public var status: PetStatus
    public var species: Species
    public var birthDate: Date?
    public var homeDate: Date?
    public var activities: [DiaryActivity]
    public var lastSnackDate: Date?
    public var lastWeightDate: Date?
    public var lastVetDate: Date?
    public var lastSymptomDate: Date?
    public var entryDates: [Date]
    public var seed: UInt64

    public init(
        status: PetStatus = .active,
        species: Species,
        birthDate: Date? = nil,
        homeDate: Date? = nil,
        activities: [DiaryActivity] = [],
        lastSnackDate: Date? = nil,
        lastWeightDate: Date? = nil,
        lastVetDate: Date? = nil,
        lastSymptomDate: Date? = nil,
        entryDates: [Date] = [],
        seed: UInt64 = 0
    ) {
        self.status = status
        self.species = species
        self.birthDate = birthDate
        self.homeDate = homeDate
        self.activities = activities
        self.lastSnackDate = lastSnackDate
        self.lastWeightDate = lastWeightDate
        self.lastVetDate = lastVetDate
        self.lastSymptomDate = lastSymptomDate
        self.entryDates = entryDates
        self.seed = seed
    }
}

public enum DiaryPrompt: Hashable, Sendable {
    case birthday(years: Int)
    case homeAnniversary(years: Int)
    case firstDaysHome(day: Int)
    case afterVet
    case feelingBetter
    case afterActivity(RoutineKind)
    case afterSnack
    case afterWeighing
    case firstEntry
    case welcomeBack(days: Int)
    case madeYouSmile
    case favouriteSpot
    case soundOfTheDay
    case greetingYou
    case somethingNew
    case softestMoment
    case mischief
    case windowOrWalk
    case funnyPose
    case smallHabit
    case sleepingPlace
    case thankYou
    case comfortMoment
    case comfortTouch
    case comfortFavourite
    case rememberSound
    case rememberPlace
    case rememberThanks

    public var id: String {
        switch self {
        case .birthday: "birthday"
        case .homeAnniversary: "homeAnniversary"
        case .firstDaysHome: "firstDaysHome"
        case .afterVet: "afterVet"
        case .feelingBetter: "feelingBetter"
        case .afterActivity(let kind): "afterActivity.\(kind.rawValue)"
        case .afterSnack: "afterSnack"
        case .afterWeighing: "afterWeighing"
        case .firstEntry: "firstEntry"
        case .welcomeBack: "welcomeBack"
        case .madeYouSmile: "madeYouSmile"
        case .favouriteSpot: "favouriteSpot"
        case .soundOfTheDay: "soundOfTheDay"
        case .greetingYou: "greetingYou"
        case .somethingNew: "somethingNew"
        case .softestMoment: "softestMoment"
        case .mischief: "mischief"
        case .windowOrWalk: "windowOrWalk"
        case .funnyPose: "funnyPose"
        case .smallHabit: "smallHabit"
        case .sleepingPlace: "sleepingPlace"
        case .thankYou: "thankYou"
        case .comfortMoment: "comfortMoment"
        case .comfortTouch: "comfortTouch"
        case .comfortFavourite: "comfortFavourite"
        case .rememberSound: "rememberSound"
        case .rememberPlace: "rememberPlace"
        case .rememberThanks: "rememberThanks"
        }
    }
}

public enum DiaryPromptEngine {
    static let everyday: [DiaryPrompt] = [
        .madeYouSmile, .favouriteSpot, .soundOfTheDay, .greetingYou, .somethingNew, .softestMoment,
        .mischief, .windowOrWalk, .funnyPose, .smallHabit, .sleepingPlace, .thankYou
    ]
    static let comfort: [DiaryPrompt] = [.comfortMoment, .comfortTouch, .comfortFavourite]
    static let remembrance: [DiaryPrompt] = [.rememberSound, .rememberPlace, .rememberThanks]

    public static func prompt(for context: DiaryContext, on date: Date, calendar: Calendar = .current) -> DiaryPrompt {
        let day = dayNumber(date, calendar)
        switch context.status {
        case .remembered: return pick(remembrance, day, context.seed)
        case .comfortCare: return pick(comfort, day, context.seed)
        case .preparing, .active: break
        }
        if let years = anniversary(context.birthDate, date, calendar) { return .birthday(years: years) }
        if let years = anniversary(context.homeDate, date, calendar) { return .homeAnniversary(years: years) }
        let yesterday = calendar.date(byAdding: .day, value: -1, to: date) ?? date
        let general = pick(everyday, day, context.seed)
        let recent = recentPrompts(context, date, calendar)
        if day % 2 != 0 {
            return newOnly(context, date, yesterday, calendar) ?? general
        }
        let before = calendar.date(byAdding: .day, value: -1, to: yesterday) ?? yesterday
        let shown = newOnly(context, yesterday, before, calendar)
        return recent.first { $0 != shown } ?? general
    }

    private static func newOnly(_ context: DiaryContext, _ date: Date, _ previous: Date, _ calendar: Calendar) -> DiaryPrompt? {
        let known = recentPrompts(context, previous, calendar)
        return recentPrompts(context, date, calendar).first { !known.contains($0) }
    }

    static func recentPrompts(_ context: DiaryContext, _ date: Date, _ calendar: Calendar) -> [DiaryPrompt] {
        func age(_ other: Date?) -> Int? {
            guard let other, other <= date || calendar.isDate(other, inSameDayAs: date) else { return nil }
            return calendar.dateComponents([.day], from: calendar.startOfDay(for: other), to: calendar.startOfDay(for: date)).day
        }
        var prompts: [DiaryPrompt] = []
        if let days = age(context.homeDate), days < 7 { prompts.append(.firstDaysHome(day: days + 1)) }
        if let days = age(context.lastVetDate), days <= 1 { prompts.append(.afterVet) }
        if let days = age(context.lastSymptomDate), (1...3).contains(days) { prompts.append(.feelingBetter) }
        let entries = context.entryDates.filter { $0 <= date && !calendar.isDate($0, inSameDayAs: date) }
        if entries.isEmpty, !context.entryDates.contains(where: { calendar.isDate($0, inSameDayAs: date) }) { prompts.append(.firstEntry) }
        let told: Set<RoutineKind> = [.walk, .play, .brushing, .bathing, .nailTrim, .toothBrushing]
        if let latest = context.activities.filter({ told.contains($0.kind) && (age($0.date) ?? 9) <= 1 }).max(by: { $0.date < $1.date }) {
            prompts.append(.afterActivity(latest.kind))
        }
        if let days = age(entries.max()), days >= 10 { prompts.append(.welcomeBack(days: days)) }
        if age(context.lastWeightDate) == 0 { prompts.append(.afterWeighing) }
        if age(context.lastSnackDate) == 0 { prompts.append(.afterSnack) }
        return prompts
    }

    private static func anniversary(_ start: Date?, _ date: Date, _ calendar: Calendar) -> Int? {
        guard let start, start < date else { return nil }
        let a = calendar.dateComponents([.year, .month, .day], from: start)
        let b = calendar.dateComponents([.year, .month, .day], from: date)
        guard let from = a.year, let to = b.year, to > from else { return nil }
        if a.month == b.month, a.day == b.day { return to - from }
        let isLeapDay = a.month == 2 && a.day == 29
        let leapThisYear = calendar.range(of: .day, in: .month, for: date)?.count == 29
        if isLeapDay, b.month == 2, b.day == 28, !leapThisYear { return to - from }
        return nil
    }

    private static func dayNumber(_ date: Date, _ calendar: Calendar) -> Int {
        let origin = calendar.startOfDay(for: Date(timeIntervalSinceReferenceDate: 0))
        return calendar.dateComponents([.day], from: origin, to: calendar.startOfDay(for: date)).day ?? 0
    }

    private static func pick(_ list: [DiaryPrompt], _ day: Int, _ seed: UInt64) -> DiaryPrompt {
        let offset = Int(seed % UInt64(list.count))
        let index = ((day + offset) % list.count + list.count) % list.count
        return list[index]
    }
}

public enum DiaryMoodReader {
    private static let words: [(DiaryMood, [String])] = [
        (.worried, [
            "sad", "sick", "vomit", "threw up", "limp", "hurt", "pain", "scared", "afraid", "worried", "worry", "anxious", "crying", "cried", "tired and quiet", "poorly", "unwell", "lost weight", "not eating", "lonely", "miss you", "missed you", "miss her", "miss him", "bleeding", "hiding",
            "难过", "伤心", "生病", "病了", "吐", "疼", "痛", "受伤", "害怕", "担心", "焦虑", "哭", "不舒服", "没精神", "没胃口", "不吃", "想念", "想你", "孤单", "流血", "躲起来", "拉肚子", "心疼", "难受"
        ]),
        (.joyful, [
            "happy", "happily", "joy", "excited", "ran", "running", "zoomies", "played", "playing", "jump", "wag", "best day", "loved", "party", "birthday", "fun", "treat", "laugh", "proud", "celebrat", "yay", "smile",
            "开心", "高兴", "快乐", "兴奋", "跑", "玩", "跳", "摇尾巴", "撒欢", "最棒", "生日", "好玩", "大笑", "笑", "骄傲", "庆祝", "哈哈", "幸福", "疯跑", "喜欢"
        ]),
        (.curious, [
            "curious", "sniff", "explor", "discover", "new toy", "box", "stare", "staring", "watched", "bird", "first time", "stole", "naughty", "knocked", "funny", "strange", "mischief",
            "好奇", "闻", "探索", "发现", "新玩具", "纸箱", "盯", "看鸟", "小鸟", "第一次", "偷", "调皮", "捣蛋", "打翻", "奇怪", "有趣", "搞笑"
        ]),
        (.tender, [
            "cuddle", "snuggle", "hug", "lap", "purr", "kiss", "beside me", "next to me", "love you", "gentle", "leaned", "held",
            "抱", "蹭", "呼噜", "贴着", "依偎", "亲", "陪着我", "爱你", "温柔", "靠着", "腿上", "撒娇", "黏"
        ]),
        (.calm, [
            "sleep", "slept", "asleep", "nap", "quiet", "calm", "sunbath", "sunny spot", "relax", "rest", "lazy", "peaceful", "dozed",
            "睡", "午觉", "安静", "平静", "晒太阳", "放松", "休息", "懒", "打盹", "发呆", "慢悠悠"
        ])
    ]

    private static let englishNegations: Set<String> = ["not", "no", "never", "isn't", "wasn't", "didn't", "doesn't", "don't", "without", "stopped"]
    private static let chineseNegations = ["不", "没", "没有", "别", "不再", "不太"]

    public static func mood(of text: String) -> DiaryMood {
        let lowered = text.lowercased().replacingOccurrences(of: "’", with: "'")
        var scores: [DiaryMood: Double] = [:]
        for (mood, list) in words {
            for word in list {
                for range in occurrences(of: word, in: lowered) {
                    let negated = isNegated(range, in: lowered)
                    if negated {
                        switch mood {
                        case .worried: scores[.calm, default: 0] += 0.6
                        case .joyful: scores[.worried, default: 0] += 1
                        default: break
                        }
                    } else {
                        scores[mood, default: 0] += mood == .worried ? 1.5 : 1
                    }
                }
            }
        }
        let order: [DiaryMood] = [.worried, .joyful, .tender, .curious, .calm]
        let best = order.max { (scores[$0] ?? 0, -(order.firstIndex(of: $0) ?? 0)) < (scores[$1] ?? 0, -(order.firstIndex(of: $1) ?? 0)) }
        guard let best, (scores[best] ?? 0) > 0 else { return .calm }
        return best
    }

    private static func occurrences(of word: String, in text: String) -> [Range<String.Index>] {
        var result: [Range<String.Index>] = []
        var start = text.startIndex
        let latin = word.unicodeScalars.allSatisfy(\.isASCII)
        while start < text.endIndex, let found = text.range(of: word, range: start..<text.endIndex) {
            let clear = !latin || found.lowerBound == text.startIndex || !text[text.index(before: found.lowerBound)].isASCIILetter
            let short = latin && word.count <= 4
            let ends = !short || found.upperBound == text.endIndex || !text[found.upperBound].isASCIILetter
            if clear && ends { result.append(found) }
            start = found.upperBound
        }
        return result
    }

    private static func isNegated(_ range: Range<String.Index>, in text: String) -> Bool {
        let before = text[..<range.lowerBound]
        let clause = before.split(whereSeparator: { ".!?;,，。！？；、\n".contains($0) }).last.map(String.init) ?? ""
        guard !(before.last.map { ".!?;,，。！？；、\n".contains($0) } ?? true) else { return false }
        let tail = clause.split(separator: " ").suffix(3).map(String.init)
        if tail.contains(where: englishNegations.contains) { return true }
        let near = clause.suffix(3)
        if ["特别", "差别", "超级", "忍不", "要不"].contains(where: near.hasSuffix) { return false }
        return chineseNegations.contains { near.hasSuffix($0) }
    }
}

private extension Character {
    var isASCIILetter: Bool { isASCII && isLetter }
}

public enum DiaryLookbackKind: Hashable, Sendable {
    case years(Int)
    case months(Int)
}

public struct DiaryLookback: Hashable, Sendable {
    public var id: UUID
    public var date: Date
    public var kind: DiaryLookbackKind

    public init(id: UUID, date: Date, kind: DiaryLookbackKind) {
        self.id = id
        self.date = date
        self.kind = kind
    }
}

public enum DiaryLookbackEngine {
    public static func find(_ entries: [(id: UUID, date: Date)], on date: Date, calendar: Calendar = .current, daysAround: Int = 3) -> [DiaryLookback] {
        let today = calendar.startOfDay(for: date)
        func distance(_ other: Date, _ target: Date) -> Int {
            abs(calendar.dateComponents([.day], from: calendar.startOfDay(for: other), to: target).day ?? .max)
        }
        var result: [DiaryLookback] = []
        for entry in entries where calendar.startOfDay(for: entry.date) < today {
            let span = calendar.dateComponents([.year], from: entry.date, to: date).year ?? 0
            var matched = false
            for years in Set([span, span + 1]) where years > 0 {
                guard let target = calendar.date(byAdding: .year, value: -years, to: today) else { continue }
                if distance(entry.date, target) <= daysAround {
                    result.append(DiaryLookback(id: entry.id, date: entry.date, kind: .years(years)))
                    matched = true
                    break
                }
            }
            if matched { continue }
            for months in [1, 3, 6] {
                guard let target = calendar.date(byAdding: .month, value: -months, to: today) else { continue }
                if distance(entry.date, target) == 0 {
                    result.append(DiaryLookback(id: entry.id, date: entry.date, kind: .months(months)))
                    break
                }
            }
        }
        return result.sorted {
            let first = rank($0.kind), second = rank($1.kind)
            return first == second ? $0.date > $1.date : first < second
        }
    }

    private static func rank(_ kind: DiaryLookbackKind) -> Int {
        switch kind {
        case .years(let years): years
        case .months(let months): 100 + months
        }
    }
}
