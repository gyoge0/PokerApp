//
//  HandEvaluator.swift
//  PokerApp
//
//  Created by Claude on 9/30/25.
//

import Foundation

struct HandEvaluator {
    struct HandEvaluation {
        let rank: HandRank
        let tiebreakers: [Int]
    }
    
    static func evaluate(cards: [Card]) -> HandEvaluation {
        guard cards.count >= 5 else {
            return HandEvaluation(rank: .highCard, tiebreakers: cards.map { $0.rank.rawValue }.sorted(by: >))
        }
        
        let sortedCards = cards.sorted { $0.rank > $1.rank }
        let ranks = sortedCards.map { $0.rank.rawValue }
        let suits = sortedCards.map { $0.suit }
        
        let rankCounts = Dictionary(grouping: ranks, by: { $0 }).mapValues { $0.count }
        let suitCounts = Dictionary(grouping: suits, by: { $0 }).mapValues { $0.count }
        
        let isFlush = suitCounts.values.contains(where: { $0 >= 5 })
        let isStraight = checkStraight(ranks: ranks)
        
        if isFlush && isStraight {
            let straightHighCard = getStraightHighCard(ranks: ranks)
            if straightHighCard == 14 {
                return HandEvaluation(rank: .royalFlush, tiebreakers: [14])
            } else {
                return HandEvaluation(rank: .straightFlush, tiebreakers: [straightHighCard])
            }
        }
        
        let countsByFrequency = rankCounts.values.sorted(by: >)
        
        if countsByFrequency.first == 4 {
            let fourOfAKindRank = rankCounts.first(where: { $0.value == 4 })?.key ?? 0
            let kicker = rankCounts.first(where: { $0.value == 1 })?.key ?? 0
            return HandEvaluation(rank: .fourOfAKind, tiebreakers: [fourOfAKindRank, kicker])
        }
        
        if countsByFrequency == [3, 2] || (countsByFrequency.first == 3 && countsByFrequency.contains(2)) {
            let threeOfAKindRank = rankCounts.first(where: { $0.value == 3 })?.key ?? 0
            let pairRank = rankCounts.first(where: { $0.value >= 2 && $0.key != threeOfAKindRank })?.key ?? 0
            return HandEvaluation(rank: .fullHouse, tiebreakers: [threeOfAKindRank, pairRank])
        }
        
        if isFlush {
            let flushCards = getFlushCards(cards: sortedCards).prefix(5).map { $0.rank.rawValue }
            return HandEvaluation(rank: .flush, tiebreakers: flushCards)
        }
        
        if isStraight {
            let straightHighCard = getStraightHighCard(ranks: ranks)
            return HandEvaluation(rank: .straight, tiebreakers: [straightHighCard])
        }
        
        if countsByFrequency.first == 3 {
            let threeOfAKindRank = rankCounts.first(where: { $0.value == 3 })?.key ?? 0
            let kickers = rankCounts.filter { $0.value == 1 }.keys.sorted(by: >).prefix(2)
            return HandEvaluation(rank: .threeOfAKind, tiebreakers: [threeOfAKindRank] + Array(kickers))
        }
        
        let pairs = rankCounts.filter { $0.value == 2 }.keys.sorted(by: >)
        if pairs.count >= 2 {
            let kicker = rankCounts.first(where: { $0.value == 1 })?.key ?? 0
            return HandEvaluation(rank: .twoPair, tiebreakers: [pairs[0], pairs[1], kicker])
        }
        
        if pairs.count == 1 {
            let pairRank = pairs[0]
            let kickers = rankCounts.filter { $0.value == 1 }.keys.sorted(by: >).prefix(3)
            return HandEvaluation(rank: .pair, tiebreakers: [pairRank] + Array(kickers))
        }
        
        let highCards = Array(ranks.prefix(5))
        return HandEvaluation(rank: .highCard, tiebreakers: highCards)
    }
    
    private static func checkStraight(ranks: [Int]) -> Bool {
        let uniqueRanks = Array(Set(ranks)).sorted(by: >)
        
        guard uniqueRanks.count >= 5 else { return false }
        
        for i in 0...(uniqueRanks.count - 5) {
            let slice = uniqueRanks[i..<(i + 5)]
            if slice.first! - slice.last! == 4 {
                return true
            }
        }
        
        let aceHighStraight = [14, 5, 4, 3, 2]
        return Set(aceHighStraight).isSubset(of: Set(uniqueRanks))
    }
    
    private static func getStraightHighCard(ranks: [Int]) -> Int {
        let uniqueRanks = Array(Set(ranks)).sorted(by: >)
        
        guard uniqueRanks.count >= 5 else { return 0 }
        
        for i in 0...(uniqueRanks.count - 5) {
            let slice = uniqueRanks[i..<(i + 5)]
            if slice.first! - slice.last! == 4 {
                return slice.first!
            }
        }
        
        let aceHighStraight = [14, 5, 4, 3, 2]
        if Set(aceHighStraight).isSubset(of: Set(uniqueRanks)) {
            return 5
        }
        
        return 0
    }
    
    private static func getFlushCards(cards: [Card]) -> [Card] {
        let suitCounts = Dictionary(grouping: cards, by: { $0.suit })
        
        for (_, cardsOfSuit) in suitCounts {
            if cardsOfSuit.count >= 5 {
                return cardsOfSuit.sorted { $0.rank > $1.rank }
            }
        }
        
        return []
    }
}