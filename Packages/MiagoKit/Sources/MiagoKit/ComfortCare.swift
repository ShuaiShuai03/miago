import Foundation

public struct DayRatingSample: Codable, Hashable, Sendable {
    public var date: Date
    public var rating: DayRating
    public var goodTags: [String]
    public var hardTags: [String]

    public init(date: Date, rating: DayRating, goodTags: [String] = [], hardTags: [String] = []) {
        self.date = date
        self.rating = rating
        self.goodTags = goodTags
        self.hardTags = hardTags
    }
}

public struct TagCount: Codable, Hashable, Sendable, Identifiable {
    public var tag: String
    public var days: Int

    public var id: String { tag }

    public init(tag: String, days: Int) {
        self.tag = tag
        self.days = days
    }
}

public struct DayDiarySummary: Codable, Hashable, Sendable {
    public var windowDays: Int
    public var loggedDays: Int
    public var goodDays: Int
    public var mixedDays: Int
    public var hardDays: Int
    public var hardDaysInLastSeven: Int
    public var hardDaysEarlierInWindow: Int
    public var loggedDaysInLastSeven: Int
    public var hardDaysClusterInLastSeven: Bool
    public var lastEntryDate: Date?
    public var goodTagCounts: [TagCount]
    public var hardTagCounts: [TagCount]
    public var isClinicalScore: Bool

    public init(windowDays: Int, loggedDays: Int, goodDays: Int, mixedDays: Int, hardDays: Int, hardDaysInLastSeven: Int, loggedDaysInLastSeven: Int, lastEntryDate: Date?, goodTagCounts: [TagCount], hardTagCounts: [TagCount]) {
        self.windowDays = windowDays
        self.loggedDays = loggedDays
        self.goodDays = goodDays
        self.mixedDays = mixedDays
        self.hardDays = hardDays
        self.hardDaysInLastSeven = hardDaysInLastSeven
        self.hardDaysEarlierInWindow = hardDays - hardDaysInLastSeven
        self.loggedDaysInLastSeven = loggedDaysInLastSeven
        self.hardDaysClusterInLastSeven = hardDaysInLastSeven > 0 && windowDays > ComfortCare.recentDays && hardDaysInLastSeven * windowDays > hardDays * ComfortCare.recentDays
        self.lastEntryDate = lastEntryDate
        self.goodTagCounts = goodTagCounts
        self.hardTagCounts = hardTagCounts
        self.isClinicalScore = false
    }
}

public enum SeniorCheckInGroup: String, Codable, CaseIterable, Sendable {
    case moving
    case sleepAndAwareness
    case eatingAndDrinking
}

public enum SeniorCheckInItemID: String, Codable, CaseIterable, Sendable {
    case slowerOnStairs
    case stiffAfterRest
    case reluctantToJump
    case limping
    case troubleGettingUp
    case lessKeenOnWalksOrPlay
    case sleepingMore
    case restlessAtNight
    case seemsConfused
    case lessInterestedInFamily
    case accidentsIndoors
    case groomingLess
    case eatingLess
    case drinkingMore
    case troubleChewing
    case weightLooksDifferent
}

public struct SeniorCheckInItem: Codable, Hashable, Sendable, Identifiable {
    public var id: SeniorCheckInItemID
    public var group: SeniorCheckInGroup
    public var species: [Species]
    public var reference: ReferenceID

    public init(id: SeniorCheckInItemID, group: SeniorCheckInGroup, species: [Species] = Species.allCases, reference: ReferenceID = .aahaSeniorPetHandout) {
        self.id = id
        self.group = group
        self.species = species
        self.reference = reference
    }
}

public struct SeniorCheckInGroupList: Codable, Hashable, Sendable, Identifiable {
    public var group: SeniorCheckInGroup
    public var items: [SeniorCheckInItem]

    public var id: SeniorCheckInGroup { group }

    public init(group: SeniorCheckInGroup, items: [SeniorCheckInItem]) {
        self.group = group
        self.items = items
    }
}

public struct SeniorCheckInSample: Codable, Hashable, Sendable {
    public var date: Date
    public var itemIDs: [String]

    public init(date: Date, itemIDs: [String]) {
        self.date = date
        self.itemIDs = itemIDs
    }
}

public struct SeniorCheckInComparison: Codable, Hashable, Sendable {
    public var currentDate: Date
    public var previousDate: Date?
    public var daysSincePrevious: Int?
    public var newItems: [String]
    public var continuingItems: [String]
    public var resolvedItems: [String]
    public var isFirstCheckIn: Bool
    public var isClinicalScore: Bool

    public init(currentDate: Date, previousDate: Date?, daysSincePrevious: Int?, newItems: [String], continuingItems: [String], resolvedItems: [String]) {
        self.currentDate = currentDate
        self.previousDate = previousDate
        self.daysSincePrevious = daysSincePrevious
        self.newItems = newItems
        self.continuingItems = continuingItems
        self.resolvedItems = resolvedItems
        self.isFirstCheckIn = previousDate == nil
        self.isClinicalScore = false
    }
}

public enum ComfortCare {
    public static let recentDays = 7
    public static let defaultWindowDays = 30

