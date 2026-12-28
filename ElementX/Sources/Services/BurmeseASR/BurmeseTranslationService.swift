//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation

nonisolated enum AIReplyTranslationState: Equatable {
    case idle
    case loading
    case loaded(String)
    case failed(String)
}

/// Translates incoming `!ai` bot replies into Burmese using whichever cloud
/// provider API keys are saved in the Keychain.
nonisolated enum BurmeseTranslationService {
    private static let cloudModels: [ASRModel] = [.geminiTranscribe, .openAITranscribe, .openCodeTranscribe]
    
    /// Tries the user's selected cloud model first, then the remaining cloud providers.
    static var preferredCloudModels: [ASRModel] {
        guard let stored = UserDefaults.standard.string(forKey: ASRModel.selectedModelUserDefaultsKey),
              let selected = ASRModel(rawValue: stored),
              selected.isCloud else {
            return cloudModels
        }
        return [selected] + cloudModels.filter { $0 != selected }
    }
    
    static func configuredCloudModels() -> [ASRModel] {
        preferredCloudModels.filter { model in
            !CloudKeyStore.load(for: model).trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
        }
    }
    
    static func translateToBurmese(_ text: String) async throws -> String {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else {
            throw ASRError.emptyTranslation
        }
        
        let models = configuredCloudModels()
        guard !models.isEmpty else {
            throw ASRError.burmeseTranslationAPIKeyMissing
        }
        
        var lastError: Error?
        for model in models {
            let service = makeService(for: model)
            do {
                return try await service.translateToBurmese(trimmed)
            } catch {
                lastError = error
            }
        }
        
        throw lastError ?? ASRError.burmeseTranslationAPIKeyMissing
    }
    
    private static func makeService(for model: ASRModel) -> BurmeseASRService {
        switch model {
        case .geminiTranscribe:
            GeminiEngine()
        case .openAITranscribe:
            OpenAITranscriptionEngine(provider: .openAI)
        case .openCodeTranscribe:
            OpenAITranscriptionEngine(provider: .openCode)
        case .appleSpeech:
            AppleSpeechEngine(localeIdentifier: "en-US")
        }
    }
}
