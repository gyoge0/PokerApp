# BluetoothPoker - Claude Development Notes

## Project Overview
A React Native app for playing poker over Bluetooth Low Energy (BLE) in offline environments like airplanes.

## Technical Decisions

### Framework
- **React Native** - Best BLE library support and cross-platform compatibility
- Primary BLE library: `react-native-ble-plx`
- **Package Manager**: Bun
- **Linting/Formatting**: Biome with 4-space indent
- **Styling**: NativeWind (Tailwind CSS for React Native)
- **Poker Engine**: `poker-evaluator` (actively maintained, 22M hands/sec evaluation)
  - Note: If library doesn't meet needs, will implement custom poker logic from scratch

### Architecture
- **Host-centric model**: One device acts as BLE Central (dealer/server)
- **Player devices**: Act as BLE Peripherals
- Host maintains all game state, handles poker logic, deck management
- Support for 2-8 players (BLE connection limit)

### BLE Implementation
- Custom GATT service for poker game
- Key characteristics:
  - Player actions (write to host)
  - Game updates (notifications from host) 
  - Player registration/seating
- ~100ms latency acceptable for poker gameplay

### Simplifying Assumptions
- **Host reliability**: Assume host device maintains stable connection
- **No encryption**: Trust-based system, assume players don't inspect packets
- **Security model**: Send only public info in broadcasts, private cards sent individually

### Game Flow
1. Host starts advertising poker service
2. Players discover and connect to host
3. Host assigns seats and starts game
4. Host deals private cards to players, broadcasts public state
5. Players send actions, host validates and broadcasts updates
6. Handle disconnections by pausing until player reconnects

## App Flow

### Landing Screen
- Choose to be **Host** or **Participant**

### Participant Flow
- Scan for BLE sessions broadcasted by hosts
- Join available sessions
- Enter lobby (view-only, no admin controls)

### Host Flow
- Create session with customizable name
- Lobby management:
  - Accept/kick players
  - Control buy-in amounts
  - Start game when ready

### Game Flow
- Host acts as dealer (controls cards, betting) but also plays
- Players eliminated when they bust but remain in game as observers
- Game continues until only 1 player remains (winner)

## Use Cases
- Offline environments (planes, remote locations)
- Casual poker games among friends
- Local multiplayer without WiFi dependency

## Development Workflow

### Version Control (jj)
- **Save changes**: `jj st` - Updates current commit with changes
- **Add commit message**: `jj desc -m "message here"` - Describe current commit
- **Create new commit**: `jj new` - Start fresh commit for next changes
- Use good commit message practices
- Only use these three commands (st, desc, new)