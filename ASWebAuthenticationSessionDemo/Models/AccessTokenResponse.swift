//
//  AccessTokenResponse.swift
//  ASWebAuthenticationSessionDemo
//
//  Created by Itsuki on 2026/02/03.
//

import Foundation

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
