//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation

/// Reads Burmese text aloud with Gemini's free-tier text-to-speech model.
/// Uses the same Google AI Studio API key that is saved for Gemini transcription.
nonisolated enum GeminiTextToSpeechEngine {
    /// Free-tier TTS models that support Burmese. Older preview models are deprecated, so only the GA model is listed.
    private static let models = ["gemini-3.8-flash-tts"]
    private static let endpoint = URL(string: "https://generativelanguage.googleapis.com/v1beta/interactions")!
    private static let voice = "Kore"
    private static let timeout: TimeInterval = 90
    
    static func synthesizeBurmese(text: String, apiKey: String) async throws -> Data {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ASRError.emptyTranslation
        }
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !key.isEmpty else {
            throw ASRError.geminiAPIKeyMissing
        }
        
        var lastFailure: ProviderRequestFailure?
        for modelID in models {
            let payload: [String: Any] = [
                "model": modelID,
                "input": [
                    [
                        "type": "user_input",
                        "content": [
                            [
                                "type": "text",
                                "text": trimmed
                            ]
                        ]
                    ]
                ],
                "response_format": ["type": "audio"],
                "generation_config": [
                    "speech_config": [
                        ["voice": voice]
                    ]
                ]
            ]
            
            do {
                let json = try await sendRequest(payload: payload, key: key)
                guard let audioData = Self.extractAudioData(from: json) else {
                    throw ProviderRequestFailure(statusCode: 0, message: UntranslatedL10n.errorBurmeseAsrInvalidCloudResponse)
                }
                return audioData
            } catch let failure as ProviderRequestFailure {
                if failure.isModelUnavailable {
                    lastFailure = failure
                    continue
                }
                throw ASRError.geminiRequestFailed(failure.message)
            }
        }
        
        throw ASRError.geminiRequestFailed(lastFailure?.message ?? UntranslatedL10n.errorBurmeseAsrInvalidCloudResponse)
    }
    
    private static func sendRequest(payload: [String: Any], key: String) async throws -> [String: Any] {
        var request = URLRequest(url: endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = timeout
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue(key, forHTTPHeaderField: "x-goog-api-key")
        request.httpBody = try JSONSerialization.data(withJSONObject: payload)
        
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        }
        
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ProviderRequestFailure(statusCode: status, message: UntranslatedL10n.errorBurmeseAsrInvalidCloudResponse)
        }
        guard (200...299).contains(status) else {
            let message = errorMessage(from: json) ?? "HTTP \(status)"
            throw ProviderRequestFailure(statusCode: status, message: message)
        }
        return json
    }
    
    private static func errorMessage(from json: [String: Any]) -> String? {
        if let error = json["error"] as? [String: Any], let message = error["message"] as? String {
            return message
        }
        if let message = json["message"] as? String {
            return message
        }
        return nil
    }
    
    /// Raw REST responses keep base64 audio in `steps[].content[].data`; the SDK also exposes `output_audio.data`.
    private static func extractAudioData(from json: [String: Any]) -> Data? {
        if let base64 = (json["output_audio"] as? [String: Any])?["data"] as? String,
           let data = Data(base64Encoded: base64), isWAV(data) {
            return data
        }
        
        if let steps = json["steps"] as? [[String: Any]] {
            let modelOutputSteps = steps.filter { ($0["type"] as? String) == "model_output" }
            if let data = lastAudioData(in: modelOutputSteps) {
                return data
            }
            if let data = lastAudioData(in: steps) {
                return data
            }
        }
        
        if let outputs = json["outputs"] as? [[String: Any]],
           let data = lastAudioData(in: outputs) {
            return data
        }
        return nil
    }
    
    private static func lastAudioData(in containers: [[String: Any]]) -> Data? {
        var lastAudio: Data?
        for container in containers {
            guard let content = container["content"] as? [[String: Any]] else {
                continue
            }
            for item in content where (item["type"] as? String) == "audio" {
                if let base64 = item["data"] as? String,
                   let data = Data(base64Encoded: base64),
                   isWAV(data) {
                    lastAudio = data
                }
            }
        }
        return lastAudio
    }
    
    private static func isWAV(_ data: Data) -> Bool {
        guard data.count > 44 else {
            return false
        }
        return data.prefix(4) == Data([0x52, 0x49, 0x46, 0x46])
    }
}
