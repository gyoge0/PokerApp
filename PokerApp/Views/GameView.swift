//
//  GameView.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import SwiftUI
import MultipeerConnectivity
import Combine

struct GameView: View {
    // MARK: - Properties
    @ObservedObject var multipeerService: DummyMultipeerService
    let username: String
    let onLeave: () -> Void
    
    // MARK: - State
    @State private var receivedMessages: [MultipeerMessage] = []
    @State private var currentGameState: GameState?
    @State private var cancellables = Set<AnyCancellable>()
    @State private var showingLeaveAlert = false
    
    // MARK: - Body
    var body: some View {
        #if os(macOS)
        macOSContent
        #else
        iOSContent
        #endif
    }
    
    // MARK: - Platform-Specific Content
    
    #if os(macOS)
    private var macOSContent: some View {
        VStack(spacing: 20) {
            headerSection
            mainContent
        }
        .padding()
        .frame(minWidth: 800, minHeight: 600)
        .onAppear(perform: setupMessageListener)
        .alert("Leave Game", isPresented: $showingLeaveAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Leave", role: .destructive) {
                onLeave()
            }
        } message: {
            Text("Are you sure you want to leave the game?")
        }
    }
    #endif
    
    #if os(iOS)
    private var iOSContent: some View {
        NavigationView {
            ScrollView {
                VStack(spacing: 20) {
                    mainContent
                }
                .padding()
            }
            .navigationTitle("Poker Game")
            .navigationBarTitleDisplayMode(.large)
            .toolbar {
                ToolbarItem(placement: .navigationBarTrailing) {
                    Button("Leave") {
                        showingLeaveAlert = true
                    }
                    .foregroundColor(.red)
                }
            }
        }
        .onAppear(perform: setupMessageListener)
        .alert("Leave Game", isPresented: $showingLeaveAlert) {
            Button("Cancel", role: .cancel) { }
            Button("Leave", role: .destructive) {
                onLeave()
            }
        } message: {
            Text("Are you sure you want to leave the game?")
        }
    }
    #endif
    
    // MARK: - Header Section (macOS)
    
    #if os(macOS)
    private var headerSection: some View {
        HStack {
            Text("Poker Game")
                .font(.largeTitle)
                .fontWeight(.bold)
            
            Spacer()
            
            Button("Leave Game") {
                showingLeaveAlert = true
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.large)
            .tint(.red)
        }
    }
    #endif
    
    // MARK: - Main Content
    
    private var mainContent: some View {
        VStack(spacing: 20) {
            // Connection Status
            connectionStatusSection
            
            // Game State Section
            gameStateSection
            
            // Connected Peers Section
            connectedPeersSection
            
            // Messages Debug Section
            messagesDebugSection
            
            // Placeholder Game Elements
            placeholderGameElements
        }
    }
    
    // MARK: - Connection Status Section
    
    private var connectionStatusSection: some View {
        GroupBox("Connection Status") {
            VStack(alignment: .leading, spacing: 8) {
                StatusRow(label: "Role", value: multipeerService.isHost ? "Host" : "Player")
                StatusRow(label: "Username", value: username)
                StatusRow(label: "Connected", value: multipeerService.isConnected ? "Yes" : "No")
                
                if let error = multipeerService.error {
                    StatusRow(label: "Error", value: error, isError: true)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    // MARK: - Game State Section
    
    private var gameStateSection: some View {
        GroupBox("Game State") {
            if let gameState = currentGameState {
                VStack(alignment: .leading, spacing: 8) {
                    StatusRow(label: "Phase", value: gameState.phase.rawValue.capitalized)
                    StatusRow(label: "Players", value: "\(gameState.players.count)")
                    StatusRow(label: "Pot", value: "$\(gameState.pot)")
                    StatusRow(label: "Current Bet", value: "$\(gameState.currentBet)")
                    StatusRow(label: "Small Blind", value: "$\(gameState.smallBlind)")
                    StatusRow(label: "Big Blind", value: "$\(gameState.bigBlind)")
                    
                    if !gameState.communityCards.isEmpty {
                        StatusRow(label: "Community Cards", value: gameState.communityCards.map { $0.displayString }.joined(separator: " "))
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                Text("No game state available")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    
    // MARK: - Connected Peers Section
    
    private var connectedPeersSection: some View {
        GroupBox("Connected Peers (\(multipeerService.connectedPeers.count))") {
            if multipeerService.connectedPeers.isEmpty {
                Text("No peers connected")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                VStack(alignment: .leading, spacing: 8) {
                    ForEach(multipeerService.connectedPeers) { peer in
                        HStack {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 8, height: 8)
                            
                            Text(peer.username)
                                .fontWeight(.medium)
                            
                            Spacer()
                            
                            Text(timeAgoString(from: peer.connectionTime))
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                    }
                }
                .frame(maxWidth: .infinity, alignment: .leading)
            }
        }
    }
    
    // MARK: - Messages Debug Section
    
    private var messagesDebugSection: some View {
        GroupBox("Recent Messages (\(receivedMessages.count))") {
            if receivedMessages.isEmpty {
                Text("No messages received")
                    .foregroundColor(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
            } else {
                ScrollView {
                    VStack(alignment: .leading, spacing: 8) {
                        ForEach(Array(receivedMessages.suffix(10).enumerated()), id: \.offset) { _, message in
                            MessageRow(message: message)
                        }
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                }
                .frame(maxHeight: 200)
            }
        }
    }
    
    // MARK: - Placeholder Game Elements
    
    private var placeholderGameElements: some View {
        GroupBox("Game Interface (Placeholder)") {
            VStack(spacing: 16) {
                // Placeholder for poker table
                RoundedRectangle(cornerRadius: 12)
                    .fill(Color.green.opacity(0.3))
                    .frame(height: 200)
                    .overlay(
                        Text("🃏 Poker Table\n(Coming Soon)")
                            .multilineTextAlignment(.center)
                            .font(.title2)
                            .foregroundColor(.secondary)
                    )
                
                // Placeholder for player actions
                HStack(spacing: 12) {
                    ForEach(["Fold", "Check", "Call", "Raise"], id: \.self) { action in
                        Button(action) {
                            // Placeholder action
                            print("🎲 Player action: \(action)")
                        }
                        .buttonStyle(.bordered)
                        .disabled(true)
                    }
                }
                
                // Placeholder for player hand
                HStack {
                    Text("Your Hand:")
                        .font(.headline)
                    
                    Spacer()
                    
                    HStack(spacing: 4) {
                        ForEach(0..<2, id: \.self) { _ in
                            RoundedRectangle(cornerRadius: 8)
                                .fill(Color.blue.opacity(0.3))
                                .frame(width: 40, height: 56)
                                .overlay(
                                    Text("🂠")
                                        .font(.title2)
                                )
                        }
                    }
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    // MARK: - Setup
    
    private func setupMessageListener() {
        multipeerService.messageReceived
            .sink { message in
                receivedMessages.append(message)
                
                // Keep only last 50 messages to prevent memory issues
                if receivedMessages.count > 50 {
                    receivedMessages = Array(receivedMessages.suffix(50))
                }
                
                // Parse game state updates
                if message.type == MultipeerMessageType.gameStateUpdate,
                   let data = message.data {
                    do {
                        let gameState = try JSONDecoder().decode(GameState.self, from: data)
                        currentGameState = gameState
                    } catch {
                        print("❌ Failed to decode game state: \(error)")
                    }
                }
            }
            .store(in: &cancellables)
    }
    
    // MARK: - Helper Functions
    
    private func timeAgoString(from date: Date) -> String {
        let interval = Date().timeIntervalSince(date)
        
        if interval < 60 {
            return "Just now"
        } else if interval < 3600 {
            let minutes = Int(interval / 60)
            return "\(minutes)m ago"
        } else {
            let hours = Int(interval / 3600)
            return "\(hours)h ago"
        }
    }
}

// MARK: - Supporting Views

private struct StatusRow: View {
    let label: String
    let value: String
    let isError: Bool
    
    init(label: String, value: String, isError: Bool = false) {
        self.label = label
        self.value = value
        self.isError = isError
    }
    
    var body: some View {
        HStack {
            Text("\(label):")
                .fontWeight(.medium)
                .frame(width: 100, alignment: .leading)
            
            Text(value)
                .foregroundColor(isError ? .red : .primary)
            
            Spacer()
        }
    }
}

private struct MessageRow: View {
    let message: MultipeerMessage
    
    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            HStack {
                Text(message.type.rawValue.replacingOccurrences(of: "_", with: " ").capitalized)
                    .font(.caption)
                    .fontWeight(.semibold)
                    .foregroundColor(.blue)
                
                Spacer()
                
                Text(timeString(from: message.timestamp))
                    .font(.caption2)
                    .foregroundColor(.secondary)
            }
            
            HStack {
                Text("From: \(message.fromPeer)")
                    .font(.caption)
                    .foregroundColor(.secondary)
                
                if let data = message.data {
                    Text("(\(data.count) bytes)")
                        .font(.caption2)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
        }
        .padding(.vertical, 4)
        .padding(.horizontal, 8)
        .background(Color.gray.opacity(0.1))
        .cornerRadius(8)
    }
    
    private func timeString(from date: Date) -> String {
        let formatter = DateFormatter()
        formatter.timeStyle = .medium
        formatter.dateStyle = .none
        return formatter.string(from: date)
    }
}

// MARK: - Preview

#Preview {
    GameView(
        multipeerService: DummyMultipeerService(),
        username: "TestUser"
    ) {
        print("Left game")
    }
}
