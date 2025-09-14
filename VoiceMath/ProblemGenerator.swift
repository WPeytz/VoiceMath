//
//  ProblemGenerator.swift
//  VoiceMath
//
//  Created by William Peytz on 14/09/2025.
//

import Foundation

struct ProblemGenerator {
    var difficulty: Int = 1  // 1..10

    mutating func next() -> Problem {
        // map difficulty → ranges
        let maxN: Int
        switch difficulty {
        case 1...2:  maxN = 9
        case 3...4:  maxN = 12
        case 5...6:  maxN = 20
        case 7...8:  maxN = 50
        default:     maxN = 99
        }
        let op = Operation.allCases.randomElement()!

        if op == .divide {
            // build division with integer result
            let a = Int.random(in: 1...maxN)
            let b = Int.random(in: 1...maxN)
            return Problem(a: a, b: b, op: .divide)
        } else {
            let a = Int.random(in: 0...maxN)
            let b = Int.random(in: 0...maxN)
            return Problem(a: a, b: b, op: op)
        }
    }

    mutating func adjustDifficulty(correct: Bool) {
        if correct { difficulty = min(10, difficulty + 1) }
        else { difficulty = max(1, difficulty - 1) }
    }
}
