//
//  JoinGameView.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import SwiftUI
import MultipeerConnectivity
import Combine

struct DiscoveredHost: Identifiable {
    let id = UUID()
    let peerID: MCPeerID
    let gameName: String
    let hostUsername: String
    let discoveryTime: Date
    
    init(peerID: MCPeerID, gameName: String, hostUsername: String) {
        self.peerID = peerID
        self.gameName = gameName
        self.hostUsername = hostUsername
        self.discoveryTime = Date()
    }
}

enum ConnectionState: Equatable {
    case idle
    case browsing
    case connecting(to: DiscoveredHost)
    case connected
    case failed(Error)
    
    static func == (lhs: ConnectionState, rhs: ConnectionState) -> Bool {
        switch (lhs, rhs) {
        case (.idle, .idle), (.browsing, .browsing), (.connected, .connected):
            return true
        case (.connecting(let host1), .connecting(let host2)):
            return host1.id == host2.id
        case (.failed(_), .failed(_)):
            return true // Treat all failed states as equal for UI purposes
        default:
            return false
        }
    }
}

struct JoinGameView: View {
    let username: String
    
    @StateObject private var multipeerService = RealMultipeerService()
    @State private var discoveredHosts: [DiscoveredHost] = []
    @State private var connectionState: ConnectionState = .idle
    @State private var selectedHost: DiscoveredHost?
    @State private var errorMessage: String?
    @State private var showingAlert = false
    @State private var cancellables = Set<AnyCancellable>()
    @EnvironmentObject private var navigationManager: NavigationManager
    
    var body: some View {
        VStack(spacing: 0) {
            // Status Section
            statusSection
            
            // Content Section
            Group {
                switch connectionState {
                case .idle:
                    emptyStateView
                case .browsing:
                    if discoveredHosts.isEmpty {
                        scanningView
                    } else {
                        hostsList
                    }
                case .connecting(let host):
                    connectingView(host: host)
                case .connected:
                    connectedView
                case .failed:
                    errorView
                }
            }
            .frame(maxWidth: .infinity, maxHeight: .infinity)
        }
        .navigationTitle("Join Game")
        #if os(iOS)
        .navigationBarTitleDisplayMode(.large)
        #elseif os(macOS)
        .navigationSubtitle("Looking for nearby games...")
        #endif
        .toolbar {
            ToolbarItemGroup(placement: toolbarPlacement) {
                if connectionState == .browsing {
                    Button("Stop Scanning") {
                        stopBrowsing()
                    }
                    .foregroundColor(.red)
                } else if connectionState == .idle || (connectionState.isError && discoveredHosts.isEmpty) {
                    Button("Scan for Games") {
                        startBrowsing()
                    }
                    .foregroundColor(.blue)
                }
                
                if connectionState == .browsing && !discoveredHosts.isEmpty {
                    Button("Refresh") {
                        refreshScan()
                    }
                }
            }
        }
        .alert("Connection Error", isPresented: $showingAlert) {
            Button("OK", role: .cancel) {
                connectionState = .idle
            }
        } message: {
            if let errorMessage = errorMessage {
                Text(errorMessage)
            }
        }
        .onAppear {
            startBrowsing()
        }
        .onDisappear {
            stopBrowsing()
        }
    }
    
    // MARK: - View Components
    
    private var statusSection: some View {
        VStack(spacing: 8) {
            HStack {
                Circle()
                    .fill(statusColor)
                    .frame(width: 12, height: 12)
                    .scaleEffect(connectionState == .browsing ? 1.5 : 1.0)
                    .animation(.easeInOut(duration: 1.0).repeatForever(autoreverses: true), value: connectionState == .browsing)
                
                Text(statusText)
                    .font(.subheadline)
                    .foregroundColor(.secondary)
                
                Spacer()
                
                if connectionState == .browsing {
                    #if os(iOS) || os(iPadOS)
                    ProgressView()
                        .scaleEffect(0.8)
                    #elseif os(macOS)
                    ProgressView()
                        .progressViewStyle(CircularProgressViewStyle())
                        .scaleEffect(0.8)
                    #endif
                }
            }
            
            if !discoveredHosts.isEmpty {
                Text("\(discoveredHosts.count) game\(discoveredHosts.count == 1 ? "" : "s") found")
                    .font(.caption)
                    .foregroundColor(.secondary)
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
    
    private var emptyStateView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "wifi.circle")
                .font(.system(size: 64))
                .foregroundColor(.secondary)
            
            VStack(spacing: 8) {
                Text("Ready to Join")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Tap 'Scan for Games' to discover nearby poker games")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Spacer()
        }
        .padding()
    }
    
    private var scanningView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            #if os(iOS) || os(iPadOS)
            ProgressView()
                .scaleEffect(1.5)
            #elseif os(macOS)
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle())
                .scaleEffect(1.5)
            #endif
            
