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
    case geminiTranscribe
    case openAITranscribe
    case openCodeTranscribe
    
    static let selectedModelUserDefaultsKey = "selectedASRModel"
    
    var id: String { rawValue }
    
    var title: String {
        switch self {
        case .appleSpeech:
            return UntranslatedL10n.screenBurmeseAsrModelAppleTitle
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrModelGeminiTitle
        case .openAITranscribe:
            return UntranslatedL10n.screenBurmeseAsrModelOpenAiTitle
        case .openCodeTranscribe:
            return UntranslatedL10n.screenBurmeseAsrModelOpenCodeTitle
        }
    }
    
    var detail: String {
        switch self {
        case .appleSpeech:
            return UntranslatedL10n.screenBurmeseAsrModelAppleDetail
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrModelGeminiDetail
        case .openAITranscribe:
            return UntranslatedL10n.screenBurmeseAsrModelOpenAiDetail
        case .openCodeTranscribe:
            return UntranslatedL10n.screenBurmeseAsrModelOpenCodeDetail
        }
    }
    
    var isCloud: Bool {
        self != .appleSpeech
    }
}

nonisolated enum ASREngineKind: String, Sendable {
    case appleSpeech = "Apple Speech"
    case gemini = "Gemini cloud"
    case openAI = "OpenAI cloud"
    case openCode = "OpenCode cloud"
}

nonisolated enum ASRError: LocalizedError, Equatable {
    case microphonePermissionDenied
    case speechPermissionDenied
    case recognizerUnavailable
    case onDeviceRecognitionUnsupported
    case emptyRecording
    case noTranscript
    case geminiAPIKeyMissing
    case geminiRequestFailed(String)
    case openAIAPIKeyMissing
    case openAIRequestFailed(String)
    case openCodeAPIKeyMissing
    case openCodeRequestFailed(String)
    case translationFailed(String)
    case emptyTranslation
    case burmeseTranslationAPIKeyMissing
    case burmeseVoiceUnavailable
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
        case .geminiAPIKeyMissing:
            return UntranslatedL10n.errorBurmeseAsrGeminiApiKeyMissing
        case .geminiRequestFailed(let message):
            return UntranslatedL10n.errorBurmeseAsrGeminiRequestFailed(message)
        case .openAIAPIKeyMissing:
            return UntranslatedL10n.errorBurmeseAsrOpenAiApiKeyMissing
        case .openAIRequestFailed(let message):
            return UntranslatedL10n.errorBurmeseAsrOpenAiRequestFailed(message)
        case .openCodeAPIKeyMissing:
            return UntranslatedL10n.errorBurmeseAsrOpenCodeApiKeyMissing
        case .openCodeRequestFailed(let message):
            return UntranslatedL10n.errorBurmeseAsrOpenCodeRequestFailed(message)
        case .translationFailed(let message):
            return UntranslatedL10n.errorBurmeseAsrTranslationFailed(message)
        case .emptyTranslation:
            return UntranslatedL10n.errorBurmeseAsrEmptyTranslation
        case .burmeseTranslationAPIKeyMissing:
            return UntranslatedL10n.errorBurmeseAsrBurmeseTranslationApiKeyMissing
        case .burmeseVoiceUnavailable:
            return UntranslatedL10n.errorBurmeseAsrBurmeseVoiceUnavailable
        case .cancelled:
            return UntranslatedL10n.errorBurmeseAsrCancelled
        case .underlying(let message):
            return message
        }
    }
}

nonisolated protocol BurmeseASRService: AnyObject, Sendable {
    var kind: ASREngineKind { get }
    var lastComputeReport: ComputeReport? { get }
    func prepare() async throws
    func transcribe(audioURL: URL) async throws -> String
    func translateToEnglish(_ text: String) async throws -> String
    func translateToBurmese(_ text: String) async throws -> String
    func translateToBurmeseWithSummary(_ text: String) async throws -> String
    func cancel()
}

nonisolated struct ProviderRequestFailure: Error, Sendable {
    let statusCode: Int
    let message: String
    
    /// True when the provider says the requested model was removed/deprecated so another model can be tried.
    var isModelUnavailable: Bool {
        if [404, 410].contains(statusCode) {
            return true
        }
        let lowercased = message.lowercased()
        let markers = ["no longer available",
                       "not found",
                       "deprecated",
                       "update your code",
                       "unsupported model",
                       "model_not_found",
                       "unknown model",
                       "not supported"]
        return markers.contains { lowercased.contains($0) }
    }
}

nonisolated enum TranslationPrompt {
    static let systemInstruction = """
    You translate Burmese (and mixed Burmese-English) speech transcripts into clear, natural English for a chat message. \
    Translate all Burmese text into English. Keep names, technical terms, shell commands, code, URLs, numbers, and punctuation intact. \
    Do not answer, summarize, explain, or add commentary. Return only the English translation.
    """
    
    static let burmeseSystemInstruction = """
    You translate English (and mixed English-Burmese) chat replies, including technical explanations and command output, into clear, natural Burmese. \
    Translate all English prose into Burmese. Keep code blocks, inline code, shell commands, file paths, URLs, numbers, Markdown structure, and technical identifiers unchanged. \
    Do not answer, summarize, explain, or add commentary. Return only the Burmese translation.
    """

    static let aiReplySystemInstruction = """
    You prepare an AI chat reply for a Burmese-speaking user. Do all three tasks:
    1. Translate the entire reply into clear, natural Burmese. Translate all English prose into Burmese. \
    Keep code blocks, inline code, shell commands, file paths, URLs, numbers, Markdown structure, and technical identifiers unchanged. \
    Do not answer, explain, or add commentary in the translation.
    2. Write a concise Burmese spoken summary of the reply for text-to-speech, at most 3 short sentences. \
    Focus on the main point, result, or next action. Use natural spoken Burmese. \
    Do not include code, commands, file paths, URLs, Markdown, or bullet lists.
    3. Write the same concise summary in natural spoken English, at most 3 short sentences, for fallback speech. \
    Do not include code, commands, file paths, URLs, Markdown, or bullet lists.
    Return only the three sections in this exact format with no extra text or code fences:
    <translation>
    ...
    </translation>
    <summary>
    ...
    </summary>
    <english_summary>
    ...
    </english_summary>
    """
}
