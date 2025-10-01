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
    @ObservedObject var multipeerService: RealMultipeerService
    let username: String
    let onLeave: () -> Void
    var pokerGameService: PokerGameService?
    
    // MARK: - State
    @State private var receivedMessages: [MultipeerMessage] = []
    @State private var currentGameState: GameState?
    @State private var hostGameStateUpdateTrigger = 0
    @State private var cancellables = Set<AnyCancellable>()
    @EnvironmentObject private var navigationManager: NavigationManager
    
    // MARK: - Computed Properties
    
    private var gameState: GameState? {
        // Use the host's poker game service if available, otherwise use received state
        return pokerGameService?.gameState ?? currentGameState
    }
    
    // MARK: - Body
    var body: some View {
        #if os(macOS)
        macOSContent
            .navigationTitle("Poker Game")
            .navigationBarBackButtonHidden(true)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Leave Game") {
                        navigationManager.navigateToLandingWithConfirmation()
                    }
                }
            }
        #else
        iOSContent
        #endif
    }
    
    // MARK: - Platform-Specific Content
    
    #if os(macOS)
    private var macOSContent: some View {
        VStack(spacing: 20) {
            mainContent
        }
        .padding()
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onAppear(perform: setupMessageListener)
    }
    #endif
    
    #if os(iOS)
    private var iOSContent: some View {
        ScrollView {
            VStack(spacing: 20) {
                mainContent
            }
            .padding()
        }
        .navigationTitle("Poker Game")
        .navigationBarTitleDisplayMode(.large)
        .navigationBarBackButtonHidden(true)
        .gesture(
            // Disable swipe-to-go-back gesture
            DragGesture()
                .onChanged { _ in }
        )
        .toolbar {
            ToolbarItem(placement: .navigationBarLeading) {
                Button(action: {
                    navigationManager.navigateToLandingWithConfirmation()
                }) {
                    Image(systemName: "xmark")
                        .font(.system(size: 16, weight: .medium))
                }
            }
        }
        .onAppear(perform: setupMessageListener)
    }
    #endif
    
    
    // MARK: - Main Content
    
    private var mainContent: some View {
        VStack(spacing: 16) {
            // Game Header (pot, phase, current player)
            gameHeaderSection
            
            // Community Cards
            communityCardsSection
            
            // Players Display
            playersSection
            
            // Player's Hand
            playerHandSection
            
            // Action Buttons
            actionButtonsSection
            
            // Debug info (collapsible)
            if gameState != nil {
                debugSection
            }
        }
        .padding()
        .onChange(of: hostGameStateUpdateTrigger) {
            // This ensures UI refreshes when host game state changes
        }
    }
    
    // MARK: - Game Header Section
    
    private var gameHeaderSection: some View {
        VStack(spacing: 8) {
            if let gameState = gameState {
                HStack {
                    VStack(alignment: .leading) {
                        Text("Pot: $\(gameState.pot)")
                            .font(.title2)
                            .fontWeight(.bold)
                        Text("Phase: \(gameState.phase.rawValue.capitalized)")
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                    }
                    
                    Spacer()
                    
                    VStack(alignment: .trailing) {
                        Text("Current Bet: $\(gameState.currentBet)")
                            .font(.subheadline)
                        Text("Blinds: $\(gameState.smallBlind)/$\(gameState.bigBlind)")
                            .font(.caption)
                            .foregroundColor(.secondary)
                    }
                }
                .padding()
                .background(.gray.opacity(0.1))
                .cornerRadius(12)
                
                // Auto-advance notification
                if let autoMessage = gameState.autoAdvanceMessage {
                    Text(autoMessage)
                        .font(.subheadline)
                        .foregroundColor(.green)
                        .padding(.vertical, 8)
                        .padding(.horizontal, 12)
                        .background(.green.opacity(0.1))
                        .cornerRadius(8)
                        .transition(.scale.combined(with: .opacity))
                }
            } else {
                Text("Waiting for game to start...")
                    .font(.headline)
                    .foregroundColor(.secondary)
                    .padding()
            }
        }
    }
    
    // MARK: - Community Cards Section
    
    private var communityCardsSection: some View {
        VStack(spacing: 8) {
            Text("Community Cards")
                .font(.headline)
            
            HStack(spacing: 8) {
                if let gameState = gameState, !gameState.communityCards.isEmpty {
                    ForEach(gameState.communityCards, id: \.displayString) { card in
                        CardView(card: card)
                    }
                } else {
                    // Placeholder cards
                    ForEach(0..<5, id: \.self) { _ in
                        PlaceholderCardView()
                    }
                }
            }
        }
    }
    
    // MARK: - Players Section
    
    private var playersSection: some View {
        VStack(spacing: 8) {
            Text("Players")
                .font(.headline)
            
            if let gameState = gameState, !gameState.players.isEmpty {
                LazyVGrid(columns: [
                    GridItem(.flexible()),
                    GridItem(.flexible())
                ], spacing: 8) {
                    ForEach(gameState.players) { player in
                        PlayerView(
                            player: player,
                            isCurrentPlayer: gameState.currentPlayerIndex < gameState.players.count && gameState.players[gameState.currentPlayerIndex].id == player.id,
                            isCurrentUser: player.name == username
                        )
                    }
                }
            } else {
                VStack {
                    ForEach(multipeerService.connectedPeers) { peer in
                        HStack {
                            Circle()
                                .fill(Color.green)
                                .frame(width: 8, height: 8)
                            Text(peer.username)
                            Spacer()
                            Text("Connected")
                                .font(.caption)
                                .foregroundColor(.secondary)
                        }
                        .padding(.horizontal)
                    }
                }
            }
        }
    }
    
    // MARK: - Player Hand Section
    
    private var playerHandSection: some View {
        VStack(spacing: 8) {
            Text("Your Hand")
                .font(.headline)
            
            HStack(spacing: 8) {
                if let gameState = gameState,
                   let currentPlayer = gameState.players.first(where: { $0.name == username }),
                   !currentPlayer.holeCards.isEmpty {
                    ForEach(currentPlayer.holeCards, id: \.displayString) { card in
                        CardView(card: card)
                    }
                } else {
                    // Placeholder hole cards
                    ForEach(0..<2, id: \.self) { _ in
                        PlaceholderCardView()
                    }
                }
            }
        }
    }
    
    // MARK: - Action Buttons Section
    
    private var actionButtonsSection: some View {
        VStack(spacing: 12) {
            if let gameState = gameState,
               let currentPlayer = gameState.players.first(where: { $0.name == username }),
               gameState.phase != .waiting && gameState.phase != .gameOver {
                
                if gameState.phase == .showdown {
                    // Show showdown results
                    VStack(spacing: 12) {
                        Text("Hand Complete!")
                            .font(.headline)
                            .fontWeight(.bold)
                        
                        // Show winner information
                        if let winner = gameState.lastHandWinner, let pot = gameState.lastHandPot {
                            VStack(spacing: 8) {
                                Text("🎉 \(winner.name) wins!")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                                
                                Text("Pot: $\(pot)")
                                    .font(.subheadline)
                                    .foregroundColor(.blue)
                                
                                if winner.name == username {
                                    Text("You won this hand!")
                                        .font(.subheadline)
                                        .foregroundColor(.green)
                                        .fontWeight(.semibold)
                                }
                            }
                        } else {
                            let activePlayers = gameState.players.filter { !$0.hasFolded }
                            if activePlayers.count == 1 {
                                Text("🎉 \(activePlayers.first!.name) wins!")
                                    .font(.title2)
                                    .fontWeight(.bold)
                                    .foregroundColor(.green)
                            } else {
                                Text("Determining winner...")
                                    .font(.subheadline)
                                    .foregroundColor(.secondary)
                            }
                        }
                        
                        // Host controls for next hand
                        if multipeerService.isHost {
                            Button("Deal Next Hand") {
                                startNextHand()
                            }
                            .buttonStyle(.borderedProminent)
                            .padding(.top, 8)
                        } else {
                            Text("Waiting for host to start next hand...")
                                .font(.subheadline)
                                .foregroundColor(.secondary)
                                .padding(.top, 8)
                        }
                    }
                    .padding()
                } else {
                    let isPlayerTurn = gameState.currentPlayerIndex < gameState.players.count && 
                                     gameState.players[gameState.currentPlayerIndex].id == currentPlayer.id
                    
                    if isPlayerTurn && !currentPlayer.hasFolded && !currentPlayer.isAllIn {
                        HStack(spacing: 12) {
                            // Fold Button
                            Button("Fold") {
                                performAction(.fold)
                            }
                            .buttonStyle(.bordered)
                            .tint(.red)
                            
                            // Check/Call Button
                            if gameState.currentBet == currentPlayer.currentBet {
                                Button("Check") {
                                    performAction(.check)
                                }
                                .buttonStyle(.bordered)
                                .tint(.green)
                            } else {
                                let callAmount = gameState.currentBet - currentPlayer.currentBet
                                Button("Call $\(callAmount)") {
                                    performAction(.call)
                                }
                                .buttonStyle(.bordered)
                                .tint(.blue)
                            }
                            
                            // Raise Button
                            Button("Raise") {
                                performAction(.raise, raiseAmount: gameState.bigBlind)
                            }
                            .buttonStyle(.borderedProminent)
                        }
                    } else {
                        Text(getPlayerStatusText(currentPlayer, gameState: gameState))
                            .font(.subheadline)
                            .foregroundColor(.secondary)
                            .padding()
                    }
                }
            } else {
                Text("Waiting for game...")
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                    .padding()
            }
        }
    }
    
    // MARK: - Debug Section
    
    private var debugSection: some View {
        GroupBox("Debug Info") {
            VStack(alignment: .leading, spacing: 4) {
                Text("Role: \(multipeerService.isHost ? "Host" : "Player")")
                Text("Connected: \(multipeerService.isConnected ? "Yes" : "No")")
                Text("Peers: \(multipeerService.connectedPeers.count)")
                if let error = multipeerService.error {
                    Text("Error: \(error)")
                        .foregroundColor(.red)
                }
            }
            .font(.caption)
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }
    
    // MARK: - Helper Functions
    
    private func performAction(_ action: PlayerAction, raiseAmount: Int = 0) {
        if let pokerService = pokerGameService, multipeerService.isHost {
            // Host: Process action locally and broadcast state
            guard let currentPlayer = gameState?.players.first(where: { $0.name == username }) else {
                print("❌ Could not find current player")
                return
            }
            
            let success = pokerService.processPlayerAction(action, playerId: currentPlayer.id, raiseAmount: raiseAmount)
            if success {
                print("🎲 Host processed action: \(action.rawValue)")
                
                // Broadcast updated game state
                Task {
                    do {
                        try await multipeerService.sendGameState(pokerService.gameState)
                    } catch {
                        print("❌ Failed to broadcast game state: \(error)")
                    }
                }
            } else {
                print("❌ Failed to process action: \(action.rawValue)")
            }
        } else {
            // Client: Send action to host
            Task {
                do {
                    try await multipeerService.sendPlayerAction(action, fromPeer: username, raiseAmount: raiseAmount)
                    print("🎲 Sent action: \(action.rawValue)")
                } catch {
                    print("❌ Failed to send action: \(error)")
                }
            }
        }
    }
    
    private func getPlayerStatusText(_ player: Player, gameState: GameState) -> String {
        if player.hasFolded {
            return "Folded"
        } else if player.isAllIn {
            return "All In"
        } else if gameState.currentPlayerIndex < gameState.players.count && 
                  gameState.players[gameState.currentPlayerIndex].id != player.id {
            return "Waiting for turn"
        } else {
            return "Your turn"
        }
    }
    
    private func startNextHand() {
        if let pokerService = pokerGameService, multipeerService.isHost {
            pokerService.startNextHand()
            
            // Broadcast the new hand state
            Task {
                do {
                    try await multipeerService.sendGameState(pokerService.gameState)
                } catch {
                    print("❌ Failed to broadcast new hand state: \(error)")
                }
            }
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
                        self.currentGameState = gameState
                    } catch {
                        print("❌ Failed to decode game state: \(error)")
                    }
                }
                
                // Handle player actions (for host only)
                if message.type == MultipeerMessageType.playerAction,
                   let data = message.data,
                   let pokerService = pokerGameService,
                   multipeerService.isHost {
                    do {
                        let actionData = try JSONDecoder().decode(PlayerActionData.self, from: data)
                        print("🎲 Host processing action: \(actionData.action.rawValue) from \(message.fromPeer)")
                        
                        // Find the player by username
                        if let player = gameState?.players.first(where: { $0.name == message.fromPeer }) {
                            let success = pokerService.processPlayerAction(actionData.action, playerId: player.id, raiseAmount: actionData.raiseAmount)
                            
                            if success {
                                print("✅ Successfully processed \(actionData.action.rawValue) from \(message.fromPeer)")
                                
                                // Broadcast updated game state
                                Task {
                                    do {
                                        try await multipeerService.sendGameState(pokerService.gameState)
                                    } catch {
                                        print("❌ Failed to broadcast updated game state: \(error)")
                                    }
                                }
                            } else {
                                print("❌ Failed to process action \(actionData.action.rawValue) from \(message.fromPeer)")
                            }
                        } else {
                            print("❌ Could not find player with username: \(message.fromPeer)")
                        }
                    } catch {
                        print("❌ Failed to decode player action: \(error)")
                    }
                }
            }
            .store(in: &cancellables)
        
        // Listen to poker game service changes for hosts
        if let pokerService = pokerGameService {
            pokerService.$gameState
                .sink { _ in
                    // Force UI update when game state changes on host
                    DispatchQueue.main.async {
                        hostGameStateUpdateTrigger += 1
                    }
                }
                .store(in: &cancellables)
        }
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

