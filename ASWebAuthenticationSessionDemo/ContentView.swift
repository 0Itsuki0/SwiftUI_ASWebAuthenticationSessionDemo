//
//  ContentView.swift
//  ASWebAuthenticationSessionDemo
//
//  Created by Itsuki on 2026/02/02.
//

import SwiftUI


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
                    VStack(
                        spacing: 16,
                        content: {
                            Text(user.login)
                                .font(.headline)

                            AsyncImage(url: URL(string: user.avatarUrl))
                        }
                    )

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
