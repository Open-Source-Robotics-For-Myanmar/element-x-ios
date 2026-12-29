//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation

final nonisolated class GeminiEngine: BurmeseASRService, @unchecked Sendable {
    let kind: ASREngineKind = .gemini
    private(set) var lastComputeReport: ComputeReport?
    
    /// Free-tier model IDs can change/disappear, so try the current ID first and fall back automatically.
    private static let transcriptionModels = ["gemini-transcribe-1", "gemini-3.5-transcribe"]
    private static let translationModels = ["gemini-flash-lite-latest", "gemini-3.5-flash-lite", "gemini-3.1-flash-lite"]
    private static let endpoint = URL(string: "https://generativelanguage.googleapis.com/v1beta/interactions")!
    private static let maxAudioBytes = 50 * 1024 * 1024
    
    private let apiKeyOverride: String?
    
    init(apiKey: String? = nil) {
        apiKeyOverride = apiKey
    }
    
    private var apiKey: String {
        if let apiKeyOverride { return apiKeyOverride }
        return CloudKeyStore.load(for: .geminiTranscribe)
    }
    
    func prepare() async throws {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw ASRError.geminiAPIKeyMissing
        }
    }
    
    func transcribe(audioURL: URL) async throws -> String {
        try await prepare()
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let audioData = try Data(contentsOf: audioURL)
        guard !audioData.isEmpty else { throw ASRError.emptyRecording }
        guard audioData.count <= Self.maxAudioBytes else {
            throw ASRError.geminiRequestFailed(UntranslatedL10n.errorBurmeseAsrAudioTooLarge)
        }
        
        let start = ComputeUsageMonitor.sample()
        let signpostID = ComputeUsageMonitor.signposter.makeSignpostID()
        let interval = ComputeUsageMonitor.signposter.beginInterval("GeminiTranscribe", id: signpostID, "model")
        defer { ComputeUsageMonitor.signposter.endInterval("GeminiTranscribe", interval) }
        
        var lastFailure: ProviderRequestFailure?
        for modelID in Self.transcriptionModels {
            let payload: [String: Any] = [
                "model": modelID,
                "input": [
                    [
                        "type": "audio",
                        "data": audioData.base64EncodedString(),
                        "mime_type": "audio/wav"
                    ]
                ],
                "generation_config": [
                    "transcription_config": [
                        "language_codes": ["my-MM"],
                        "mode": ["type": "verbatim"]
                    ]
                ]
            ]
            
            do {
                let json = try await sendRequest(payload: payload, key: key, timeout: 120)
                let text = Self.extractText(from: json).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !text.isEmpty else {
                    throw ASRError.geminiRequestFailed(UntranslatedL10n.errorBurmeseAsrNoTranscriptInResponse)
                }
                
                let end = ComputeUsageMonitor.sample()
                let report = ComputeReport(engine: "Gemini",
                                           model: modelID,
                                           modelSource: "google-ai-studio-cloud",
                                           computeUnits: "Google Gemini API (free tier)",
                                           cpuPercent: ComputeUsageMonitor.cpuPercent(from: start, to: end),
                                           peakMemoryMB: end.memoryMB,
                                           wallSeconds: end.wall.timeIntervalSince(start.wall),
                                           encodingSeconds: nil,
                                           decodingSeconds: nil,
                                           fullPipelineSeconds: nil,
                                           realTimeFactor: nil,
                                           tokensPerSecond: nil)
                lastComputeReport = report
                ComputeUsageMonitor.log(report)
                return text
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
    
    func translateToEnglish(_ text: String) async throws -> String {
        try await translate(text, systemInstruction: TranslationPrompt.systemInstruction)
    }
    
    func translateToBurmese(_ text: String) async throws -> String {
        try await translate(text, systemInstruction: TranslationPrompt.burmeseSystemInstruction)
    }
    
    func translateToBurmeseWithSummary(_ text: String) async throws -> String {
        try await translate(text, systemInstruction: TranslationPrompt.aiReplySystemInstruction)
    }

    private func translate(_ text: String, systemInstruction: String) async throws -> String {
        try await prepare()
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ASRError.emptyTranslation
        }
        
        var lastFailure: ProviderRequestFailure?
        for modelID in Self.translationModels {
            let payload: [String: Any] = [
                "model": modelID,
                "system_instruction": systemInstruction,
                "input": trimmed
            ]
            
            do {
                let json = try await sendRequest(payload: payload, key: key, timeout: 60)
                let translated = Self.extractText(from: json).trimmingCharacters(in: .whitespacesAndNewlines)
                guard !translated.isEmpty else {
                    throw ASRError.emptyTranslation
                }
                return translated
            } catch let failure as ProviderRequestFailure {
                if failure.isModelUnavailable {
                    lastFailure = failure
                    continue
                }
                throw ASRError.translationFailed(failure.message)
            }
        }
        
        throw ASRError.translationFailed(lastFailure?.message ?? UntranslatedL10n.errorBurmeseAsrInvalidCloudResponse)
    }
    
    func cancel() {
        // URLSession.data(for:) is cancelled when the enclosing Swift Task is cancelled.
    }
    
    private func sendRequest(payload: [String: Any], key: String, timeout: TimeInterval) async throws -> [String: Any] {
        var request = URLRequest(url: Self.endpoint)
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
            let message = Self.errorMessage(from: json) ?? "HTTP \(status)"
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
    
    private static func extractText(from json: [String: Any]) -> String {
        if let text = json["output_text"] as? String, !text.isEmpty {
            return text
        }
        
        var parts: [String] = []
        if let steps = json["steps"] as? [[String: Any]] {
            for step in steps {
                guard let content = step["content"] as? [[String: Any]] else { continue }
                for item in content where (item["type"] as? String) == "text" {
                    if let text = item["text"] as? String {
                        parts.append(text)
                    }
                }
            }
        }
        if parts.isEmpty, let outputs = json["outputs"] as? [[String: Any]] {
            for item in outputs where (item["type"] as? String) == "text" {
                if let text = item["text"] as? String {
                    parts.append(text)
                }
            }
        }
        return parts.joined(separator: "\n")
    }
}
