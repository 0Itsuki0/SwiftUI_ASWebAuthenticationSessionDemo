//
//  ASWebAuthenticationSessionDemoApp.swift
//  ASWebAuthenticationSessionDemo
//
//  Created by Itsuki on 2026/02/02.
//

import SwiftUI

@main
struct ASWebAuthenticationSessionDemoApp: App {
    private let oAuthManager = OAuthManager()
    
    var body: some Scene {
        WindowGroup {
            ContentView()
                .environment(oAuthManager)
        }
    }
}
