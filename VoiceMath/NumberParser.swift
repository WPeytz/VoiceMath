//
//  NumberParser.swift
//  VoiceMath
//
//  Created by William Peytz on 14/09/2025.
//

import Foundation

/// Very small English number parser for 0..999 (handles "eighty one", "one hundred three", or digits)
enum NumberParser {
    static func parseInt(from transcript: String) -> Int? {
        // try direct integer first
        let digits = transcript
            .replacingOccurrences(of: ",", with: "")
            .components(separatedBy: CharacterSet.decimalDigits.inverted)
            .joined()
        if let v = Int(digits), !digits.isEmpty { return v }

        // try words
        return parseWords(transcript.lowercased())
    }

    private static func parseWords(_ s: String) -> Int? {
        let tokens = s
            .replacingOccurrences(of: "-", with: " ")
            .split(separator: " ")
            .map(String.init)

        let small: [String:Int] = [
            "zero":0,"one":1,"two":2,"three":3,"four":4,"five":5,"six":6,"seven":7,"eight":8,"nine":9,
            "ten":10,"eleven":11,"twelve":12,"thirteen":13,"fourteen":14,"fifteen":15,"sixteen":16,
            "seventeen":17,"eighteen":18,"nineteen":19
        ]
        let tens: [String:Int] = [
            "twenty":20,"thirty":30,"forty":40,"fifty":50,"sixty":60,"seventy":70,"eighty":80,"ninety":90
        ]

        var total = 0
        var current = 0
        var usedWord = false

        for t in tokens {
            if let v = small[t] { current += v; usedWord = true; continue }
            if let v = tens[t]  { current += v; usedWord = true; continue }
            if t == "hundred" {
                if current == 0 { current = 1 } // "hundred"
                current *= 100
                usedWord = true
                continue
            }
            // ignore filler words like "is", "equals"
        }
        total += current
        return usedWord ? total : nil
    }
}
