//
//  PokerGameService.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import Foundation
import Combine

@MainActor
class PokerGameService: ObservableObject {
    @Published var gameState: GameState
    @Published var isGameActive: Bool = false
    
    private var cancellables = Set<AnyCancellable>()
    
    init() {
        self.gameState = GameState(players: [])
    }
    
    func addPlayer(name: String, chipCount: Int) -> Bool {
        guard gameState.players.count < 8 else { return false }
        
        let seatPosition = gameState.players.count
        let newPlayer = Player(name: name, chipCount: chipCount, seatPosition: seatPosition)
        gameState.players.append(newPlayer)
        
        return true
    }
    
    func removePlayer(playerId: UUID) {
        gameState.players.removeAll { $0.id == playerId }
        reassignSeatPositions()
    }
    
    func startGame() -> Bool {
        guard gameState.players.count >= 2 && gameState.phase == .waiting else {
            return false
        }
        
        resetForNewHand()
        dealInitialCards()
        postBlinds()
        gameState.phase = .preflop
        isGameActive = true
        
        return true
    }
    
    func processPlayerAction(_ action: PlayerAction, playerId: UUID, raiseAmount: Int = 0) -> Bool {
        guard let playerIndex = gameState.players.firstIndex(where: { $0.id == playerId }),
              gameState.currentPlayerIndex == playerIndex,
              !gameState.players[playerIndex].hasFolded,
              !gameState.players[playerIndex].isAllIn else {
            return false
        }
        
        switch action {
        case .fold:
            return processFold(playerIndex: playerIndex)
        case .check:
            return processCheck(playerIndex: playerIndex)
        case .call:
            return processCall(playerIndex: playerIndex)
        case .raise:
            return processRaise(playerIndex: playerIndex, amount: raiseAmount)
        case .allIn:
            return processAllIn(playerIndex: playerIndex)
        }
    }
    
    private func processFold(playerIndex: Int) -> Bool {
        gameState.players[playerIndex].hasFolded = true
        gameState.players[playerIndex].hasActedThisRound = true
        
        let activePlayers = gameState.players.filter { !$0.hasFolded }
        if activePlayers.count == 1 {
            endHand(winner: activePlayers.first!)
            return true
        }
        
        advanceToNextPlayer()
        return true
    }
    
    private func processCheck(playerIndex: Int) -> Bool {
        guard gameState.players[playerIndex].currentBet == gameState.currentBet else {
            return false
        }
        
        gameState.players[playerIndex].hasActedThisRound = true
        advanceToNextPlayer()
        
        if isRoundComplete() {
            advanceToNextPhase()
        }
        
        return true
    }
    
    private func processCall(playerIndex: Int) -> Bool {
        let callAmount = gameState.currentBet - gameState.players[playerIndex].currentBet
        
        guard gameState.players[playerIndex].chipCount >= callAmount else {
            return processAllIn(playerIndex: playerIndex)
        }
        
        gameState.players[playerIndex].chipCount -= callAmount
        gameState.players[playerIndex].currentBet += callAmount
        gameState.players[playerIndex].hasActedThisRound = true
        gameState.pot += callAmount
        
        advanceToNextPlayer()
        
        if isRoundComplete() {
            advanceToNextPhase()
        }
        
        return true
    }
    
    private func processRaise(playerIndex: Int, amount: Int) -> Bool {
        let totalBet = gameState.currentBet + amount
        let additionalAmount = totalBet - gameState.players[playerIndex].currentBet
        
        guard gameState.players[playerIndex].chipCount >= additionalAmount,
              amount >= gameState.bigBlind else {
            return false
        }
        
        gameState.players[playerIndex].chipCount -= additionalAmount
        gameState.players[playerIndex].currentBet = totalBet
        gameState.players[playerIndex].hasActedThisRound = true
        gameState.pot += additionalAmount
        gameState.currentBet = totalBet
        
        for i in gameState.players.indices {
            if i != playerIndex {
                gameState.players[i].hasActedThisRound = false
            }
        }
        
        advanceToNextPlayer()
        return true
    }
    
    private func processAllIn(playerIndex: Int) -> Bool {
        let allInAmount = gameState.players[playerIndex].chipCount
        gameState.players[playerIndex].currentBet += allInAmount
        gameState.players[playerIndex].chipCount = 0
        gameState.players[playerIndex].isAllIn = true
        gameState.players[playerIndex].hasActedThisRound = true
        gameState.pot += allInAmount
        
        if gameState.players[playerIndex].currentBet > gameState.currentBet {
            gameState.currentBet = gameState.players[playerIndex].currentBet
            for i in gameState.players.indices {
                if i != playerIndex {
                    gameState.players[i].hasActedThisRound = false
                }
            }
        }
        
        advanceToNextPlayer()
        
        if isRoundComplete() {
            advanceToNextPhase()
        }
        
        return true
    }
    
    private func advanceToNextPlayer() {
        let activePlayers = gameState.players.enumerated().filter { !$0.element.hasFolded && !$0.element.isAllIn }
        
        guard let currentActiveIndex = activePlayers.firstIndex(where: { $0.offset == gameState.currentPlayerIndex }) else {
            return
        }
        
        let nextActiveIndex = (currentActiveIndex + 1) % activePlayers.count
        gameState.currentPlayerIndex = activePlayers[nextActiveIndex].offset
    }
    
