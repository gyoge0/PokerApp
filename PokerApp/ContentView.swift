//
//  ContentView.swift
//  PokerApp
//
//  Created by Yogesh Thambidurai on 9/30/25.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var navigationManager = NavigationManager()
    
    var body: some View {
        NavigationStack(path: $navigationManager.navigationPath) {
            LandingView()
                .navigationDestination(for: NavigationDestination.self) { destination in
                    navigationDestination(for: destination)
                }
        }
        .environmentObject(navigationManager)
        #if os(macOS)
        .frame(minWidth: 600, minHeight: 500)
        .navigationSplitViewStyle(.prominentDetail)
        #endif
        .alert("Exit to Landing", isPresented: $navigationManager.showingExitConfirmation) {
            Button("Cancel", role: .cancel) {
                navigationManager.cancelExit()
            }
            Button("Exit", role: .destructive) {
                navigationManager.confirmExitToLanding()
            }
        } message: {
            Text("Are you sure you want to exit to the main screen? Any unsaved progress will be lost.")
        }
    }
    
    @ViewBuilder
    private func navigationDestination(for destination: NavigationDestination) -> some View {
        switch destination {
        case .landing:
            LandingView()
        case .host(let username):
            HostGameView(username: username)
        case .join(let username):
            JoinGameView(username: username)
        case .game(let username, let multipeerService, let pokerGameService):
            GameView(
                multipeerService: multipeerService, 
                username: username, 
                onLeave: {
                    navigationManager.navigateToLandingWithConfirmation()
                }, 
                pokerGameService: pokerGameService
            )
        }
    }
}

#Preview {
    ContentView()
}
