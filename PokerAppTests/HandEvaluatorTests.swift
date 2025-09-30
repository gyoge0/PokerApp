//
//  HandEvaluatorTests.swift
//  PokerAppTests
//
//  Created by Claude on 9/30/25.
//

import Testing
@testable import PokerApp

struct HandEvaluatorTests {
    
    @Test func testHighCard() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .spades, rank: .five),
            Card(suit: .clubs, rank: .seven),
            Card(suit: .diamonds, rank: .nine),
            Card(suit: .hearts, rank: .jack)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .highCard)
        #expect(evaluation.tiebreakers == [11, 9, 7, 5, 2])
    }
    
    @Test func testPair() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .spades, rank: .two),
            Card(suit: .clubs, rank: .seven),
            Card(suit: .diamonds, rank: .nine),
            Card(suit: .hearts, rank: .jack)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .pair)
        #expect(evaluation.tiebreakers.first == 2)
        #expect(evaluation.tiebreakers.contains(11))
        #expect(evaluation.tiebreakers.contains(9))
        #expect(evaluation.tiebreakers.contains(7))
    }
    
    @Test func testTwoPair() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .spades, rank: .two),
            Card(suit: .clubs, rank: .seven),
            Card(suit: .diamonds, rank: .seven),
            Card(suit: .hearts, rank: .jack)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .twoPair)
        #expect(evaluation.tiebreakers == [7, 2, 11])
    }
    
    @Test func testThreeOfAKind() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .spades, rank: .two),
            Card(suit: .clubs, rank: .two),
            Card(suit: .diamonds, rank: .nine),
            Card(suit: .hearts, rank: .jack)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .threeOfAKind)
        #expect(evaluation.tiebreakers.first == 2)
    }
    
    @Test func testStraight() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .spades, rank: .three),
            Card(suit: .clubs, rank: .four),
            Card(suit: .diamonds, rank: .five),
            Card(suit: .hearts, rank: .six)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .straight)
        #expect(evaluation.tiebreakers == [6])
    }
    
    @Test func testAceLowStraight() {
        let cards = [
            Card(suit: .hearts, rank: .ace),
            Card(suit: .spades, rank: .two),
            Card(suit: .clubs, rank: .three),
            Card(suit: .diamonds, rank: .four),
            Card(suit: .hearts, rank: .five)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .straight)
        #expect(evaluation.tiebreakers == [5])
    }
    
    @Test func testFlush() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .hearts, rank: .five),
            Card(suit: .hearts, rank: .seven),
            Card(suit: .hearts, rank: .nine),
            Card(suit: .hearts, rank: .jack)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .flush)
        #expect(evaluation.tiebreakers == [11, 9, 7, 5, 2])
    }
    
    @Test func testFullHouse() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .spades, rank: .two),
            Card(suit: .clubs, rank: .two),
            Card(suit: .diamonds, rank: .seven),
            Card(suit: .hearts, rank: .seven)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .fullHouse)
        #expect(evaluation.tiebreakers == [2, 7])
    }
    
    @Test func testFourOfAKind() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .spades, rank: .two),
            Card(suit: .clubs, rank: .two),
            Card(suit: .diamonds, rank: .two),
            Card(suit: .hearts, rank: .jack)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .fourOfAKind)
        #expect(evaluation.tiebreakers == [2, 11])
    }
    
    @Test func testStraightFlush() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .hearts, rank: .three),
            Card(suit: .hearts, rank: .four),
            Card(suit: .hearts, rank: .five),
            Card(suit: .hearts, rank: .six)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .straightFlush)
        #expect(evaluation.tiebreakers == [6])
    }
    
    @Test func testRoyalFlush() {
        let cards = [
            Card(suit: .hearts, rank: .ten),
            Card(suit: .hearts, rank: .jack),
            Card(suit: .hearts, rank: .queen),
            Card(suit: .hearts, rank: .king),
            Card(suit: .hearts, rank: .ace)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .royalFlush)
        #expect(evaluation.tiebreakers == [14])
    }
    
    @Test func testSevenCardHand() {
        let cards = [
            Card(suit: .hearts, rank: .two),
            Card(suit: .spades, rank: .three),
            Card(suit: .clubs, rank: .four),
            Card(suit: .diamonds, rank: .five),
            Card(suit: .hearts, rank: .six),
            Card(suit: .spades, rank: .king),
            Card(suit: .clubs, rank: .ace)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .straight)
        #expect(evaluation.tiebreakers == [6])
    }
    
    @Test func testHandWithDuplicatesNotStraight() {
        let cards = [
            Card(suit: .hearts, rank: .ace),
            Card(suit: .spades, rank: .ace),
            Card(suit: .clubs, rank: .king),
            Card(suit: .diamonds, rank: .queen),
            Card(suit: .hearts, rank: .jack)
        ]
        
        let evaluation = HandEvaluator.evaluate(cards: cards)
        #expect(evaluation.rank == .pair)
        #expect(evaluation.tiebreakers.first == 14)
    }
}