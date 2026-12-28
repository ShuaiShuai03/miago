import Foundation
import MiagoKit
import Testing
@testable import Miago

nonisolated final class StubModelServer: URLProtocol, @unchecked Sendable {
    struct Reply {
        var status = 200
        var contentType = "text/event-stream"
        var body = ""
        var error: URLError.Code?
    }

    nonisolated(unsafe) static var reply = Reply()
    nonisolated(unsafe) static var lastRequest: URLRequest?
    nonisolated(unsafe) static var lastBody: Data?

    override class func canInit(with request: URLRequest) -> Bool { true }
    override class func canonicalRequest(for request: URLRequest) -> URLRequest { request }

    override func startLoading() {
        Self.lastRequest = request
        Self.lastBody = request.httpBody ?? request.httpBodyStream.map(Self.read)
        let reply = Self.reply
        if let code = reply.error {
            client?.urlProtocol(self, didFailWithError: URLError(code))
            return
        }
        let response = HTTPURLResponse(url: request.url ?? URL(fileURLWithPath: "/"), statusCode: reply.status, httpVersion: "HTTP/1.1", headerFields: ["Content-Type": reply.contentType])
        if let response { client?.urlProtocol(self, didReceive: response, cacheStoragePolicy: .notAllowed) }
        client?.urlProtocol(self, didLoad: Data(reply.body.utf8))
        client?.urlProtocolDidFinishLoading(self)
    }

    override func stopLoading() {}

    static func read(_ stream: InputStream) -> Data {
        stream.open()
        defer { stream.close() }
        var data = Data()
        var buffer = [UInt8](repeating: 0, count: 4096)
        while stream.hasBytesAvailable {
            let count = stream.read(&buffer, maxLength: buffer.count)
            if count <= 0 { break }
            data.append(buffer, count: count)
        }
        return data
    }
}

@Suite(.serialized) struct OpenAICompatibleClientTests {
    func client(key: String? = "test-key") throws -> OpenAICompatibleClient {
        let endpoint = try ModelProvider(name: "Mine", address: "https://api.example.test/v1", model: "m1").endpoint()
        return OpenAICompatibleClient(endpoint: endpoint, model: "m1", key: key, session: OpenAICompatibleClient.makeSession(protocolClasses: [StubModelServer.self]))
    }

    let prompt = ModelPrompt(system: "Rules", user: "Hello")

    @Test func streamedReplyIsAssembledAndReportedAsItArrives() async throws {
        StubModelServer.reply = .init(body: """
        data: {"choices":[{"delta":{"role":"assistant","content":""}}]}

        data: {"choices":[{"delta":{"content":"Cats sleep "}}]}

        : ping

        data: {"choices":[{"delta":{"content":"more in winter."}}]}

        data: {"choices":[{"delta":{},"finish_reason":"stop"}]}

        data: [DONE]

        """)
        var partials: [String] = []
        let result = try await client().reply(to: prompt) { partials.append($0) }
        #expect(result == .success("Cats sleep more in winter."))
        #expect(partials == ["Cats sleep", "Cats sleep more in winter."])
        let request = try #require(StubModelServer.lastRequest)
        #expect(request.url?.absoluteString == "https://api.example.test/v1/chat/completions")
        #expect(request.httpMethod == "POST")
        #expect(request.value(forHTTPHeaderField: "Authorization") == "Bearer test-key")
        #expect(request.value(forHTTPHeaderField: "Content-Type") == "application/json")
        let sent = try #require(StubModelServer.lastBody)
        let decoded = try JSONSerialization.jsonObject(with: sent) as? [String: Any]
        let body = try #require(decoded)
        #expect(body["model"] as? String == "m1")
        #expect(body["stream"] as? Bool == true)
        #expect((body["messages"] as? [[String: Any]])?.count == 2)
    }

    @Test func noKeyMeansNoAuthorisationHeader() async throws {
        StubModelServer.reply = .init(body: "data: {\"choices\":[{\"delta\":{\"content\":\"OK\"}}]}\n\ndata: [DONE]\n")
        #expect(try await client(key: nil).check() == nil)
        #expect(StubModelServer.lastRequest?.value(forHTTPHeaderField: "Authorization") == nil)
    }