    public static let goodDayTags = ["ateWell", "enjoyedCompany", "movedComfortably", "sleptWell", "playedOrExplored", "groomedSelf"]
    public static let hardDayTags = ["troubleGettingUp", "ateLittle", "restless", "hidAway", "accident", "seemedUncomfortable"]

    public static func diarySummary(entries: [DayRatingSample], windowDays: Int = defaultWindowDays, now: Date, calendar: Calendar) -> DayDiarySummary {
        let window = max(1, windowDays)
        let today = calendar.startOfDay(for: now)
        let first = calendar.adding(days: -(window - 1), to: today)
        let recentFirst = calendar.adding(days: -(recentDays - 1), to: today)
        var byDay: [Date: DayRatingSample] = [:]
        for entry in entries where entry.date <= now {
            let day = calendar.startOfDay(for: entry.date)
            guard day >= first else { continue }
            if let existing = byDay[day], existing.date > entry.date { continue }
            byDay[day] = entry
        }
        let days = byDay.values
        let hard = days.filter { $0.rating == .hard }
        return DayDiarySummary(
            windowDays: window,
            loggedDays: days.count,
            goodDays: days.filter { $0.rating == .good }.count,
            mixedDays: days.filter { $0.rating == .mixed }.count,
            hardDays: hard.count,
            hardDaysInLastSeven: hard.filter { calendar.startOfDay(for: $0.date) >= recentFirst }.count,
            loggedDaysInLastSeven: days.filter { calendar.startOfDay(for: $0.date) >= recentFirst }.count,
            lastEntryDate: days.map(\.date).max(),
            goodTagCounts: tagCounts(days.map(\.goodTags)),
            hardTagCounts: tagCounts(days.map(\.hardTags))
        )
    }

    static func tagCounts(_ tagLists: [[String]]) -> [TagCount] {
        var counts: [String: Int] = [:]
        for tags in tagLists {
            for tag in Set(tags) { counts[tag, default: 0] += 1 }
        }
        return counts.map { TagCount(tag: $0.key, days: $0.value) }.sorted { $0.days == $1.days ? $0.tag < $1.tag : $0.days > $1.days }
    }

    public static let seniorCheckInItems: [SeniorCheckInItem] = [
        SeniorCheckInItem(id: .slowerOnStairs, group: .moving),
        SeniorCheckInItem(id: .stiffAfterRest, group: .moving),
        SeniorCheckInItem(id: .reluctantToJump, group: .moving),
        SeniorCheckInItem(id: .limping, group: .moving),
        SeniorCheckInItem(id: .troubleGettingUp, group: .moving),
        SeniorCheckInItem(id: .lessKeenOnWalksOrPlay, group: .moving),
        SeniorCheckInItem(id: .sleepingMore, group: .sleepAndAwareness),
        SeniorCheckInItem(id: .restlessAtNight, group: .sleepAndAwareness),
        SeniorCheckInItem(id: .seemsConfused, group: .sleepAndAwareness),
        SeniorCheckInItem(id: .lessInterestedInFamily, group: .sleepAndAwareness),
        SeniorCheckInItem(id: .accidentsIndoors, group: .sleepAndAwareness),
        SeniorCheckInItem(id: .groomingLess, group: .sleepAndAwareness),
        SeniorCheckInItem(id: .eatingLess, group: .eatingAndDrinking),
        SeniorCheckInItem(id: .drinkingMore, group: .eatingAndDrinking),
        SeniorCheckInItem(id: .troubleChewing, group: .eatingAndDrinking),
        SeniorCheckInItem(id: .weightLooksDifferent, group: .eatingAndDrinking)
    ]

    public static func seniorCheckInGroups(for species: Species) -> [SeniorCheckInGroupList] {
        SeniorCheckInGroup.allCases.map { group in
            SeniorCheckInGroupList(group: group, items: seniorCheckInItems.filter { $0.group == group && $0.species.contains(species) })
        }
    }

    public static func compare(current: SeniorCheckInSample, previous: SeniorCheckInSample?, calendar: Calendar) -> SeniorCheckInComparison {
        let order = SeniorCheckInItemID.allCases.map(\.rawValue)
        func ordered(_ ids: Set<String>) -> [String] {
            ids.sorted { lhs, rhs in
                let left = order.firstIndex(of: lhs) ?? Int.max
                let right = order.firstIndex(of: rhs) ?? Int.max
                return left == right ? lhs < rhs : left < right
            }
        }
        let now = Set(current.itemIDs)
        let before = Set(previous?.itemIDs ?? [])
        return SeniorCheckInComparison(
            currentDate: current.date,
            previousDate: previous?.date,
            daysSincePrevious: previous.map { calendar.dayCount(from: $0.date, to: current.date) },
            newItems: ordered(previous == nil ? [] : now.subtracting(before)),
            continuingItems: ordered(now.intersection(before)),
            resolvedItems: ordered(before.subtracting(now))
        )
    }

    public static func compareLatest(checkIns: [SeniorCheckInSample], calendar: Calendar) -> SeniorCheckInComparison? {
        let sorted = checkIns.sorted { $0.date < $1.date }
        guard let current = sorted.last else { return nil }
        return compare(current: current, previous: sorted.dropLast().last, calendar: calendar)
    }
}
