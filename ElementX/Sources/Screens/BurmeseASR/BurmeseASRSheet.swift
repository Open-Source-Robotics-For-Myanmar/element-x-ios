//
// Copyright 2026 Open Source Robotics For Myanmar
//
// SPDX-License-Identifier: AGPL-3.0-only
// Please see LICENSE files in the repository root for full details.
//

import Compound
import SwiftUI

struct BurmeseASRSheet: View {
    @ObservedObject var controller: BurmeseASRController
    let onInsertTranscript: (String) -> Void
    
    @Environment(\.dismiss) private var dismiss
    @State private var geminiKeyInput = ""
    @State private var geminiKeyMessage: String?
    
    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    modelSection
                    recorderSection
                    statusSection
                }
                .padding(.horizontal, 16)
                .padding(.vertical, 14)
            }
            .scrollDismissesKeyboard(.interactively)
        }
        .background(Color.compound.bgCanvasDefault)
        .presentationDetents([.large])
        .presentationDragIndicator(.visible)
        .onChange(of: controller.state) { _, newState in
            guard newState == .preview, !controller.transcript.isEmpty else { return }
            let text = controller.transcript
            onInsertTranscript(text)
            dismiss()
        }
    }
    
    private var header: some View {
        HStack(spacing: 12) {
            Text(UntranslatedL10n.screenBurmeseAsrTitle)
                .font(.compound.headingSMSemibold)
                .foregroundStyle(.compound.textPrimary)
            Spacer()
            Button {
                controller.cancel()
                dismiss()
            } label: {
                CompoundIcon(\.close, size: .medium, relativeTo: .compound.headingLG)
                    .foregroundStyle(.compound.iconPrimary)
                    .padding(8)
            }
            .accessibilityLabel(L10n.actionClose)
        }
        .padding(.horizontal, 16)
        .padding(.vertical, 10)
    }
    
    private var modelSection: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(UntranslatedL10n.screenBurmeseAsrModel)
            
            Picker(UntranslatedL10n.screenBurmeseAsrModel, selection: $controller.selectedModel) {
                ForEach(ASRModel.allCases) { model in
                    Text(model.title).tag(model)
                }
            }
            .pickerStyle(.menu)
            .tint(.compound.iconAccentTertiary)
            .disabled(controller.isRecording || controller.isBusy)
            
            Text(controller.selectedModel.detail)
                .font(.compound.bodySM)
                .foregroundStyle(.compound.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            
            if controller.selectedModel.requiresModelLoad {
                localModelControls
            } else if controller.selectedModel == .geminiTranscribe {
                geminiKeyControls
            } else {
                appleSpeechControls
            }
        }
        .padding(14)
        .background(Color.compound.bgSubtleSecondary, in: RoundedRectangle(cornerRadius: 16))
    }
    
    private var localModelControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(UntranslatedL10n.screenBurmeseAsrComputeUnits)
            
            Picker(UntranslatedL10n.screenBurmeseAsrComputeUnits, selection: $controller.computePreference) {
                ForEach(WhisperComputePreference.allCases) { preference in
                    Text(preference.rawValue).tag(preference)
                }
            }
            .pickerStyle(.segmented)
            .disabled(controller.isBusy)
            
            if controller.isModelLoading {
                VStack(alignment: .leading, spacing: 6) {
                    ProgressView(value: controller.modelLoadProgress)
                        .tint(.compound.iconAccentTertiary)
                    Text("\(controller.modelLoadPercent)% · \(controller.modelLoadStage)")
                        .font(.compound.bodyXS)
                        .foregroundStyle(.compound.textSecondary)
                }
                Button(L10n.actionCancel) {
                    controller.cancelModelLoad()
                }
                .buttonStyle(.compound(.secondary, size: .medium))
            } else if controller.isModelLoaded {
                Label(UntranslatedL10n.screenBurmeseAsrModelReady, icon: \.checkCircle)
                    .font(.compound.bodySMSemibold)
                    .foregroundStyle(.compound.textPrimary)
                Button(UntranslatedL10n.screenBurmeseAsrUnloadModel) {
                    controller.unloadModel()
                }
                .buttonStyle(.compound(.secondary, size: .medium))
                .disabled(controller.isBusy || controller.isRecording)
            } else {
                Button(UntranslatedL10n.screenBurmeseAsrLoadModel) {
                    controller.loadModel()
                }
                .buttonStyle(.compound(.primary, size: .medium))
                .disabled(controller.isBusy || controller.isRecording)
            }
            
            if let error = controller.modelLoadError {
                Text(error)
                    .font(.compound.bodyXS)
                    .foregroundStyle(.compound.textCriticalPrimary)
                    .fixedSize(horizontal: false, vertical: true)
            }
            
            Text(UntranslatedL10n.screenBurmeseAsrCoremlProgressHint)
                .font(.compound.bodyXS)
                .foregroundStyle(.compound.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    
    private var appleSpeechControls: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label(UntranslatedL10n.screenBurmeseAsrModelAppleTitle, icon: \.micOn)
                .font(.compound.bodySMSemibold)
                .foregroundStyle(.compound.textPrimary)
            Text(UntranslatedL10n.screenBurmeseAsrAppleInfo)
                .font(.compound.bodyXS)
                .foregroundStyle(.compound.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    
    private var geminiKeyControls: some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(UntranslatedL10n.screenBurmeseAsrGeminiApiKey)
            
            HStack(spacing: 8) {
                CompoundIcon(controller.hasGeminiKey ? \.checkCircle : \.key,
                             size: .small,
                             relativeTo: .compound.bodyMD)
                    .foregroundStyle(controller.hasGeminiKey ? .compound.iconSuccessPrimary : .compound.iconSecondary)
                Text(controller.hasGeminiKey ? UntranslatedL10n.screenBurmeseAsrGeminiKeySaved : UntranslatedL10n.screenBurmeseAsrGeminiKeyMissing)
                    .font(.compound.bodySMSemibold)
                    .foregroundStyle(.compound.textPrimary)
                Spacer()
                if controller.hasGeminiKey {
                    Button(L10n.actionRemove) {
                        controller.removeGeminiKey()
                        geminiKeyMessage = nil
                    }
                    .buttonStyle(.compound(.secondary, size: .small))
                    .disabled(controller.isBusy || controller.isRecording)
                }
            }
            
            HStack(spacing: 8) {
                SecureField(UntranslatedL10n.screenBurmeseAsrGeminiKeyPlaceholder, text: $geminiKeyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.compound.bodyMD)
                    .padding(8)
                    .background(Color.compound.bgCanvasDefault, in: RoundedRectangle(cornerRadius: 8))
                    .disabled(controller.isBusy || controller.isRecording)
                
                Button(L10n.actionSave) {
                    let saved = controller.saveGeminiKey(geminiKeyInput)
                    if saved {
                        geminiKeyInput = ""
                        geminiKeyMessage = UntranslatedL10n.screenBurmeseAsrGeminiSavedMessage
                    } else {
                        geminiKeyMessage = UntranslatedL10n.screenBurmeseAsrGeminiSaveFailed
                    }
                }
                .buttonStyle(.compound(.primary, size: .small))
                .disabled(controller.isBusy || controller.isRecording)
            }
            
            if let geminiKeyMessage {
                Text(geminiKeyMessage)
                    .font(.compound.bodyXS)
                    .foregroundStyle(.compound.textSecondary)
            }
            
            if let apiKeyURL = URL(string: "https://aistudio.google.com/apikey") {
                Link(destination: apiKeyURL) {
                    Text(UntranslatedL10n.screenBurmeseAsrGeminiGetKey)
                        .font(.compound.bodySMSemibold)
                }
            }
            
            Text(UntranslatedL10n.screenBurmeseAsrGeminiFreeTierHint)
                .font(.compound.bodyXS)
                .foregroundStyle(.compound.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
        }
    }
    
    private var recorderSection: some View {
        VStack(alignment: .leading, spacing: 8) {
            GeometryReader { geometry in
                let spacing: CGFloat = 10
                let buttonWidth = max(72, (geometry.size.width - spacing) * 0.25)
                
                HStack(spacing: spacing) {
                    Button {
                        controller.toggleRecording()
                    } label: {
                        VStack(spacing: 2) {
                            Image(systemName: controller.isRecording ? "stop.circle.fill" : "mic.circle.fill")
                                .font(.title3)
                            Text(controller.isRecording ? UntranslatedL10n.screenBurmeseAsrStop : UntranslatedL10n.screenBurmeseAsrRecord)
                                .font(.compound.bodyXSSemibold)
                                .lineLimit(1)
                                .minimumScaleFactor(0.75)
                        }
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                    }
                    .buttonStyle(.compound(.primary, size: .medium))
                    .disabled(!controller.canRecord)
                    .frame(width: buttonWidth, height: geometry.size.height)
                    .accessibilityLabel(controller.isRecording ? UntranslatedL10n.screenBurmeseAsrStopAndTranscribe : UntranslatedL10n.screenBurmeseAsrStartRecording)
                    
                    if showsWaveform {
                        BurmeseASRWaveformView(mode: waveMode)
                            .frame(maxWidth: .infinity)
                            .frame(height: 40)
                            .transition(.opacity)
                    } else {
                        Color.clear
                            .frame(maxWidth: .infinity, maxHeight: 1)
                    }
                }
            }
            .frame(height: 54)
            .animation(.easeInOut(duration: 0.15), value: showsWaveform)
            
            if controller.selectedModel.requiresModelLoad, !controller.isModelLoaded, !controller.isModelLoading {
                Text(UntranslatedL10n.screenBurmeseAsrLoadModelFirstHint)
                    .font(.compound.bodyXS)
                    .foregroundStyle(.compound.textSecondary)
            }
            
            if controller.isTranscribing {
                HStack(spacing: 6) {
                    ProgressView()
                        .tint(.compound.iconAccentTertiary)
                    Text(controller.transcribingMessage)
                        .font(.compound.bodyXS)
                        .foregroundStyle(.compound.textSecondary)
                }
            }
        }
    }
    
    private var statusSection: some View {
        HStack(alignment: .top, spacing: 10) {
            Circle()
                .fill(statusColor)
                .frame(width: 9, height: 9)
                .padding(.top, 5)
            Text(controller.statusText)
                .font(.compound.bodySM)
                .foregroundStyle(.compound.textSecondary)
                .fixedSize(horizontal: false, vertical: true)
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 12)
        .padding(.vertical, 10)
        .background(Color.compound.bgSubtleSecondary, in: RoundedRectangle(cornerRadius: 12))
    }
    
    private var showsWaveform: Bool {
        switch controller.state {
        case .requestingPermission, .recording:
            return true
        default:
            return false
        }
    }
    
    private var waveMode: BurmeseASRWaveformView.Mode {
        switch controller.state {
        case .recording:
            return .live(controller.waveformSamples)
        case .requestingPermission, .transcribing:
            return .transcribing
        default:
            return .idle
        }
    }
    
    private var statusColor: Color {
        if controller.isModelLoading {
            return .compound.iconAccentTertiary
        }
        switch controller.state {
        case .idle:
            return .compound.iconSecondary
        case .requestingPermission:
            return .compound.iconAccentTertiary
        case .recording:
            return .compound.iconCriticalPrimary
        case .transcribing:
            return .compound.iconAccentTertiary
        case .preview:
            return .compound.iconSuccessPrimary
        case .error:
            return .compound.iconCriticalPrimary
        }
    }
    
    private func sectionTitle(_ text: String) -> some View {
        Text(text.uppercased())
            .font(.compound.bodyXSSemibold)
            .tracking(0.8)
            .foregroundStyle(.compound.textSecondary)
    }
}

