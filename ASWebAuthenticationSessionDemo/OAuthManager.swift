//
//  OAuthManager.swift
//  ASWebAuthenticationSessionDemo
//
//  Created by Itsuki on 2026/02/02.
//

import AuthenticationServices
import SwiftUI

enum OAuthConfig {
    static let baseAuthURL = "https://oauth-mock.mock.beeceptor.com"
    static let authURL = "\(baseAuthURL)/oauth/authorize"
    static let tokenURL = "\(baseAuthURL)/oauth/token/github"
    static let getUserInfo = "\(baseAuthURL)/userinfo/github"
    
    static let clientId = "Ov23liAbcDefGhiJkLmN"
    static let clientSecret = "a1b2c3d4e5f67890abcdef1234567890abcdef12345678"
    static let customScheme = "itsukiauth"
    static let callbackURL = "\(customScheme)://oauth-callback"

}

//enum UserAccount {
//    static let username = "agreeable-hummingbird@example.com"
//    static let password = "Victorious-Meerkat-51"
//}

enum AuthError: Error {
    case invalidURL
    case sessionFailToStart
    case invalidCallback
    case badResponse
    case noUserLoggedIn
}

// Sample Response:
//{
//  "access_token": "ey...",
//  "token_type": "Bearer",
//  "scope": "read write",
//  "issued_at": "2026-02-02T08:21:29Z"
//}
struct AccessTokenResponse: Codable {
    let accessToken: String
    let tokenType: String
    let scope: String
    let issuedAt: String
}

struct GetUserResponse: Codable {
    let id: Int
    let login: String
    let avatarUrl: String
}

@Observable
class OAuthManager: NSObject {
    private(set) var isLoading: Bool = false
    
    private(set) var user: GetUserResponse?
    
    private var token: AccessTokenResponse? {
        didSet {
            if let token {
                print("Token received: \(token.accessToken.prefix(10))...")
            }
        }
    }
    
    private(set) var error: Error? {
        didSet {
            if let error {
                print(error)
            }
        }
    }

    func startAuthSession() {
        self.error = nil
        guard var authURLComponent = URLComponents(string: OAuthConfig.authURL)
        else {
            self.error = AuthError.invalidURL
            return
        }
        // build full URL based on spec
        // Using Github OAuth App as an example: https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/authorizing-oauth-apps
        authURLComponent.queryItems = [
            .init(name: "client_id", value: OAuthConfig.clientId),
            .init(name: "redirect_uri", value: OAuthConfig.callbackURL),
        ]

        guard let authURL = authURLComponent.url else {
            self.error = AuthError.invalidURL
            return
        }

        // Initialize the session.
        let session = ASWebAuthenticationSession(
            url: authURL,
            callback: .customScheme(OAuthConfig.customScheme)
        ) { callbackURL, error in
            print("callback received")
            if let error {
                self.error = error
                return
            }
            guard let callbackURL else {
                self.error = AuthError.invalidCallback
                return
            }

            // Example Callback: itsukiauth://oauth-callback?code=mock-code-123&state=
            print(callbackURL)
            guard
                let code = URLComponents(
                    string: callbackURL.absoluteString
                )?
                .queryItems?.first(where: { $0.name == "code" })?.value
            else {
                self.error = AuthError.invalidCallback
                return
            }

            Task { [weak self] in
                self?.isLoading = true
                // exchange code for access token
                await self?.exchangeCodeForAccessToken(code)
                // get some private info with the token
                if self?.token != nil {
                    await self?.getUserInfo()
                }
                self?.isLoading = false
            }
        }

        session.presentationContextProvider = self
        let result = session.start()
        if !result {
            self.error = AuthError.sessionFailToStart
        }

    }
    
    func signOut() {
        self.user = nil
        self.token = nil
    }

