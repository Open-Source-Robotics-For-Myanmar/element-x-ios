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
    @State private var apiKeyInput = ""
    @State private var apiKeyMessage: String?
    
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
        .onChange(of: controller.selectedModel) { _, _ in
            apiKeyInput = ""
            apiKeyMessage = nil
        }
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
            
            if controller.selectedModel.isCloud {
                cloudKeyControls(for: controller.selectedModel)
            } else {
                appleSpeechControls
            }
        }
        .padding(14)
        .background(Color.compound.bgSubtleSecondary, in: RoundedRectangle(cornerRadius: 16))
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
    
    private func cloudKeyControls(for model: ASRModel) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            sectionTitle(apiKeyTitle(for: model))
            
            HStack(spacing: 8) {
                CompoundIcon(controller.hasAPIKey(for: model) ? \.checkCircle : \.key,
                             size: .small,
                             relativeTo: .compound.bodyMD)
                    .foregroundStyle(controller.hasAPIKey(for: model) ? .compound.iconSuccessPrimary : .compound.iconSecondary)
                Text(controller.hasAPIKey(for: model) ? UntranslatedL10n.screenBurmeseAsrKeySaved : UntranslatedL10n.screenBurmeseAsrKeyMissing)
                    .font(.compound.bodySMSemibold)
                    .foregroundStyle(.compound.textPrimary)
                Spacer()
                if controller.hasAPIKey(for: model) {
                    Button(L10n.actionRemove) {
                        controller.removeAPIKey(for: model)
                        apiKeyMessage = nil
                    }
                    .buttonStyle(.compound(.secondary, size: .small))
                    .disabled(controller.isBusy || controller.isRecording)
                }
            }
            
            HStack(spacing: 8) {
                SecureField(apiKeyPlaceholder(for: model), text: $apiKeyInput)
                    .textInputAutocapitalization(.never)
                    .autocorrectionDisabled()
                    .font(.compound.bodyMD)
                    .padding(8)
                    .background(Color.compound.bgCanvasDefault, in: RoundedRectangle(cornerRadius: 8))
                    .disabled(controller.isBusy || controller.isRecording)
                
                Button(L10n.actionSave) {
                    let saved = controller.saveAPIKey(apiKeyInput, for: model)
                    if saved {
                        apiKeyInput = ""
                        apiKeyMessage = UntranslatedL10n.screenBurmeseAsrKeySavedMessage
                    } else {
                        apiKeyMessage = UntranslatedL10n.screenBurmeseAsrKeySaveFailed
                    }
                }
                .buttonStyle(.compound(.primary, size: .small))
                .disabled(controller.isBusy || controller.isRecording)
            }
            
            if let apiKeyMessage {
                Text(apiKeyMessage)
                    .font(.compound.bodyXS)
                    .foregroundStyle(.compound.textSecondary)
            }
            
            if let url = apiKeyURL(for: model) {
                Link(destination: url) {
                    Text(apiKeyLinkLabel(for: model))
                        .font(.compound.bodySMSemibold)
                }
            }
            
            Text(apiKeyHint(for: model))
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
        switch controller.state {
        case .idle:
            return .compound.iconSecondary
        case .requestingPermission:
            return .compound.iconAccentTertiary
        case .recording:
            return .compound.iconCriticalPrimary
        case .transcribing, .translating:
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
    
    private func apiKeyTitle(for model: ASRModel) -> String {
        switch model {
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrGeminiApiKey
        case .openAITranscribe:
            return UntranslatedL10n.screenBurmeseAsrOpenAiApiKey
        case .openCodeTranscribe:
            return UntranslatedL10n.screenBurmeseAsrOpenCodeApiKey
        case .appleSpeech:
            return ""
        }
    }
    
    private func apiKeyPlaceholder(for model: ASRModel) -> String {
        switch model {
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrGeminiKeyPlaceholder
        case .openAITranscribe:
            return UntranslatedL10n.screenBurmeseAsrOpenAiKeyPlaceholder
        case .openCodeTranscribe:
            return UntranslatedL10n.screenBurmeseAsrOpenCodeKeyPlaceholder
        case .appleSpeech:
            return ""
        }
    }
    
    private func apiKeyURL(for model: ASRModel) -> URL? {
        let urlString: String
        switch model {
        case .geminiTranscribe:
            urlString = "https://aistudio.google.com/apikey"
        case .openAITranscribe:
            urlString = "https://platform.openai.com/api-keys"
        case .openCodeTranscribe:
            urlString = "https://opencode.ai/console"
        case .appleSpeech:
            return nil
        }
        return URL(string: urlString)
    }
    
    private func apiKeyLinkLabel(for model: ASRModel) -> String {
        switch model {
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrGeminiGetKey
        case .openAITranscribe:
            return UntranslatedL10n.screenBurmeseAsrOpenAiGetKey
        case .openCodeTranscribe:
            return UntranslatedL10n.screenBurmeseAsrOpenCodeGetKey
        case .appleSpeech:
            return ""
        }
    }
    
    private func apiKeyHint(for model: ASRModel) -> String {
        switch model {
        case .geminiTranscribe:
            return UntranslatedL10n.screenBurmeseAsrGeminiFreeTierHint
        case .openAITranscribe:
            return UntranslatedL10n.screenBurmeseAsrOpenAiHint
        case .openCodeTranscribe:
            return UntranslatedL10n.screenBurmeseAsrOpenCodeHint
        case .appleSpeech:
            return ""
        }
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
