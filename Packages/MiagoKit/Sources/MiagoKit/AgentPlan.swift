import Foundation

public enum AgentValue: Hashable, Sendable {
    case text(String)
    case number(Double)
    case flag(Bool)
    case list([String])
}

public struct AgentAction: Hashable, Sendable {
    public var kind: AgentActionKind
    public var values: [String: AgentValue]

    public init(_ kind: AgentActionKind, _ values: [String: AgentValue] = [:]) {
        self.kind = kind
        self.values = values
    }

    public func text(_ name: String) -> String? {
        let raw: String
        switch values[name] {
        case .text(let value): raw = value
        case .number(let value): raw = value == value.rounded() && abs(value) < 1e12 ? String(Int(value)) : String(value)
        case .flag(let value): raw = value ? "true" : "false"
        case .list(let value): raw = value.joined(separator: ", ")
        case nil: return nil
        }
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        return trimmed.isEmpty ? nil : trimmed
    }

    public func number(_ name: String) -> Double? {
        switch values[name] {
        case .number(let value): return value.isFinite ? value : nil
        case .text(let value):
            let parsed = Double(value.trimmingCharacters(in: .whitespaces).replacingOccurrences(of: ",", with: "."))
            return parsed.flatMap { $0.isFinite ? $0 : nil }
        default: return nil
        }
    }

    public func integer(_ name: String) -> Int? {
        number(name).flatMap { abs($0) < 1e9 ? Int($0.rounded()) : nil }
    }

    public func flag(_ name: String) -> Bool? {
        switch values[name] {
        case .flag(let value): return value
        case .number(let value): return value != 0
        case .text(let value):
            switch value.lowercased() {
            case "true", "yes", "on", "1": return true
            case "false", "no", "off", "0": return false
            default: return nil
            }
        default: return nil
        }
    }

    public func list(_ name: String) -> [String] {
        switch values[name] {
        case .list(let value): return value.map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        case .text(let value): return value.split(whereSeparator: { ",;、，".contains($0) }).map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
        default: return []
        }
    }

    public func date(_ name: String, calendar: Calendar) -> Date? {
        guard let value = text(name) else { return nil }
        let parts = value.prefix(10).split(separator: "-").compactMap { Int($0) }
        guard parts.count == 3, (1900...2200).contains(parts[0]), (1...12).contains(parts[1]), (1...31).contains(parts[2]) else { return nil }
        let components = DateComponents(year: parts[0], month: parts[1], day: parts[2], hour: 12)
        guard let date = calendar.date(from: components), calendar.component(.day, from: date) == parts[2] else { return nil }
        return date
    }

    public func minuteOfDay(_ name: String) -> Int? {
        guard let value = text(name) else { return nil }
        let parts = value.split(separator: ":").compactMap { Int($0) }
        guard parts.count >= 2, (0...23).contains(parts[0]), (0...59).contains(parts[1]) else { return nil }
        return parts[0] * 60 + parts[1]
    }

    public var missingParameters: [String] {
        kind.parameters.filter { $0.isRequired && text($0.name) == nil }.map(\.name)
    }
}

public struct AgentPlan: Hashable, Sendable {
    public var actions: [AgentAction]
    public var say: String
    public var advice: String
    public var unknownActions: [String]

    public init(actions: [AgentAction] = [], say: String = "", advice: String = "", unknownActions: [String] = []) {
        self.actions = actions
        self.say = say
        self.advice = advice
        self.unknownActions = unknownActions
    }
}

public enum AgentParser {
    public static let maximumActions = 8

    public static func plan(from reply: String) -> AgentPlan? {
        guard let object = jsonObject(in: reply), object["actions"] != nil || object["say"] != nil || object["advice"] != nil else { return nil }
        var plan = AgentPlan(say: string(object["say"]), advice: string(object["advice"]))
        for entry in (object["actions"] as? [Any] ?? []) {
            guard var fields = entry as? [String: Any] else { continue }
            let name = string(fields["do"] ?? fields["action"])
            fields["do"] = nil
            if fields["action"] as? String == name { fields["action"] = nil }
            guard let kind = AgentActionKind(rawValue: name) else {
                if !name.isEmpty { plan.unknownActions.append(name) }
                continue
            }
            var values: [String: AgentValue] = [:]
            for parameter in kind.parameters {
                if let value = fields[parameter.name].flatMap(value) { values[parameter.name] = value }
            }
            plan.actions.append(AgentAction(kind, values))
        }
        if plan.actions.count > maximumActions { plan.actions = Array(plan.actions.prefix(maximumActions)) }
        return plan
    }

    public static func categories(from reply: String) -> [AgentCategory]? {
        guard let object = jsonObject(in: reply), let names = object["categories"] as? [Any] else { return nil }
        var result: [AgentCategory] = []
        for name in names {
            if let category = AgentCategory(rawValue: string(name)), !result.contains(category) { result.append(category) }
        }
        return result
    }

    static func string(_ value: Any?) -> String {
        (value as? String)?.trimmingCharacters(in: .whitespacesAndNewlines) ?? ""
    }

    static func value(_ raw: Any) -> AgentValue? {
        if let text = raw as? String { return text.isEmpty ? nil : .text(text) }
        if let number = raw as? NSNumber {
            if String(cString: number.objCType) == "c" { return .flag(number.boolValue) }
            return .number(number.doubleValue)
        }
        if let list = raw as? [Any] { return .list(list.compactMap { $0 as? String }) }
        return nil
    }

    static func jsonObject(in reply: String) -> [String: Any]? {
        let characters = Array(ModelText.withoutReasoning(reply))
        var start = 0
        while start < characters.count {
            guard characters[start] == "{" else {
                start += 1
                continue
            }
            if let end = closingBrace(characters, from: start),
               let object = try? JSONSerialization.jsonObject(with: Data(String(characters[start...end]).utf8)) as? [String: Any] {
                return object
            }
            start += 1
        }
        return nil
    }

    static func closingBrace(_ characters: [Character], from start: Int) -> Int? {
        var depth = 0
        var inString = false
        var escaped = false
        for index in start..<characters.count {
            let character = characters[index]
            if inString {
                if escaped {
                    escaped = false
                } else if character == "\\" {
                    escaped = true
                } else if character == "\"" {
                    inString = false
                }
            } else if character == "\"" {
                inString = true
            } else if character == "{" {
                depth += 1
            } else if character == "}" {
                depth -= 1
                if depth == 0 { return index }
            }
        }
        return nil
    }
}
