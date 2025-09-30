//
//  RealMultipeerService.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import Foundation
import MultipeerConnectivity
import Combine
#if os(iOS) || os(iPadOS)
import UIKit
#endif

@MainActor
class RealMultipeerService: NSObject, MultipeerServiceProtocol, ObservableObject {
    
    // MARK: - Published Properties
    
    @Published var isHost: Bool = false
    @Published var isConnected: Bool = false
    @Published var connectedPeers: [ConnectedPeer] = []
    @Published var error: String? = nil
    
    // MARK: - Publishers
    
    private let messageSubject = PassthroughSubject<MultipeerMessage, Never>()
    private let peerConnectedSubject = PassthroughSubject<ConnectedPeer, Never>()
    private let peerDisconnectedSubject = PassthroughSubject<MCPeerID, Never>()
    private let peerDiscoveredSubject = PassthroughSubject<(MCPeerID, [String: String]?), Never>()
    private let peerLostSubject = PassthroughSubject<MCPeerID, Never>()
    
    var messageReceived: AnyPublisher<MultipeerMessage, Never> {
        messageSubject.eraseToAnyPublisher()
    }
    
    var peerConnected: AnyPublisher<ConnectedPeer, Never> {
        peerConnectedSubject.eraseToAnyPublisher()
    }
    
    var peerDisconnected: AnyPublisher<MCPeerID, Never> {
        peerDisconnectedSubject.eraseToAnyPublisher()
    }
    
    var peerDiscovered: AnyPublisher<(MCPeerID, [String: String]?), Never> {
        peerDiscoveredSubject.eraseToAnyPublisher()
    }
    
    var peerLost: AnyPublisher<MCPeerID, Never> {
        peerLostSubject.eraseToAnyPublisher()
    }
    
    // MARK: - MultipeerConnectivity Properties
    
    private var peerID: MCPeerID
    private var session: MCSession
    private var nearbyServiceAdvertiser: MCNearbyServiceAdvertiser?
    private var nearbyServiceBrowser: MCNearbyServiceBrowser?
    
    private let serviceType = "poker-game"
    private var username: String = ""
    private var gameName: String = ""
    
    // MARK: - Discovery Info
    
    private var discoveredPeers: [MCPeerID: [String: String]] = [:]
    
    // MARK: - Initialization
    
    override init() {
        #if os(iOS) || os(iPadOS)
        let deviceName = UIDevice.current.name
        #else
        let deviceName = Host.current().localizedName ?? "Mac"
        #endif
        
        self.peerID = MCPeerID(displayName: deviceName)
        self.session = MCSession(peer: self.peerID, securityIdentity: nil, encryptionPreference: .none)
        
        super.init()
        
        self.session.delegate = self
    }
    
    // MARK: - Host Functions
    
    func startHosting(gameName: String, username: String) async throws {
        print("🔥 Starting to host game: \(gameName) as \(username)")
        
        self.gameName = gameName
        self.username = username
        self.isHost = true
        
        // Stop any existing advertising
        stopAdvertising()
        
        // Create advertiser with discovery info
        let discoveryInfo: [String: String] = [
            "gameName": gameName,
            "hostUsername": username,
            "gameId": UUID().uuidString
        ]
        
        nearbyServiceAdvertiser = MCNearbyServiceAdvertiser(
            peer: peerID,
            discoveryInfo: discoveryInfo,
            serviceType: serviceType
        )
        
        nearbyServiceAdvertiser?.delegate = self
        nearbyServiceAdvertiser?.startAdvertisingPeer()
        
        // Add self as first connected peer
        let hostPeer = ConnectedPeer(
            peerID: peerID,
            username: username,
            connectionTime: Date()
        )
        connectedPeers = [hostPeer]
        isConnected = true
        error = nil
        
        print("✅ Successfully started hosting")
    }
    
    func stopHosting() {
        print("🛑 Stopping hosting")
        stopAdvertising()
        // Don't disconnect - just stop advertising new connections
        // The session should remain active for the game
    }
    
    func kickPeer(_ peerID: MCPeerID) async {
        print("👢 Kicking peer: \(peerID.displayName)")
        
        // Send kick message first
        let kickMessage = MultipeerMessage(type: .kickPlayer, fromPeer: username)
        do {
            try await sendMessage(kickMessage, to: [peerID])
        } catch {
            print("❌ Failed to send kick message: \(error)")
        }
        
        // Remove from session
        session.disconnect()
        
        // Remove from connected peers
        connectedPeers.removeAll { $0.peerID == peerID }
        
        // Notify listeners
        peerDisconnectedSubject.send(peerID)
    }
    
    // MARK: - Client Functions
    
