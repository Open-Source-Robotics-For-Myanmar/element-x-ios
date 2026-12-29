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

nonisolated struct AIReplyTranslation: Equatable, Sendable {
    let translation: String
    let burmeseSummary: String
    let englishSummary: String
}

/// Splits the combined translation/summary response used to read `!ai` replies aloud.
/// If the model ignores the requested tags, the full translation is kept for display and
/// a short extractive summary is used for speech instead.
nonisolated enum AIReplyTranslationParser {
    private static let maxSummaryCharacters = 320
    private static let minSummaryCharacters = 20

    static func parse(_ raw: String, sourceText: String) -> AIReplyTranslation {
        let cleaned = stripOuterCodeFence(raw)
        let translation = extractSection("translation", from: cleaned)
        let burmeseSummary = extractSection("summary", from: cleaned)
        let englishSummary = extractSection("english_summary", from: cleaned)
        let hasTags = translation != nil || burmeseSummary != nil || englishSummary != nil
        let stripped = hasTags
            ? removeTagSections(["translation", "summary", "english_summary"], from: cleaned)
            : cleaned

        let finalTranslation: String
        if let translation, !translation.isEmpty {
            finalTranslation = translation
        } else if !stripped.isEmpty {
            finalTranslation = stripped
        } else {
            finalTranslation = cleaned.trimmingCharacters(in: .whitespacesAndNewlines)
        }

        let finalBurmeseSummary: String
        if let burmeseSummary, !burmeseSummary.isEmpty {
            finalBurmeseSummary = burmeseSummary
        } else {
            finalBurmeseSummary = fallbackSpeechSummary(finalTranslation)
        }

        let finalEnglishSummary: String
        if let englishSummary, !englishSummary.isEmpty {
            finalEnglishSummary = englishSummary
        } else {
            finalEnglishSummary = fallbackSpeechSummary(sourceText)
        }

        return AIReplyTranslation(translation: finalTranslation,
                                  burmeseSummary: finalBurmeseSummary.isEmpty ? finalTranslation : finalBurmeseSummary,
                                  englishSummary: finalEnglishSummary)
    }

    static func fallback(translation: String, sourceText: String) -> AIReplyTranslation {
        let trimmedTranslation = translation.trimmingCharacters(in: .whitespacesAndNewlines)
        let trimmedSource = sourceText.trimmingCharacters(in: .whitespacesAndNewlines)
        let burmeseSummary = fallbackSpeechSummary(trimmedTranslation)
        let englishSummary = fallbackSpeechSummary(trimmedSource)
        return AIReplyTranslation(translation: trimmedTranslation,
                                  burmeseSummary: burmeseSummary.isEmpty ? trimmedTranslation : burmeseSummary,
                                  englishSummary: englishSummary)
    }

    static func fallbackSpeechSummary(_ text: String) -> String {
        let withoutCodeBlocks = stripFencedCodeBlocks(text)
        let paragraphs = makeParagraphs(from: withoutCodeBlocks)
        guard let paragraph = paragraphs.first(where: { paragraph in
            !paragraph.isEmpty && paragraph.contains(where: \.isLetter)
        }) else {
            return ""
        }

        let strippedLines = paragraph.components(separatedBy: "\n").compactMap { line -> String? in
            let trimmed = line.trimmingCharacters(in: .whitespaces)
            if trimmed.isEmpty || trimmed.range(of: #"^[-*_]{3,}\s*$"#, options: .regularExpression) != nil {
                return nil
            }
            var cleaned = trimmed
            cleaned = cleaned.replacingOccurrences(of: #"\[([^\]]+)\]\([^)]+\)"#,
                                                   with: "$1",
                                                   options: .regularExpression)
            cleaned = cleaned.replacingOccurrences(of: #"^#{1,6}\s*"#,
                                                   with: "",
                                                   options: .regularExpression)
            cleaned = cleaned.replacingOccurrences(of: #"^[-*+]\s+"#,
                                                   with: "",
                                                   options: .regularExpression)
            cleaned = cleaned.replacingOccurrences(of: "`", with: "")
            return cleaned
        }
        let cleaned = strippedLines
            .joined(separator: " ")
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return "" }
        guard cleaned.count > maxSummaryCharacters else { return cleaned }

        let prefix = String(cleaned.prefix(maxSummaryCharacters))
        if let lastPunctuation = prefix.lastIndex(where: { ".!?။".contains($0) }) {
            let endIndex = prefix.index(after: lastPunctuation)
            let length = prefix.distance(from: prefix.startIndex, to: endIndex)
            if length >= minSummaryCharacters {
                return String(prefix[..<endIndex]).trimmingCharacters(in: .whitespacesAndNewlines)
            }
        }
        if let lastSpace = prefix.lastIndex(of: " "),
           prefix.distance(from: prefix.startIndex, to: lastSpace) >= minSummaryCharacters {
            return String(prefix[..<lastSpace]).trimmingCharacters(in: .whitespacesAndNewlines) + "…"
        }
        return prefix.trimmingCharacters(in: .whitespacesAndNewlines) + "…"
    }

    private static func makeParagraphs(from text: String) -> [String] {
        var paragraphs: [String] = []
        var current: [String] = []
        for rawLine in text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n") {
            let line = rawLine.trimmingCharacters(in: .whitespaces)
            if line.isEmpty {
                if !current.isEmpty {
                    paragraphs.append(current.joined(separator: "\n"))
                    current = []
                }
            } else {
                current.append(line)
            }
        }
        if !current.isEmpty {
            paragraphs.append(current.joined(separator: "\n"))
        }
        return paragraphs
    }

    private static func extractSection(_ tag: String, from text: String) -> String? {
        guard let openRange = text.range(of: "<\(tag)>", options: [.caseInsensitive]),
              let closeRange = text.range(of: "</\(tag)>",
                                           options: [.caseInsensitive],
                                           range: openRange.upperBound..<text.endIndex) else {
            return nil
        }
        return String(text[openRange.upperBound..<closeRange.lowerBound])
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func removeTagSections(_ tags: [String], from text: String) -> String {
        var result = text
        for tag in tags {
            guard let openRange = result.range(of: "<\(tag)>", options: [.caseInsensitive]),
                  let closeRange = result.range(of: "</\(tag)>",
                                                options: [.caseInsensitive],
                                                range: openRange.upperBound..<result.endIndex) else {
                continue
            }
            result.removeSubrange(openRange.lowerBound..<closeRange.upperBound)
        }
        return result.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func stripOuterCodeFence(_ raw: String) -> String {
        let trimmed = raw.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmed.hasPrefix("```"), trimmed.hasSuffix("```") else { return trimmed }
        guard let firstNewline = trimmed.firstIndex(of: "\n") else { return trimmed }
        var inner = String(trimmed[trimmed.index(after: firstNewline)...])
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard inner.hasSuffix("```") else { return trimmed }
        inner.removeLast(3)
        return inner.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private static func stripFencedCodeBlocks(_ text: String) -> String {
        var result: [String] = []
        var inFence = false
        for rawLine in text.components(separatedBy: .newlines) {
            let trimmedStart = rawLine.trimmingCharacters(in: .whitespaces)
            if trimmedStart.hasPrefix("```") || trimmedStart.hasPrefix("~~~") {
                inFence.toggle()
                continue
            }
            if !inFence {
                result.append(rawLine)
            }
        }
        return result.joined(separator: "\n")
    }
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
    
    static func translateAIReply(_ text: String) async throws -> AIReplyTranslation {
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
                let raw = try await service.translateToBurmeseWithSummary(trimmed)
                return AIReplyTranslationParser.parse(raw, sourceText: trimmed)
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
