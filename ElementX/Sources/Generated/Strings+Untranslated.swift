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
  /// Audio waveform idle
  internal static var a11yBurmeseAsrWaveformIdle: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_waveform_idle") }
  /// Live microphone waveform
  internal static var a11yBurmeseAsrWaveformLive: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_waveform_live") }
  /// Transcription progress waveform
  internal static var a11yBurmeseAsrWaveformTranscribing: String { return UntranslatedL10n.tr("Untranslated", "a11y_burmese_asr_waveform_transcribing") }
  /// Transcription cancelled.
  internal static var errorBurmeseAsrCancelled: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_cancelled") }
  /// Recording is empty.
  internal static var errorBurmeseAsrEmptyRecording: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_empty_recording") }
  /// Gemini API key missing. Paste your free Google AI Studio API key in the Gemini API Key section.
  internal static var errorBurmeseAsrGeminiApiKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_gemini_api_key_missing") }
  /// Gemini request failed: %1$@
  internal static func errorBurmeseAsrGeminiRequestFailed(_ p1: Any) -> String {
    return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_gemini_request_failed", String(describing: p1))
  }
  /// Microphone permission denied. Enable it in Settings > Privacy & Security > Microphone.
  internal static var errorBurmeseAsrMicrophonePermissionDenied: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_microphone_permission_denied") }
  /// No transcript was produced.
  internal static var errorBurmeseAsrNoTranscript: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_no_transcript") }
  /// On-device English speech recognition is not supported on this device.
  internal static var errorBurmeseAsrOnDeviceUnsupported: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_on_device_unsupported") }
  /// English on-device speech recognizer (en-US) is not available on this device.
  internal static var errorBurmeseAsrRecognizerUnavailable: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_recognizer_unavailable") }
  /// Could not start audio recording.
  internal static var errorBurmeseAsrRecordingStartFailed: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_recording_start_failed") }
  /// Speech recognition permission denied. Enable it in Settings > Privacy & Security > Speech Recognition.
  internal static var errorBurmeseAsrSpeechPermissionDenied: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_speech_permission_denied") }
  /// WhisperKit package is not linked. Add the WhisperKit Swift package to the app target.
  internal static var errorBurmeseAsrWhisperkitNotLinked: String { return UntranslatedL10n.tr("Untranslated", "error_burmese_asr_whisperkit_not_linked") }
  /// No model to load. The first recording asks for Speech Recognition permission. Works offline once the en-US on-device asset is available on this iPhone.
  internal static var screenBurmeseAsrAppleInfo: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_apple_info") }
  /// Compute Units
  internal static var screenBurmeseAsrComputeUnits: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_compute_units") }
  /// CoreML does not expose exact compile progress, so the percentage is a stage-based estimate. First load compiles on device (10–60 s); later loads are fast.
  internal static var screenBurmeseAsrCoremlProgressHint: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_coreml_progress_hint") }
  /// Gemini API Key
  internal static var screenBurmeseAsrGeminiApiKey: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_api_key") }
  /// Uses gemini-transcribe-1 free tier (30 requests/min · 100,000 tokens/min · 300 requests/day). Needs internet; audio is sent to Google and free-tier content may be used to improve Google products.
  internal static var screenBurmeseAsrGeminiFreeTierHint: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_free_tier_hint") }
  /// Get a free Google AI Studio API key
  internal static var screenBurmeseAsrGeminiGetKey: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_get_key") }
  /// No API key saved
  internal static var screenBurmeseAsrGeminiKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_key_missing") }
  /// Paste AI Studio API key
  internal static var screenBurmeseAsrGeminiKeyPlaceholder: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_key_placeholder") }
  /// API key saved in Keychain
  internal static var screenBurmeseAsrGeminiKeySaved: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_key_saved") }
  /// Could not save key
  internal static var screenBurmeseAsrGeminiSaveFailed: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_save_failed") }
  /// Saved in Keychain
  internal static var screenBurmeseAsrGeminiSavedMessage: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_gemini_saved_message") }
  /// Load Model
  internal static var screenBurmeseAsrLoadModel: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_load_model") }
  /// Load the Whisper model first, then tap Record.
  internal static var screenBurmeseAsrLoadModelFirstHint: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_load_model_first_hint") }
  /// Model
  internal static var screenBurmeseAsrModel: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model") }
  /// Apple on-device English recognizer (en-US). No model load; needs Speech Recognition permission and works offline once the asset is available.
  internal static var screenBurmeseAsrModelAppleDetail: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_apple_detail") }
  /// Apple Speech (EN) · on-device
  internal static var screenBurmeseAsrModelAppleTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_apple_title") }
  /// Google Gemini Transcribe 1 (gemini-transcribe-1) via AI Studio free tier. Needs internet and your own API key; audio is sent to Google.
  internal static var screenBurmeseAsrModelGeminiDetail: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_gemini_detail") }
  /// Gemini Transcribe 1 · cloud · free tier
  internal static var screenBurmeseAsrModelGeminiTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_gemini_title") }
  /// Full large-v3 (32 decoder layers), bundled CoreML, best on-device Burmese accuracy, slower.
  internal static var screenBurmeseAsrModelLargeDetail: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_large_detail") }
  /// Whisper large-v3 · local · 947 MB
  internal static var screenBurmeseAsrModelLargeTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_large_title") }
  /// Model loaded and ready
  internal static var screenBurmeseAsrModelReady: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_ready") }
  /// OpenAI whisper-small 8-bit (q8_0), bundled CoreML, ~207 MB, fast and light, lower accuracy.
  internal static var screenBurmeseAsrModelSmallDetail: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_small_detail") }
  /// Whisper small q8_0 · local · 216 MB
  internal static var screenBurmeseAsrModelSmallTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_model_small_title") }
  /// Record
  internal static var screenBurmeseAsrRecord: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_record") }
  /// Start recording
  internal static var screenBurmeseAsrStartRecording: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_start_recording") }
  /// Gemini API key missing — enter your free AI Studio key
  internal static var screenBurmeseAsrStatusGeminiKeyMissing: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_gemini_key_missing") }
  /// Loading model...
  internal static var screenBurmeseAsrStatusLoadingModel: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_loading_model") }
  /// Model load failed — see message below
  internal static var screenBurmeseAsrStatusModelLoadFailed: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_model_load_failed") }
  /// Model not loaded — tap Load Model
  internal static var screenBurmeseAsrStatusModelNotLoaded: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_model_not_loaded") }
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
  /// Transcribing on device...
  internal static var screenBurmeseAsrStatusTranscribingOnDevice: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_transcribing_on_device") }
  /// Transcript inserted into the message composer.
  internal static var screenBurmeseAsrStatusTranscriptReady: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_status_transcript_ready") }
  /// Stop
  internal static var screenBurmeseAsrStop: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_stop") }
  /// Stop and transcribe
  internal static var screenBurmeseAsrStopAndTranscribe: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_stop_and_transcribe") }
  /// Burmese Voice Input
  internal static var screenBurmeseAsrTitle: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_title") }
  /// Unload
  internal static var screenBurmeseAsrUnloadModel: String { return UntranslatedL10n.tr("Untranslated", "screen_burmese_asr_unload_model") }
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
