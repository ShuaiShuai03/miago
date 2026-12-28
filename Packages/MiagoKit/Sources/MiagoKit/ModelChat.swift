import Foundation

public enum ModelRole: String, Codable, Sendable {
    case system
    case user
    case assistant
}

public enum ModelContentPart: Hashable, Sendable {
    case text(String)
    case image(data: Data, mimeType: String)
}

public struct ModelMessage: Hashable, Sendable {
    public var role: ModelRole
    public var parts: [ModelContentPart]

    public init(role: ModelRole, parts: [ModelContentPart]) {
        self.role = role
        self.parts = parts
    }

    public static func system(_ text: String) -> ModelMessage {
        ModelMessage(role: .system, parts: [.text(text)])
    }

    public static func user(_ text: String) -> ModelMessage {
        ModelMessage(role: .user, parts: [.text(text)])
    }

    public static func user(_ text: String, image: Data, mimeType: String) -> ModelMessage {
        ModelMessage(role: .user, parts: [.text(text), .image(data: image, mimeType: mimeType)])
    }

    public var holdsImage: Bool {
        parts.contains { part in
            if case .image = part { return true }
            return false
        }
    }
}

public enum ModelFailure: Error, Hashable, Sendable {
    case notAuthorised
    case notFound
    case rateLimited
    case providerUnavailable(status: Int)
    case rejected(status: Int, message: String?)
    case unreadableReply
    case emptyReply
    case refused
    case offline
    case timedOut
    case cancelled
    case modelUnavailable
    case photosNotSupported
}

public struct ModelChatRequest: Hashable, Sendable {
    public var model: String
    public var messages: [ModelMessage]
    public var stream: Bool

    public init(model: String, messages: [ModelMessage], stream: Bool = false) {
        self.model = model
        self.messages = messages
        self.stream = stream
    }

    public func body() throws -> Data {
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.sortedKeys, .withoutEscapingSlashes]
        return try encoder.encode(Wire(model: model, messages: messages.map(WireMessage.init), stream: stream))
    }

    private struct Wire: Encodable {
        var model: String
        var messages: [WireMessage]
        var stream: Bool
    }

    private struct WireMessage: Encodable {
        var message: ModelMessage

        init(_ message: ModelMessage) {
            self.message = message
        }

        enum CodingKeys: String, CodingKey {
            case role
            case content
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            try container.encode(message.role, forKey: .role)
            if message.parts.count == 1, case .text(let text) = message.parts[0] {
                try container.encode(text, forKey: .content)
            } else {
                try container.encode(message.parts.map(WirePart.init), forKey: .content)
            }
        }
    }

    private struct WirePart: Encodable {
        var part: ModelContentPart

        init(_ part: ModelContentPart) {
            self.part = part
        }

        enum CodingKeys: String, CodingKey {
            case type
            case text
            case imageURL = "image_url"
        }

        enum ImageKeys: String, CodingKey {
            case url
        }

        func encode(to encoder: Encoder) throws {
            var container = encoder.container(keyedBy: CodingKeys.self)
            switch part {
            case .text(let text):
                try container.encode("text", forKey: .type)
                try container.encode(text, forKey: .text)
            case .image(let data, let mimeType):
                try container.encode("image_url", forKey: .type)
                var image = container.nestedContainer(keyedBy: ImageKeys.self, forKey: .imageURL)
                try image.encode("data:\(mimeType);base64,\(data.base64EncodedString())", forKey: .url)
            }
        }
    }
}

public enum ModelChatReply {
    public static func text(from data: Data) throws(ModelFailure) -> String {
        guard let reply = try? JSONDecoder().decode(Reply.self, from: data) else { throw .unreadableReply }
        if let failure = reply.error { throw .rejected(status: 200, message: failure.summary) }
        guard let message = reply.choices?.first?.message else { throw .unreadableReply }
        if let refusal = message.refusal, !refusal.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty, (message.content?.text ?? "").isEmpty {
            throw .refused
        }
        let text = ModelText.withoutReasoning(message.content?.text ?? "")
        guard !text.isEmpty else { throw .emptyReply }
        return text
    }