    func startBrowsing() async throws {
        print("🔍 Starting to browse for games")
        
        isHost = false
        stopBrowsing()
        
        nearbyServiceBrowser = MCNearbyServiceBrowser(peer: peerID, serviceType: serviceType)
        nearbyServiceBrowser?.delegate = self
        nearbyServiceBrowser?.startBrowsingForPeers()
        
        error = nil
        print("✅ Successfully started browsing")
    }
    
    func stopBrowsing() {
        print("🛑 Stopping browsing")
        nearbyServiceBrowser?.stopBrowsingForPeers()
        nearbyServiceBrowser?.delegate = nil
        nearbyServiceBrowser = nil
    }
    
    func joinHost(_ peerID: MCPeerID, username: String) async throws {
        print("🤝 Attempting to join host: \(peerID.displayName)")
        
        // Store the username for later use
        self.username = username
        
        guard let browser = nearbyServiceBrowser else {
            throw MultipeerError.sessionError("Browser not available")
        }
        
        // Send invitation to host with username as context
        browser.invitePeer(peerID, to: session, withContext: username.data(using: .utf8), timeout: 30)
        
        print("📨 Sent invitation to host")
    }
    
    // MARK: - Communication
    
    func sendMessage(_ message: MultipeerMessage, to peers: [MCPeerID]?) async throws {
        guard !session.connectedPeers.isEmpty else {
            throw MultipeerError.notConnected
        }
        
        let targetPeers = peers ?? session.connectedPeers
        guard !targetPeers.isEmpty else {
            throw MultipeerError.notConnected
        }
        
        do {
            let data = try JSONEncoder().encode(message)
            try session.send(data, toPeers: targetPeers, with: .reliable)
            
            print("📤 Sent \(message.type.rawValue) to \(targetPeers.count) peer(s)")
        } catch {
            print("❌ Failed to send message: \(error)")
            throw MultipeerError.sendFailed
        }
    }
    
    func broadcastMessage(_ message: MultipeerMessage) async throws {
        try await sendMessage(message, to: nil)
    }
    
    // MARK: - Cleanup
    
    func disconnect() {
        print("🔌 Disconnecting from session")
        
        stopAdvertising()
        stopBrowsing()
        session.disconnect()
        
        // Keep host peer if we're hosting, otherwise clear all
        if isHost {
            connectedPeers = connectedPeers.filter { $0.peerID == peerID }
        } else {
            connectedPeers.removeAll()
            isConnected = false
        }
        
        discoveredPeers.removeAll()
        error = nil
    }
    
    // MARK: - Private Helpers
    
    func stopAdvertising() {
        nearbyServiceAdvertiser?.stopAdvertisingPeer()
        nearbyServiceAdvertiser?.delegate = nil
        nearbyServiceAdvertiser = nil
    }
    
    private func addConnectedPeer(_ peerID: MCPeerID, username: String) {
        let peer = ConnectedPeer(
            peerID: peerID,
            username: username,
            connectionTime: Date()
        )
        
        if !connectedPeers.contains(where: { $0.peerID == peerID }) {
            connectedPeers.append(peer)
            peerConnectedSubject.send(peer)
            print("➕ Added connected peer: \(username)")
        }
        
        isConnected = !connectedPeers.isEmpty
    }
    
    private func removeConnectedPeer(_ peerID: MCPeerID) {
        connectedPeers.removeAll { $0.peerID == peerID }
        peerDisconnectedSubject.send(peerID)
        
        isConnected = !connectedPeers.isEmpty || isHost
        print("➖ Removed connected peer: \(peerID.displayName)")
    }
    
    private func handleReceivedMessage(_ data: Data, from peerID: MCPeerID) {
        do {
            let message = try JSONDecoder().decode(MultipeerMessage.self, from: data)
            print("📥 Received \(message.type.rawValue) from \(peerID.displayName)")
            
            messageSubject.send(message)
            
            // Handle special message types
            switch message.type {
            case .playerJoin:
                if let usernameData = message.data,
                   let username = String(data: usernameData, encoding: .utf8) {
                    // Update the peer's username if they already exist, or add them
                    if let existingIndex = connectedPeers.firstIndex(where: { $0.peerID == peerID }) {
                        connectedPeers[existingIndex] = ConnectedPeer(
                            peerID: peerID,
                            username: username,
                            connectionTime: connectedPeers[existingIndex].connectionTime
                        )
                        print("🔄 Updated peer username: \(username)")
                    } else {
                        addConnectedPeer(peerID, username: username)
                    }
                }
                
            case .playerLeave:
                removeConnectedPeer(peerID)
                
            case .kickPlayer:
                if !isHost {
                    // Client was kicked
                    error = "You were removed from the game"
                    disconnect()
                }
                
            default:
                break
            }
            
        } catch {
            print("❌ Failed to decode message from \(peerID.displayName): \(error)")
            self.error = "Failed to decode message"
        }
    }
}

