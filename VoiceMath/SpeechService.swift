//
//  SpeechService.swift
//  VoiceMath
//

import Foundation
import Speech
import AVFoundation

enum ListeningMode { case idle, game }

final class SpeechService: NSObject, ObservableObject {
    @Published var authorized = false
    @Published var lastHeard: String = ""

    private var mode: ListeningMode = .game
    private var isListening = false

    // Use current-locale recognizer (works for en-GB, en-US, da-DK, etc.)
    private let recognizer = SFSpeechRecognizer(locale: .autoupdatingCurrent)
    private let audioEngine = AVAudioEngine()
    private var request: SFSpeechAudioBufferRecognitionRequest?
    private var task: SFSpeechRecognitionTask?

    // MARK: - Permissions
    func requestAuthorization() async {
        #if os(iOS)
        let mic = await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            AVAudioSession.sharedInstance().requestRecordPermission { cont.resume(returning: $0) }
        }
        #else
        let mic = await withCheckedContinuation { (cont: CheckedContinuation<Bool, Never>) in
            AVCaptureDevice.requestAccess(for: .audio) { cont.resume(returning: $0) }
        }
        #endif

        let speech = await withCheckedContinuation { (cont: CheckedContinuation<SFSpeechRecognizerAuthorizationStatus, Never>) in
            SFSpeechRecognizer.requestAuthorization { cont.resume(returning: $0) }
        }
        authorized = mic && (speech == .authorized)
    }

    // MARK: - Active (game) listening
    func startListening(onResult: @escaping (String, Bool) -> Void) throws {
        stopListening()

        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.playAndRecord, mode: .spokenAudio, options: [.duckOthers, .defaultToSpeaker, .allowBluetooth])
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        #endif

        request = SFSpeechAudioBufferRecognitionRequest()
        request?.shouldReportPartialResults = true

        let inputNode = audioEngine.inputNode
        inputNode.removeTap(onBus: 0)
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.request?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isListening = true

        task = recognizer?.recognitionTask(with: request!) { [weak self] result, error in
            guard let self else { return }
            if let result = result {
                let t = result.bestTranscription.formattedString
                DispatchQueue.main.async { self.lastHeard = t }
                onResult(t, result.isFinal)
                if result.isFinal { self.stopListening() }
            } else if error != nil {
                self.stopListening()
            }
        }
    }

    // MARK: - Idle wake listening
    /// Passive wake listener that triggers when the user says "start session" (or similar).
    func startIdleListening(onWake: @escaping () -> Void) throws {
        stopListening()
        mode = .idle

        #if os(iOS)
        let session = AVAudioSession.sharedInstance()
        try session.setCategory(.record, mode: .measurement, options: .duckOthers)
        try session.setActive(true, options: .notifyOthersOnDeactivation)
        #endif

        request = SFSpeechAudioBufferRecognitionRequest()
        request?.shouldReportPartialResults = true

        let inputNode = audioEngine.inputNode
        inputNode.removeTap(onBus: 0)
        let format = inputNode.outputFormat(forBus: 0)
        inputNode.installTap(onBus: 0, bufferSize: 1024, format: format) { [weak self] buffer, _ in
            self?.request?.append(buffer)
        }

        audioEngine.prepare()
        try audioEngine.start()
        isListening = true

        var lastText = ""
        var debounce: Timer?

        func maybeTrigger(_ t: String) {
            let s = t.lowercased()
            if s.contains("start session") || s.contains("start the session") || s.hasPrefix("start") {
                DispatchQueue.main.async { onWake() }
                stopListening()
            }
        }

        task = recognizer?.recognitionTask(with: request!) { [weak self] result, error in
            guard let self else { return }
            if let result = result {
                let t = result.bestTranscription.formattedString
                DispatchQueue.main.async { self.lastHeard = t }

                if t != lastText {
                    lastText = t
                    debounce?.invalidate()
                    debounce = Timer.scheduledTimer(withTimeInterval: 0.7, repeats: false) { _ in
                        maybeTrigger(lastText)
                    }
                }
                if result.isFinal {
                    maybeTrigger(t)
                    self.stopListening()
                }
            } else if error != nil {
                self.stopListening()
            }
        }
    }

    // MARK: - Stop
    func stopListening() {
        task?.cancel(); task = nil
        request?.endAudio(); request = nil
        if audioEngine.isRunning {
            audioEngine.inputNode.removeTap(onBus: 0)
            audioEngine.stop()
        }
        isListening = false
        #if os(iOS)
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
        #endif
    }
}
