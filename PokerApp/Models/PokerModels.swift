//
//  PokerModels.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import Foundation

enum Suit: String, CaseIterable, Codable {
    case hearts = "♥️"
    case diamonds = "♦️"
    case clubs = "♣️"
    case spades = "♠️"
}

enum Rank: Int, CaseIterable, Codable, Comparable {
    case two = 2, three, four, five, six, seven, eight, nine, ten
    case jack = 11, queen, king, ace
    
    var displayValue: String {
        switch self {
        case .jack: return "J"
        case .queen: return "Q"
        case .king: return "K"
        case .ace: return "A"
        default: return String(rawValue)
        }
    }
    
    static func < (lhs: Rank, rhs: Rank) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}

struct Card: Codable, Equatable, Hashable {
    let suit: Suit
    let rank: Rank
    
    var displayString: String {
        return "\(rank.displayValue)\(suit.rawValue)"
    }
}

enum HandRank: Int, CaseIterable, Comparable, Codable {
    case highCard = 1
    case pair = 2
    case twoPair = 3
    case threeOfAKind = 4
    case straight = 5
    case flush = 6
    case fullHouse = 7
    case fourOfAKind = 8
    case straightFlush = 9
    case royalFlush = 10
    
    static func < (lhs: HandRank, rhs: HandRank) -> Bool {
        return lhs.rawValue < rhs.rawValue
    }
}

struct Hand: Codable {
    let cards: [Card]
    let rank: HandRank
    let tiebreakers: [Int]
    
    init(cards: [Card]) {
        self.cards = cards
        let evaluation = HandEvaluator.evaluate(cards: cards)
        self.rank = evaluation.rank
        self.tiebreakers = evaluation.tiebreakers
    }
}

enum GamePhase: String, Codable, CaseIterable {
    case waiting = "waiting"
    case preflop = "preflop"
    case flop = "flop"
    case turn = "turn"
    case river = "river"
    case showdown = "showdown"
    case gameOver = "gameOver"
}

enum PlayerAction: String, Codable {
    case fold = "fold"
    case check = "check"
    case call = "call"
    case raise = "raise"
    case allIn = "allIn"
}

struct Player: Codable, Identifiable {
    let id: UUID
    var name: String
    var chipCount: Int
    var holeCards: [Card]
    var currentBet: Int
    var isActive: Bool
    var hasFolded: Bool
    var isAllIn: Bool
    var hasActedThisRound: Bool
    var seatPosition: Int
    
    init(id: UUID = UUID(), name: String, chipCount: Int, seatPosition: Int) {
        self.id = id
        self.name = name
        self.chipCount = chipCount
        self.holeCards = []
        self.currentBet = 0
        self.isActive = true
        self.hasFolded = false
        self.isAllIn = false
        self.hasActedThisRound = false
        self.seatPosition = seatPosition
    }
}

struct GameState: Codable {
    var players: [Player]
    var communityCards: [Card]
    var pot: Int
    var currentBet: Int
    var phase: GamePhase
    var dealerPosition: Int
    var currentPlayerIndex: Int
    var smallBlind: Int
    var bigBlind: Int
    var deck: [Card]
    var lastHandWinner: Player?
    var lastHandPot: Int?
    var lastRaiserIndex: Int?
    var autoAdvanceMessage: String?
    
    init(players: [Player], smallBlind: Int = 10, bigBlind: Int = 20) {
        self.players = players
        self.communityCards = []
        self.pot = 0
        self.currentBet = 0
        self.phase = .waiting
        self.dealerPosition = 0
        self.currentPlayerIndex = 0
        self.smallBlind = smallBlind
        self.bigBlind = bigBlind
        self.deck = Deck.createShuffledDeck()
        self.lastHandWinner = nil
        self.lastHandPot = nil
        self.lastRaiserIndex = nil
        self.autoAdvanceMessage = nil
    }
}
