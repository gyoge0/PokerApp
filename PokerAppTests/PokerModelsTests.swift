//
//  PokerModelsTests.swift
//  PokerAppTests
//
//  Created by Claude on 9/30/25.
//

import Testing
@testable import PokerApp

struct PokerModelsTests {
    
    @Test func testCardCreation() {
        let card = Card(suit: .hearts, rank: .ace)
        
        #expect(card.suit == .hearts)
        #expect(card.rank == .ace)
        #expect(card.displayString == "A♥️")
    }
    
    @Test func testCardEquality() {
        let card1 = Card(suit: .hearts, rank: .ace)
        let card2 = Card(suit: .hearts, rank: .ace)
        let card3 = Card(suit: .spades, rank: .ace)
        
        #expect(card1 == card2)
        #expect(card1 != card3)
    }
    
    @Test func testRankComparison() {
        #expect(Rank.two < Rank.three)
        #expect(Rank.king < Rank.ace)
        #expect(Rank.jack > Rank.ten)
    }
    
    @Test func testRankDisplayValue() {
        #expect(Rank.two.displayValue == "2")
        #expect(Rank.ten.displayValue == "10")
        #expect(Rank.jack.displayValue == "J")
        #expect(Rank.queen.displayValue == "Q")
        #expect(Rank.king.displayValue == "K")
        #expect(Rank.ace.displayValue == "A")
    }
    
    @Test func testHandRankComparison() {
        #expect(HandRank.highCard < HandRank.pair)
        #expect(HandRank.pair < HandRank.twoPair)
        #expect(HandRank.straightFlush < HandRank.royalFlush)
        #expect(HandRank.royalFlush > HandRank.fourOfAKind)
    }
    
    @Test func testPlayerInitialization() {
        let player = Player(name: "Test Player", chipCount: 1000, seatPosition: 0)
        
        #expect(player.name == "Test Player")
        #expect(player.chipCount == 1000)
        #expect(player.seatPosition == 0)
        #expect(player.holeCards.isEmpty)
        #expect(player.currentBet == 0)
        #expect(player.isActive == true)
        #expect(player.hasFolded == false)
        #expect(player.isAllIn == false)
    }
    
    @Test func testGameStateInitialization() {
        let players = [
            Player(name: "Player 1", chipCount: 1000, seatPosition: 0),
            Player(name: "Player 2", chipCount: 1000, seatPosition: 1)
        ]
        
        let gameState = GameState(players: players, smallBlind: 5, bigBlind: 10)
        
        #expect(gameState.players.count == 2)
        #expect(gameState.communityCards.isEmpty)
        #expect(gameState.pot == 0)
        #expect(gameState.currentBet == 0)
        #expect(gameState.phase == .waiting)
        #expect(gameState.dealerPosition == 0)
        #expect(gameState.currentPlayerIndex == 0)
        #expect(gameState.smallBlind == 5)
        #expect(gameState.bigBlind == 10)
        #expect(gameState.deck.count == 52)
    }
    
    @Test func testGamePhaseEnum() {
        #expect(GamePhase.waiting.rawValue == "waiting")
        #expect(GamePhase.preflop.rawValue == "preflop")
        #expect(GamePhase.flop.rawValue == "flop")
        #expect(GamePhase.turn.rawValue == "turn")
        #expect(GamePhase.river.rawValue == "river")
        #expect(GamePhase.showdown.rawValue == "showdown")
        #expect(GamePhase.gameOver.rawValue == "gameOver")
    }
    
    @Test func testPlayerActionEnum() {
        #expect(PlayerAction.fold.rawValue == "fold")
        #expect(PlayerAction.check.rawValue == "check")
        #expect(PlayerAction.call.rawValue == "call")
        #expect(PlayerAction.raise.rawValue == "raise")
        #expect(PlayerAction.allIn.rawValue == "allIn")
    }
    
    @Test func testHandCreation() {
        let cards = [
            Card(suit: .hearts, rank: .ace),
            Card(suit: .spades, rank: .ace),
            Card(suit: .clubs, rank: .king),
            Card(suit: .diamonds, rank: .queen),
            Card(suit: .hearts, rank: .jack)
        ]
        
        let hand = Hand(cards: cards)
        
        #expect(hand.cards.count == 5)
        #expect(hand.rank == .pair)
        #expect(hand.tiebreakers.first == 14)
    }
    
    @Test func testSuitCases() {
        #expect(Suit.allCases.count == 4)
        #expect(Suit.hearts.rawValue == "♥️")
        #expect(Suit.diamonds.rawValue == "♦️")
        #expect(Suit.clubs.rawValue == "♣️")
        #expect(Suit.spades.rawValue == "♠️")
    }
    
    @Test func testRankCases() {
        #expect(Rank.allCases.count == 13)
        #expect(Rank.two.rawValue == 2)
        #expect(Rank.ace.rawValue == 14)
    }
}