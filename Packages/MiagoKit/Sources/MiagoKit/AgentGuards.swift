import Foundation

public enum UrgentProtection {
    public static func protects(_ urgency: Urgency) -> Bool {
        urgency >= .sameDay
    }
}

public enum AdviceScreen {
    static let downgrades = [
        "no need to see", "no need for a vet", "don't need to see", "do not need to see", "don't need a vet", "do not need a vet", "not need a vet",
        "needn't see", "no vet needed", "not necessary to see", "unnecessary to see", "not urgent", "no rush", "wait and see", "can wait", "monitor at home",
        "nothing to worry", "no cause for concern", "not an emergency", "ignore the warning",
        "不用看兽医", "不需要看兽医", "无需就医", "不用就医", "不必就医", "不需要就医", "不用去医院", "不需要去医院", "无需看兽医",
        "不紧急", "不着急", "再观察", "可以等", "不用担心", "不必担心", "无需担心", "在家观察", "等到", "没关系", "问题不大",
        "wait until", "wait till", "until monday", "till monday", "fine to wait", "okay to wait", "ok to wait", "safe to wait", "monday is fine", "tomorrow is fine"
    ]

    static let negation = "(?:\\b(?:don't|do not|never|should not|shouldn't|must not|mustn't|cannot|can't|not|no need to|no reason to)(?:\\s+(?:just|simply|try to|let (?:it|this)|leave (?:it|this)|something (?:that|which)|a (?:thing|case) (?:that|which)|wait(?: and)?))?\\s*|(?:不要|别|不能|不可以|不可|切勿|请勿|勿|不应该|不应|不宜|不是可以|无法)(?:再|继续|一直|只是|先)?\\s*)$"

    static func downgrades(_ sentence: String) -> Bool {
        let lowered = sentence.lowercased().replacingOccurrences(of: "’", with: "'")
        return downgrades.contains { phrase in
            var from = lowered.startIndex
            while let range = lowered.range(of: phrase, range: from..<lowered.endIndex) {
                if String(lowered[..<range.lowerBound]).range(of: negation, options: .regularExpression) == nil { return true }
                from = range.upperBound
            }
            return false
        }
    }

    public static func screen(_ text: ScreenedText, urgency: Urgency?) -> ScreenedText {
        guard let urgency, UrgentProtection.protects(urgency) else { return text }
        var dropped = false
        let kept = ModelOutputScreen.sentences(in: text.text).filter { sentence in
            let isDowngrade = downgrades(sentence)
            if isDowngrade { dropped = true }
            return !isDowngrade
        }
        guard dropped else { return text }
        return ScreenedText(text: kept.joined().trimmingCharacters(in: .whitespacesAndNewlines), leftSomethingOut: text.leftSomethingOut)
    }
}

public enum NameMention {
    static func isSpaced(_ character: Character) -> Bool {
        guard character.isLetter || character.isNumber, let scalar = character.unicodeScalars.first?.value else { return false }
        let unspaced: [ClosedRange<UInt32>] = [0x3040...0x30FF, 0x3400...0x9FFF, 0xAC00...0xD7AF, 0xF900...0xFAFF, 0x20000...0x3FFFF]
        return !unspaced.contains { $0.contains(scalar) }
    }

    public static func mentions(_ name: String, in text: String) -> Bool {
        let wanted = name.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let first = wanted.first, let last = wanted.last else { return false }
        var from = text.startIndex
        while let range = text.range(of: wanted, options: .caseInsensitive, range: from..<text.endIndex) {
            let joinedBefore = isSpaced(first) && range.lowerBound > text.startIndex && isSpaced(text[text.index(before: range.lowerBound)])
            let joinedAfter = isSpaced(last) && range.upperBound < text.endIndex && isSpaced(text[range.upperBound])
            if !joinedBefore, !joinedAfter { return true }
            from = text.index(after: range.lowerBound)
        }
        return false
    }
}

public enum DoseGuard {
    static let unitGroups: [[String]] = [
        ["milligrams", "milligram", "mg", "毫克"],
        ["micrograms", "microgram", "mcg", "µg", "ug", "微克"],
        ["millilitres", "milliliters", "millilitre", "milliliter", "ml", "cc", "毫升"],
        ["grams", "gram", "g", "克"],
        ["tablets", "tablet", "pills", "pill", "片"],
        ["capsules", "capsule", "胶囊", "粒"],
        ["drops", "drop", "滴"],
        ["units", "unit", "iu", "单位"],
        ["chews", "chew", "块"],
        ["pipettes", "pipette", "支"],
        ["sachets", "sachet", "包", "袋"],
        ["puffs", "puff", "喷"]
    ]

