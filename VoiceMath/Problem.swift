//
//  Problem.swift
//  VoiceMath
//
//  Created by William Peytz on 14/09/2025.
//

import Foundation

enum Operation: CaseIterable {
    case add, subtract, multiply, divide

    var symbol: String {
        switch self {
        case .add: return "+"
        case .subtract: return "−"
        case .multiply: return "×"
        case .divide: return "÷"
        }
    }
}

struct Problem: Identifiable, Equatable {
    let id = UUID()
    let a: Int
    let b: Int
    let op: Operation

    var prompt: String {
        switch op {
        case .add:      return "What is \(a) plus \(b)?"
        case .subtract: return "What is \(a) minus \(b)?"
        case .multiply: return "What is \(a) times \(b)?"
        case .divide:   return "What is \(a * b) divided by \(b)?"
        }
    }

    var correctAnswer: Int {
        switch op {
        case .add:      return a + b
        case .subtract: return a - b
        case .multiply: return a * b
        case .divide:   return a // constructed as (a*b)/b
        }
    }

    var pretty: String {
        switch op {
        case .add:      return "\(a) + \(b)"
        case .subtract: return "\(a) − \(b)"
        case .multiply: return "\(a) × \(b)"
        case .divide:   return "\(a * b) ÷ \(b)"
        }
    }
}