    private func isRoundComplete() -> Bool {
        let activePlayers = gameState.players.filter { !$0.hasFolded && !$0.isAllIn }
        
        if activePlayers.count <= 1 {
            return true
        }
        
        let currentBet = gameState.currentBet
        return activePlayers.allSatisfy { $0.currentBet == currentBet && $0.hasActedThisRound }
    }
    
    private func advanceToNextPhase() {
        switch gameState.phase {
        case .preflop:
            dealFlop()
            gameState.phase = .flop
        case .flop:
            dealTurn()
            gameState.phase = .turn
        case .turn:
            dealRiver()
            gameState.phase = .river
        case .river:
            gameState.phase = .showdown
            determineWinner()
        default:
            break
        }
        
        if gameState.phase != .showdown {
            resetBettingRound()
        }
    }
    
    private func dealFlop() {
        gameState.communityCards.append(contentsOf: Deck.dealCards(count: 3, from: &gameState.deck))
    }
    
    private func dealTurn() {
        gameState.communityCards.append(contentsOf: Deck.dealCards(count: 1, from: &gameState.deck))
    }
    
    private func dealRiver() {
        gameState.communityCards.append(contentsOf: Deck.dealCards(count: 1, from: &gameState.deck))
    }
    
    private func resetBettingRound() {
        gameState.currentBet = 0
        for i in gameState.players.indices {
            gameState.players[i].currentBet = 0
            gameState.players[i].hasActedThisRound = false
        }
        
        gameState.currentPlayerIndex = getSmallBlindPosition()
    }
    
    private func determineWinner() {
        let activePlayers = gameState.players.filter { !$0.hasFolded }
        
        if activePlayers.count == 1 {
            endHand(winner: activePlayers.first!)
            return
        }
        
        var bestHands: [(Player, Hand)] = []
        
        for player in activePlayers {
            let allCards = player.holeCards + gameState.communityCards
            let hand = Hand(cards: allCards)
            bestHands.append((player, hand))
        }
        
        bestHands.sort { lhs, rhs in
            if lhs.1.rank != rhs.1.rank {
                return lhs.1.rank > rhs.1.rank
            }
            
            for (leftTie, rightTie) in zip(lhs.1.tiebreakers, rhs.1.tiebreakers) {
                if leftTie != rightTie {
                    return leftTie > rightTie
                }
            }
            
            return false
        }
        
        let winner = bestHands.first!.0
        endHand(winner: winner)
    }
    
    private func endHand(winner: Player) {
        if let winnerIndex = gameState.players.firstIndex(where: { $0.id == winner.id }) {
            gameState.players[winnerIndex].chipCount += gameState.pot
        }
        
        let playersWithChips = gameState.players.filter { $0.chipCount > 0 }
        if playersWithChips.count == 1 {
            gameState.phase = .gameOver
            isGameActive = false
        } else {
            gameState.phase = .waiting
        }
    }
    
    private func resetForNewHand() {
        gameState.deck = Deck.createShuffledDeck()
        gameState.communityCards = []
        gameState.pot = 0
        gameState.currentBet = 0
        
        for i in gameState.players.indices {
            gameState.players[i].holeCards = []
            gameState.players[i].currentBet = 0
            gameState.players[i].hasFolded = false
            gameState.players[i].isAllIn = false
            gameState.players[i].hasActedThisRound = false
        }
        
        advanceDealerPosition()
    }
    
    private func dealInitialCards() {
        for _ in 0..<2 {
            for i in gameState.players.indices {
                if let card = Deck.dealCard(from: &gameState.deck) {
                    gameState.players[i].holeCards.append(card)
                }
            }
        }
    }
    
    private func postBlinds() {
        let smallBlindPos = getSmallBlindPosition()
        let bigBlindPos = getBigBlindPosition()
        
        let smallBlindAmount = min(gameState.smallBlind, gameState.players[smallBlindPos].chipCount)
        let bigBlindAmount = min(gameState.bigBlind, gameState.players[bigBlindPos].chipCount)
        
        gameState.players[smallBlindPos].chipCount -= smallBlindAmount
        gameState.players[smallBlindPos].currentBet = smallBlindAmount
        gameState.pot += smallBlindAmount
        
        gameState.players[bigBlindPos].chipCount -= bigBlindAmount
        gameState.players[bigBlindPos].currentBet = bigBlindAmount
        gameState.pot += bigBlindAmount
        
        gameState.currentBet = bigBlindAmount
        gameState.currentPlayerIndex = getFirstPlayerPosition()
    }
    
    private func advanceDealerPosition() {
        gameState.dealerPosition = (gameState.dealerPosition + 1) % gameState.players.count
    }
    
    private func getSmallBlindPosition() -> Int {
        if gameState.players.count == 2 {
            return gameState.dealerPosition
        }
        return (gameState.dealerPosition + 1) % gameState.players.count
    }
    
    private func getBigBlindPosition() -> Int {
        if gameState.players.count == 2 {
            return (gameState.dealerPosition + 1) % gameState.players.count
        }
        return (gameState.dealerPosition + 2) % gameState.players.count
    }
    
    private func getFirstPlayerPosition() -> Int {
        if gameState.players.count == 2 {
            return gameState.dealerPosition
        }
        return (gameState.dealerPosition + 3) % gameState.players.count
    }
    
    private func reassignSeatPositions() {
        for (index, _) in gameState.players.enumerated() {
            gameState.players[index].seatPosition = index
        }
    }
}