            VStack(spacing: 8) {
                Text("Scanning for Games")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Looking for nearby poker games...")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
    }
    
    private var hostsList: some View {
        VStack(spacing: 0) {
            #if os(iOS) || os(iPadOS)
            List {
                ForEach(discoveredHosts) { host in
                    HostRowView(host: host) {
                        joinHost(host)
                    }
                }
            }
            .refreshable {
                await refreshList()
            }
            #else
            List {
                ForEach(discoveredHosts) { host in
                    HostRowView(host: host) {
                        joinHost(host)
                    }
                    .buttonStyle(.plain)
                }
            }
            #endif
        }
    }
    
    private func connectingView(host: DiscoveredHost) -> some View {
        VStack(spacing: 24) {
            Spacer()
            
            #if os(iOS) || os(iPadOS)
            ProgressView()
                .scaleEffect(1.5)
            #elseif os(macOS)
            ProgressView()
                .progressViewStyle(CircularProgressViewStyle())
                .scaleEffect(1.5)
            #endif
            
            VStack(spacing: 8) {
                Text("Connecting to Game")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Joining '\(host.gameName)' hosted by \(host.hostUsername)")
                    .font(.body)
                    .foregroundColor(.secondary)
                    .multilineTextAlignment(.center)
            }
            
            Button("Cancel") {
                connectionState = .idle
                multipeerService.stopBrowsing()
                navigationManager.goBack()
            }
            .foregroundColor(.red)
            
            Spacer()
        }
        .padding()
    }
    