private struct BurmeseASRWaveformView: View {
    enum Mode {
        case idle
        case live([Float])
        case transcribing
    }
    
    let mode: Mode
    
    private var isAnimated: Bool {
        switch mode {
        case .idle:
            return false
        case .live, .transcribing:
            return true
        }
    }
    
    var body: some View {
        Group {
            if isAnimated {
                SwiftUI.TimelineView(.animation) { timeline in
                    Canvas { context, size in
                        drawWave(in: &context, size: size, elapsed: timeline.date.timeIntervalSinceReferenceDate)
                    }
                }
            } else {
                Canvas { context, size in
                    drawWave(in: &context, size: size, elapsed: 0)
                }
            }
        }
        .accessibilityLabel(accessibilityText)
    }
    
    private func drawWave(in context: inout GraphicsContext, size: CGSize, elapsed: Double) {
        guard size.width > 1, size.height > 1 else { return }
        
        let midY = size.height / 2
        let maxAmplitude = max(1, size.height / 2 - 1)
        var path = Path()
        var x: CGFloat = 0
        var isFirst = true
        
        while x <= size.width {
            let position = Double(x / size.width)
            let amplitude = amplitude(at: position, elapsed: elapsed)
            let carrier = sin((position * 10.0 + elapsed * 2.4) * Double.pi * 2)
            let y = midY + CGFloat(carrier * amplitude) * maxAmplitude
            let point = CGPoint(x: x, y: y)
            if isFirst {
                path.move(to: point)
                isFirst = false
            } else {
                path.addLine(to: point)
            }
            x += 1.0
        }
        
        context.stroke(path,
                       with: .color(.compound.iconAccentTertiary),
                       style: StrokeStyle(lineWidth: 1.1, lineCap: .round, lineJoin: .round))
    }
    
