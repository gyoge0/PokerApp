//
//  HostGameView.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import SwiftUI
import MultipeerConnectivity

struct HostGameView: View {
    let username: String
    
    @StateObject private var multipeerService = RealMultipeerService()
    @StateObject private var pokerGameService = PokerGameService()
    @State private var gameName: String = "Poker Night"
    @State private var startingChips: Int = 1000
    @State private var showingAlert = false
    @State private var alertMessage = ""
    @State private var isStartingGame = false
    @EnvironmentObject private var navigationManager: NavigationManager
    
    private let minChips = 500
    private let maxChips = 5000
    private let chipStep = 100
    
    var body: some View {
        contentView
            .navigationTitle("Host Game")
            #if os(iOS) || os(iPadOS)
            .navigationBarTitleDisplayMode(.large)
            .navigationBarBackButtonHidden(true)
            .gesture(
                // Disable swipe-to-go-back gesture
                DragGesture()
                    .onChanged { _ in }
            )
            #endif
            .toolbar {
                #if os(macOS)
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel") {
                        navigationManager.navigateToLandingWithConfirmation()
                    }
                }
                #else
                ToolbarItem(placement: .navigationBarLeading) {
                    Button(action: {
                        navigationManager.navigateToLandingWithConfirmation()
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 16, weight: .medium))
                    }
                }
                #endif
            }
    }
    
    private var contentView: some View {
        ScrollView {
            VStack(spacing: 24) {
                // Host Info Section
                hostInfoSection
                
                // Game Configuration Section
                gameConfigSection
                
                // Connected Players Section
                playersSection
                
                // Game Status Section
                gameStatusSection
                
                // Start Game Button
                startGameButton
                
                Spacer(minLength: 20)
            }
            .padding()
        }
        .alert("Error", isPresented: $showingAlert) {
            Button("OK", role: .cancel) { }
        } message: {
            Text(alertMessage)
        }
        .onAppear {
            startHosting()
        }
        .onDisappear {
            // Don't stop hosting when starting a game - the session should continue
            // Only stop advertising to prevent new connections during game
            multipeerService.stopAdvertising()
        }
    }
    
    // MARK: - Host Info Section
    
    private var hostInfoSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack {
                Image(systemName: "crown.fill")
                    .foregroundColor(.yellow)
                Text("Host")
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
                Text(username)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            #if os(iOS) || os(iPadOS)
            Text("Your device is now discoverable to other players nearby.")
                .font(.caption)
                .foregroundColor(.secondary)
            #else
            Text("Your Mac is now discoverable to other players nearby.")
                .font(.caption)
                .foregroundColor(.secondary)
            #endif
        }
        .padding()
