import Foundation
import AuthenticationServices
import CryptoKit
import Security
import SwiftUI
import Dependencies
import DependenciesMacros

@DependencyClient
struct YNABOAuthClient {
    enum Error: Swift.Error {
        case invalidCallback
        case stateMismatch
        case tokenExchangeFailed(statusCode: Int?)
        /// - Important: User should login again
        case refreshTokenRejected
        case refreshFailed(statusCode: Int?)
    }

    /// Runs the interactive sign-in and exchanges the code for tokens.
    /// Doesn't store them; the caller does.
    var login: @MainActor (WebAuthenticationSession) async throws -> YNABTokens

    /// Exchanges a refresh token for a new token pair. Save both new tokens.
    /// Throws ``Error/refreshTokenRejected`` if the user must sign in again.
    var refresh: (_ refreshToken: String) async throws -> YNABTokens
}

extension DependencyValues {
    var ynabOAuthClient: YNABOAuthClient {
        get { self[YNABOAuthClient.self] }
        set { self[YNABOAuthClient.self] = newValue }
    }
}

extension YNABOAuthClient: DependencyKey {
    static var liveValue: YNABOAuthClient {
        @Dependency(\.ynabTokensClient) var tokensClient
        @Dependency(\.date.now) var now
        @Dependency(\.urlSession) var urlSession

        return YNABOAuthClient(
            login: { webAuth in
                let state = String.randomURLSafeString()
                let verifier = String.randomURLSafeString()
                let challenge = String.base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))

                // Throws ASWebAuthenticationSessionError.canceledLogin if the user closes the sheet.
                let callback = try await webAuth.authenticate(
                    using: .ynabAuthorize(state: state, codeChallenge: challenge),
                    callback: .customScheme(Configuration.OAuth.scheme),
                    additionalHeaderFields: [:]
                )

                let items = URLComponents(url: callback, resolvingAgainstBaseURL: false)?.queryItems

                guard items?.first(where: { $0.name == "state" })?.value == state else {
                    throw Error.stateMismatch
                }

                guard let code = items?.first(where: { $0.name == "code" })?.value else {
                    throw Error.invalidCallback
                }

                let (data, response) = try await urlSession.post(Configuration.API.tokenURL, ["code": code, "code_verifier": verifier])
                guard response?.statusCode == 200 else {
                    throw Error.tokenExchangeFailed(statusCode: response?.statusCode)
                }

                let tokensResponse = try TokensResponse.from(data: data)
                let tokens = YNABTokens.from(tokens: tokensResponse, now: now)

                try tokensClient.save(tokens)

                return tokens
            },
            refresh: { token in
                let (data, response) = try await urlSession.post(Configuration.API.refreshURL, ["refresh_token": token])

                switch response?.statusCode {
                case 200:
                    let response = try TokensResponse.from(data: data)
                    return YNABTokens.from(tokens: response, now: now)
                case 400, 401:
                    struct ErrorBody: Decodable { let error: String }
                    let code = try? JSONDecoder().decode(ErrorBody.self, from: data).error
                    if code == "invalid_grant" {
                        throw Error.refreshTokenRejected
                    } else {
                        fallthrough
                    }
                default:
                    throw Error.refreshFailed(statusCode: response?.statusCode)   // 5xx, rate limit, Worker down
                }
            }
        )
    }
}

// MARK: - TokensResponse

private extension YNABOAuthClient {
    struct TokensResponse: Decodable {
        let accessToken: String
        let refreshToken: String
        let expiresIn: TimeInterval

        static func from(data: Data) throws -> Self {
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            return try decoder.decode(Self.self, from: data)
        }
    }
}

private extension YNABTokens {
    static func from(tokens: YNABOAuthClient.TokensResponse, now: Date) -> Self {
        return YNABTokens(
            accessToken: tokens.accessToken,
            refreshToken: tokens.refreshToken,
            expiresAt: now.addingTimeInterval(tokens.expiresIn)
        )
    }
}

// MARK: - Helpers

private extension URLSession {
    func post(_ url: URL, _ body: [String: String]) async throws -> (Data, HTTPURLResponse?) {
        var request = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(body)
        let (data, response) = try await self.data(for: request)
        return (data, response as? HTTPURLResponse)
    }
}

private extension String {
    static func randomURLSafeString() -> String {
        var bytes = [UInt8](repeating: 0, count: 32)
        let status = SecRandomCopyBytes(kSecRandomDefault, bytes.count, &bytes)
        precondition(status == errSecSuccess, "Secure random generation failed")
        return base64URL(Data(bytes))
    }

    static func base64URL(_ data: Data) -> String {
        data.base64EncodedString()
            .replacingOccurrences(of: "+", with: "-")
            .replacingOccurrences(of: "/", with: "_")
            .replacingOccurrences(of: "=", with: "")
    }
}


private extension URL {
    static func ynabAuthorize(state: String, codeChallenge: String) -> Self {
        var components = URLComponents(
            url: Configuration.OAuth.YNAB.authorizeURL,
            resolvingAgainstBaseURL: false
        )
        components?.queryItems = [
            .init(name: "client_id", value: Configuration.OAuth.YNAB.clientID),
            .init(name: "redirect_uri", value: Configuration.OAuth.redirectURI),
            .init(name: "response_type", value: "code"),
            .init(name: "scope", value: "read-only"),
            .init(name: "state", value: state),
            .init(name: "code_challenge", value: codeChallenge),
            .init(name: "code_challenge_method", value: "S256")
        ]
        return components!.url!
    }
}
