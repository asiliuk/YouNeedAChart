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
    }

    /// Runs the full sign-in flow, stores the tokens in the Keychain and returns them.
    var login: (WebAuthenticationSession) async throws -> YNABTokens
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

        return YNABOAuthClient(
            login: { webAuth in
                let state = randomURLSafeString()
                let verifier = randomURLSafeString()
                let challenge = base64URL(Data(SHA256.hash(data: Data(verifier.utf8))))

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

                let tokens = try await exchange(code: code, verifier: verifier, now: now)
                try tokensClient.save(tokens)

                return tokens
            }
        )
    }
}

// MARK: - Helpers

private extension YNABOAuthClient {
    static func exchange(code: String, verifier: String, now: Date) async throws -> YNABTokens {
        var request = URLRequest(url: Configuration.API.refreshURL)
        request.httpMethod = "POST"
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.httpBody = try JSONEncoder().encode(["code": code, "code_verifier": verifier])

        let (data, response) = try await URLSession.shared.data(for: request)
        let status = (response as? HTTPURLResponse)?.statusCode
        guard status == 200 else { throw Error.tokenExchangeFailed(statusCode: status) }

        struct Response: Decodable {
            let accessToken: String
            let refreshToken: String
            let expiresIn: TimeInterval
        }
        let decoder = JSONDecoder()
        decoder.keyDecodingStrategy = .convertFromSnakeCase
        let body = try decoder.decode(Response.self, from: data)

        return YNABTokens(
            accessToken: body.accessToken,
            refreshToken: body.refreshToken,
            expiresAt: now.addingTimeInterval(body.expiresIn)
        )
    }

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