    private func amplitude(at position: Double, elapsed: Double) -> Double {
        switch mode {
        case .idle:
            return 0.16 + 0.08 * abs(sin(position * Double.pi * 3))
        case .live(let samples):
            let index = min(samples.count - 1, max(0, Int(position * Double(max(samples.count - 1, 1)))))
            let sample = samples.isEmpty ? 0 : Double(samples[index])
            return max(0.14, min(1.0, sample))
        case .transcribing:
            let phase = (position - elapsed * 0.45) * Double.pi * 2
            let wave = max(0, sin(phase))
            let ripple = 0.55 + 0.45 * sin(elapsed * 7.0 + position * 10.0)
            return min(1.0, 0.16 + 0.55 * wave * wave * ripple)
        }
    }
    
    private var accessibilityText: String {
        switch mode {
        case .idle:
            return UntranslatedL10n.a11yBurmeseAsrWaveformIdle
        case .live:
            return UntranslatedL10n.a11yBurmeseAsrWaveformLive
        case .transcribing:
            return UntranslatedL10n.a11yBurmeseAsrWaveformTranscribing
        }
    }
}

struct BurmeseASRSheet_Previews: PreviewProvider {
    static var previews: some View {
        BurmeseASRSheet(controller: BurmeseASRController()) { _ in }
    }
}
