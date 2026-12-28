import Foundation
import MiagoKit

nonisolated enum AgentReplyShape: Sendable {
    case categories
    case plan([AgentActionKind])
}

protocol LanguageModelClient {
    func reply(to prompt: ModelPrompt, onPartial: (String) -> Void) async -> Result<String, ModelFailure>
    func structuredReply(to prompt: ModelPrompt, shape: AgentReplyShape) async -> Result<String, ModelFailure>
}

extension LanguageModelClient {
    func structuredReply(to prompt: ModelPrompt, shape: AgentReplyShape) async -> Result<String, ModelFailure> {
        await reply(to: prompt, onPartial: { _ in })
    }
}

struct OpenAICompatibleClient: LanguageModelClient {
    var endpoint: ModelEndpoint
    var model: String
    var key: String?
    var session: URLSession = OpenAICompatibleClient.makeSession()

    static let maximumErrorBytes = 16_384

    static func makeSession(protocolClasses: [AnyClass]? = nil) -> URLSession {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.timeoutIntervalForRequest = 60
        configuration.timeoutIntervalForResource = 180
        configuration.httpCookieStorage = nil
        configuration.urlCache = nil
        configuration.httpShouldSetCookies = false
        if let protocolClasses { configuration.protocolClasses = protocolClasses }
        return URLSession(configuration: configuration)
    }

    func request(for messages: [ModelMessage], stream: Bool) -> URLRequest? {
        guard let body = try? ModelChatRequest(model: model, messages: messages, stream: stream).body() else { return nil }
        var request = URLRequest(url: endpoint.chatCompletions)
        request.httpMethod = "POST"
        request.httpBody = body
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(stream ? "text/event-stream" : "application/json", forHTTPHeaderField: "Accept")
        if let key, !key.isEmpty { request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization") }
        return request
    }

    func reply(to prompt: ModelPrompt, onPartial: (String) -> Void) async -> Result<String, ModelFailure> {
        guard let request = request(for: prompt.messages, stream: true) else { return .failure(.unreadableReply) }
        do {
            let (bytes, response) = try await session.bytes(for: request)
            let status = (response as? HTTPURLResponse)?.statusCode ?? 0
            if !(200..<300).contains(status) {
                var body = Data()
                for try await byte in bytes where body.count < Self.maximumErrorBytes { body.append(byte) }
                return .failure(ModelChatReply.failure(status: status, body: body) ?? .unreadableReply)
            }
            var streamed = ""
            var raw = ""
            var sawEvents = false
            for try await line in bytes.lines {
                switch Result(catching: { () throws(ModelFailure) in try ModelStream.event(fromLine: line) }) {
                case .failure(let failure):
                    return .failure(failure)
                case .success(.text(let piece)?):
                    sawEvents = true
                    streamed += piece
                    onPartial(ModelText.visiblePrefix(ofPartial: streamed))
                case .success(.finished?):
                    sawEvents = true
                case .success(nil):
                    if !sawEvents { raw += line + "\n" }
                }
            }
            if sawEvents {
                let text = ModelText.withoutReasoning(streamed)
                return text.isEmpty ? .failure(.emptyReply) : .success(text)
            }
            return Result { () throws(ModelFailure) in try ModelChatReply.text(from: Data(raw.utf8)) }
        } catch {
            return .failure(Self.failure(for: error))
        }
    }

    func check() async -> ModelFailure? {
        let probe = ModelPrompt(system: "Reply with the single word OK.", user: "OK?")
        switch await reply(to: probe, onPartial: { _ in }) {
        case .success: return nil
        case .failure(let failure): return failure
        }
    }

    static func failure(for error: Error) -> ModelFailure {
        if error is CancellationError { return .cancelled }
        guard let urlError = error as? URLError else { return .unreadableReply }
        switch urlError.code {
        case .cancelled: return .cancelled
        case .timedOut: return .timedOut
        case .notConnectedToInternet, .networkConnectionLost, .cannotFindHost, .cannotConnectToHost, .dnsLookupFailed, .dataNotAllowed, .internationalRoamingOff, .secureConnectionFailed, .appTransportSecurityRequiresSecureConnection:
            return .offline
        default: return .unreadableReply
        }
    }
}
