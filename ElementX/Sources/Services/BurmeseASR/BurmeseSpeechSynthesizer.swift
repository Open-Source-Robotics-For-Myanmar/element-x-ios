//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import AVFoundation
import Combine

/// Reads Burmese translations aloud with Gemini's free-tier TTS model.
/// iOS has no built-in Burmese voice, so when Gemini TTS is unavailable the
/// original English reply is read with the on-device English voice instead.
/// Items are queued so chunked `!ai` replies are read in order.
@MainActor
final class BurmeseSpeechSynthesizer: ObservableObject {
    @Published private(set) var speakingItemKey: String?
    
    var onSpeakingChanged: ((String?) -> Void)?
    var onError: ((String) -> Void)?
    var onFallbackNotice: ((String) -> Void)?
    
    private struct QueueItem {
        let key: String
        let text: String
        let fallbackText: String
    }
    
    private let synthesizer = AVSpeechSynthesizer()
    private var audioPlayer: AVAudioPlayer?
    private var queue: [QueueItem] = []
    private var activeItem: QueueItem?
    private var playbackTask: Task<Void, Never>?
    private var playbackGeneration = 0
    
    var isSpeaking: Bool {
        speakingItemKey != nil
    }
    
    func speak(text: String,
               key: String,
               fallbackText: String = "",
               interruptCurrent: Bool = false) {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            return
        }
        
        if interruptCurrent {
            stop()
        }
        
        queue.removeAll { $0.key == key }
        queue.append(QueueItem(key: key,
                               text: trimmed,
                               fallbackText: fallbackText.trimmingCharacters(in: .whitespacesAndNewlines)))
        startNextIfNeeded()
    }
    
    func stop() {
        playbackGeneration += 1
        queue.removeAll()
        playbackTask?.cancel()
        playbackTask = nil
        activeItem = nil
        stopPlayback()
        updateSpeakingItemKey(nil)
    }
    
    private func stopPlayback() {
        audioPlayer?.stop()
        audioPlayer = nil
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
    }
    
    private func startNextIfNeeded() {
        guard activeItem == nil, playbackTask == nil, !queue.isEmpty else {
            return
        }
        
        let item = queue.removeFirst()
        activeItem = item
        updateSpeakingItemKey(item.key)
        let generation = playbackGeneration
        playbackTask = Task { [weak self] in
            await self?.play(item: item, generation: generation)
        }
    }
    
    private func play(item: QueueItem, generation: Int) async {
        let errorMessage = await speakCloudOrFallback(item: item)
        guard generation == playbackGeneration, activeItem?.key == item.key else {
            return
        }
        
        playbackTask = nil
        activeItem = nil
        updateSpeakingItemKey(nil)
        if let errorMessage {
            onError?(errorMessage)
        }
        startNextIfNeeded()
    }
    
    private func speakCloudOrFallback(item: QueueItem) async -> String? {
        configureAudioSession()
        do {
            try Task.checkCancellation()
            let geminiKey = CloudKeyStore.load(for: .geminiTranscribe).trimmingCharacters(in: .whitespacesAndNewlines)
            if !geminiKey.isEmpty {
                do {
                    let audioData = try await GeminiTextToSpeechEngine.synthesizeBurmese(text: item.text, apiKey: geminiKey)
                    try Task.checkCancellation()
                    try await playAudio(data: audioData)
                    return nil
                } catch is CancellationError {
                    return nil
                } catch {
                    // Fall through to the on-device English voice.
                }
            }
            
            guard !item.fallbackText.isEmpty else {
                return ASRError.burmeseVoiceUnavailable.localizedDescription
            }
            try Task.checkCancellation()
            onFallbackNotice?(UntranslatedL10n.screenBurmeseAsrReplyFallbackVoice)
            try await speakWithAppleVoice(text: item.fallbackText)
            return nil
        } catch is CancellationError {
            return nil
        } catch {
            return error.localizedDescription
        }
    }
    
    private func configureAudioSession() {
        let session = AVAudioSession.sharedInstance()
        try? session.setCategory(.playback, mode: .spokenAudio, options: [.duckOthers])
        try? session.setActive(true)
    }
    
    private func playAudio(data: Data) async throws {
        let player = try AVAudioPlayer(data: data)
        player.prepareToPlay()
        audioPlayer = player
        guard player.play() else {
            if audioPlayer === player {
                audioPlayer = nil
            }
            throw ASRError.burmeseVoiceUnavailable
        }
        
        try? await Task.sleep(for: .milliseconds(120))
        while !Task.isCancelled, audioPlayer === player, player.isPlaying {
            try? await Task.sleep(for: .milliseconds(120))
        }
        
        if audioPlayer === player {
            player.stop()
            audioPlayer = nil
        }
        try Task.checkCancellation()
    }
    
    private func speakWithAppleVoice(text: String) async throws {
        let utterance = AVSpeechUtterance(string: text)
        utterance.voice = AVSpeechSynthesisVoice(language: "en-US")
        utterance.rate = AVSpeechUtteranceDefaultSpeechRate
        utterance.pitchMultiplier = 1.0
        utterance.volume = 1.0
        
        synthesizer.speak(utterance)
        try? await Task.sleep(for: .milliseconds(200))
        while !Task.isCancelled, synthesizer.isSpeaking {
            try? await Task.sleep(for: .milliseconds(120))
        }
        if synthesizer.isSpeaking || synthesizer.isPaused {
            synthesizer.stopSpeaking(at: .immediate)
        }
        try Task.checkCancellation()
    }
    
    private func updateSpeakingItemKey(_ key: String?) {
        guard speakingItemKey != key else {
            return
        }
        speakingItemKey = key
        onSpeakingChanged?(key)
    }
}