#if os(iOS) || os(iPadOS)
        .background(Color(.systemGray6))
        #else
        .background(.quaternary)
        #endif
        .cornerRadius(12)
    }
    
    // MARK: - Game Configuration Section
    
    private var gameConfigSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("Game Settings")
                .font(.headline)
                .fontWeight(.semibold)
            
            VStack(alignment: .leading, spacing: 12) {
                Text("Game Name")
                    .font(.subheadline)
                    .fontWeight(.medium)
                
                TextField("Enter game name", text: $gameName)
                    .textFieldStyle(RoundedBorderTextFieldStyle())
                    .disabled(multipeerService.connectedPeers.count > 1)
            }
            
            VStack(alignment: .leading, spacing: 12) {
                HStack {
                    Text("Starting Chips")
                        .font(.subheadline)
                        .fontWeight(.medium)
                    Spacer()
                    Text("\(startingChips)")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(.blue)
                }
                
                #if os(macOS)
                Stepper(value: $startingChips, in: minChips...maxChips, step: chipStep) {
                    EmptyView()
                }
                .disabled(multipeerService.connectedPeers.count > 1)
                #else
                Slider(value: Binding(
                    get: { Double(startingChips) },
                    set: { startingChips = Int($0) }
                ), in: Double(minChips)...Double(maxChips), step: Double(chipStep))
                .disabled(multipeerService.connectedPeers.count > 1)
                #endif
                
                HStack {
                    Text("\(minChips)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    Spacer()
                    Text("\(maxChips)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            if multipeerService.connectedPeers.count > 1 {
                Text("Game settings are locked once players join")
                    .font(.caption)
                    .foregroundColor(.orange)
                    .italic()
            }
        }
        .padding()
#if os(iOS) || os(iPadOS)
        .background(Color(.systemGray6))
        #else
        .background(.quaternary)
        #endif
        .cornerRadius(12)
    }
    
    // MARK: - Players Section
    
    private var playersSection: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack {
                Text("Connected Players")
                    .font(.headline)
                    .fontWeight(.semibold)
                Spacer()
                Text("\(multipeerService.connectedPeers.count)/8")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
            }
            
            if multipeerService.connectedPeers.isEmpty {
                VStack(spacing: 8) {
                    Image(systemName: "person.2.badge.plus")
                        .font(.largeTitle)
                        .foregroundColor(.secondary)
                    Text("Waiting for players to join...")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                .frame(maxWidth: .infinity)
                .padding(.vertical, 20)
            } else {
                LazyVStack(spacing: 8) {
                    ForEach(multipeerService.connectedPeers) { peer in
                        playerRow(peer: peer)
                    }
                }
            }
        }
        .padding()
#if os(iOS) || os(iPadOS)
        .background(Color(.systemGray6))
        #else
        .background(.quaternary)
        #endif
        .cornerRadius(12)
    }
    
    private func playerRow(peer: ConnectedPeer) -> some View {
        HStack {
            Image(systemName: peer.username == username ? "crown.fill" : "person.fill")
                .foregroundColor(peer.username == username ? .yellow : .blue)
                .frame(width: 20)
            
            VStack(alignment: .leading, spacing: 2) {
                HStack {
                    Text(peer.username)
                        .font(.subheadline)
                        .fontWeight(.medium)
                    if peer.username == username {
                        Text("(You)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                
                Text("Connected \(formatConnectionTime(peer.connectionTime))")
                    .font(.caption)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
            
            if peer.username != username {
                Button(action: {
                    Task {
                        await multipeerService.kickPeer(peer.peerID)
                    }
                }) {
                    Image(systemName: "xmark.circle.fill")
                        .foregroundColor(.red)
                }
                .buttonStyle(BorderlessButtonStyle())
            }
        }
        .padding(.vertical, 4)
    }
    
    // MARK: - Game Status Section
    
    private var gameStatusSection: some View {
        VStack(alignment: .leading, spacing: 12) {
            Text("Game Status")
                .font(.headline)
                .fontWeight(.semibold)
            
            HStack {
                Image(systemName: multipeerService.isConnected ? "wifi" : "wifi.slash")
                    .foregroundColor(multipeerService.isConnected ? .green : .red)
                
                Text(multipeerService.isConnected ? "Hosting Active" : "Connection Issues")
                    .font(.subheadline)
                    .foregroundColor(multipeerService.isConnected ? .green : .red)
                
                Spacer()
            }
            
            if let error = multipeerService.error {
                HStack {
                    Image(systemName: "exclamationmark.triangle.fill")
                        .foregroundColor(.orange)
                    
                    Text(error)
                        .font(.caption)
                        .foregroundColor(.orange)
                    
                    Spacer()
                }
            }
        }
        .padding()
#if os(iOS) || os(iPadOS)
        .background(Color(.systemGray6))
        #else
        .background(.quaternary)
        #endif
        .cornerRadius(12)
    }
    
    // MARK: - Start Game Button
    
    private var startGameButton: some View {
        Button(action: {
            startGame()
        }) {
            HStack {
                if isStartingGame {
                    ProgressView()
                        .scaleEffect(0.8)
                        .progressViewStyle(CircularProgressViewStyle(tint: .white))
                } else {
                    Image(systemName: "play.fill")
                }
                Text(isStartingGame ? "Starting Game..." : "Start Game")
            }
            .font(.headline)
            .foregroundColor(.white)
            .frame(maxWidth: .infinity)
            .frame(height: 50)
            .background(canStartGame ? Color.green : Color.gray)
            .cornerRadius(12)
        }
        .disabled(!canStartGame || isStartingGame)
        .animation(.easeInOut(duration: 0.2), value: canStartGame)
    }
    
    // MARK: - Computed Properties
    
    private var canStartGame: Bool {
        multipeerService.connectedPeers.count >= 2 && 
        multipeerService.isConnected && 
        !gameName.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }
    
    // MARK: - Helper Methods
    
    private func startHosting() {
        Task {
            do {
                try await multipeerService.startHosting(gameName: gameName, username: username)
            } catch {
                alertMessage = "Failed to start hosting: \(error.localizedDescription)"
                showingAlert = true
            }
        }
    }
    
    private func startGame() {
        guard canStartGame && !isStartingGame else { return }
        
        isStartingGame = true
        
        Task {
            do {
                // 1. Setup players in poker game from connected peers
                setupPokerGame()
                
                // 2. Start the actual poker game (deals cards, etc.)
                let gameStarted = pokerGameService.startGame()
                guard gameStarted else {
                    await MainActor.run {
                        alertMessage = "Failed to start poker game - not enough players"
                        showingAlert = true
                        isStartingGame = false
                    }
                    return
                }
                
                // 3. Send game start message to all players
                let gameStartMessage = MultipeerMessage(type: MultipeerMessageType.gameStart, fromPeer: username)
                try await multipeerService.broadcastMessage(gameStartMessage)
                
                // 4. Send initial game state to all players
                try await multipeerService.sendGameState(pokerGameService.gameState)
                
                // Small delay to ensure messages are processed
                try await Task.sleep(nanoseconds: 500_000_000) // 0.5 seconds
                
                await MainActor.run {
                    print("🚀 Navigating to game")
                    navigationManager.navigate(to: .game(username: username, multipeerService: multipeerService, pokerGameService: pokerGameService))
                    isStartingGame = false
                    print("🚀 Navigation to game completed")
                }
            } catch {
                await MainActor.run {
                    alertMessage = "Failed to start game: \(error.localizedDescription)"
                    showingAlert = true
                    isStartingGame = false
                }
            }
        }
    }
    
    @MainActor
    private func setupPokerGame() {
        // Add all connected players to the poker game
        for peer in multipeerService.connectedPeers {
            let success = pokerGameService.addPlayer(name: peer.username, chipCount: startingChips)
            if !success {
                print("⚠️ Failed to add player: \(peer.username)")
            } else {
                print("✅ Added player to poker game: \(peer.username)")
            }
        }
        
        print("🎮 Poker game setup complete with \(pokerGameService.gameState.players.count) players")
    }
    
    private func handleLeaveGame() {
        multipeerService.stopHosting()
        navigationManager.navigateToLandingWithConfirmation()
    }
    
    private func formatConnectionTime(_ date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        if interval < 60 {
            return "just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes)m ago"
        } else {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        }
    }
}


// MARK: - Preview

#Preview {
    HostGameView(username: "TestUser")
}