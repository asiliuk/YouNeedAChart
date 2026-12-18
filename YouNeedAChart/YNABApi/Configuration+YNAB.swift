import Foundation

extension Configuration.OAuth {
    enum YNAB {
        static let clientID = "ZS3Jc-LzQt-1qzBqeRSmlGu9w6PRmSm7l0YNuusk0VE"
        static let authorizeURL = URL(string: "https://app.ynab.com/oauth/authorize")!
    }
}
extension Configuration.Keychain {
    enum YNAB {
        static let tokensAccount = "ynab-tokens"
    }
}