private struct CardView: View {
    let card: Card
    
    var body: some View {
        VStack(spacing: 2) {
            Text(card.rank.displayValue)
                .font(.title2)
                .fontWeight(.bold)
            Text(card.suit.rawValue)
                .font(.title)
        }
        .frame(width: 50, height: 70)
        .background(.white)
        .foregroundColor(card.suit == Suit.hearts || card.suit == Suit.diamonds ? .red : .black)
        .cornerRadius(8)
        .shadow(radius: 2)
    }
}

private struct PlaceholderCardView: View {
    var body: some View {
        RoundedRectangle(cornerRadius: 8)
            .fill(.gray.opacity(0.2))
            .frame(width: 50, height: 70)
            .overlay(
                Text("🂠")
                    .font(.title)
                    .foregroundColor(.secondary)
            )
    }
}

private struct PlayerView: View {
    let player: Player
    let isCurrentPlayer: Bool
    let isCurrentUser: Bool
    
    var body: some View {
        VStack(spacing: 4) {
            HStack {
                if isCurrentPlayer {
                    Circle()
                        .fill(.green)
                        .frame(width: 8, height: 8)
                }
                
                Text(player.name)
                    .font(.subheadline)
                    .fontWeight(isCurrentUser ? .bold : .medium)
                
                if isCurrentUser {
                    Text("(You)")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
                
                Spacer()
            }
            
            HStack {
                Text("$\(player.chipCount)")
                    .font(.caption)
                    .foregroundColor(.primary)
                
                Spacer()
                
                if player.currentBet > 0 {
                    Text("Bet: $\(player.currentBet)")
                        .font(.caption)
                        .foregroundColor(.blue)
                }
            }
            
            // Status indicators
            HStack {
                if player.hasFolded {
                    Text("Folded")
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.red.opacity(0.2))
                        .foregroundColor(.red)
                        .cornerRadius(4)
                } else if player.isAllIn {
                    Text("All In")
                        .font(.caption)
                        .padding(.horizontal, 6)
                        .padding(.vertical, 2)
                        .background(.orange.opacity(0.2))
                        .foregroundColor(.orange)
                        .cornerRadius(4)
                }
                
                Spacer()
            }
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 8)
        .background(isCurrentPlayer ? Color.blue.opacity(0.1) : .gray.opacity(0.1))
        .cornerRadius(8)
        .overlay(
            RoundedRectangle(cornerRadius: 8)
                .stroke(isCurrentPlayer ? .blue : .clear, lineWidth: 2)
        )
    }
}

// MARK: - Preview

#Preview {
    GameView(
        multipeerService: RealMultipeerService(),
        username: "TestUser",
        onLeave: {
            print("Left game")
        },
        pokerGameService: PokerGameService()
    )
}
