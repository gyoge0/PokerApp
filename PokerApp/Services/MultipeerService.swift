//
//  MultipeerService.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import Foundation
import MultipeerConnectivity
import Combine

// MARK: - Message Types

enum MultipeerMessageType: String, Codable {
    case playerJoin = "player_join"
    case playerLeave = "player_leave" 
    case playerAction = "player_action"
    case gameStateUpdate = "game_state_update"
    case gameStart = "game_start"
    case gameEnd = "game_end"
    case kickPlayer = "kick_player"
}

struct MultipeerMessage: Codable {
    let type: MultipeerMessageType
    let fromPeer: String // MCPeerID displayName
    let data: Data?
    let timestamp: Date
    
    init(type: MultipeerMessageType, fromPeer: String, data: Data? = nil) {
        self.type = type
        self.fromPeer = fromPeer
        self.data = data
        self.timestamp = Date()
    }
}

struct ConnectedPeer: Identifiable, Equatable {
    let id = UUID()
    let peerID: MCPeerID
    let username: String
    let connectionTime: Date
    
    static func == (lhs: ConnectedPeer, rhs: ConnectedPeer) -> Bool {
        lhs.peerID == rhs.peerID
    }
}

// MARK: - Service Protocol

@MainActor
protocol MultipeerServiceProtocol: ObservableObject {
    // Published state
    var isHost: Bool { get }
    var isConnected: Bool { get }
    var connectedPeers: [ConnectedPeer] { get }
    var error: String? { get }
    
    // Publishers for reactive updates
    var messageReceived: AnyPublisher<MultipeerMessage, Never> { get }
    var peerConnected: AnyPublisher<ConnectedPeer, Never> { get }
    var peerDisconnected: AnyPublisher<MCPeerID, Never> { get }
    
    // Host functions
    func startHosting(gameName: String, username: String) async throws
    func stopHosting()
    func stopAdvertising()
    func kickPeer(_ peerID: MCPeerID) async
    
    // Client functions  
    func startBrowsing() async throws
    func stopBrowsing()
    func joinHost(_ peerID: MCPeerID, username: String) async throws
    
    // Communication
    func sendMessage(_ message: MultipeerMessage, to peers: [MCPeerID]?) async throws
    func broadcastMessage(_ message: MultipeerMessage) async throws
    
    // Cleanup
    func disconnect()
}

// MARK: - Default Implementations

extension MultipeerServiceProtocol {
    // Convenience methods for common message types
    func sendGameState(_ gameState: GameState, to peers: [MCPeerID]? = nil) async throws {
        let data = try JSONEncoder().encode(gameState)
        let message = MultipeerMessage(type: .gameStateUpdate, fromPeer: "host", data: data)
        try await sendMessage(message, to: peers)
    }
    
    func sendPlayerAction(_ action: PlayerAction, fromPeer: String, raiseAmount: Int = 0) async throws {
        let actionData = PlayerActionData(action: action, raiseAmount: raiseAmount)
        let data = try JSONEncoder().encode(actionData)
        let message = MultipeerMessage(type: .playerAction, fromPeer: fromPeer, data: data)
        try await broadcastMessage(message)
    }
    
    func sendPlayerJoin(username: String, fromPeer: String) async throws {
        let playerData = username.data(using: .utf8)
        let message = MultipeerMessage(type: .playerJoin, fromPeer: fromPeer, data: playerData)
        try await broadcastMessage(message)
    }
}

// MARK: - Supporting Data Structures

struct PlayerActionData: Codable {
    let action: PlayerAction
    let raiseAmount: Int
}

enum MultipeerError: Error, LocalizedError {
    case notConnected
    case peerNotFound
    case encodingFailed
    case sendFailed
    case sessionError(String)
    
    var errorDescription: String? {
        switch self {
        case .notConnected:
            return "Not connected to any peers"
        case .peerNotFound:
            return "Peer not found"
        case .encodingFailed:
            return "Failed to encode message"
        case .sendFailed:
            return "Failed to send message"
        case .sessionError(let message):
            return "Session error: \(message)"
        }
    }
}