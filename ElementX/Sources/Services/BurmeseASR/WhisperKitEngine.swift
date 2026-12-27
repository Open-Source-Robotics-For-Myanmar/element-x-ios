//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import CoreML
import Foundation

#if canImport(WhisperKit)
import WhisperKit
#endif

nonisolated enum WhisperComputePreference: String, CaseIterable, Identifiable {
    case neuralEngine = "CPU + Neural Engine"
    case cpuAndGPU = "CPU + GPU"
    
    var id: String { rawValue }
}

/// Progress update emitted while a model is compiled or loaded.
/// CoreML does not report exact compile progress, so stages report bounds and the
/// UI smooths a percentage between `lowerBound` and `upperBound`.
nonisolated struct ModelLoadUpdate: Sendable {
    let stage: String
    let lowerBound: Double
    let upperBound: Double
    let fraction: Double?
    
    init(stage: String, lowerBound: Double, upperBound: Double, fraction: Double? = nil) {
        self.stage = stage
        self.lowerBound = lowerBound
        self.upperBound = upperBound
        self.fraction = fraction
    }
}

final nonisolated class WhisperKitEngine: BurmeseASRService, @unchecked Sendable {
    let kind: ASREngineKind = .whisperKit
    
    private let modelName: String
    private let computePreference: WhisperComputePreference
    private let bundledModelFolder: String?
    private(set) var isModelLoaded = false
    private(set) var lastComputeReport: ComputeReport?
    
    #if canImport(WhisperKit)
    private var pipe: WhisperKit?
    #endif
    
    init(modelName: String = "openai_whisper-large-v3_947MB",
         computePreference: WhisperComputePreference = .neuralEngine,
         bundledModelFolder: String? = nil) {
        self.modelName = modelName
        self.computePreference = computePreference
        self.bundledModelFolder = bundledModelFolder
    }
    
    func prepare() async throws {
        try await loadModel()
    }
    
    /// Loads the model independently of recording. `onProgress` may be called
    /// from a background thread and hops to the main actor in the caller.
    func loadModel(onProgress: (@Sendable (ModelLoadUpdate) -> Void)? = nil) async throws {
        #if canImport(WhisperKit)
        if pipe != nil {
            isModelLoaded = true
            onProgress?(ModelLoadUpdate(stage: "Model ready", lowerBound: 1, upperBound: 1, fraction: 1))
            return
        }
        
        let options = Self.computeOptions(for: computePreference)
        let folderPath: String
        let progressOffset: Double
        let progressScale: Double
        
        if let bundledModelFolder {
            folderPath = bundledModelFolder
            progressOffset = 0
            progressScale = 1
        } else {
            progressOffset = 0.5
            progressScale = 0.5
            onProgress?(ModelLoadUpdate(stage: "Downloading model from HuggingFace",
                                        lowerBound: 0,
                                        upperBound: 0.5,
                                        fraction: 0))
            let downloaded = try await WhisperKit.download(variant: modelName) { progress in
                let fraction = max(0, min(1, progress.fractionCompleted))
                onProgress?(ModelLoadUpdate(stage: "Downloading model from HuggingFace",
                                            lowerBound: 0,
                                            upperBound: 0.5,
                                            fraction: fraction * 0.5))
            }
            folderPath = downloaded.path
        }
        
        let config = WhisperKitConfig(model: modelName,
                                      modelFolder: folderPath,
                                      computeOptions: options,
                                      verbose: false,
                                      logLevel: .error,
                                      prewarm: false,
                                      load: false,
                                      download: false)
        
        let loaded = try await StagedWhisperKit(config,
                                                progressOffset: progressOffset,
                                                progressScale: progressScale)
        loaded.setProgressHandler(onProgress)
        loaded.modelStateCallback = { _, state in
            if state == .loading {
                onProgress?(ModelLoadUpdate(stage: "Preparing model...",
                                            lowerBound: progressOffset + 0.005 * progressScale,
                                            upperBound: progressOffset + 0.02 * progressScale))
            }
        }
        
        do {
            try await loaded.loadModels()
            try Task.checkCancellation()
        } catch {
            await loaded.unloadModels()
            throw error
        }
        
        pipe = loaded
        isModelLoaded = true
        onProgress?(ModelLoadUpdate(stage: "Model ready", lowerBound: 1, upperBound: 1, fraction: 1))
        MXLog.info("Burmese ASR model loaded: \(modelName) source=\(modelSource) units=\(unitsDescription)")
        #else
        throw ASRError.whisperKitNotLinked
        #endif
    }
    
    func transcribe(audioURL: URL) async throws -> String {
        #if canImport(WhisperKit)
        let signpostID = ComputeUsageMonitor.signposter.makeSignpostID()
        let state = ComputeUsageMonitor.signposter.beginInterval("WhisperKitTranscribe", id: signpostID, "model")
        defer { ComputeUsageMonitor.signposter.endInterval("WhisperKitTranscribe", state) }
        
        let start = ComputeUsageMonitor.sample()
        var peakMemoryMB = start.memoryMB
        
        try await prepare()
        peakMemoryMB = max(peakMemoryMB, ComputeUsageMonitor.sample().memoryMB)
        
        guard let pipe else {
            throw ASRError.whisperKitNotLinked
        }
        
        let options = DecodingOptions(task: .transcribe,
                                      language: "my",
                                      skipSpecialTokens: true)
        let results = try await pipe.transcribe(audioPath: audioURL.path,
                                                decodeOptions: options)
        let end = ComputeUsageMonitor.sample()
        peakMemoryMB = max(peakMemoryMB, end.memoryMB)
        
        let timings = results.map(\.timings).last
        let report = ComputeReport(engine: "WhisperKit",
                                   model: modelName,
                                   modelSource: modelSource,
                                   computeUnits: unitsDescription,
                                   cpuPercent: ComputeUsageMonitor.cpuPercent(from: start, to: end),
                                   peakMemoryMB: peakMemoryMB,
                                   wallSeconds: end.wall.timeIntervalSince(start.wall),
                                   encodingSeconds: timings?.encoding,
                                   decodingSeconds: timings?.decodingPredictions,
                                   fullPipelineSeconds: timings?.fullPipeline,
                                   realTimeFactor: timings?.realTimeFactor,
                                   tokensPerSecond: timings?.tokensPerSecond)
        lastComputeReport = report
        ComputeUsageMonitor.log(report)
        
        return TranscriptionUtilities.mergeTranscriptionResults(results).text
        #else
        throw ASRError.whisperKitNotLinked
        #endif
    }
    
    func cancel() {
        #if canImport(WhisperKit)
        pipe?.clearState()
        #endif
    }
    
    private var modelSource: String {
        bundledModelFolder == nil ? "downloaded-cache" : "app-bundle"
    }
    
    private var unitsDescription: String {
        switch computePreference {
        case .neuralEngine:
            return "Mel: CPU | Encoder: CPU+ANE | Decoder: CPU+ANE"
        case .cpuAndGPU:
            return "Mel: CPU | Encoder: CPU+GPU | Decoder: CPU+GPU"
        }
    }
    
    #if canImport(WhisperKit)
    private static func computeOptions(for preference: WhisperComputePreference) -> ModelComputeOptions {
        switch preference {
        case .neuralEngine:
            return ModelComputeOptions(melCompute: .cpuOnly,
                                       audioEncoderCompute: .cpuAndNeuralEngine,
                                       textDecoderCompute: .cpuAndNeuralEngine)
        case .cpuAndGPU:
            return ModelComputeOptions(melCompute: .cpuOnly,
                                       audioEncoderCompute: .cpuAndGPU,
                                       textDecoderCompute: .cpuAndGPU)
        }
    }
    #endif
}

