//
//  DummyMultipeerService.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import Foundation
import MultipeerConnectivity
import Combine

@MainActor
class DummyMultipeerService: MultipeerServiceProtocol {
    @Published var isHost: Bool = false
    @Published var isConnected: Bool = false
    @Published var connectedPeers: [ConnectedPeer] = []
    @Published var error: String?
    
    private let messageReceivedSubject = PassthroughSubject<MultipeerMessage, Never>()
    var messageReceived: AnyPublisher<MultipeerMessage, Never> {
        messageReceivedSubject.eraseToAnyPublisher()
    }
    
    private let peerConnectedSubject = PassthroughSubject<ConnectedPeer, Never>()
    var peerConnected: AnyPublisher<ConnectedPeer, Never> {
        peerConnectedSubject.eraseToAnyPublisher()
    }
    
    private let peerDisconnectedSubject = PassthroughSubject<MCPeerID, Never>()
    var peerDisconnected: AnyPublisher<MCPeerID, Never> {
        peerDisconnectedSubject.eraseToAnyPublisher()
    }
    
    private var currentGameName: String?
    private var currentUsername: String?
    
    // MARK: - Host Functions
    
    func startHosting(gameName: String, username: String) async throws {
        print("🎰 [DUMMY] Started hosting game: '\(gameName)' as '\(username)'")
        currentGameName = gameName
        currentUsername = username
        isHost = true
        isConnected = true
        
        // Simulate adding the host as first player
        await addDummyPlayer(username: username, isHost: true)
        
        // Simulate a peer joining after 2 seconds
        Task {
            try await Task.sleep(nanoseconds: 2_000_000_000)
            await addDummyPlayer(username: "Alice", isHost: false)
        }
        
        // Send initial game state
        await simulateGameStateReceived()
    }
    
    func stopHosting() {
        print("🛑 [DUMMY] Stopped hosting")
        isHost = false
        isConnected = false
        connectedPeers.removeAll()
        currentGameName = nil
    }
    
    func stopAdvertising() {
        print("📡 [DUMMY] Stopped advertising")
        // In dummy implementation, just log - no actual advertising to stop
    }
    
    func kickPeer(_ peerID: MCPeerID) async {
        print("👢 [DUMMY] Kicked peer: \(peerID.displayName)")
        connectedPeers.removeAll { $0.peerID == peerID }
        peerDisconnectedSubject.send(peerID)
    }
    
    // MARK: - Client Functions
    
    func startBrowsing() async throws {
        print("🔍 [DUMMY] Started browsing for games")
        isConnected = false
        
        // Simulate finding a host after 1 second
        Task {
            try await Task.sleep(nanoseconds: 1_000_000_000)
            await simulateFoundHost()
        }
    }
    
    func stopBrowsing() {
        print("🛑 [DUMMY] Stopped browsing")
    }
    
    func joinHost(_ peerID: MCPeerID, username: String) async throws {
        print("🔗 [DUMMY] Joining host: \(peerID.displayName)")
        isConnected = true
        
        // Simulate successful join
        let hostPeer = ConnectedPeer(
            peerID: peerID,
            username: peerID.displayName,
            connectionTime: Date()
        )
        connectedPeers.append(hostPeer)
        peerConnectedSubject.send(hostPeer)
        
        // Simulate receiving game state
        Task {
            try await Task.sleep(nanoseconds: 500_000_000)
            await simulateGameStateReceived()
        }
    }
    
    // MARK: - Communication
    
    func sendMessage(_ message: MultipeerMessage, to peers: [MCPeerID]?) async throws {
        let targetCount = peers?.count ?? connectedPeers.count
        print("📤 [DUMMY] Sending \(message.type.rawValue) to \(targetCount) peer(s)")
        
        // Simulate message processing delay
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms
    }
    
    func broadcastMessage(_ message: MultipeerMessage) async throws {
        print("📡 [DUMMY] Broadcasting \(message.type.rawValue) to \(connectedPeers.count) peer(s)")
        
        // Simulate broadcast delay
        try await Task.sleep(nanoseconds: 100_000_000) // 100ms
        
        // Echo the message back (simulate receiving it)
        messageReceivedSubject.send(message)
        
        // If it's a game start message, update the game state
        if message.type == MultipeerMessageType.gameStart {
            await simulateGameStart()
        }
    }
    
    func simulateGameStart() async {
        print("🎮 [DUMMY] Game starting!")
        
        // Simulate updated game state when game starts
        let gameStartPlayers = [
            Player(id: UUID(), name: currentUsername ?? "Host", chipCount: 1000, seatPosition: 0),
            Player(id: UUID(), name: "Alice", chipCount: 1000, seatPosition: 1)
        ]
        
        var gameState = GameState(
            players: gameStartPlayers,
            smallBlind: 10,
            bigBlind: 20
        )
        
        // Update game state to reflect game start
        gameState.phase = GamePhase.preflop
        gameState.currentBet = 20 // Big blind
        gameState.currentPlayerIndex = 1
        
        do {
            let data = try JSONEncoder().encode(gameState)
            let message = MultipeerMessage(type: MultipeerMessageType.gameStateUpdate, fromPeer: "Host", data: data)
            messageReceivedSubject.send(message)
        } catch {
            print("❌ [DUMMY] Failed to encode game start state: \(error)")
        }
    }
    
    func disconnect() {
        print("🔌 [DUMMY] Disconnected")
        isHost = false
        isConnected = false
        connectedPeers.removeAll()
        currentGameName = nil
        currentUsername = nil
    }
    
    // MARK: - Simulation Helpers
    
    private func addDummyPlayer(username: String, isHost: Bool) async {
        let peerID = MCPeerID(displayName: username)
        let peer = ConnectedPeer(
            peerID: peerID,
            username: username,
            connectionTime: Date()
        )
        
        connectedPeers.append(peer)
        peerConnectedSubject.send(peer)
        
        print("➕ [DUMMY] Player joined: \(username) \(isHost ? "(Host)" : "")")
    }
    
    private func simulateFoundHost() async {
        print("🎯 [DUMMY] Found host: 'Poker Night' by Host")
        // In real implementation, this would trigger UI updates via browsing delegate
    }
    
    private func simulateGameStateReceived() async {
        print("🔄 [DUMMY] Received game state update")
        
        // Create a dummy game state
        let dummyPlayers = [
            Player(id: UUID(), name: "Host", chipCount: 1000, seatPosition: 0),
            Player(id: UUID(), name: "You", chipCount: 1000, seatPosition: 1)
        ]
        
        let dummyGameState = GameState(
            players: dummyPlayers,
            smallBlind: 10,
            bigBlind: 20
        )
        
        do {
            let data = try JSONEncoder().encode(dummyGameState)
            let message = MultipeerMessage(type: MultipeerMessageType.gameStateUpdate, fromPeer: "Host", data: data)
            messageReceivedSubject.send(message)
        } catch {
            print("❌ [DUMMY] Failed to encode dummy game state: \(error)")
        }
    }
}
