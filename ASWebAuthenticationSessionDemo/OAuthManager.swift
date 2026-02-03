//
//  OAuthManager.swift
//  ASWebAuthenticationSessionDemo
//
//  Created by Itsuki on 2026/02/02.
//

import AuthenticationServices
import SwiftUI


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

    func startAuthSession(prefersEphemeralWebBrowserSession: Bool = false) {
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

        // Create the session.
        let session = ASWebAuthenticationSession(
            url: authURL,
            callback: .customScheme(OAuthConfig.customScheme)
        ) { callbackURL, error in
            if let error {
                self.error = error
                return
            }
            guard let callbackURL else {
                self.error = AuthError.invalidCallback
                return
            }

            // Example Callback: itsukiauth://oauth-callback?code=mock-code-123&state=
            print("callback received", callbackURL)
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

        // tells the session where to present the contents
        session.presentationContextProvider = self
        // Request for Ephemeral Browsing to avoid using any existing browsing data, like cookies, during the authentication process
        // An ephemeral session may improve security but prevents reusing the result of a previously successful authentication, potentially forcing the user to reenter credentials. As a result, it's typically best to let the user choose whether to request ephemeral browsing.
        session.prefersEphemeralWebBrowserSession =
            prefersEphemeralWebBrowserSession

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
            let tokenResponse = try decoder.decode(
                AccessTokenResponse.self,
                from: data
            )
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

        guard let token, token.tokenType.lowercased() == "bearer" else {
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
