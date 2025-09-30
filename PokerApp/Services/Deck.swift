//
//  Deck.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import Foundation

struct Deck {
    static func createShuffledDeck() -> [Card] {
        var cards: [Card] = []
        
        for suit in Suit.allCases {
            for rank in Rank.allCases {
                cards.append(Card(suit: suit, rank: rank))
            }
        }
        
        return cards.shuffled()
    }
    
    static func dealCard(from deck: inout [Card]) -> Card? {
        return deck.isEmpty ? nil : deck.removeFirst()
    }
    
    static func dealCards(count: Int, from deck: inout [Card]) -> [Card] {
        var cards: [Card] = []
        for _ in 0..<count {
            if let card = dealCard(from: &deck) {
                cards.append(card)
            }
        }
        return cards
    }
}
