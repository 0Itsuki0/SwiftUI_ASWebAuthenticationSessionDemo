//
//  OAuthConfig.swift
//  ASWebAuthenticationSessionDemo
//
//  Created by Itsuki on 2026/02/03.
//


enum OAuthConfig {
    static let baseAuthURL = "https://oauth-mock.mock.beeceptor.com"
    static let authURL = "\(baseAuthURL)/oauth/authorize"
    static let tokenURL = "\(baseAuthURL)/oauth/token/github"
    static let getUserInfo = "\(baseAuthURL)/userinfo/github"

    static let clientId = "Ov23liAbcDefGhiJkLmN"
    static let clientSecret = "a1b2c3d4e5f67890abcdef1234567890abcdef12345678"
    // since the auth session for iOS will be presented using webview with the app,
    // we do NOT have to actually add this as a Custom URL Scheme (in info.plist)
    static let customScheme = "itsukiauth"
    static let callbackURL = "\(customScheme)://oauth-callback"
}
