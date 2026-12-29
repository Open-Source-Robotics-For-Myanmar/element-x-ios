//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation

final nonisolated class OpenAITranscriptionEngine: BurmeseASRService, @unchecked Sendable {
    enum Provider: Sendable {
        case openAI
        case openCode
        
        var model: ASRModel {
            switch self {
            case .openAI:
                return .openAITranscribe
            case .openCode:
                return .openCodeTranscribe
            }
        }
        
        var kind: ASREngineKind {
            switch self {
            case .openAI:
                return .openAI
            case .openCode:
                return .openCode
            }
        }
        
        var engineName: String {
            switch self {
            case .openAI:
                return "OpenAI"
            case .openCode:
                return "OpenCode"
            }
        }
        
        var endpoint: URL {
            switch self {
            case .openAI:
                return URL(string: "https://api.openai.com/v1/audio/transcriptions")!
            case .openCode:
                return URL(string: "https://opencode.ai/inference/openai/v1/audio/transcriptions")!
            }
        }
        
        var translationEndpoint: URL {
            switch self {
            case .openAI:
                return URL(string: "https://api.openai.com/v1/chat/completions")!
            case .openCode:
                return URL(string: "https://opencode.ai/inference/openai/v1/chat/completions")!
            }
        }
        
        /// Cheap text models for translation, with fallbacks for retired model IDs.
        var translationModels: [String] {
            switch self {
            case .openAI:
                return ["gpt-5.4-mini", "gpt-5.6-luna", "gpt-6-luna"]
            case .openCode:
                return ["glm-5.3-flash", "minimax-m3.1-flash", "deepseek-v4.1-flash"]
            }
        }
        
        var missingKeyError: ASRError {
            switch self {
            case .openAI:
                return .openAIAPIKeyMissing
            case .openCode:
                return .openCodeAPIKeyMissing
            }
        }
        
        func requestFailed(_ message: String) -> ASRError {
            switch self {
            case .openAI:
                return .openAIRequestFailed(message)
            case .openCode:
                return .openCodeRequestFailed(message)
            }
        }
    }
    
    private static let modelID = "gpt-transcribe"
    private static let languageCode = "my"
    private static let maxAudioBytes = 25 * 1024 * 1024
    
    let kind: ASREngineKind
    private(set) var lastComputeReport: ComputeReport?
    
    private let provider: Provider
    private let apiKeyOverride: String?
    
    init(provider: Provider, apiKey: String? = nil) {
        self.provider = provider
        apiKeyOverride = apiKey
        kind = provider.kind
    }
    
    private var apiKey: String {
        if let apiKeyOverride {
            return apiKeyOverride
        }
        return CloudKeyStore.load(for: provider.model)
    }
    
    func prepare() async throws {
        guard !apiKey.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw provider.missingKeyError
        }
    }
    
    func transcribe(audioURL: URL) async throws -> String {
        try await prepare()
        let key = apiKey.trimmingCharacters(in: .whitespacesAndNewlines)
        
        let audioData = try Data(contentsOf: audioURL)
        guard !audioData.isEmpty else {
            throw ASRError.emptyRecording
        }
        guard audioData.count <= Self.maxAudioBytes else {
            throw provider.requestFailed(UntranslatedL10n.errorBurmeseAsrAudioTooLarge)
        }
        
        let boundary = "Boundary-\(UUID().uuidString)"
        let body = Self.multipartBody(boundary: boundary,
                                      audioData: audioData,
                                      filename: audioURL.lastPathComponent,
                                      model: Self.modelID,
                                      language: Self.languageCode)
        
        var request = URLRequest(url: provider.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
        request.setValue("multipart/form-data; boundary=\(boundary)", forHTTPHeaderField: "Content-Type")
        request.httpBody = body
        
        let start = ComputeUsageMonitor.sample()
        let signpostID = ComputeUsageMonitor.signposter.makeSignpostID()
        let interval = ComputeUsageMonitor.signposter.beginInterval("OpenAITranscribe", id: signpostID, "model")
        defer { ComputeUsageMonitor.signposter.endInterval("OpenAITranscribe", interval) }
        
        let data: Data
        let response: URLResponse
        do {
            (data, response) = try await URLSession.shared.data(for: request)
        } catch let error as URLError where error.code == .cancelled {
            throw CancellationError()
        }
        
        let end = ComputeUsageMonitor.sample()
        let report = ComputeReport(engine: provider.engineName,
                                   model: Self.modelID,
                                   modelSource: provider == .openAI ? "openai-api" : "opencode-console-api",
                                   computeUnits: provider == .openAI ? "OpenAI cloud audio transcription" : "OpenCode Console cloud inference",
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
        
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any]
        guard (200...299).contains(status) else {
            let message = json.flatMap(Self.errorMessage(from:)) ?? "HTTP \(status)"
            throw provider.requestFailed(message)
        }
        guard let json else {
            throw provider.requestFailed(UntranslatedL10n.errorBurmeseAsrInvalidCloudResponse)
        }
        guard let text = json["text"] as? String, !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            throw provider.requestFailed(UntranslatedL10n.errorBurmeseAsrNoTranscriptInResponse)
        }
        return text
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
        for modelID in provider.translationModels {
            let payload: [String: Any] = [
                "model": modelID,
                "messages": [
                    ["role": "system", "content": systemInstruction],
                    ["role": "user", "content": trimmed]
                ]
            ]
            
            do {
                let json = try await sendChatCompletion(payload: payload, key: key)
                let translated = Self.extractMessageContent(from: json).trimmingCharacters(in: .whitespacesAndNewlines)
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
    
    private func sendChatCompletion(payload: [String: Any], key: String) async throws -> [String: Any] {
        var request = URLRequest(url: provider.translationEndpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 60
        request.setValue("application/json", forHTTPHeaderField: "Content-Type")
        request.setValue("Bearer \(key)", forHTTPHeaderField: "Authorization")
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
    
    private static func extractMessageContent(from json: [String: Any]) -> String {
        guard let choices = json["choices"] as? [[String: Any]],
              let message = choices.first?["message"] as? [String: Any] else {
            return ""
        }
        if let content = message["content"] as? String {
            return content
        }
        if let parts = message["content"] as? [[String: Any]] {
            return parts.compactMap { $0["text"] as? String }.joined(separator: "\n")
        }
        return ""
    }
    
    private static func errorMessage(from json: [String: Any]) -> String? {
        if let error = json["error"] as? [String: Any],
           let message = error["message"] as? String {
            return message
        }
        if let message = json["message"] as? String {
            return message
        }
        return nil
    }
    
    private static func multipartBody(boundary: String,
                                      audioData: Data,
                                      filename: String,
                                      model: String,
                                      language: String) -> Data {
        var body = Data()
        func append(_ string: String) {
            body.append(Data(string.utf8))
        }
        
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"model\"\r\n\r\n")
        append("\(model)\r\n")
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"languages[]\"\r\n\r\n")
        append("\(language)\r\n")
        append("--\(boundary)\r\n")
        append("Content-Disposition: form-data; name=\"file\"; filename=\"\(filename)\"\r\n")
        append("Content-Type: audio/wav\r\n\r\n")
        body.append(audioData)
        append("\r\n--\(boundary)--\r\n")
        return body
    }
}