    public static func failure(status: Int, body: Data) -> ModelFailure? {
        switch status {
        case 200..<300: return nil
        case 401, 403: return .notAuthorised
        case 404: return .notFound
        case 429: return .rateLimited
        case 500..<600: return .providerUnavailable(status: status)
        default: return .rejected(status: status, message: providerMessage(in: body))
        }
    }

    public static func providerMessage(in body: Data) -> String? {
        if let wrapped = try? JSONDecoder().decode(ErrorEnvelope.self, from: body), let summary = wrapped.error?.summary ?? wrapped.message {
            return clipped(summary)
        }
        return nil
    }

    static func clipped(_ text: String) -> String? {
        let line = text.split(whereSeparator: \.isNewline).first.map(String.init)?.trimmingCharacters(in: .whitespaces) ?? ""
        guard !line.isEmpty else { return nil }
        return line.count > 160 ? String(line.prefix(160)) + "…" : line
    }

    struct Reply: Decodable {
        var choices: [Choice]?
        var error: ProviderError?
    }

    struct Choice: Decodable {
        var message: Message?
        var delta: Message?
    }

    struct Message: Decodable {
        var content: Content?
        var refusal: String?
    }

    struct Content: Decodable {
        var text: String

        init(from decoder: Decoder) throws {
            let container = try decoder.singleValueContainer()
            if container.decodeNil() {
                text = ""
            } else if let plain = try? container.decode(String.self) {
                text = plain
            } else {
                let parts = try container.decode([Part].self)
                text = parts.compactMap(\.text).joined()
            }
        }
    }

    struct Part: Decodable {
        var text: String?
    }

    struct ErrorEnvelope: Decodable {
        var error: ProviderError?
        var message: String?
    }

    struct ProviderError: Decodable {
        var summary: String?

        enum CodingKeys: String, CodingKey {
            case message
        }

        init(from decoder: Decoder) throws {
            if let plain = try? decoder.singleValueContainer().decode(String.self) {
                summary = plain
            } else {
                let container = try decoder.container(keyedBy: CodingKeys.self)
                summary = try container.decodeIfPresent(String.self, forKey: .message)
            }
        }
    }
}

public enum ModelStreamEvent: Hashable, Sendable {
    case text(String)
    case finished
}

public enum ModelStream {
    public static func event(fromLine line: String) throws(ModelFailure) -> ModelStreamEvent? {
        let trimmed = line.trimmingCharacters(in: .whitespaces)
        guard trimmed.hasPrefix("data:") else { return nil }
        let payload = trimmed.dropFirst(5).trimmingCharacters(in: .whitespaces)
        guard !payload.isEmpty else { return nil }
        if payload == "[DONE]" { return .finished }
        guard let chunk = try? JSONDecoder().decode(ModelChatReply.Reply.self, from: Data(payload.utf8)) else { throw .unreadableReply }
        if let failure = chunk.error { throw .rejected(status: 200, message: failure.summary.flatMap(ModelChatReply.clipped)) }
        guard let delta = chunk.choices?.first?.delta else { return nil }
        if let refusal = delta.refusal, !refusal.isEmpty { throw .refused }
        guard let text = delta.content?.text, !text.isEmpty else { return nil }
        return .text(text)
    }
}

public enum ModelText {
    public static func withoutReasoning(_ text: String) -> String {
        var result = text
        for (open, close) in [("<think>", "</think>"), ("<thinking>", "</thinking>")] {
            while let start = result.range(of: open, options: .caseInsensitive) {
                if let end = result.range(of: close, options: .caseInsensitive, range: start.upperBound..<result.endIndex) {
                    result.removeSubrange(start.lowerBound..<end.upperBound)
                } else {
                    result.removeSubrange(start.lowerBound..<result.endIndex)
                }
            }
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func visiblePrefix(ofPartial text: String) -> String {
        withoutReasoning(text)
    }
}