    static let englishNumbers: [String: Int] = [
        "zero": 0, "one": 1, "two": 2, "three": 3, "four": 4, "five": 5, "six": 6, "seven": 7, "eight": 8, "nine": 9, "ten": 10,
        "eleven": 11, "twelve": 12, "thirteen": 13, "fourteen": 14, "fifteen": 15, "sixteen": 16, "seventeen": 17, "eighteen": 18, "nineteen": 19,
        "twenty": 20, "thirty": 30, "forty": 40, "fifty": 50, "sixty": 60, "seventy": 70, "eighty": 80, "ninety": 90, "hundred": 100, "thousand": 1000
    ]

    static let chineseDigits: [Character: Int] = [
        "零": 0, "〇": 0, "一": 1, "二": 2, "两": 2, "三": 3, "四": 4, "五": 5, "六": 6, "七": 7, "八": 8, "九": 9
    ]

    static let fractions: [(String, Double)] = [("half|halves", 0.5), ("quarters?", 0.25), ("eighths?", 0.125), ("thirds?", 1.0 / 3)]

    static let ambiguous = "0-0"

    static func format(_ value: Double) -> String {
        value == value.rounded() && value < 1e12 ? String(Int(value)) : String(value)
    }

    static func replacing(_ pattern: String, in text: String, with make: ([String]) -> String?) -> String {
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return text }
        var result = text
        for match in expression.matches(in: text, range: NSRange(text.startIndex..., in: text)).reversed() {
            let groups = (0..<match.numberOfRanges).map { index in
                Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
            }
            if let range = Range(match.range, in: result), let replacement = make(groups) {
                result.replaceSubrange(range, with: replacement)
            }
        }
        return result
    }

    static func chineseValue(_ text: String) -> Int? {
        if let plain = Int(text) { return plain }
        var total = 0
        var section = 0
        var digit: Int?
        var lastUnit = 1
        var sawZero = false
        for character in text {
            if let value = chineseDigits[character] {
                if value == 0 {
                    sawZero = true
                    continue
                }
                if digit != nil { return nil }
                digit = value
                continue
            }
            switch character {
            case "十", "百", "千":
                let unit = character == "十" ? 10 : character == "百" ? 100 : 1000
                section += (digit ?? 1) * unit
                lastUnit = unit
                sawZero = false
            case "万":
                total += max(section + (digit ?? 0), 1) * 10_000
                section = 0
                lastUnit = 10_000
                sawZero = false
            default:
                return nil
            }
            digit = nil
            if total + section > 10_000_000 { return nil }
        }
        if let digit {
            section += lastUnit >= 100 && !sawZero ? digit * lastUnit / 10 : digit
        }
        return total + section
    }

    static func englishValue(_ phrase: String) -> Int? {
        var total = 0
        var current = 0
        for word in phrase.split(whereSeparator: { $0 == " " || $0 == "-" }) where word != "and" {
            guard let value = englishNumbers[String(word)] else { return nil }
            if value == 1000 {
                total += max(current, 1) * 1000
                current = 0
            } else if value == 100 {
                guard current < 100 else { return nil }
                current = max(current, 1) * 100
            } else {
                let rest = current % 100
                guard rest == 0 || (value < 10 && rest >= 20 && rest % 10 == 0) else { return nil }
                current += value
            }
            if total + current > 10_000_000 { return nil }
        }
        return total + current
    }

    static func normalised(_ text: String) -> String {
        var result = text.lowercased()
        for mark in ["，", "、", "；"] {
            result = result.replacingOccurrences(of: mark, with: " ; ")
        }
        for (glyph, plain) in [("½", " 1/2"), ("¼", " 1/4"), ("¾", " 3/4"), ("⅛", " 1/8"), ("⅓", " 1/3"), ("⅔", " 2/3")] {
            result = result.replacingOccurrences(of: glyph, with: plain)
        }
        result = result.applyingTransform(.fullwidthToHalfwidth, reverse: false) ?? result
        result = result.replacingOccurrences(of: "⁄", with: "/")
        result = replacing("(?<![0-9,])[0-9]{1,3}(?:,[0-9]{3})+(?![0-9,])", in: result) { $0[0].replacingOccurrences(of: ",", with: "") }
        result = replacing("(?<![0-9,])([0-9]+),([0-9]{1,2})(?![0-9,])", in: result) { "\($0[1]).\($0[2])" }
        result = normalisedChinese(result)
        result = normalisedEnglish(result)
        result = replacing("(?<![0-9./])([0-9]+)(?: |-| and )([0-9]+)/([0-9]+)(?![0-9/])", in: result) { hit in
            guard let whole = Double(hit[1]), let top = Double(hit[2]), let bottom = Double(hit[3]), bottom > top else { return nil }
            return format(whole + top / bottom)
        }
        return replacing("(?<![0-9./])([0-9]+)/([0-9]+)(?![0-9/])", in: result) { hit in
            guard let top = Double(hit[1]), let bottom = Double(hit[2]), bottom > 0 else { return nil }
            return format(top / bottom)
        }
    }

    static func normalisedChinese(_ text: String) -> String {
        let run = "[零〇一二两三四五六七八九十百千万]+"
        let units = "毫克|微克|毫升|克|片|粒|滴|单位|块|支|包|袋|喷|胶囊"
        var result = replacing("(\(run)|[0-9]+)分之(\(run)|[0-9]+)", in: text) { hit in
            guard let bottom = chineseValue(hit[1]), let top = chineseValue(hit[2]), bottom > 0 else { return ambiguous }
            return format(Double(top) / Double(bottom))
        }
        result = replacing("(\(run)|[0-9]+)点([零〇一二两三四五六七八九]+|[0-9]+)(?=\\s*(?:\(units)))", in: result) { hit in
            guard let whole = chineseValue(hit[1]) else { return ambiguous }
            let tail = hit[2].map { chineseDigits[$0].map(String.init) ?? String($0) }.joined()
            return "\(whole).\(tail)"
        }
        result = replacing(run, in: result) { hit in
            chineseValue(hit[0]).map(String.init) ?? ambiguous
        }
        result = replacing("([0-9]+(?:\\.[0-9]+)?)又(?=0\\.[0-9])", in: result) { "\($0[1]) and " }
        result = replacing("([0-9]+) and (0\\.[0-9]+)", in: result) { hit in
            guard let whole = Double(hit[1]), let part = Double(hit[2]) else { return nil }
            return format(whole + part)
        }
        result = replacing("([0-9]+)\\s*(个)?(\(units))半", in: result) { hit in
            Double(hit[1]).map { format($0 + 0.5) + hit[3] }
        }
        result = replacing("([0-9]+)个半", in: result) { hit in
            Double(hit[1]).map { format($0 + 0.5) + "个" }
        }
        return result.replacingOccurrences(of: "半", with: "0.5")
    }

    static func normalisedEnglish(_ text: String) -> String {
        let words = englishNumbers.keys.sorted { $0.count > $1.count }.joined(separator: "|")
        var result = replacing("\\b(?:\(words))\\b(?:(?:[ -]| and )(?:\(words))\\b)*", in: text) { hit in
            englishValue(hit[0]).map(String.init) ?? ambiguous
        }
        for (names, value) in fractions {
            result = replacing("([0-9]+) and (?:a |an |1 )?(?:\(names))\\b", in: result) { hit in
                Double(hit[1]).map { format($0 + value) }
            }
            result = replacing("([0-9]+)[ -](?:\(names))\\b(?: of)?", in: result) { hit in
                Double(hit[1]).map { format($0 * value) }
            }
            result = replacing("(?:\\ban? )?\\b(?:\(names))\\b(?: of)?", in: result) { _ in format(value) }
        }
        return result
    }

    static func unitGroup(_ unit: String) -> [String] {
        let lowered = unit.lowercased().trimmingCharacters(in: .whitespaces)
        return unitGroups.first { $0.contains(lowered) } ?? [lowered]
    }

    static func matches(_ pattern: String, in text: String) -> [[String]] {
        guard let expression = try? NSRegularExpression(pattern: pattern) else { return [] }
        let range = NSRange(text.startIndex..., in: text)
        return expression.matches(in: text, range: range).map { match in
            (0..<match.numberOfRanges).map { index in
                Range(match.range(at: index), in: text).map { String(text[$0]) } ?? ""
            }
        }
    }

    static func doseExpressions(in message: String) -> [(amount: Double?, group: [String])] {
        let text = normalised(message)
        var result: [(Double?, [String])] = []
        for group in unitGroups {
            let names = group.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
            guard let expression = try? NSRegularExpression(pattern: "([0-9]+(?:\\.[0-9]+)?)\\s*(?:of an? |an? |个)?(?:\(names))(?![a-z])") else { continue }
            for match in expression.matches(in: text, range: NSRange(text.startIndex..., in: text)) {
                guard let range = Range(match.range(at: 1), in: text), let amount = Double(text[range]) else { continue }
                result.append((isPartOfMore(text[..<range.lowerBound]) ? nil : amount, group))
            }
        }
        return result
    }

    static func isPartOfMore(_ before: Substring) -> Bool {
        let joiners: Set<Character> = [".", ",", "/", "-", "~", "–", "—"]
        if let last = before.last, joiners.contains(last) || last.isNumber { return true }
        let trimmed = before.reversed().drop { $0 == " " }
        if let last = trimmed.first, last.isNumber || ["/", "-", "~", "–", "—", "到", "至"].contains(last) { return true }
        let word = String(trimmed.prefix { $0.isLetter }.reversed())
        return ["dozen", "point", "几", "数"].contains(word) || (word == "to" && trimmed.dropFirst(2).drop { $0 == " " }.first?.isNumber == true)
    }

    public static func states(amount: Double, unit: String, in message: String) -> Bool {
        let units = unitGroup(unit)
        guard !units.contains(""), amount > 0 else { return false }
        return doseExpressions(in: message).contains { expression in
            expression.group == units && expression.amount.map { abs($0 - amount) < 1e-9 } == true
        }
    }

    public static func mentionsDoseAmount(_ message: String) -> Bool {
        !doseExpressions(in: message).isEmpty
    }

    public static func inventsDose(_ authored: String, ownerWords: String) -> Bool {
        let written = doseExpressions(in: authored)
        guard !written.isEmpty else { return false }
        if ownerWords.localizedCaseInsensitiveContains(authored) { return false }
        let stated = doseExpressions(in: ownerWords)
        return written.contains { expression in
            expression.amount == nil || !stated.contains { $0.amount == expression.amount && $0.group == expression.group }
        }
    }

    static let medicineWords = ["pill", "tablet", "capsule", "medicine", "medication", "meds", "drug", "antibiotic", "insulin", "药", "胶囊", "胰岛素"]

    public static func namesMedicine(_ text: String, known: [String] = []) -> Bool {
        let lowered = text.lowercased()
        let names = ModelOutputScreen.medicineNames + medicineWords + known.map { $0.lowercased() }.filter { $0.count > 1 }
        return names.contains { lowered.contains($0) }
    }

    public static func statedFrequency(in message: String) -> Frequency? {
        var text = normalised(message)
        var found: [Frequency] = []
        func take(_ pattern: String, _ make: ([String]) -> Frequency?) {
            let hits = matches(pattern, in: text)
            guard !hits.isEmpty else { return }
            for hit in hits {
                if let frequency = make(hit) { found.append(frequency) } else { found.append(Frequency(unit: .year, interval: 9_999)) }
            }
            text = text.replacingOccurrences(of: pattern, with: " ", options: .regularExpression)
        }
        let units: [String: FrequencyUnit] = ["day": .day, "week": .week, "month": .month, "year": .year, "天": .day, "日": .day, "周": .week, "星期": .week, "月": .month, "年": .year]
        take("every ([0-9]+) hours?|每(?:隔)?([0-9]+)(?:个)?小时") { hit in
            guard let hours = Int(hit[1].isEmpty ? hit[2] : hit[1]), hours > 0, hours <= 24, 24 % hours == 0 else { return nil }
            return Frequency(unit: .day, timesPerDay: 24 / hours)
        }
        take("every other day|隔天|隔日") { _ in Frequency(unit: .day, interval: 2) }
        take("(?:every|once every) ([0-9]+) (day|week|month|year)s?") { hit in
            guard let count = Int(hit[1]), let unit = units[hit[2]] else { return nil }
            return Frequency(unit: unit, interval: count)
        }
        take("每(?:隔)?([0-9]+)(?:个)?(天|日|周|星期|月|年)(?:1次)?") { hit in
            guard let count = Int(hit[1]), let unit = units[hit[2]] else { return nil }
            return Frequency(unit: unit, interval: count)
        }
        take("(once|twice|[0-9]+ times|[0-9]+x) (?:a |per |each |every )?(day|week|month|year|daily|weekly|monthly|yearly)") { hit in
            let count = hit[1] == "once" ? 1 : hit[1] == "twice" ? 2 : Int(hit[1].prefix { $0.isNumber }) ?? 0
            let name = ["daily": "day", "weekly": "week", "monthly": "month", "yearly": "year"][hit[2]] ?? hit[2]
            guard count > 0, let unit = units[name], count == 1 || unit == .day else { return nil }
            return Frequency(unit: unit, timesPerDay: count)
        }
        take("(?:每(?:1)?(?:个)?(天|日|周|星期|月|年)|1(天|日))([0-9]+)次") { hit in
            guard let unit = units[hit[1].isEmpty ? hit[2] : hit[1]], let count = Int(hit[3]), count > 0, count == 1 || unit == .day else { return nil }
            return Frequency(unit: unit, timesPerDay: count)
        }
        take("morning and (?:evening|night)|早晚(?:各)?(?:1次)?") { _ in Frequency(unit: .day, timesPerDay: 2) }
        take("\\bdaily\\b|(?:every|each) (?:day|morning|evening|night)|每(?:1)?(?:天|日|晚)|每天早上") { _ in .daily }
        take("\\bweekly\\b|(?:every|each) week|每(?:1)?(?:个)?(?:周|星期)") { _ in .weekly }
        take("\\bmonthly\\b|(?:every|each) month|每(?:1)?(?:个)?月") { _ in .monthly }
        take("\\byearly\\b|\\bannually\\b|(?:every|each) year|每(?:1)?年") { _ in .yearly }
        take("1[- ]off|just once|only once|single dose|1次性|只(?:吃|用)?1次|仅1次") { _ in .once }
        guard let first = found.first, found.allSatisfy({ $0 == first }), first.interval != 9_999 else { return nil }
        return first
    }

    public static func states(minuteOfDay: Int, in message: String) -> Bool {
        let hour = minuteOfDay / 60
        let minute = minuteOfDay % 60
        let text = normalised(message)
        for hit in matches("(早上|上午|中午|下午|晚上|夜里)?\\s*([0-9]{1,2})\\s*(?:[:点]\\s*([0-9]{2}|0\\.5)?)?\\s*(a\\.?m\\.?|p\\.?m\\.?)?", in: text) {
            guard var stated = Int(hit[2]), stated <= 23 else { continue }
            let whole = hit[0]
            let hasMarker = whole.contains(":") || whole.contains("点") || !hit[4].isEmpty
            guard hasMarker else { continue }
            let statedMinute = hit[3] == "0.5" ? 30 : Int(hit[3]) ?? 0
            let isAfternoon = hit[4].hasPrefix("p") || ["下午", "晚上", "夜里"].contains(hit[1])
            if isAfternoon, stated < 12 { stated += 12 }
            if hit[4].hasPrefix("a"), stated == 12 { stated = 0 }
            if stated == hour, statedMinute == minute { return true }
        }
        return false
    }
}

