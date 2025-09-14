//
//  TTSService.swift
//  VoiceMath
//
//  Created by William Peytz on 14/09/2025.
//

import Foundation
import AVFoundation

final class TTSService: NSObject, ObservableObject, AVSpeechSynthesizerDelegate {
    private let synth = AVSpeechSynthesizer()
    private var onDidFinish: (() -> Void)?

    override init() {
        super.init()
        synth.delegate = self
    }

    /// Speak text and call `onFinish` when the utterance completes.
    func speak(_ text: String, onFinish: (() -> Void)? = nil) {
        onDidFinish = onFinish
        let uttr = AVSpeechUtterance(string: text)
        uttr.rate = AVSpeechUtteranceDefaultSpeechRate
        uttr.voice = AVSpeechSynthesisVoice(language: "en-US")
        synth.speak(uttr)
    }

    func stop() { synth.stopSpeaking(at: .immediate) }

    // AVSpeechSynthesizerDelegate
    func speechSynthesizer(_ s: AVSpeechSynthesizer, didFinish utterance: AVSpeechUtterance) {
        onDidFinish?()
        onDidFinish = nil
    }
}
