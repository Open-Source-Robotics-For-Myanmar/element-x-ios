//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Foundation
import Speech
import Synchronization

final nonisolated class AppleSpeechEngine: BurmeseASRService, @unchecked Sendable {
    let kind: ASREngineKind = .appleSpeech
    private(set) var lastComputeReport: ComputeReport?
    
    private let localeIdentifier: String
    private var recognizer: SFSpeechRecognizer?
    private let cancelledLock = Mutex(false)
    private nonisolated(unsafe) var task: SFSpeechRecognitionTask?
    
    init(localeIdentifier: String = "en-US") {
        self.localeIdentifier = localeIdentifier
    }
    
    func prepare() async throws {
        let status = await withCheckedContinuation { continuation in
            SFSpeechRecognizer.requestAuthorization { status in
                continuation.resume(returning: status)
            }
        }
        guard status == .authorized else {
            throw ASRError.speechPermissionDenied
        }
        
        guard let recognizer = SFSpeechRecognizer(locale: Locale(identifier: localeIdentifier)), recognizer.isAvailable else {
            throw ASRError.recognizerUnavailable
        }
        guard recognizer.supportsOnDeviceRecognition else {
            throw ASRError.onDeviceRecognitionUnsupported
        }
        
        cancelledLock.withLock { $0 = false }
        self.recognizer = recognizer
    }
    
    func transcribe(audioURL: URL) async throws -> String {
        guard let recognizer else {
            throw ASRError.recognizerUnavailable
        }
        
        let start = ComputeUsageMonitor.sample()
        let signpostID = ComputeUsageMonitor.signposter.makeSignpostID()
        let interval = ComputeUsageMonitor.signposter.beginInterval("AppleSpeechTranscribe", id: signpostID, "engine")
        defer { ComputeUsageMonitor.signposter.endInterval("AppleSpeechTranscribe", interval) }
        
        let text: String = try await withCheckedThrowingContinuation { continuation in
            let request = SFSpeechURLRecognitionRequest(url: audioURL)
            request.requiresOnDeviceRecognition = true
            request.shouldReportPartialResults = false
            request.taskHint = .dictation
            request.addsPunctuation = true
            
            let resumeOnce = ResumeOnce(continuation)
            
            let recognitionTask = recognizer.recognitionTask(with: request) { result, error in
                if let error {
                    resumeOnce.resume(throwing: error)
                    return
                }
                guard let result else { return }
                if result.isFinal {
                    resumeOnce.resume(returning: result.bestTranscription.formattedString)
                }
            }
            
            task = recognitionTask
            let wasCancelled = cancelledLock.withLock { $0 }
            
            if wasCancelled {
                recognitionTask.cancel()
                resumeOnce.resume(throwing: ASRError.cancelled)
            }
        }
        
        let end = ComputeUsageMonitor.sample()
        let report = ComputeReport(engine: "Apple Speech",
                                   model: "en-US on-device",
                                   modelSource: "iOS Speech framework",
                                   computeUnits: "Apple on-device speech recognizer",
                                   cpuPercent: ComputeUsageMonitor.cpuPercent(from: start, to: end),
                                   peakMemoryMB: max(start.memoryMB, end.memoryMB),
                                   wallSeconds: end.wall.timeIntervalSince(start.wall),
                                   encodingSeconds: nil,
                                   decodingSeconds: nil,
                                   fullPipelineSeconds: nil,
                                   realTimeFactor: nil,
                                   tokensPerSecond: nil)
        lastComputeReport = report
        ComputeUsageMonitor.log(report)
        
        return text
    }
    
    func translateToEnglish(_ text: String) async throws -> String {
        // Apple Speech already recognizes English on device.
        text
    }
    
    func translateToBurmese(_ text: String) async throws -> String {
        // Apple Speech is on-device English recognition only; Burmese translation uses a cloud provider.
        throw ASRError.burmeseTranslationAPIKeyMissing
    }
    
    func translateToBurmeseWithSummary(_ text: String) async throws -> String {
        // Apple Speech is on-device English recognition only; Burmese translation uses a cloud provider.
        throw ASRError.burmeseTranslationAPIKeyMissing
    }

    func cancel() {
        cancelledLock.withLock { $0 = true }
        let currentTask = task
        task = nil
        currentTask?.cancel()
    }
}

private final nonisolated class ResumeOnce: @unchecked Sendable {
    private let lock = NSLock()
    private var finished = false
    private let continuation: CheckedContinuation<String, Error>
    
    init(_ continuation: CheckedContinuation<String, Error>) {
        self.continuation = continuation
    }
    
    func resume(returning value: String) {
        lock.lock()
        defer { lock.unlock() }
        guard !finished else { return }
        finished = true
        continuation.resume(returning: value)
    }
    
    func resume(throwing error: Error) {
        lock.lock()
        defer { lock.unlock() }
        guard !finished else { return }
        finished = true
        continuation.resume(throwing: error)
    }
}
