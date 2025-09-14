//
//  VoiceMathViewModel.swift
//  VoiceMath
//
//  Created by William Peytz on 14/09/2025.
//

import Foundation

enum VMState: String {
    case idle
    case speakingQuestion
    case listening
    case checking
    case feedback
}

@MainActor
final class VoiceMathViewModel: ObservableObject {
    @Published var state: VMState = .idle
    @Published var currentProblem: Problem?
    @Published var score = 0
    @Published var streak = 0
    @Published var difficulty = 1
    @Published var transcript = ""
    @Published var lastFeedback = ""
    

    private var generator = ProblemGenerator()
    private var inactivityTimer: Timer?
    private let speech: SpeechService
    private let tts: TTSService

    init(speech: SpeechService, tts: TTSService) {
        self.speech = speech
        self.tts = tts
        generator.difficulty = difficulty
    }

    func startSession() {
        speech.stopListening()  // stop idle listener
        score = 0; streak = 0
        state = .idle
        askNext()
    }

    func askNext() {
        currentProblem = generator.next()
        state = .speakingQuestion
        let prompt = currentProblem!.prompt
        tts.speak(prompt) { [weak self] in
            self?.beginListening()
        }
    }

    private func beginListening() {
        guard state == .listening || state == .speakingQuestion else { return }
        state = .listening
        transcript = ""

        do {
            try speech.startListening { [weak self] text, isFinal in
                guard let self else { return }
                Task { @MainActor in
                    self.transcript = text
                    if isFinal {
                        self.checkAnswer()
                    } else {
                        self.resetInactivityTimer()
                    }
                }
            }
        } catch {
            lastFeedback = "Mic error. Please try again."
            state = .feedback
        }
    }

    func stopListening() {
        inactivityTimer?.invalidate()
        speech.stopListening()
        if state == .listening { state = .checking; checkAnswer() }
    }

    func checkAnswer() {
        inactivityTimer?.invalidate()
        state = .checking
        speech.stopListening()
        guard let p = currentProblem else { return }
        let guess = NumberParser.parseInt(from: transcript)
        
        let lower = transcript.lowercased()
        if guess == nil {
            if lower.contains("repeat") {
                lastFeedback = "Repeating."
                state = .feedback
                tts.speak(lastFeedback) { [weak self] in self?.askNext() }
                return
            }
            if lower.contains("skip") {
                lastFeedback = "Skipping."
                state = .feedback
                tts.speak(lastFeedback) { [weak self] in self?.askNext() }
                return
            }
        }

        let correct = (guess == p.correctAnswer)
        if correct {
            score += 1; streak += 1
            lastFeedback = "Correct! \(p.pretty) equals \(p.correctAnswer)."
        } else {
            streak = 0
            let said = guess.map(String.init) ?? "?"
            lastFeedback = "Not quite. You said \(said). The correct answer is \(p.correctAnswer)."
        }
        generator.adjustDifficulty(correct: correct)
        difficulty = generator.difficulty
        state = .feedback
        tts.speak(lastFeedback) { [weak self] in
            self?.askNext()
        }
    }
    
    private func resetInactivityTimer() {
        inactivityTimer?.invalidate()
        inactivityTimer = Timer.scheduledTimer(withTimeInterval: 1.2, repeats: false) { [weak self] _ in
            guard let self else { return }
            if self.state == .listening { self.checkAnswer() }
        }
    }
    
    func enableWakeWord() {
        // Only in idle state to avoid clashes
        guard state == .idle else { return }
        try? speech.startIdleListening { [weak self] in
            Task { @MainActor in self?.startSession() }
        }
    }
    
    func endSessionToIdle() {
        speech.stopListening()
        state = .idle
        lastFeedback = "Session stopped."
        tts.speak(lastFeedback)
        enableWakeWord()
    }
    
}
