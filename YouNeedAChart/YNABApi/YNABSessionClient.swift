import Foundation
import Dependencies
import DependenciesMacros
import SwiftUI
import AuthenticationServices
import SwiftYNAB

enum YNABSessionClientError: Swift.Error { case signedOut }

protocol YNABSessionClient {
    var isSignedIn: Bool { get }
    @MainActor func login(_: WebAuthenticationSession) async throws
    func logout()

    func perform<V: Sendable>(_ body: (YNAB) async throws -> V) async throws -> V
}

// MARK: - DependencyValues

extension DependencyValues {
    var ynabSession: YNABSessionClient {
        get { self[YNABSessionClientKey.self] }
        set { self[YNABSessionClientKey.self] = newValue }
    }
}

private enum YNABSessionClientKey: DependencyKey {
    static var liveValue: any YNABSessionClient {
        @Dependency(\.ynabOAuthClient) var oauth
        @Dependency(\.ynabTokensClient) var storage
        @Dependency(\.date) var date
        return LiveYNABSessionClient(oauth: oauth, storage: storage, date: date)
    }

    static let testValue: any YNABSessionClient = UnimplementedYNABSessionClient()
    static let previewValue: any YNABSessionClient = UnimplementedYNABSessionClient()
}

// MARK: - LiveYNABSessionClient

private struct LiveYNABSessionClient: YNABSessionClient {
    let oauth: YNABOAuthClient
    let storage: YNABTokensClient
    let date: DateGenerator
    private let refresher = Refresher()

    var isSignedIn: Bool {
        storage.load() != nil
    }

    func login(_ webAuth: WebAuthenticationSession) async throws {
        let token = try await oauth.login(webAuth)
        try storage.save(token)
    }

    func logout() {
        storage.clear()
    }

    func perform<V>(_ body: nonisolated(nonsending) (YNAB) async throws -> V) async throws -> V where V : Sendable {
        let token = try await accessToken()
        return try await body(YNAB(accessToken: token))
    }
}

private extension LiveYNABSessionClient {
    func isFresh(_ tokens: YNABTokens) -> Bool {
        tokens.expiresAt > date.now.addingTimeInterval(60)
    }

    func accessToken() async throws -> String {
        guard let tokens = storage.load() else { throw YNABSessionClientError.signedOut }
        if isFresh(tokens) { return tokens.accessToken }

        do {
            let tokens = try await refresher.run {
                // Re-read: a refresh may have finished while we waited.
                guard let current = storage.load() else { throw YNABSessionClientError.signedOut }
                if isFresh(current) { return current }

                // Refresh and save new token
                let new = try await oauth.refresh(current.refreshToken)
                try storage.save(new)
                return new
            }
            return tokens.accessToken
        } catch YNABOAuthClient.Error.refreshTokenRejected {
            storage.clear()
            throw YNABSessionClientError.signedOut
        }
    }
}

// MARK: - Refresher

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

// MARK: - Unimplemented

private struct UnimplementedYNABSessionClient: YNABSessionClient {
    var isSignedIn: Bool {
        unimplemented("YNABSessionClient.isSignedIn")
        return false
    }

    func login(_: WebAuthenticationSession) async throws {
        unimplemented("YNABSessionClient.login")
    }
    
    func logout() {
        unimplemented("YNABSessionClient.logout")
    }

    func perform<V>(_ body: nonisolated(nonsending) (YNAB) async throws -> V) async throws -> V where V : Sendable {
        unimplemented("YNABSessionClient.perform")
        fatalError()
    }
}