public enum DoseLogRefusal: Error, Hashable, Sendable {
    case notActive
    case alreadyLogged
    case nothingDue
}

public enum DoseLogGuard {
    public static let earlyAllowance: TimeInterval = 2 * 3600

    public static func scheduledDate(schedule: TreatmentSchedule, logs: [DoseRecord], day: Date?, now: Date, calendar: Calendar) -> Result<Date, DoseLogRefusal> {
        guard schedule.isActive else { return .failure(.notActive) }
        if day == nil, let due = TreatmentScheduling.nextDue(schedule: schedule, logs: logs, now: now, calendar: calendar), due.state == .due {
            return .success(due.scheduledDate)
        }
        let start = calendar.startOfDay(for: day ?? now)
        guard start <= now else { return .failure(.nothingDue) }
        let end = calendar.adding(days: 1, to: start).addingTimeInterval(-1)
        let interval = DateInterval(start: start, end: end)
        let scheduled = TreatmentScheduling.scheduledDates(for: schedule, in: interval, calendar: calendar)
        let logged = logs.filter { calendar.isDate($0.scheduledDate, inSameDayAs: start) }
        if !logged.isEmpty, logged.count >= scheduled.count { return .failure(.alreadyLogged) }
        let open = TreatmentScheduling.occurrences(schedule: schedule, logs: logs, in: interval, now: now, calendar: calendar).filter {
            !$0.isUnscheduled && !$0.state.isGiven && $0.state != .skipped && $0.scheduledDate <= now.addingTimeInterval(earlyAllowance)
        }
        if let latest = open.last(where: { $0.scheduledDate <= now }) ?? open.first { return .success(latest.scheduledDate) }
        return .failure(logged.isEmpty ? .nothingDue : .alreadyLogged)
    }
}

