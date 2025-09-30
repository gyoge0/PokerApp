//
//  DeckTests.swift
//  PokerAppTests
//
//  Created by Claude on 9/30/25.
//

import Testing
@testable import PokerApp

struct DeckTests {
    
    @Test func testCreateShuffledDeck() {
        let deck = Deck.createShuffledDeck()
        
        #expect(deck.count == 52)
        
        let uniqueCards = Set(deck)
        #expect(uniqueCards.count == 52)
        
        for suit in Suit.allCases {
            for rank in Rank.allCases {
                let card = Card(suit: suit, rank: rank)
                #expect(deck.contains(card))
            }
        }
    }
    
    @Test func testDealCard() {
        var deck = Deck.createShuffledDeck()
        let originalCount = deck.count
        
        let dealtCard = Deck.dealCard(from: &deck)
        
        #expect(dealtCard != nil)
        #expect(deck.count == originalCount - 1)
        #expect(!deck.contains(dealtCard!))
    }
    
    @Test func testDealCardFromEmptyDeck() {
        var deck: [Card] = []
        
        let dealtCard = Deck.dealCard(from: &deck)
        
        #expect(dealtCard == nil)
        #expect(deck.isEmpty)
    }
    
    @Test func testDealMultipleCards() {
        var deck = Deck.createShuffledDeck()
        let originalCount = deck.count
        let cardsToDeal = 5
        
        let dealtCards = Deck.dealCards(count: cardsToDeal, from: &deck)
        
        #expect(dealtCards.count == cardsToDeal)
        #expect(deck.count == originalCount - cardsToDeal)
        
        let uniqueDealtCards = Set(dealtCards)
        #expect(uniqueDealtCards.count == cardsToDeal)
        
        for card in dealtCards {
            #expect(!deck.contains(card))
        }
    }
    
    @Test func testDealMoreCardsThanAvailable() {
        var deck = Deck.createShuffledDeck()
        deck = Array(deck.prefix(3))
        
        let dealtCards = Deck.dealCards(count: 5, from: &deck)
        
        #expect(dealtCards.count == 3)
        #expect(deck.isEmpty)
    }
}