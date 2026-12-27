//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Combine
import Foundation

@MainActor
final class BurmeseASRController: ObservableObject {
    enum State: Equatable {
        case idle
        case requestingPermission
        case recording
        case transcribing
        case preview
        case error(String)
    }
    
    @Published var selectedModel: ASRModel = .appleSpeech {
        didSet {
            guard oldValue != selectedModel else { return }
            UserDefaults.standard.set(selectedModel.rawValue, forKey: Self.selectedModelKey)
            invalidateModel()
        }
    }
    
    @Published var computePreference: WhisperComputePreference = .neuralEngine {
        didSet {
            if oldValue != computePreference {
                invalidateModel()
            }
        }
    }
    
    @Published var transcript = ""
    @Published private(set) var state: State = .idle
    @Published private(set) var lastLatency: TimeInterval?
    @Published private(set) var lastEngine: ASREngineKind?
    @Published private(set) var computeReport: ComputeReport?
    @Published private(set) var isModelLoaded = false
    @Published private(set) var isModelLoading = false
    @Published private(set) var modelLoadProgress: Double = 0
    @Published private(set) var modelLoadStage = ""
    @Published private(set) var modelLoadError: String?
    @Published private(set) var hasGeminiKey = false
    @Published private(set) var audioLevel: Float = 0
    @Published private(set) var waveformSamples: [Float] = []
    
    private let recorder = BurmeseAudioRecorder()
    private var engine: BurmeseASRService?
    private var engineKind: ASREngineKind?
    private var transcribeTask: Task<Void, Never>?
    private var modelLoadTask: Task<Void, Never>?
    private var meteringTimer: Timer?
    private var modelProgressTimer: Timer?
    private var loadGeneration = 0
    private var stageFloor: Double = 0
    private var stageCeiling: Double = 1
    private var stageStartedAt = Date()
    private var hasExactLoadFraction = false
    
    static let waveformSampleCount = 36
    private static let selectedModelKey = "selectedASRModel"
    
    init() {
        hasGeminiKey = !GeminiKeyStore.load().isEmpty
        if let stored = UserDefaults.standard.string(forKey: Self.selectedModelKey),
           let model = ASRModel(rawValue: stored) {
            selectedModel = model
        } else if let legacy = UserDefaults.standard.string(forKey: "selectedWhisperModel") {
            if legacy.contains("small") {
                selectedModel = .whisperSmall
            } else if legacy.contains("626") || legacy.contains("947") {
                selectedModel = .whisperLargeV3
            }
        }
    }
    
    private static func bundledModelPath(named name: String) -> String? {
        guard let folder = Bundle.main.resourceURL?
            .appendingPathComponent("Models", isDirectory: true)
            .appendingPathComponent(name, isDirectory: true) else {
            return nil
        }
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(atPath: folder.path, isDirectory: &isDirectory),
              isDirectory.boolValue else {
            return nil
        }
        return folder.path
    }
    
    var isRecording: Bool {
        state == .recording
    }
    
    var isTranscribing: Bool {
        state == .requestingPermission || state == .transcribing
    }
    
    var isBusy: Bool {
        isTranscribing || isModelLoading
    }
    
    /// Record is enabled when ready, and while recording so the same button stops it.
    var canRecord: Bool {
        if isRecording {
            return true
        }
        if isTranscribing || isModelLoading {
            return false
        }
        if selectedModel.requiresModelLoad {
            return isModelLoaded
        }
        if selectedModel == .geminiTranscribe {
            return hasGeminiKey
        }
        return true
    }
    
    var modelLoadPercent: Int {
        max(0, min(100, Int((modelLoadProgress * 100).rounded())))
    }
    
    var transcribingMessage: String {
        switch selectedModel {
        case .appleSpeech:
            return UntranslatedL10n.screenBurmeseAsrStatusTranscribingApple
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrStatusTranscribingGemini
        case .whisperLargeV3, .whisperSmall:
            return UntranslatedL10n.screenBurmeseAsrStatusTranscribingOnDevice
        }
    }
    
    var statusText: String {
        if isModelLoading {
            return "\(UntranslatedL10n.screenBurmeseAsrStatusLoadingModel) \(modelLoadPercent)% · \(modelLoadStage)"
        }
        switch state {
        case .idle:
            if selectedModel.requiresModelLoad {
                if !isModelLoaded {
                    return modelLoadError == nil
                        ? UntranslatedL10n.screenBurmeseAsrStatusModelNotLoaded
                        : UntranslatedL10n.screenBurmeseAsrStatusModelLoadFailed
                }
            } else if selectedModel == .geminiTranscribe, !hasGeminiKey {
                return UntranslatedL10n.screenBurmeseAsrStatusGeminiKeyMissing
            }
            return UntranslatedL10n.screenBurmeseAsrStatusReady
        case .requestingPermission:
            return UntranslatedL10n.screenBurmeseAsrStatusRequestingPermission
        case .recording:
            return UntranslatedL10n.screenBurmeseAsrStatusRecording
        case .transcribing:
            return transcribingMessage
        case .preview:
            return UntranslatedL10n.screenBurmeseAsrStatusTranscriptReady
        case .error(let message):
            return message
        }
    }
    
