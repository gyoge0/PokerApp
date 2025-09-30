//
//  PokerGameServiceTests.swift
//  PokerAppTests
//
//  Created by Claude on 9/30/25.
//

import Testing
import Foundation
@testable import PokerApp

@MainActor
struct PokerGameServiceTests {
    
    @Test func testInitialization() {
        let service = PokerGameService()
        
        #expect(service.gameState.players.isEmpty)
        #expect(service.gameState.phase == .waiting)
        #expect(service.isGameActive == false)
    }
    
    @Test func testAddPlayer() {
        let service = PokerGameService()
        
        let success = service.addPlayer(name: "Player 1", chipCount: 1000)
        
        #expect(success == true)
        #expect(service.gameState.players.count == 1)
        #expect(service.gameState.players[0].name == "Player 1")
        #expect(service.gameState.players[0].chipCount == 1000)
        #expect(service.gameState.players[0].seatPosition == 0)
    }
    
    @Test func testAddTooManyPlayers() {
        let service = PokerGameService()
        
        for i in 1...8 {
            let success = service.addPlayer(name: "Player \(i)", chipCount: 1000)
            #expect(success == true)
        }
        
        let failedAdd = service.addPlayer(name: "Player 9", chipCount: 1000)
        #expect(failedAdd == false)
        #expect(service.gameState.players.count == 8)
    }
    
    @Test func testRemovePlayer() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        let playerToRemove = service.gameState.players[0].id
        service.removePlayer(playerId: playerToRemove)
        
        #expect(service.gameState.players.count == 1)
        #expect(service.gameState.players[0].name == "Player 2")
        #expect(service.gameState.players[0].seatPosition == 0)
    }
    
    @Test func testStartGameWithTooFewPlayers() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        
        let success = service.startGame()
        
        #expect(success == false)
        #expect(service.gameState.phase == .waiting)
        #expect(service.isGameActive == false)
    }
    
    @Test func testStartGameSuccess() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        let success = service.startGame()
        
        #expect(success == true)
        #expect(service.gameState.phase == .preflop)
        #expect(service.isGameActive == true)
        #expect(service.gameState.players[0].holeCards.count == 2)
        #expect(service.gameState.players[1].holeCards.count == 2)
        #expect(service.gameState.pot > 0)
    }
    
    @Test func testBlindsPosted() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        let smallBlindPlayer = service.gameState.players[1]
        let bigBlindPlayer = service.gameState.players[0]
        
        #expect(smallBlindPlayer.currentBet == 10)
        #expect(bigBlindPlayer.currentBet == 20)
        #expect(service.gameState.currentBet == 20)
        #expect(service.gameState.pot == 30)
    }
    
    @Test func testPlayerFold() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        let currentPlayerId = service.gameState.players[service.gameState.currentPlayerIndex].id
        let success = service.processPlayerAction(.fold, playerId: currentPlayerId)
        
        #expect(success == true)
        
        if let foldedPlayer = service.gameState.players.first(where: { $0.id == currentPlayerId }) {
            #expect(foldedPlayer.hasFolded == true)
        }
    }
    
    @Test func testPlayerCall() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        let currentPlayerId = service.gameState.players[service.gameState.currentPlayerIndex].id
        let currentPlayerIndex = service.gameState.currentPlayerIndex
        let originalChipCount = service.gameState.players[currentPlayerIndex].chipCount
        let callAmount = service.gameState.currentBet - service.gameState.players[currentPlayerIndex].currentBet
        
        let success = service.processPlayerAction(.call, playerId: currentPlayerId)
        
        #expect(success == true)
        #expect(service.gameState.players[currentPlayerIndex].chipCount == originalChipCount - callAmount)
        #expect(service.gameState.players[currentPlayerIndex].currentBet == service.gameState.currentBet)
    }
    
    @Test func testPlayerRaise() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        let currentPlayerId = service.gameState.players[service.gameState.currentPlayerIndex].id
        let raiseAmount = 50
        let originalBet = service.gameState.currentBet
        
        let success = service.processPlayerAction(.raise, playerId: currentPlayerId, raiseAmount: raiseAmount)
        
        #expect(success == true)
        #expect(service.gameState.currentBet == originalBet + raiseAmount)
    }
    
    @Test func testInvalidPlayerAction() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        let wrongPlayerId = UUID()
        let success = service.processPlayerAction(.call, playerId: wrongPlayerId)
        
        #expect(success == false)
    }
    
    @Test func testGameProgression() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        #expect(service.gameState.phase == .preflop)
        #expect(service.gameState.communityCards.isEmpty)
        
        let player1Id = service.gameState.players[service.gameState.currentPlayerIndex].id
        service.processPlayerAction(.call, playerId: player1Id)
        
        let player2Id = service.gameState.players[service.gameState.currentPlayerIndex].id
        service.processPlayerAction(.check, playerId: player2Id)
        
        #expect(service.gameState.phase == .flop)
        #expect(service.gameState.communityCards.count == 3)
    }
    
    @Test func testAllInAction() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 100)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        let currentPlayerId = service.gameState.players[service.gameState.currentPlayerIndex].id
        let currentPlayerIndex = service.gameState.currentPlayerIndex
        
        let success = service.processPlayerAction(.allIn, playerId: currentPlayerId)
        
        #expect(success == true)
        #expect(service.gameState.players[currentPlayerIndex].chipCount == 0)
        #expect(service.gameState.players[currentPlayerIndex].isAllIn == true)
    }
    
    @Test func testInvalidRaise() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        let currentPlayerId = service.gameState.players[service.gameState.currentPlayerIndex].id
        
        let success = service.processPlayerAction(.raise, playerId: currentPlayerId, raiseAmount: 5)
        
        #expect(success == false)
    }
    
    @Test func testInvalidCheck() {
        let service = PokerGameService()
        
        service.addPlayer(name: "Player 1", chipCount: 1000)
        service.addPlayer(name: "Player 2", chipCount: 1000)
        
        service.startGame()
        
        let currentPlayerId = service.gameState.players[service.gameState.currentPlayerIndex].id
        
        let success = service.processPlayerAction(.check, playerId: currentPlayerId)
        
        #expect(success == false)
    }
}
