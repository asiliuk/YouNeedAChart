import Foundation
import Dependencies
import DependenciesMacros
import SwiftUI
import AuthenticationServices

@DependencyClient
struct YNABSessionClient {
    enum Error: Swift.Error { case signedOut }

    var isSignedIn: () -> Bool = { false }
    var accessToken: () async throws -> String
    var login: @MainActor (WebAuthenticationSession) async throws -> Void
    var logout: () -> Void
}

extension DependencyValues {
    var ynabSession: YNABSessionClient {
        get { self[YNABSessionClient.self] }
        set { self[YNABSessionClient.self] = newValue }
    }
}

extension YNABSessionClient: DependencyKey {
    static var liveValue: Self {
        @Dependency(\.ynabOAuthClient) var oauth
        @Dependency(\.ynabTokensClient) var storage
        @Dependency(\.date) var date
        let refresher = Refresher()

        @Sendable func isFresh(_ tokens: YNABTokens) -> Bool {
            tokens.expiresAt > date.now.addingTimeInterval(60)
        }

        return Self(
            isSignedIn: {
                storage.load() != nil
            },
            accessToken: {
                guard let tokens = storage.load() else { throw Error.signedOut }
                if isFresh(tokens) { return tokens.accessToken }

                do {
                    let tokens = try await refresher.run {
                        // Re-read: a refresh may have finished while we waited.
                        guard let current = storage.load() else { throw Error.signedOut }
                        if isFresh(current) { return current }

                        // Refresh and save new token
                        let new = try await oauth.refresh(current.refreshToken)
                        try storage.save(new)
                        return new
                    }
                    return tokens.accessToken
                } catch YNABOAuthClient.Error.refreshTokenRejected {
                    storage.clear()
                    throw Error.signedOut
                }
            },
            login: { webAuth in
                let token = try await oauth.login(webAuth)
                try storage.save(token)
            },
            logout: {
                storage.clear()
            }
        )
    }
}

/// Makes concurrent callers share one refresh. Refresh tokens can be single use.
private actor Refresher {
    private var task: Task<YNABTokens, Swift.Error>?

    func run(_ work: @escaping @Sendable () async throws -> YNABTokens) async throws -> YNABTokens {
        if let task { return try await task.value }
        let task = Task { try await work() }
        self.task = task
        defer { self.task = nil }
        return try await task.value
    }
}
