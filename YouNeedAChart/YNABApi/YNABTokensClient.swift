import Foundation
import Dependencies
import DependenciesMacros

struct YNABTokens: Codable {
    let accessToken: String
    let refreshToken: String
    let expiresAt: Date
}

@DependencyClient
struct YNABTokensClient {
    enum Error: Swift.Error { case failedToSave }
    var load: () -> YNABTokens?
    var save: (YNABTokens) throws -> Void
    var clear: () -> Void
}

extension DependencyValues {
    var ynabTokensClient: YNABTokensClient {
        get { self[YNABTokensClient.self] }
        set { self[YNABTokensClient.self] = newValue }
    }
}

extension YNABTokensClient: DependencyKey {
    static var liveValue: YNABTokensClient {
        let baseQuery: [String: Any] = [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: Configuration.Keychain.service,
            kSecAttrAccount as String: Configuration.Keychain.YNAB.tokensAccount
        ]

        return YNABTokensClient(
            load: {
                var query = baseQuery
                query[kSecReturnData as String] = true
                query[kSecMatchLimit as String] = kSecMatchLimitOne

                var result: CFTypeRef?
                guard SecItemCopyMatching(query as CFDictionary, &result) == errSecSuccess,
                      let data = result as? Data
                else { return nil }

                return try? JSONDecoder().decode(YNABTokens.self, from: data)
            },
            save: { tokens in
                let attributes: [String: Any] = [
                    kSecValueData as String: try JSONEncoder().encode(tokens),
                    kSecAttrAccessible as String: kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
                ]

                var status = SecItemUpdate(baseQuery as CFDictionary, attributes as CFDictionary)
                if status == errSecItemNotFound {
                    let item = baseQuery.merging(attributes) { _, new in new }
                    status = SecItemAdd(item as CFDictionary, nil)
                }
                guard status == errSecSuccess else { throw Error.failedToSave }
            },
            clear: {
                SecItemDelete(baseQuery as CFDictionary)
            }
        )
    }
}