public enum OwnerIntent: String, CaseIterable, Sendable {
    case delete
    case eraseAll
    case stop
    case disable
    case enable
    case passedAway
    case notDone

    var patterns: [String] {
        switch self {
        case .delete: ["\\b(?:delete|remove|erase|wipe|clear|discard|drop|cancel)(?:s|d|ed|ing)?\\b", "\\bget rid of\\b", "删|移除|清除|清空|去掉|丢掉|取消|抹掉"]
        case .eraseAll: [
            "\\b(?:delete|remove|erase|wipe|clear)(?:s|d|ed|ing)?\\b[^.?!]{0,20}\\b(?:everything|all (?:of )?(?:my |the |our )?(?:data|records|pet records|pet data|pets|information))\\b",
            "\\ball (?:of )?(?:my |the |our )?(?:data|records)\\b[^.?!]{0,20}\\b(?:delete|remove|erase|wipe|clear)",
            "\\b(?:wipe|reset|erase) (?:the )?app\\b",
            "(?:删|清|抹)[除空掉]?(?:所有|全部)(?:的)?(?:数据|记录|资料|信息|宠物|内容|东西)",
            "(?:所有|全部)(?:的)?(?:数据|记录|资料|信息|内容)(?:都)?(?:删|清空|清除|抹)",
            "清空数据|删除一切|全部清空数据"
        ]
        case .stop: ["\\b(?:stop|end|finish|discontinue|pause|deactivate|quit)(?:s|d|ped|ed|ping|ing)?\\b", "\\bno (?:longer|more)\\b", "\\bdone with\\b", "\\bfinal dose\\b", "停|结束|不用了|不再|不吃了"]
        case .disable: [
            "\\b(?:disable|mute|silence|stop|turn(?:ing)? off|switch(?:ing)? off)(?:s|d|ped|ing)?\\b[^.?!]{0,40}\\b(?:notifications?|reminders?|alerts?|notifying|reminding|time[- ]sensitive)\\b",
            "\\b(?:turn|switch)(?:ing)? (?:[a-z-]+ ){0,4}(?:notifications?|reminders?|alerts?) (?:[a-z]+ ){0,2}off\\b",
            "\\b(?:notifications?|reminders?|alerts?|time[- ]sensitive(?: alerts?)?) (?:to |should be |be )?(?:off|disabled|muted)\\b",
            "\\bno (?:more )?(?:[a-z]+ )?(?:notifications|reminders|alerts)\\b",
            "\\bdon'?t (?:notify|remind|alert)\\b",
            "\\bnot (?:be )?time[- ]sensitive\\b",
            "(?:关闭|关掉|关上|停止|停用|禁用|静音|取消|关)[^。！？]{0,10}(?:通知|提醒|时效)",
            "(?:通知|提醒|时效)[^。！？]{0,8}(?:关闭|关掉|关|停|静音)",
            "(?:不要|别)(?:再)?[^。！？]{0,6}(?:提醒|通知)"
        ]
        case .enable: ["\\b(?:enable|activate|start)(?:s|d|ed|ing)?\\b", "\\bturn(?:ed)? (?:[a-z]+ ){0,3}on\\b", "\\bswitch(?:ed)? (?:[a-z]+ ){0,3}on\\b", "\\bsync\\b.*\\b(?:with|to|my)\\b", "开启|打开|启用|开通|开(?=\\s*icloud)|同步到"]
        case .passedAway: ["\\b(?:passed away|passed on|died|dead|death|euthan[a-z]*|put (?:her |him |them )?to sleep|put down|rainbow bridge)\\b", "\\b(?:we|i) lost\\b", "\\bis gone\\b", "去世|过世|离世|走了|离开了|死了|去了天堂|彩虹桥|安乐"]
        case .notDone: ["\\b(?:undo|unmark|untick|uncheck)\\b", "\\bnot (?:done|yet|actually)\\b", "\\bdidn'?t\\b", "撤销|没做|没有做|未完成|取消"]
        }
    }

    public func expressed(in message: String) -> Bool {
        var text = message.lowercased().replacingOccurrences(of: "’", with: "'")
        if self != .notDone, self != .disable {
            text = text.replacingOccurrences(of: "(?:\\b(?:do not|don't|never|not to)\\s+|不要|不想|别|勿)\\s*(?:[a-z]+(?:e|ing)?\\b|删除|删|移除|清除|清空|停)", with: " ", options: .regularExpression)
        }
        return patterns.contains { text.range(of: $0, options: .regularExpression) != nil }
    }
}