    @Test func aProviderThatIgnoresStreamingStillAnswers() async throws {
        StubModelServer.reply = .init(contentType: "application/json", body: #"{"choices":[{"message":{"role":"assistant","content":"Plain answer."}}]}"#)
        #expect(try await client().reply(to: prompt) { _ in } == .success("Plain answer."))
    }

    @Test func reasoningIsNeverShown() async throws {
        StubModelServer.reply = .init(body: "data: {\"choices\":[{\"delta\":{\"content\":\"<think>plan\"}}]}\n\ndata: {\"choices\":[{\"delta\":{\"content\":\"</think>Answer\"}}]}\n\ndata: [DONE]\n")
        var partials: [String] = []
        let result = try await client().reply(to: prompt) { partials.append($0) }
        #expect(result == .success("Answer"))
        #expect(partials == ["", "Answer"])
    }

    @Test func providerErrorsBecomeFailures() async throws {
        StubModelServer.reply = .init(status: 401, contentType: "application/json", body: #"{"error":{"message":"Incorrect API key"}}"#)
        #expect(try await client().check() == .notAuthorised)
        StubModelServer.reply = .init(status: 404, contentType: "application/json", body: "{}")
        #expect(try await client().check() == .notFound)
        StubModelServer.reply = .init(status: 400, contentType: "application/json", body: #"{"error":{"message":"image input not supported"}}"#)
        #expect(try await client().check() == .rejected(status: 400, message: "image input not supported"))
        StubModelServer.reply = .init(status: 502, body: "bad gateway")
        #expect(try await client().check() == .providerUnavailable(status: 502))
        StubModelServer.reply = .init(body: "data: [DONE]\n")
        #expect(try await client().check() == .emptyReply)
        StubModelServer.reply = .init(contentType: "text/html", body: "<html>login</html>")
        #expect(try await client().check() == .unreadableReply)
    }

    @Test func connectionProblemsBecomeFailures() async throws {
        StubModelServer.reply = .init(error: .notConnectedToInternet)
        #expect(try await client().check() == .offline)
        StubModelServer.reply = .init(error: .timedOut)
        #expect(try await client().check() == .timedOut)
        StubModelServer.reply = .init(error: .cannotFindHost)
        #expect(try await client().check() == .offline)
    }
}

@Suite struct ModelSettingsTests {
    func make() throws -> (ModelSettings, UserDefaults, MemoryProviderKeyStore, String) {
        let suite = "model-settings-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        let keys = MemoryProviderKeyStore()
        return (ModelSettings(defaults: defaults, keys: keys), defaults, keys, suite)
    }

    @Test func siriIsTheDefaultAndProvidersAreKeptWithoutTheirKey() throws {
        let (settings, defaults, keys, suite) = try make()
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(settings.choice == .siri)
        #expect(settings.providers.isEmpty)
        let provider = ModelProvider(name: "Mine", address: "https://api.example.test/v1", model: "m1", readsPhotos: true)
        #expect(settings.save(provider, key: "  secret-key-value  "))
        #expect(keys.key(for: provider.id) == "secret-key-value")
        #expect(settings.hasKey(provider))
        for (_, value) in defaults.dictionaryRepresentation() {
            let text = (value as? Data).flatMap { String(data: $0, encoding: .utf8) } ?? String(describing: value)
            #expect(!text.contains("secret-key-value"))
        }
        settings.select(.provider(provider.id))
        let reloaded = ModelSettings(defaults: defaults, keys: keys)
        #expect(reloaded.choice == .provider(provider.id))
        #expect(reloaded.selectedProvider == provider)
    }

    @Test func incompleteProvidersAndUnknownChoicesAreRefused() throws {
        let (settings, defaults, _, suite) = try make()
        defer { defaults.removePersistentDomain(forName: suite) }
        #expect(!settings.save(ModelProvider(name: "", address: "http://api.example.test", model: ""), key: "k"))
        #expect(settings.providers.isEmpty)
        settings.select(.provider(UUID()))
        #expect(settings.choice == .siri)
    }

    @Test func consentBelongsToTheProvidersHost() throws {
        let (settings, defaults, _, suite) = try make()
        defer { defaults.removePersistentDomain(forName: suite) }
        var provider = ModelProvider(name: "Mine", address: "https://api.example.test/v1", model: "m1")
        settings.save(provider, key: "k")
        #expect(!settings.hasConsent(provider))
        settings.grantConsent(provider)
        #expect(settings.hasConsent(provider))
        provider.model = "m2"
        settings.save(provider, key: nil)
        #expect(settings.hasConsent(provider))
        provider.address = "https://other.example.test/v1"
        settings.save(provider, key: nil)
        #expect(!settings.hasConsent(provider))
    }

    @Test func removingAProviderRemovesItsKeyAndFallsBackToSiri() throws {
        let (settings, defaults, keys, suite) = try make()
        defer { defaults.removePersistentDomain(forName: suite) }
        let provider = ModelProvider(name: "Mine", address: "https://api.example.test/v1", model: "m1")
        settings.save(provider, key: "k")
        settings.grantConsent(provider)
        settings.select(.provider(provider.id))
        settings.remove(provider)
        #expect(settings.choice == .siri)
        #expect(keys.key(for: provider.id) == nil)
        #expect(!settings.hasConsent(provider))
        #expect(ModelSettings(defaults: defaults, keys: keys).providers.isEmpty)
    }
}

@Suite struct ModelSettingsEraseTests {
    @Test func erasingEverythingRemovesProvidersKeysAndConsent() throws {
        let suite = "model-settings-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }
        let keys = MemoryProviderKeyStore()
        let settings = ModelSettings(defaults: defaults, keys: keys)
        let first = ModelProvider(name: "One", address: "https://one.example.test/v1", model: "m1")
        let second = ModelProvider(name: "Two", address: "https://two.example.test/v1", model: "m2")
        settings.save(first, key: "k1")
        settings.save(second, key: "k2")
        settings.grantConsent(second)
        settings.select(.provider(second.id))
        settings.removeAll()
        #expect(settings.providers.isEmpty)
        #expect(settings.choice == .siri)
        #expect(keys.key(for: first.id) == nil)
        #expect(keys.key(for: second.id) == nil)
        let reloaded = ModelSettings(defaults: defaults, keys: keys)
        #expect(reloaded.providers.isEmpty)
        #expect(reloaded.choice == .siri)
        #expect(!reloaded.hasConsent(second))
    }
}

@Suite struct KeychainProviderKeyStoreTests {
    @Test func keyRoundTripsAndCanBeReplacedAndRemoved() {
        let store = KeychainProviderKeyStore(service: "miago.tests.\(UUID().uuidString)")
        let id = UUID()
        #expect(store.key(for: id) == nil)
        #expect(store.setKey("first", for: id))
        #expect(store.key(for: id) == "first")
        #expect(store.setKey("second", for: id))
        #expect(store.key(for: id) == "second")
        store.removeKey(for: id)
        #expect(store.key(for: id) == nil)
    }
}