#if canImport(WhisperKit)
/// Reports per-component loading stages by overriding WhisperKit's open
/// `loadModelComponents` / `loadTokenizerIfNeeded` hooks.
private final nonisolated class StagedWhisperKit: WhisperKit, @unchecked Sendable {
    private let progressLock = NSLock()
    private var progressHandler: (@Sendable (ModelLoadUpdate) -> Void)?
    private let progressOffset: Double
    private let progressScale: Double
    
    init(_ config: WhisperKitConfig, progressOffset: Double, progressScale: Double) async throws {
        self.progressOffset = progressOffset
        self.progressScale = progressScale
        try await super.init(config)
    }
    
    func setProgressHandler(_ handler: (@Sendable (ModelLoadUpdate) -> Void)?) {
        progressLock.lock()
        progressHandler = handler
        progressLock.unlock()
    }
    
    private func report(stage: String, lower: Double, upper: Double) {
        let mappedLower = progressOffset + max(0, min(1, lower)) * progressScale
        let mappedUpper = progressOffset + max(0, min(1, upper)) * progressScale
        progressLock.lock()
        let handler = progressHandler
        progressLock.unlock()
        handler?(ModelLoadUpdate(stage: stage,
                                 lowerBound: mappedLower,
                                 upperBound: mappedUpper))
    }
    
    override func loadModelComponents(prewarmMode: Bool) async throws {
        guard let path = modelFolder else {
            throw WhisperError.modelsUnavailable("Model folder is not set.")
        }
        
        let logmelURL = ModelUtilities.detectModelURL(inFolder: path, named: "MelSpectrogram")
        let encoderURL = ModelUtilities.detectModelURL(inFolder: path, named: "AudioEncoder")
        let decoderURL = ModelUtilities.detectModelURL(inFolder: path, named: "TextDecoder")
        
        for item in [logmelURL, encoderURL, decoderURL] where !FileManager.default.fileExists(atPath: item.path) {
            throw WhisperError.modelsUnavailable("Model file not found at \(item.path)")
        }
        
        if let featureExtractor = featureExtractor as? WhisperMLModel {
            report(stage: "Loading mel spectrogram", lower: 0.02, upper: 0.10)
            try await featureExtractor.loadModel(at: logmelURL,
                                                 computeUnits: modelCompute.melCompute,
                                                 prewarmMode: prewarmMode)
        }
        
        if let textDecoder = textDecoder as? WhisperMLModel {
            report(stage: "Loading text decoder", lower: 0.10, upper: 0.55)
            try await textDecoder.loadModel(at: decoderURL,
                                            computeUnits: modelCompute.textDecoderCompute,
                                            prewarmMode: prewarmMode)
        }
        
        if let audioEncoder = audioEncoder as? WhisperMLModel {
            report(stage: "Loading audio encoder", lower: 0.55, upper: 0.88)
            try await audioEncoder.loadModel(at: encoderURL,
                                             computeUnits: modelCompute.audioEncoderCompute,
                                             prewarmMode: prewarmMode)
        }
    }
    
    override func loadTokenizerIfNeeded() async throws {
        report(stage: "Loading tokenizer", lower: 0.88, upper: 0.98)
        try await super.loadTokenizerIfNeeded()
    }
}
#endif