    private var connectedView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 64))
                .foregroundColor(.green)
            
            VStack(spacing: 8) {
                Text("Connected!")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                Text("Entering game lobby...")
                    .font(.body)
                    .foregroundColor(.secondary)
            }
            
            Spacer()
        }
        .padding()
    }
    
    private var errorView: some View {
        VStack(spacing: 24) {
            Spacer()
            
            Image(systemName: "exclamationmark.triangle")
                .font(.system(size: 64))
                .foregroundColor(.orange)
            
            VStack(spacing: 8) {
                Text("Connection Failed")
                    .font(.title2)
                    .fontWeight(.semibold)
                
                if let errorMessage = errorMessage {
                    Text(errorMessage)
                        .font(.body)
                        .foregroundColor(.secondary)
                        .multilineTextAlignment(.center)
                }
            }
            
            Button("Try Again") {
                startBrowsing()
            }
            .buttonStyle(.borderedProminent)
            
            Spacer()
        }
        .padding()
    }
    
    // MARK: - Computed Properties
    
    private var statusColor: Color {
        switch connectionState {
        case .idle:
            return .gray
        case .browsing:
            return .blue
        case .connecting:
            return .orange
        case .connected:
            return .green
        case .failed:
            return .red
        }
    }
    
    private var statusText: String {
        switch connectionState {
        case .idle:
            return "Ready to scan"
        case .browsing:
            return "Scanning for games..."
        case .connecting(let host):
            return "Connecting to \(host.gameName)..."
        case .connected:
            return "Connected"
        case .failed:
            return "Connection failed"
        }
    }
    
    private var toolbarPlacement: ToolbarItemPlacement {
        #if os(iOS) || os(iPadOS)
        return .navigationBarTrailing
        #elseif os(macOS)
        return .primaryAction
        #else
        return .primaryAction
        #endif
    }
    
    // MARK: - Actions
    
    private func startBrowsing() {
        connectionState = .browsing
        discoveredHosts.removeAll()
        
        Task {
            do {
                try await multipeerService.startBrowsing()
                // Listen for real peer discovery through MultipeerConnectivity
                setupPeerDiscoveryListener()
            } catch {
                await MainActor.run {
                    self.errorMessage = error.localizedDescription
                    self.connectionState = .failed(error)
                    self.showingAlert = true
                }
            }
        }
    }
    
    private func stopBrowsing() {
        multipeerService.stopBrowsing()
        connectionState = .idle
    }
    
    private func refreshScan() {
        discoveredHosts.removeAll()
        stopBrowsing()
        startBrowsing()
    }
    
    @MainActor
    private func refreshList() async {
        // Brief delay for UI feedback
        try? await Task.sleep(nanoseconds: 500_000_000)
        refreshScan()
    }
    
    private func setupPeerDiscoveryListener() {
        // Listen for peer discovery
        multipeerService.peerDiscovered
            .sink { [self] (peerID, discoveryInfo) in
                guard let info = discoveryInfo,
                      let gameName = info["gameName"],
                      let hostUsername = info["hostUsername"] else {
                    return
                }
                
                let discoveredHost = DiscoveredHost(
                    peerID: peerID,
                    gameName: gameName,
                    hostUsername: hostUsername
                )
                
                // Add if not already discovered
                if !discoveredHosts.contains(where: { $0.peerID == peerID }) {
                    discoveredHosts.append(discoveredHost)
                }
            }
            .store(in: &cancellables)
        
        // Listen for peer loss
        multipeerService.peerLost
            .sink { [self] peerID in
                discoveredHosts.removeAll { $0.peerID == peerID }
            }
            .store(in: &cancellables)
    }
    
    private func joinHost(_ host: DiscoveredHost) {
        connectionState = .connecting(to: host)
        selectedHost = host
        
        Task {
            do {
                try await multipeerService.joinHost(host.peerID, username: username)
                await MainActor.run {
                    self.connectionState = .connected
                    // Navigate to game after a brief delay
                    DispatchQueue.main.asyncAfter(deadline: .now() + 1.0) {
                        navigationManager.navigate(to: .game(username: username, multipeerService: multipeerService, pokerGameService: nil))
                    }
                }
            } catch {
                await MainActor.run {
                    self.errorMessage = "Failed to join \(host.gameName): \(error.localizedDescription)"
                    self.connectionState = .failed(error)
                    self.showingAlert = true
                }
            }
        }
    }
    
}

// MARK: - Host Row View

struct HostRowView: View {
    let host: DiscoveredHost
    let onJoin: () -> Void
    
    var body: some View {
        HStack {
            VStack(alignment: .leading, spacing: 4) {
                Text(host.gameName)
                    .font(.headline)
                    .foregroundColor(.primary)
                
                HStack {
                    Image(systemName: "person.fill")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("Hosted by \(host.hostUsername)")
                        .font(.subheadline)
                        .foregroundColor(.secondary)
                }
                
                HStack {
                    Image(systemName: "clock")
                        .font(.caption)
                        .foregroundColor(.secondary)
                    
                    Text("Discovered \(timeAgoString(from: host.discoveryTime))")
                        .font(.caption)
                        .foregroundColor(.secondary)
                }
            }
            
            Spacer()
            
            #if os(macOS)
            Button("Join") {
                onJoin()
            }
            .buttonStyle(.plain)
            .padding(.horizontal, 16)
            .padding(.vertical, 8)
            .background(Color.blue)
            .foregroundColor(.white)
            .cornerRadius(8)
            #else
            Button("Join") {
                onJoin()
            }
            .buttonStyle(.borderedProminent)
            .controlSize(.regular)
            #endif
        }
        .padding(.vertical, 8)
    }
    
    private func timeAgoString(from date: Date) -> String {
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


// MARK: - Connection State Extensions

extension ConnectionState {
    var isError: Bool {
        if case .failed = self {
            return true
        }
        return false
    }
}

// MARK: - Preview

#Preview {
    JoinGameView(username: "TestUser")
}
