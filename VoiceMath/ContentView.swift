//
//  ContentView.swift
//  VoiceMath
//
//  Created by William Peytz on 14/09/2025.
//

import SwiftUI

struct ContentView: View {
    @StateObject private var speech = SpeechService()
    @StateObject private var tts = TTSService()
    @StateObject private var vm: VoiceMathViewModel

    init() {
        let speech = SpeechService()
        let tts = TTSService()
        _speech = StateObject(wrappedValue: speech)
        _tts = StateObject(wrappedValue: tts)
        _vm = StateObject(wrappedValue: VoiceMathViewModel(speech: speech, tts: tts))
    }

    var body: some View {
        VStack(spacing: 16) {
            Text("VoiceMath")
                .font(.largeTitle).bold()

            HStack {
                Label("Score \(vm.score)", systemImage: "star.fill")
                Label("Streak \(vm.streak)", systemImage: "flame.fill")
                Label("Lvl \(vm.difficulty)", systemImage: "speedometer")
            }
            .font(.headline)

            Group {
                if let p = vm.currentProblem {
                    Text(p.pretty).font(.system(size: 42, weight: .bold, design: .rounded))
                        .padding(.top, 8)
                } else {
                    Text("Ready").font(.title2)
                }
            }

            VStack(spacing: 8) {
                Text("Heard:")
                    .font(.caption)
                    .foregroundColor(.secondary)
                Text(vm.transcript.isEmpty ? "…" : vm.transcript)
                    .font(.title3)
                    .multilineTextAlignment(.center)
                    .frame(maxWidth: .infinity)
                    .padding()
                    .overlay(RoundedRectangle(cornerRadius: 12).stroke(.secondary.opacity(0.3)))
            }
            .padding(.horizontal)

            Text(vm.lastFeedback)
                .font(.body)
                .foregroundColor(.secondary)
                .padding(.horizontal)

            Spacer()

            if !speech.authorized {
                Button("Enable Mic & Speech") {
                    Task { await speech.requestAuthorization() }
                }
                .buttonStyle(.borderedProminent)
            } else {
                HStack(spacing: 12) {
                    Button("Start Session") { vm.startSession() }
                        .buttonStyle(.borderedProminent)

                    if vm.state == .listening {
                        Button {
                            vm.stopListening()
                        } label: {
                            Label("Stop Listening", systemImage: "mic.slash")
                        }
                        .buttonStyle(.bordered)
                    }
                }
            }
        }
        .padding()
        .onAppear {
            Task {
                await speech.requestAuthorization()
                if speech.authorized {
                    // app starts in idle with wake word
                    Task { @MainActor in
                        // Ensure the VM starts idle and arms the wake listener
                        // (If you prefer, call vm.enableWakeWord() from inside ContentView after a small delay)
                        vm.state = .idle
                        vm.enableWakeWord()
                    }
                }
            }
        }
    }
}
