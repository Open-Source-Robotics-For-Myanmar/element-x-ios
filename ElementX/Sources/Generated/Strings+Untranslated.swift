// swiftlint:disable all
// Generated using SwiftGen — https://github.com/SwiftGen/SwiftGen

import Foundation

// swiftlint:disable superfluous_disable_command file_length implicit_return

// MARK: - Strings

// swiftlint:disable explicit_type_interface function_parameter_count identifier_name line_length
// swiftlint:disable nesting type_body_length type_name vertical_whitespace_opening_braces
internal nonisolated enum UntranslatedL10n {
  /// Open Burmese voice input
  internal static var a11yBurmeseAsrOpen: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_open") }
  /// Read Burmese translation aloud
  internal static var a11yBurmeseAsrReplySpeak: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_reply_speak") }
  /// Stop reading Burmese translation
  internal static var a11yBurmeseAsrReplyStop: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_reply_stop") }
  /// Translate AI reply to Burmese and read aloud
  internal static var a11yBurmeseAsrReplyTranslate: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_reply_translate") }
  /// Audio waveform idle
  internal static var a11yBurmeseAsrWaveformIdle: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_waveform_idle") }
  /// Live microphone waveform
  internal static var a11yBurmeseAsrWaveformLive: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_waveform_live") }
  /// Transcription progress waveform
  internal static var a11yBurmeseAsrWaveformTranscribing: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_waveform_transcribing") }
  /// Message mode: AI. Tap to switch to command mode.
  internal static var a11yComposerModeAi: String { return UntranslatedL10n.tr("Untranslated", "a11y_composer_mode_ai") }
  /// Message mode: Command. Tap to switch to AI mode.
  internal static var a11yComposerModeCommand: String { return UntranslatedL10n.tr("Untranslated", "a11y_composer_mode_command") }
  /// Recording is too large for this cloud API; keep clips shorter.
  internal static var errorBurmeseAsrAudioTooLarge: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_audio_too_large") }
  /// No cloud API key for Burmese translation. Open Burmese Voice Input and save a Gemini, OpenAI, or OpenCode API key.
  internal static var errorBurmeseAsrBurmeseTranslationApiKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_burmese_translation_api_key_missing") }
  /// Could not read the reply aloud. Save a Gemini API key for Gemini TTS or check your connection.
  internal static var errorBurmeseAsrBurmeseVoiceUnavailable: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_burmese_voice_unavailable") }
  /// Transcription cancelled.
  internal static var errorBurmeseAsrCancelled: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_cancelled") }
  /// Recording is empty.
  internal static var errorBurmeseAsrEmptyRecording: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_empty_recording") }
  /// The translation service returned an empty message.
  internal static var errorBurmeseAsrEmptyTranslation: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_empty_translation") }
  /// Gemini API key missing. Paste your free Google AI Studio API key in the Gemini API Key section.
  internal static var errorBurmeseAsrGeminiApiKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_gemini_api_key_missing") }
  /// Gemini request failed: %1$@
  internal static func errorBurmeseAsrGeminiRequestFailed(_ p1: Any) -> String {
    return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_gemini_request_failed", String(describing: p1))
  }
  /// Invalid response from the transcription service.
  internal static var errorBurmeseAsrInvalidCloudResponse: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_invalid_cloud_response") }
  /// Microphone permission denied. Enable it in Settings > Privacy & Security > Microphone.
  internal static var errorBurmeseAsrMicrophonePermissionDenied: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_microphone_permission_denied") }
  /// No transcript was produced.
  internal static var errorBurmeseAsrNoTranscript: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_no_transcript") }
  /// No transcript text in response.
  internal static var errorBurmeseAsrNoTranscriptInResponse: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_no_transcript_in_response") }
  /// On-device English speech recognition is not supported on this device.
  internal static var errorBurmeseAsrOnDeviceUnsupported: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_on_device_unsupported") }
  /// OpenAI API key missing. Paste your OpenAI API key in the OpenAI API Key section.
  internal static var errorBurmeseAsrOpenAiApiKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_open_ai_api_key_missing") }
  /// OpenAI request failed: %1$@
  internal static func errorBurmeseAsrOpenAiRequestFailed(_ p1: Any) -> String {
    return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_open_ai_request_failed", String(describing: p1))
  }
  /// OpenCode API key missing. Paste your OpenCode API key in the OpenCode API Key section.
  internal static var errorBurmeseAsrOpenCodeApiKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_open_code_api_key_missing") }
  /// OpenCode request failed: %1$@
  internal static func errorBurmeseAsrOpenCodeRequestFailed(_ p1: Any) -> String {
    return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_open_code_request_failed", String(describing: p1))
  }
  /// English on-device speech recognizer (en-US) is not available on this device.
  internal static var errorBurmeseAsrRecognizerUnavailable: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_recognizer_unavailable") }
  /// Could not start audio recording.
  internal static var errorBurmeseAsrRecordingStartFailed: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_recording_start_failed") }
  /// Speech recognition permission denied. Enable it in Settings > Privacy & Security > Speech Recognition.
  internal static var errorBurmeseAsrSpeechPermissionDenied: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_speech_permission_denied") }
  /// Translation failed: %1$@
  internal static func errorBurmeseAsrTranslationFailed(_ p1: Any) -> String {
    return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_translation_failed", String(describing: p1))
  }
  /// No model to load. The first recording asks for Speech Recognition permission. Works offline once the en-US on-device asset is available on this iPhone.
  internal static var screenBurmeseAsrAppleInfo: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_apple_info") }
  /// Gemini API Key
  internal static var screenBurmeseAsrGeminiApiKey: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_api_key") }
  /// Uses gemini-transcribe-1 free tier (30 requests/min · 100,000 tokens/min · 300 requests/day) and reads !ai replies aloud in Burmese with gemini-3.8-flash-tts (free tier; falls back to the English voice). Needs internet; audio and text are sent to Google and free-tier content may be used to improve Google products.
  internal static var screenBurmeseAsrGeminiFreeTierHint: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_free_tier_hint") }
  /// Get a free Google AI Studio API key
  internal static var screenBurmeseAsrGeminiGetKey: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_get_key") }
  /// Paste AI Studio API key
  internal static var screenBurmeseAsrGeminiKeyPlaceholder: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_key_placeholder") }
  /// No API key saved
  internal static var screenBurmeseAsrKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_key_missing") }
  /// Could not save key
  internal static var screenBurmeseAsrKeySaveFailed: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_key_save_failed") }
  /// API key saved in Keychain
  internal static var screenBurmeseAsrKeySaved: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_key_saved") }
  /// Saved in Keychain
  internal static var screenBurmeseAsrKeySavedMessage: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_key_saved_message") }
  /// Model
  internal static var screenBurmeseAsrModel: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model") }
  /// Apple on-device English recognizer (en-US). No model load; needs Speech Recognition permission and works offline once the asset is available.
  internal static var screenBurmeseAsrModelAppleDetail: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_apple_detail") }
  /// Apple Speech (EN) · on-device
  internal static var screenBurmeseAsrModelAppleTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_apple_title") }
  /// Google Gemini Transcribe 1 (gemini-transcribe-1) via AI Studio free tier. Needs internet and your own API key; audio is sent to Google and the Burmese transcript is translated to English before insertion.
  internal static var screenBurmeseAsrModelGeminiDetail: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_gemini_detail") }
  /// Gemini Transcribe 1 · cloud · free tier
  internal static var screenBurmeseAsrModelGeminiTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_gemini_title") }
  /// OpenAI Audio Transcriptions API (gpt-transcribe). Needs internet and your own OpenAI API key; audio is sent to OpenAI and the Burmese transcript is translated to English before insertion.
  internal static var screenBurmeseAsrModelOpenAiDetail: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_open_ai_detail") }
  /// OpenAI Transcribe · cloud · gpt-transcribe
  internal static var screenBurmeseAsrModelOpenAiTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_open_ai_title") }
  /// OpenCode Console inference gateway (gpt-transcribe). Needs internet and your own OpenCode API key; audio is sent to OpenCode and the Burmese transcript is translated to English before insertion.
  internal static var screenBurmeseAsrModelOpenCodeDetail: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_open_code_detail") }
  /// OpenCode Transcribe · cloud · gpt-transcribe
  internal static var screenBurmeseAsrModelOpenCodeTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_open_code_title") }
  /// OpenAI API Key
  internal static var screenBurmeseAsrOpenAiApiKey: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_open_ai_api_key") }
  /// Get an OpenAI API key
  internal static var screenBurmeseAsrOpenAiGetKey: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_open_ai_get_key") }
  /// Uses the OpenAI Audio Transcriptions API (gpt-transcribe). Needs internet, an OpenAI API key and API credits; audio is sent to OpenAI.
  internal static var screenBurmeseAsrOpenAiHint: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_open_ai_hint") }
  /// Paste OpenAI API key
  internal static var screenBurmeseAsrOpenAiKeyPlaceholder: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_open_ai_key_placeholder") }
  /// OpenCode API Key
  internal static var screenBurmeseAsrOpenCodeApiKey: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_open_code_api_key") }
  /// Get an OpenCode API key
  internal static var screenBurmeseAsrOpenCodeGetKey: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_open_code_get_key") }
  /// Uses the OpenCode Console inference gateway (gpt-transcribe). Needs internet, an OpenCode API key and credits; audio is sent to OpenCode.
  internal static var screenBurmeseAsrOpenCodeHint: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_open_code_hint") }
  /// Paste OpenCode API key
  internal static var screenBurmeseAsrOpenCodeKeyPlaceholder: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_open_code_key_placeholder") }
  /// Record
  internal static var screenBurmeseAsrRecord: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_record") }
  /// Gemini TTS is unavailable; reading the English summary with the Apple voice.
  internal static var screenBurmeseAsrReplyFallbackVoice: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_reply_fallback_voice") }
  /// Read aloud
  internal static var screenBurmeseAsrReplyReadAloud: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_reply_read_aloud") }
  /// Retry translation
  internal static var screenBurmeseAsrReplyRetry: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_reply_retry") }
  /// Stop reading
  internal static var screenBurmeseAsrReplyStopReading: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_reply_stop_reading") }
  /// Burmese translation
  internal static var screenBurmeseAsrReplyTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_reply_title") }
  /// Translate to Burmese & read aloud
  internal static var screenBurmeseAsrReplyTranslateAndRead: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_reply_translate_and_read") }
  /// Translating AI reply to Burmese...
  internal static var screenBurmeseAsrReplyTranslating: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_reply_translating") }
  /// Start recording
  internal static var screenBurmeseAsrStartRecording: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_start_recording") }
  /// API key missing — enter your key below
  internal static var screenBurmeseAsrStatusApiKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_api_key_missing") }
  /// Ready
  internal static var screenBurmeseAsrStatusReady: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_ready") }
  /// Recording... tap Stop to transcribe
  internal static var screenBurmeseAsrStatusRecording: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_recording") }
  /// Requesting microphone permission...
  internal static var screenBurmeseAsrStatusRequestingPermission: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_requesting_permission") }
  /// Transcribing with Apple Speech...
  internal static var screenBurmeseAsrStatusTranscribingApple: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_transcribing_apple") }
  /// Transcribing with Gemini cloud...
  internal static var screenBurmeseAsrStatusTranscribingGemini: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_transcribing_gemini") }
  /// Transcribing with OpenAI cloud...
  internal static var screenBurmeseAsrStatusTranscribingOpenAi: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_transcribing_open_ai") }
  /// Transcribing with OpenCode cloud...
  internal static var screenBurmeseAsrStatusTranscribingOpenCode: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_transcribing_open_code") }
  /// English translation inserted into the message composer. Edit it before sending.
  internal static var screenBurmeseAsrStatusTranscriptReady: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_transcript_ready") }
  /// Translating Burmese transcript to English...
  internal static var screenBurmeseAsrStatusTranslating: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_translating") }
  /// Stop
  internal static var screenBurmeseAsrStop: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_stop") }
  /// Stop and transcribe
  internal static var screenBurmeseAsrStopAndTranscribe: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_stop_and_transcribe") }
  /// Burmese Voice Input
  internal static var screenBurmeseAsrTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_title") }
  /// Untranslated
  internal static var untranslated: String { return UntranslatedL10n.tr("Untranslated", "untranslated") }
  /// Plural format key: "%#@VARIABLE@"
  internal static func untranslatedPlural(_ p1: Int) -> String {
    return UntranslatedL10n.tr("Untranslated", "untranslated_plural", p1)
  }
}
// swiftlint:enable explicit_type_interface function_parameter_count identifier_name line_length
// swiftlint:enable nesting type_body_length type_name vertical_whitespace_opening_braces

// MARK: - Implementation Details

nonisolated extension UntranslatedL10n {
  static func tr(_ table: String, _ key: String, _ args: CVarArg...) -> String {
    // No need to check languages, we always default to en for untranslated strings
    guard let bundle = Bundle.lprojBundle(for: "en") else { return key }
    let format = NSLocalizedString(key, tableName: table, bundle: bundle, comment: "")
    return String(format: format, locale: Locale(identifier: "en"), arguments: args)
  }
}

// swiftlint:enable all
