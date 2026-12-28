import Foundation
import Security

protocol ProviderKeyStore {
    func key(for provider: UUID) -> String?
    func setKey(_ key: String, for provider: UUID) -> Bool
    func removeKey(for provider: UUID)
}

struct KeychainProviderKeyStore: ProviderKeyStore {
    var service = "miago.model-provider"

    private func query(_ provider: UUID) -> [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: provider.uuidString,
            kSecAttrSynchronizable as String: false
        ]
    }

    func key(for provider: UUID) -> String? {
        var request = query(provider)
        request[kSecReturnData as String] = true
        request[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        guard SecItemCopyMatching(request as CFDictionary, &item) == errSecSuccess, let data = item as? Data else { return nil }
        return String(data: data, encoding: .utf8)
    }

    func setKey(_ key: String, for provider: UUID) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            removeKey(for: provider)
            return true
        }
        let data = Data(trimmed.utf8)
        let update = SecItemUpdate(query(provider) as CFDictionary, [kSecValueData as String: data] as CFDictionary)
        if update == errSecSuccess { return true }
        guard update == errSecItemNotFound else { return false }
        var item = query(provider)
        item[kSecValueData as String] = data
        item[kSecAttrAccessible as String] = kSecAttrAccessibleWhenUnlockedThisDeviceOnly
        return SecItemAdd(item as CFDictionary, nil) == errSecSuccess
    }

    func removeKey(for provider: UUID) {
        SecItemDelete(query(provider) as CFDictionary)
    }
}

final class MemoryProviderKeyStore: ProviderKeyStore {
    private var keys: [UUID: String] = [:]

    func key(for provider: UUID) -> String? {
        keys[provider]
    }

    func setKey(_ key: String, for provider: UUID) -> Bool {
        let trimmed = key.trimmingCharacters(in: .whitespacesAndNewlines)
        keys[provider] = trimmed.isEmpty ? nil : trimmed
        return true
    }

    func removeKey(for provider: UUID) {
        keys[provider] = nil
    }
}