    // Exchange Code For access token
    // Format may depends on the provider
    // GitHub OAuth App: https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/authorizing-oauth-apps#2-users-are-redirected-back-to-your-site-by-github
    private func exchangeCodeForAccessToken(_ code: String) async {
        guard let url = URL(string: OAuthConfig.tokenURL)
        else {
            self.error = AuthError.invalidURL
            return
        }
        let dataDict: [String: String] = [
            "client_id": OAuthConfig.clientId,
            "client_secret": OAuthConfig.clientSecret,
            "code": code,
            "redirect_uri": OAuthConfig.callbackURL,
        ]
        let dataString = dataDict.map({ "\($0.key)=\($0.value)" }).joined(
            separator: "&"
        )

        let data = Data(dataString.utf8)

        var request: URLRequest = URLRequest(url: url)
        request.httpMethod = "POST"
        request.setValue(
            "application/x-www-form-urlencoded",
            forHTTPHeaderField: "Content-Type"
        )
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )
        request.httpBody = data

        do {
            let (data, response) = try await URLSession.shared.data(
                for: request
            )
            let httpResponse = response as? HTTPURLResponse
            if let httpResponse, !(200..<300).contains(httpResponse.statusCode)
            {

                print(
                    "\(String(data: data, encoding: .utf8), default: "Unknown error")"
                )

                self.error = AuthError.badResponse
                return
            }
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let tokenResponse = try decoder.decode(AccessTokenResponse.self, from: data)
            self.token = tokenResponse
        } catch (let error) {
            self.error = error
        }
    }
    
    // some private API that requires access token:
    // GitHub OAuth: https://docs.github.com/en/apps/oauth-apps/building-oauth-apps/authorizing-oauth-apps#3-use-the-access-token-to-access-the-api
    func getUserInfo() async {
        guard let url = URL(string: OAuthConfig.getUserInfo)
        else {
            self.error = AuthError.invalidURL
            return
        }

        guard let token, token.tokenType.lowercased() == "bearer"  else {
            self.error = AuthError.noUserLoggedIn
            return
        }
        var request: URLRequest = URLRequest(url: url)
        request.httpMethod = "GET"
        request.setValue(
            "Bearer \(token.accessToken)",
            forHTTPHeaderField: "Authorization"
        )
        request.setValue(
            "application/json",
            forHTTPHeaderField: "Accept"
        )

        do {
            let (data, response) = try await URLSession.shared.data(
                for: request
            )
            let httpResponse = response as? HTTPURLResponse
            if let httpResponse, !(200..<300).contains(httpResponse.statusCode)
            {

                print(
                    "\(String(data: data, encoding: .utf8), default: "Unknown error")"
                )

                self.error = AuthError.badResponse
                return
            }
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let user = try decoder.decode(GetUserResponse.self, from: data)
            self.user = user
        } catch (let error) {
            self.error = error
        }

    }
}

extension OAuthManager: ASWebAuthenticationPresentationContextProviding {
    func presentationAnchor(for session: ASWebAuthenticationSession)
        -> ASPresentationAnchor
    {
        let scene = UIApplication.shared.connectedScenes.first(where: {
            $0 is UIWindowScene
        })
        let windowScene = scene as! UIWindowScene
        return .init(windowScene: windowScene)
    }
}


struct ContentView: View {
    @Environment(OAuthManager.self) private var oAuthManager
    var body: some View {
        NavigationStack {
            VStack(spacing: 32) {
                if let error = self.oAuthManager.error {
                    Text(error.localizedDescription)
                        .foregroundStyle(.red)
                }
                
                if let user = oAuthManager.user {
                    VStack(spacing: 16, content: {
                        Text(user.login)
                            .font(.headline)
                       
                        AsyncImage(url: URL(string: user.avatarUrl))
                    })
                    
                    Button(
                        action: {
                            oAuthManager.signOut()
                        },
                        label: {
                            Text("I am Out!")
                                .padding(.horizontal, 4)
                        }
                    )

                } else if self.oAuthManager.isLoading {
                    ProgressView(label: {
                        Text("Loading...")
                    })
                    .controlSize(.extraLarge)
                } else {
                    Button(
                        action: {
                            oAuthManager.startAuthSession()
                        },
                        label: {
                            Text("Auth Me!")
                                .padding(.horizontal, 4)

                        }
                    )
                }
            }
            .buttonStyle(.borderedProminent)
            .padding()
            .frame(maxWidth: .infinity, maxHeight: .infinity)
            .background(.yellow.opacity(0.1))
            .navigationTitle("Web Authentication")
        }
    }
}

#Preview {
    ContentView()
        .environment(OAuthManager())
}
