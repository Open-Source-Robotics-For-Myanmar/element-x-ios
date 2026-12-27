//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import Security

/// Stores the user's Google AI Studio API key in the iOS Keychain.
/// The key is entered in the app UI and is never hardcoded or committed.
nonisolated enum GeminiKeyStore {
    private static var service: String {
        Bundle.main.bundleIdentifier ?? "ElementX"
    }
    
    private static let account = "gemini-api-key"
    
    private static var baseQuery: [String: Any] {
        [
            kSecClass as String: kSecClassGenericPassword,
            kSecAttrService as String: service,
            kSecAttrAccount as String: account
        ]
    }
    
    static func load() -> String {
        var query = baseQuery
        query[kSecReturnData as String] = true
        query[kSecMatchLimit as String] = kSecMatchLimitOne
        var item: CFTypeRef?
        let status = SecItemCopyMatching(query as CFDictionary, &item)
        guard status == errSecSuccess, let data = item as? Data,
              let value = String(data: data, encoding: .utf8) else {
            return ""
        }
        return value
    }
    
    @discardableResult
    static func save(_ value: String) -> Bool {
        let trimmed = value.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return delete() }
        guard let data = trimmed.data(using: .utf8) else { return false }
        
        SecItemDelete(baseQuery as CFDictionary)
        var attributes = baseQuery
        attributes[kSecValueData as String] = data
        attributes[kSecAttrAccessible as String] = kSecAttrAccessibleAfterFirstUnlockThisDeviceOnly
        return SecItemAdd(attributes as CFDictionary, nil) == errSecSuccess
    }
    
    @discardableResult
    static func delete() -> Bool {
        let status = SecItemDelete(baseQuery as CFDictionary)
        return status == errSecSuccess || status == errSecItemNotFound
    }
}

final nonisolated class GeminiEngine: BurmeseASRService, @unchecked Sendable {
    let kind: ASREngineKind = .gemini
    let isModelLoaded = false
    private(set) var lastComputeReport: ComputeReport?
    
    private static let modelID = "gemini-transcribe-1"
    private static let endpoint = URL(string: "https://generativelanguage.googleapis.com/v1beta/interactions")!
    private static let maxAudioBytes = 50 * 1024 * 1024
    
    private let apiKeyOverride: String?
    
    init(apiKey: String? = nil) {
        apiKeyOverride = apiKey
    }
    
    private var apiKey: String {
        if let apiKeyOverride { return apiKeyOverride }
        return GeminiKeyStore.load()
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
            throw ASRError.geminiRequestFailed("Recording is larger than 50 MB; keep clips shorter.")
        }
        
        let start = ComputeUsageMonitor.sample()
        let signpostID = ComputeUsageMonitor.signposter.makeSignpostID()
        let interval = ComputeUsageMonitor.signposter.beginInterval("GeminiTranscribe", id: signpostID, "model")
        defer { ComputeUsageMonitor.signposter.endInterval("GeminiTranscribe", interval) }
        
        let payload: [String: Any] = [
            "model": Self.modelID,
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
        
        var request = URLRequest(url: Self.endpoint)
        request.httpMethod = "POST"
        request.timeoutInterval = 120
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
        
        let end = ComputeUsageMonitor.sample()
        let report = ComputeReport(engine: "Gemini",
                                   model: Self.modelID,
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
        
        let status = (response as? HTTPURLResponse)?.statusCode ?? 0
        guard let json = try? JSONSerialization.jsonObject(with: data) as? [String: Any] else {
            throw ASRError.geminiRequestFailed("Invalid response (HTTP \(status)).")
        }
        guard (200...299).contains(status) else {
            let message = Self.errorMessage(from: json) ?? "HTTP \(status)"
            throw ASRError.geminiRequestFailed(message)
        }
        
        let text = Self.extractText(from: json).trimmingCharacters(in: .whitespacesAndNewlines)
        guard !text.isEmpty else {
            throw ASRError.geminiRequestFailed("No transcript text in response.")
        }
        return text
    }
    
    func cancel() {
        // URLSession.data(for:) is cancelled when the enclosing Swift Task is cancelled.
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
