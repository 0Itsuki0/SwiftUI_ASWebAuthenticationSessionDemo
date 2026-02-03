//
//  AuthError.swift
//  ASWebAuthenticationSessionDemo
//
//  Created by Itsuki on 2026/02/03.
//

import Foundation

enum AuthError: Error {
    case invalidURL
    case sessionFailToStart
    case invalidCallback
    case badResponse
    case noUserLoggedIn
}