    func resetForPresentation() {
        cancel()
        transcript = ""
        lastLatency = nil
        lastEngine = nil
        waveformSamples = []
    }
    
    func toggleRecording() {
        if state == .recording {
            stopRecording()
        } else if canRecord {
            startRecording()
        }
    }
    
    func startRecording() {
        transcribeTask?.cancel()
        transcribeTask = nil
        engine?.cancel()
        transcript = ""
        lastLatency = nil
        lastEngine = nil
        state = .requestingPermission
        
        Task { [weak self] in
            guard let self else { return }
            let granted = await self.recorder.requestPermission()
            guard granted else {
                self.state = .error(ASRError.microphonePermissionDenied.localizedDescription)
                return
            }
            
            do {
                _ = try self.recorder.start()
                self.waveformSamples = Array(repeating: 0, count: Self.waveformSampleCount)
                self.startMetering()
                self.state = .recording
            } catch {
                self.state = .error(error.localizedDescription)
            }
        }
    }
    
    func stopRecording() {
        guard state == .recording,
              let audioURL = recorder.stop() else {
            return
        }
        stopMetering()
        
        let model = selectedModel
        state = .transcribing
        let startedAt = Date()
        
        transcribeTask = Task { [weak self] in
            guard let self else { return }
            defer {
                self.computeReport = self.engine?.lastComputeReport
                self.isModelLoaded = model.requiresModelLoad
                    ? (self.engine?.isModelLoaded ?? false)
                    : false
                try? FileManager.default.removeItem(at: audioURL)
            }
            do {
                let service = self.service(for: model)
                try await service.prepare()
                let rawText = try await service.transcribe(audioURL: audioURL)
                try Task.checkCancellation()
                
                let cleaned = TranscriptPostProcessor.clean(rawText)
                self.transcript = cleaned
                self.lastLatency = Date().timeIntervalSince(startedAt)
                self.lastEngine = service.kind
                
                guard !cleaned.isEmpty else {
                    self.state = .error(ASRError.noTranscript.localizedDescription)
                    return
                }
                self.state = .preview
            } catch is CancellationError {
                self.state = .idle
            } catch {
                if Task.isCancelled || (error as? ASRError) == .cancelled {
                    self.state = .idle
                    return
                }
                self.state = .error(error.localizedDescription)
            }
        }
    }
    
    func loadModel() {
        guard selectedModel.requiresModelLoad,
              !isModelLoaded,
              !isModelLoading,
              !isRecording,
              !isTranscribing else {
            return
        }
        
        invalidateModel()
        let generation = loadGeneration
        modelLoadError = nil
        isModelLoading = true
        modelLoadProgress = 0.01
        modelLoadStage = "Preparing model..."
        stageFloor = 0.01
        stageCeiling = 0.04
        stageStartedAt = Date()
        hasExactLoadFraction = false
        startModelProgressTimer()
        
        let model = selectedModel
        modelLoadTask = Task { [weak self] in
            guard let self else { return }
            do {
                let service = self.service(for: model)
                if let whisper = service as? WhisperKitEngine {
                    try await whisper.loadModel { [weak self] update in
                        Task { @MainActor [weak self] in
                            self?.applyLoadUpdate(update, generation: generation)
                        }
                    }
                } else {
                    try await service.prepare()
                }
                try Task.checkCancellation()
                self.finishModelLoadSuccess(generation: generation)
            } catch is CancellationError {
                self.finishModelLoadCancelled(generation: generation)
            } catch {
                if Task.isCancelled || (error as? ASRError) == .cancelled {
                    self.finishModelLoadCancelled(generation: generation)
                } else {
                    self.finishModelLoadFailure(error, generation: generation)
                }
            }
        }
    }
    
    func cancelModelLoad() {
        guard isModelLoading else { return }
        invalidateModel()
    }
    
    func cancel() {
        if isModelLoading {
            invalidateModel()
        }
        transcribeTask?.cancel()
        transcribeTask = nil
        engine?.cancel()
        stopMetering()
        waveformSamples = []
        audioLevel = 0
        if state == .recording {
            recorder.cancel()
        }
        state = .idle
    }
    
    func unloadModel() {
        guard !isBusy, !isRecording, selectedModel.requiresModelLoad else { return }
        invalidateModel()
        computeReport = nil
        MXLog.info("Burmese ASR model unloaded")
    }
    
    @discardableResult
    func saveGeminiKey(_ value: String) -> Bool {
        guard !isBusy, !isRecording else { return false }
        let saved = GeminiKeyStore.save(value)
        hasGeminiKey = !GeminiKeyStore.load().isEmpty
        return saved
    }
    
    func removeGeminiKey() {
        guard !isBusy, !isRecording else { return }
        GeminiKeyStore.delete()
        hasGeminiKey = false
    }
    
