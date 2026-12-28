import Foundation

public struct ModelProvider: Codable, Hashable, Sendable, Identifiable {
    public var id: UUID
    public var name: String
    public var address: String
    public var model: String
    public var readsPhotos: Bool

    public init(id: UUID = UUID(), name: String, address: String, model: String, readsPhotos: Bool = false) {
        self.id = id
        self.name = name
        self.address = address
        self.model = model
        self.readsPhotos = readsPhotos
    }
}

public enum ModelProviderIssue: Error, Hashable, Sendable, CaseIterable {
    case missingName
    case missingAddress
    case invalidAddress
    case insecureAddress
    case addressHoldsCredentials
    case missingModel
}

public struct ModelEndpoint: Hashable, Sendable {
    public var base: URL
    public var host: String
    public var isLocalNetwork: Bool
    public var chatCompletions: URL
    public var models: URL

    public init(base: URL, host: String, isLocalNetwork: Bool) {
        self.base = base
        self.host = host
        self.isLocalNetwork = isLocalNetwork
        self.chatCompletions = base.appending(path: "chat/completions")
        self.models = base.appending(path: "models")
    }
}

extension ModelProvider {
    public var trimmedName: String { name.trimmingCharacters(in: .whitespacesAndNewlines) }
    public var trimmedModel: String { model.trimmingCharacters(in: .whitespacesAndNewlines) }

    public var issues: [ModelProviderIssue] {
        var found: [ModelProviderIssue] = []
        if trimmedName.isEmpty { found.append(.missingName) }
        if case .failure(let issue) = Self.resolve(address: address) { found.append(issue) }
        if trimmedModel.isEmpty { found.append(.missingModel) }
        return found
    }

    public var isComplete: Bool { issues.isEmpty }

    public func endpoint() throws(ModelProviderIssue) -> ModelEndpoint {
        switch Self.resolve(address: address) {
        case .success(let endpoint): return endpoint
        case .failure(let issue): throw issue
        }
    }

    public static func resolve(address: String) -> Result<ModelEndpoint, ModelProviderIssue> {
        var text = address.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else { return .failure(.missingAddress) }
        guard !text.contains(where: \.isWhitespace) else { return .failure(.invalidAddress) }
        if !text.contains("://") { text = "https://" + text }
        guard var components = URLComponents(string: text), let scheme = components.scheme?.lowercased(), let host = components.host?.lowercased(), !host.isEmpty else {
            return .failure(.invalidAddress)
        }
        guard scheme == "https" || scheme == "http" else { return .failure(.invalidAddress) }
        guard components.user == nil, components.password == nil else { return .failure(.addressHoldsCredentials) }
        let local = isLocalNetwork(host: host)
        guard scheme == "https" || local else { return .failure(.insecureAddress) }
        guard host.contains(".") || local else { return .failure(.invalidAddress) }
        components.scheme = scheme
        components.host = host
        components.query = nil
        components.fragment = nil
        var path = components.path
        while path.hasSuffix("/") { path.removeLast() }
        for suffix in ["/chat/completions", "/models"] where path.lowercased().hasSuffix(suffix) {
            path.removeLast(suffix.count)
        }
        while path.hasSuffix("/") { path.removeLast() }
        if path.isEmpty { path = "/v1" }
        components.path = path
        guard let base = components.url else { return .failure(.invalidAddress) }
        return .success(ModelEndpoint(base: base, host: host, isLocalNetwork: local))
    }

    public static func isLocalNetwork(host: String) -> Bool {
        let name = host.lowercased().trimmingCharacters(in: CharacterSet(charactersIn: "[]"))
        if name == "localhost" || name == "::1" || name.hasSuffix(".local") { return true }
        let parts = name.split(separator: ".", omittingEmptySubsequences: false).map { Int($0) }
        guard parts.count == 4, let octets = parts as? [Int], octets.allSatisfy({ (0...255).contains($0) }) else { return false }
        switch (octets[0], octets[1]) {
        case (127, _), (10, _), (192, 168), (169, 254): return true
        case (172, 16...31): return true
        default: return false
        }
    }
}
