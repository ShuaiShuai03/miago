import Foundation
import MiagoKit
import Observation

enum ModelChoice: Hashable {
    case siri
    case provider(UUID)
}

@Observable
final class ModelSettings {
    private enum Keys {
        static let providers = "model.providers"
        static let choice = "model.choice"
        static let consent = "model.consent"
        static let setupPromptShown = "model.setupPromptShown"
        static let turnedOff = "model.turnedOff"
        static let consentVersion = "model.consentVersion"
    }

    static let consentVersion = 2

    private let defaults: UserDefaults
    let keys: ProviderKeyStore

    private(set) var providers: [ModelProvider]
    private(set) var choice: ModelChoice
    private(set) var consentedHosts: [UUID: String]
    var isAIEnabled: Bool { didSet { defaults.set(!isAIEnabled, forKey: Keys.turnedOff) } }
    var setupPromptShown: Bool { didSet { defaults.set(setupPromptShown, forKey: Keys.setupPromptShown) } }

    init(defaults: UserDefaults = .standard, keys: ProviderKeyStore = KeychainProviderKeyStore()) {
        self.defaults = defaults
        self.keys = keys
        let stored = defaults.data(forKey: Keys.providers).flatMap { try? JSONDecoder().decode([ModelProvider].self, from: $0) } ?? []
        providers = stored
        let chosen = defaults.string(forKey: Keys.choice).flatMap(UUID.init(uuidString:))
        choice = chosen.flatMap { id in stored.contains { $0.id == id } ? ModelChoice.provider(id) : nil } ?? .siri
        let consentIsCurrent = defaults.integer(forKey: Keys.consentVersion) == Self.consentVersion
        let consent = consentIsCurrent ? defaults.dictionary(forKey: Keys.consent) as? [String: String] ?? [:] : [:]
        consentedHosts = Dictionary(uniqueKeysWithValues: consent.compactMap { key, value in UUID(uuidString: key).map { ($0, value) } })
        isAIEnabled = !defaults.bool(forKey: Keys.turnedOff)
        setupPromptShown = defaults.bool(forKey: Keys.setupPromptShown)
    }

    var selectedProvider: ModelProvider? {
        guard case .provider(let id) = choice else { return nil }
        return providers.first { $0.id == id }
    }

    func provider(_ id: UUID) -> ModelProvider? {
        providers.first { $0.id == id }
    }

    func hasKey(_ provider: ModelProvider) -> Bool {
        keys.key(for: provider.id) != nil
    }

    func hasConsent(_ provider: ModelProvider) -> Bool {
        guard let host = try? provider.endpoint().host else { return false }
        return consentedHosts[provider.id] == host
    }

    @discardableResult
    func save(_ provider: ModelProvider, key: String?) -> Bool {
        guard provider.isComplete else { return false }
        if let key, !keys.setKey(key, for: provider.id) { return false }
        if let index = providers.firstIndex(where: { $0.id == provider.id }) {
            providers[index] = provider
        } else {
            providers.append(provider)
        }
        if !hasConsent(provider) { consentedHosts[provider.id] = nil }
        persist()
        return true
    }

    func remove(_ provider: ModelProvider) {
        providers.removeAll { $0.id == provider.id }
        keys.removeKey(for: provider.id)
        consentedHosts[provider.id] = nil
        if choice == .provider(provider.id) { choice = .siri }
        persist()
    }

    func removeAll() {
        for provider in providers { keys.removeKey(for: provider.id) }
        providers = []
        consentedHosts = [:]
        choice = .siri
        isAIEnabled = true
        persist()
    }

    func grantConsent(_ provider: ModelProvider) {
        guard let host = try? provider.endpoint().host else { return }
        consentedHosts[provider.id] = host
        persist()
    }

    func select(_ newChoice: ModelChoice) {
        if case .provider(let id) = newChoice, provider(id) == nil { return }
        choice = newChoice
        isAIEnabled = true
        persist()
    }

    private func persist() {
        defaults.set(Self.consentVersion, forKey: Keys.consentVersion)
        defaults.set(try? JSONEncoder().encode(providers), forKey: Keys.providers)
        if case .provider(let id) = choice {
            defaults.set(id.uuidString, forKey: Keys.choice)
        } else {
            defaults.removeObject(forKey: Keys.choice)
        }
        defaults.set(Dictionary(uniqueKeysWithValues: consentedHosts.map { ($0.key.uuidString, $0.value) }), forKey: Keys.consent)
    }
}