// MARK: - MCSessionDelegate

extension RealMultipeerService: MCSessionDelegate {
    
    func session(_ session: MCSession, peer peerID: MCPeerID, didChange state: MCSessionState) {
        DispatchQueue.main.async {
            print("🔄 Peer \(peerID.displayName) state changed to: \(state.description)")
            
            switch state {
            case .connected:
                if self.isHost {
                    // Host: Add the connecting peer with a default username
                    // The real username will come via a playerJoin message
                    self.addConnectedPeer(peerID, username: peerID.displayName)
                } else {
                    // Client: Add the host and send our join message
                    self.addConnectedPeer(peerID, username: "Host")
                    
                    // Send player join message to host
                    Task {
                        do {
                            try await self.sendPlayerJoin(username: self.username, fromPeer: self.username)
                        } catch {
                            print("❌ Failed to send player join message: \(error)")
                        }
                    }
                }
                self.error = nil
                
            case .connecting:
                self.error = nil
                
            case .notConnected:
                self.removeConnectedPeer(peerID)
                if !self.isHost && self.connectedPeers.isEmpty {
                    self.error = "Disconnected from game"
                }
                
            @unknown default:
                print("⚠️ Unknown session state: \(state)")
            }
        }
    }
    
    func session(_ session: MCSession, didReceive data: Data, fromPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            self.handleReceivedMessage(data, from: peerID)
        }
    }
    
    func session(_ session: MCSession, didReceive stream: InputStream, withName streamName: String, fromPeer peerID: MCPeerID) {
        // Not used for poker game
    }
    
    func session(_ session: MCSession, didStartReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, with progress: Progress) {
        // Not used for poker game
    }
    
    func session(_ session: MCSession, didFinishReceivingResourceWithName resourceName: String, fromPeer peerID: MCPeerID, at localURL: URL?, withError error: Error?) {
        // Not used for poker game
    }
}

// MARK: - MCNearbyServiceAdvertiserDelegate

extension RealMultipeerService: MCNearbyServiceAdvertiserDelegate {
    
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didReceiveInvitationFromPeer peerID: MCPeerID, withContext context: Data?, invitationHandler: @escaping (Bool, MCSession?) -> Void) {
        DispatchQueue.main.async {
            print("📨 Received invitation from: \(peerID.displayName)")
            
            // Extract username from context
            var peerUsername = peerID.displayName
            if let context = context,
               let username = String(data: context, encoding: .utf8) {
                peerUsername = username
            }
            
            // Auto-accept invitations as host
            invitationHandler(true, self.session)
            print("✅ Auto-accepted invitation from \(peerUsername)")
        }
    }
    
    func advertiser(_ advertiser: MCNearbyServiceAdvertiser, didNotStartAdvertisingPeer error: Error) {
        DispatchQueue.main.async {
            print("❌ Failed to start advertising: \(error.localizedDescription)")
            self.error = "Failed to start hosting: \(error.localizedDescription)"
        }
    }
}

// MARK: - MCNearbyServiceBrowserDelegate

extension RealMultipeerService: MCNearbyServiceBrowserDelegate {
    
    func browser(_ browser: MCNearbyServiceBrowser, foundPeer peerID: MCPeerID, withDiscoveryInfo info: [String : String]?) {
        DispatchQueue.main.async {
            print("🔍 Found peer: \(peerID.displayName)")
            if let info = info {
                print("📋 Discovery info: \(info)")
                self.discoveredPeers[peerID] = info
            }
            self.peerDiscoveredSubject.send((peerID, info))
        }
    }
    
    func browser(_ browser: MCNearbyServiceBrowser, lostPeer peerID: MCPeerID) {
        DispatchQueue.main.async {
            print("📡 Lost peer: \(peerID.displayName)")
            self.discoveredPeers.removeValue(forKey: peerID)
            self.peerLostSubject.send(peerID)
        }
    }
    
    func browser(_ browser: MCNearbyServiceBrowser, didNotStartBrowsingForPeers error: Error) {
        DispatchQueue.main.async {
            print("❌ Failed to start browsing: \(error.localizedDescription)")
            self.error = "Failed to start browsing: \(error.localizedDescription)"
        }
    }
}

// MARK: - MCSessionState Extension

extension MCSessionState {
    var description: String {
        switch self {
        case .notConnected:
            return "not connected"
        case .connecting:
            return "connecting"
        case .connected:
            return "connected"
        @unknown default:
            return "unknown"
        }
    }
}