    private func service(for model: ASRModel) -> BurmeseASRService {
        let kind: ASREngineKind
        switch model {
        case .appleSpeech:
            kind = .appleSpeech
        case .whisperLargeV3, .whisperSmall:
            kind = .whisperKit
        case .geminiTranscribe:
            kind = .gemini
        }
        if let engine, engineKind == kind {
            return engine
        }
        let created: BurmeseASRService
        switch model {
        case .appleSpeech:
            created = AppleSpeechEngine(localeIdentifier: "en-US")
        case .whisperLargeV3, .whisperSmall:
            let folderName = model.whisperFolderName ?? ""
            created = WhisperKitEngine(modelName: folderName,
                                       computePreference: computePreference,
                                       bundledModelFolder: Self.bundledModelPath(named: folderName))
        case .geminiTranscribe:
            created = GeminiEngine()
        }
        engine = created
        engineKind = kind
        return created
    }
    
    private func invalidateModel() {
        loadGeneration += 1
        modelLoadTask?.cancel()
        modelLoadTask = nil
        stopModelProgressTimer()
        engine?.cancel()
        engine = nil
        engineKind = nil
        isModelLoaded = false
        isModelLoading = false
        modelLoadProgress = 0
        modelLoadStage = ""
        modelLoadError = nil
        hasExactLoadFraction = false
    }
    
    private func applyLoadUpdate(_ update: ModelLoadUpdate, generation: Int) {
        guard generation == loadGeneration, isModelLoading else { return }
        
        if let fraction = update.fraction {
            hasExactLoadFraction = true
            modelLoadStage = update.stage
            modelLoadProgress = max(modelLoadProgress, max(0, min(1, fraction)))
            return
        }
        
        hasExactLoadFraction = false
        let isNewStage = update.stage != modelLoadStage || update.lowerBound >= stageCeiling
        if isNewStage {
            modelLoadStage = update.stage
            stageFloor = max(modelLoadProgress, max(0, min(1, update.lowerBound)))
            stageCeiling = max(stageFloor + 0.01, max(0, min(1, update.upperBound)))
            stageStartedAt = Date()
            modelLoadProgress = max(modelLoadProgress, stageFloor)
        } else if modelLoadProgress < update.lowerBound {
            modelLoadProgress = update.lowerBound
        }
    }
    
    private func tickModelProgress() {
        guard isModelLoading, !hasExactLoadFraction else { return }
        let elapsed = Date().timeIntervalSince(stageStartedAt)
        let span = max(0.0001, stageCeiling - stageFloor)
        let eased = 1 - exp(-elapsed / 2.5)
        let target = stageFloor + span * eased * 0.95
        let capped = min(target, stageCeiling - 0.0005, 0.995)
        if capped > modelLoadProgress {
            modelLoadProgress = capped
        }
    }
    
    private func finishModelLoadSuccess(generation: Int) {
        guard generation == loadGeneration else { return }
        stopModelProgressTimer()
        isModelLoading = false
        isModelLoaded = true
        modelLoadError = nil
        modelLoadProgress = 1
        modelLoadStage = "Model ready"
        computeReport = engine?.lastComputeReport
    }
    
    private func finishModelLoadFailure(_ error: Error, generation: Int) {
        guard generation == loadGeneration else { return }
        stopModelProgressTimer()
        isModelLoading = false
        isModelLoaded = false
        modelLoadProgress = 0
        modelLoadStage = ""
        modelLoadError = error.localizedDescription
        engine = nil
        engineKind = nil
    }
    
    private func finishModelLoadCancelled(generation: Int) {
        guard generation == loadGeneration else { return }
        stopModelProgressTimer()
        isModelLoading = false
        isModelLoaded = false
        modelLoadProgress = 0
        modelLoadStage = ""
        modelLoadError = nil
        engine = nil
        engineKind = nil
    }
    
    private func startModelProgressTimer() {
        stopModelProgressTimer()
        let timer = Timer.scheduledTimer(withTimeInterval: 0.1, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickModelProgress()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        modelProgressTimer = timer
    }
    
    private func stopModelProgressTimer() {
        modelProgressTimer?.invalidate()
        modelProgressTimer = nil
    }
    
    private func startMetering() {
        stopMetering()
        let timer = Timer.scheduledTimer(withTimeInterval: 0.06, repeats: true) { [weak self] _ in
            Task { @MainActor [weak self] in
                self?.tickMetering()
            }
        }
        RunLoop.main.add(timer, forMode: .common)
        meteringTimer = timer
    }
    
    private func tickMetering() {
        let level = recorder.currentLevel()
        audioLevel = level
        waveformSamples.append(level)
        if waveformSamples.count > Self.waveformSampleCount {
            waveformSamples.removeFirst(waveformSamples.count - Self.waveformSampleCount)
        }
    }
    
    private func stopMetering() {
        meteringTimer?.invalidate()
        meteringTimer = nil
        audioLevel = 0
    }
}
