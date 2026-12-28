import Foundation
import FoundationModels
import MiagoKit

nonisolated enum AgentSchema {
    static func make(_ shape: AgentReplyShape) throws -> GenerationSchema {
        try GenerationSchema(root: root(shape), dependencies: [])
    }

    private static func root(_ shape: AgentReplyShape) -> DynamicGenerationSchema {
        let text = DynamicGenerationSchema(type: String.self)
        switch shape {
        case .categories:
            let area = DynamicGenerationSchema(name: "area", anyOf: AgentCategory.allCases.map(\.rawValue))
            return DynamicGenerationSchema(name: "route", properties: [
                .init(name: "categories", schema: DynamicGenerationSchema(arrayOf: area, maximumElements: 3))
            ])
        case .plan(let kinds):
            let actions = DynamicGenerationSchema(name: "action", anyOf: kinds.map(action))
            return DynamicGenerationSchema(name: "plan", properties: [
                .init(name: "actions", schema: DynamicGenerationSchema(arrayOf: actions, maximumElements: AgentParser.maximumActions)),
                .init(name: "say", schema: text, isOptional: true),
                .init(name: "advice", schema: text, isOptional: true)
            ])
        }
    }

    private static func action(_ kind: AgentActionKind) -> DynamicGenerationSchema {
        let name = DynamicGenerationSchema(name: "\(kind.rawValue)_do", anyOf: [kind.rawValue])
        let fields = kind.parameters.map { parameter in
            DynamicGenerationSchema.Property(name: parameter.name, schema: value(parameter, of: kind), isOptional: !parameter.isRequired)
        }
        return DynamicGenerationSchema(name: kind.rawValue, properties: [.init(name: "do", schema: name)] + fields)
    }

    private static func value(_ parameter: AgentParameter, of kind: AgentActionKind) -> DynamicGenerationSchema {
        switch parameter.kind {
        case .text, .date, .time: DynamicGenerationSchema(type: String.self)
        case .number: DynamicGenerationSchema(type: Double.self)
        case .flag: DynamicGenerationSchema(type: Bool.self)
        case .choice(let options): DynamicGenerationSchema(name: "\(kind.rawValue)_\(parameter.name)", anyOf: options)
        case .list: DynamicGenerationSchema(arrayOf: DynamicGenerationSchema(type: String.self), maximumElements: 12)
        }
    }
}
