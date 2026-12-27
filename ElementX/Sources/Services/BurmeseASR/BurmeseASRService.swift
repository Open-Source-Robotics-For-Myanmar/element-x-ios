//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation

/// The speech recognition options offered in the message composer.
nonisolated enum ASRModel: String, CaseIterable, Identifiable {
    case appleSpeech
    case whisperLargeV3
    case whisperSmall
    case geminiTranscribe
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .appleSpeech:
            return UntranslatedL10n.screenBurmeseAsrModelAppleTitle
        case .whisperLargeV3:
            return UntranslatedL10n.screenBurmeseAsrModelLargeTitle
        case .whisperSmall:
            return UntranslatedL10n.screenBurmeseAsrModelSmallTitle
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrModelGeminiTitle
        }
    }
    
    var detail: String {
        switch self {
        case .appleSpeech:
            return UntranslatedL10n.screenBurmeseAsrModelAppleDetail
        case .whisperLargeV3:
            return UntranslatedL10n.screenBurmeseAsrModelLargeDetail
        case .whisperSmall:
            return UntranslatedL10n.screenBurmeseAsrModelSmallDetail
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrModelGeminiDetail
        }
    }
    
    var isLocal: Bool {
        self != .geminiTranscribe
    }
    
    /// Only bundled Whisper models need an explicit Load Model step.
    var requiresModelLoad: Bool {
        self == .whisperLargeV3 || self == .whisperSmall
    }
    
    /// Folder name inside Models/ and model name passed to WhisperKit.
    var whisperFolderName: String? {
        switch self {
        case .whisperLargeV3:
            return "openai_whisper-large-v3_947MB"
        case .whisperSmall:
            return "openai_whisper-small_216MB"
        case .appleSpeech, .geminiTranscribe:
            return nil
        }
    }
}

nonisolated enum ASREngineKind: String, Sendable {
    case appleSpeech = "Apple Speech"
    case whisperKit = "WhisperKit"
    case gemini = "Gemini cloud"
}

nonisolated enum ASRError: LocalizedError, Equatable {
    case microphonePermissionDenied
    case speechPermissionDenied
    case recognizerUnavailable
    case onDeviceRecognitionUnsupported
    case emptyRecording
    case noTranscript
    case whisperKitNotLinked
    case geminiAPIKeyMissing
    case geminiRequestFailed(String)
    case cancelled
    case underlying(String)
    
    var errorDescription: String? {
        switch self {
        case .microphonePermissionDenied:
            return UntranslatedL10n.errorBurmeseAsrMicrophonePermissionDenied
        case .speechPermissionDenied:
            return UntranslatedL10n.errorBurmeseAsrSpeechPermissionDenied
        case .recognizerUnavailable:
            return UntranslatedL10n.errorBurmeseAsrRecognizerUnavailable
        case .onDeviceRecognitionUnsupported:
            return UntranslatedL10n.errorBurmeseAsrOnDeviceUnsupported
        case .emptyRecording:
            return UntranslatedL10n.errorBurmeseAsrEmptyRecording
        case .noTranscript:
            return UntranslatedL10n.errorBurmeseAsrNoTranscript
        case .whisperKitNotLinked:
            return UntranslatedL10n.errorBurmeseAsrWhisperkitNotLinked
        case .geminiAPIKeyMissing:
            return UntranslatedL10n.errorBurmeseAsrGeminiApiKeyMissing
        case .geminiRequestFailed(let message):
            return UntranslatedL10n.errorBurmeseAsrGeminiRequestFailed(message)
        case .cancelled:
            return UntranslatedL10n.errorBurmeseAsrCancelled
        case .underlying(let message):
            return message
        }
    }
}

nonisolated protocol BurmeseASRService: AnyObject, Sendable {
    var kind: ASREngineKind { get }
    var isModelLoaded: Bool { get }
    var lastComputeReport: ComputeReport? { get }
    func prepare() async throws
    func transcribe(audioURL: URL) async throws -> String
    func cancel()
}
