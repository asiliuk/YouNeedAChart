import Foundation

enum Configuration {
    static let bundlePrefix = "dev.asiliuk.youneedachart"

    enum API {
        static let baseURL = URL(string: "https://youneedachart.asiliuk.dev")!
        static let tokenURL = baseURL.appending(path: "token")
        static let refreshURL = baseURL.appending(path: "refresh")
    }

    enum OAuth {
        static let scheme = "youneedachart"
        static let redirectURI = "\(scheme)://oauth"
    }

    enum Keychain {
        static let service = "\(bundlePrefix).ynab"
    }
}
