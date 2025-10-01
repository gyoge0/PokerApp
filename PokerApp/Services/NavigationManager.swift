//
//  NavigationManager.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import SwiftUI
import Combine

enum NavigationDestination: Hashable {
    case landing
    case host(username: String)
    case join(username: String)
    case game(username: String, multipeerService: RealMultipeerService, pokerGameService: PokerGameService? = nil)
    
    // Hashable conformance
    func hash(into hasher: inout Hasher) {
        switch self {
        case .landing:
            hasher.combine("landing")
        case .host(let username):
            hasher.combine("host")
            hasher.combine(username)
        case .join(let username):
            hasher.combine("join")
            hasher.combine(username)
        case .game(let username, _, _):
            hasher.combine("game")
            hasher.combine(username)
        }
    }
    
    static func == (lhs: NavigationDestination, rhs: NavigationDestination) -> Bool {
        switch (lhs, rhs) {
        case (.landing, .landing):
            return true
        case (.host(let username1), .host(let username2)):
            return username1 == username2
        case (.join(let username1), .join(let username2)):
            return username1 == username2
        case (.game(let username1, _, _), .game(let username2, _, _)):
            return username1 == username2
        default:
            return false
        }
    }
}

@MainActor
class NavigationManager: ObservableObject {
    @Published var navigationPath = NavigationPath()
    @Published var showingExitConfirmation = false
    
    private var currentDestination: NavigationDestination = .landing
    
    func navigate(to destination: NavigationDestination) {
        currentDestination = destination
        navigationPath.append(destination)
    }
    
    func navigateToLandingWithConfirmation() {
        showingExitConfirmation = true
    }
    
    func confirmExitToLanding() {
        navigationPath.removeLast(navigationPath.count)
        currentDestination = .landing
        showingExitConfirmation = false
    }
    
    func cancelExit() {
        showingExitConfirmation = false
    }
    
    func goBack() {
        if navigationPath.count > 0 {
            navigationPath.removeLast()
        }
    }
    
    func canGoBack() -> Bool {
        return navigationPath.count > 0
    }
    
    var isAtLanding: Bool {
        return navigationPath.count == 0
    }
}