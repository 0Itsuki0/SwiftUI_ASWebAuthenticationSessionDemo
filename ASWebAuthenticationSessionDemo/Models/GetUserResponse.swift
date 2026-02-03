//
//  GetUserResponse.swift
//  ASWebAuthenticationSessionDemo
//
//  Created by Itsuki on 2026/02/03.
//

import Foundation

struct GetUserResponse: Codable {
    let id: Int
    let login: String
    let avatarUrl: String
}
