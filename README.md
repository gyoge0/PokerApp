# PokerApp

A SwiftUI iOS app for playing poker over Apple's MultipeerConnectivity framework in offline environments like airplanes.

## Overview

PokerApp enables casual poker games among friends without requiring WiFi or internet connectivity. One device acts as the host (dealer) while other devices join as players, all communicating through Apple's MultipeerConnectivity framework using Bluetooth and Wi-Fi Direct.

## Features

- **Offline Gameplay**: Perfect for planes, remote locations, or anywhere without internet
- **2-8 Players**: Support for multiple players using MultipeerConnectivity
- **Host-Centric Model**: One device manages game state and poker logic
- **Real-time Updates**: Fast peer-to-peer communication
- **Lobby Management**: Host can accept/kick players and control game settings

## Requirements

- macOS 26 or later
- iOS 26 SDK
- Xcode with Swift Package Manager
- iOS devices with Bluetooth and Wi-Fi capabilities

## Build Instructions

1. **Clone the project**:
   ```bash
   git clone <repository-url>
   cd PokerApp
   ```

2. **Open in Xcode**:
   ```bash
   open PokerApp.xcodeproj
   ```

3. **Configure Development Team**:
   - Select the project in Xcode's navigator
   - Go to "Signing & Capabilities" tab
   - Change "Team" to your personal Apple Developer account
   - Ensure "Automatically manage signing" is enabled

4. **Build and Install**:
   - Connect your iOS device via USB
   - Ensure your device is paired and trusted
   - Select your device as the build target
   - Press Cmd+R to build and install

## How to Play

### As Host
1. Launch the app and select "Host"
2. Create a session with a custom name
3. Wait for players to join your lobby
4. Accept players and manage game settings
5. Start the game when ready

### As Player
1. Launch the app and select "Join Game"
2. Scan for available MultipeerConnectivity sessions
3. Join a host's session
4. Wait in lobby until host starts the game

### During Game
- Host acts as dealer but also plays
- Players send actions through the app
- Game continues until one player remains
- Eliminated players can observe the game

## Technical Architecture

- **Framework**: SwiftUI with MultipeerConnectivity
- **Communication**: Apple's MultipeerConnectivity for peer-to-peer networking
- **Game Logic**: Custom Swift poker engine with hand evaluation
- **Connection Model**: MCNearbyServiceAdvertiser (host) + MCNearbyServiceBrowser (players)
- **Testing**: Comprehensive unit tests for game logic and models

## Development

The project includes:
- Unit tests for poker logic, deck management, and hand evaluation
- UI tests for user interface validation
- Custom poker engine implementation
- Robust multiplayer session management