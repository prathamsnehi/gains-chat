import os
import SwiftUI
@preconcurrency import Speech
@preconcurrency import AVFoundation

struct ComposerBar: View {
    @Binding var text: String
    let busy: Bool
    var add: () -> Void
    var send: () -> Void
    var stop: () -> Void
    var focusChanged: (Bool) -> Void = { _ in }
    @FocusState private var draftFocused: Bool
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @StateObject private var speech = DraftDictation()
    @State private var typingBeat: UInt = 0
    @State private var micPulse = false
    private let cornerRadius = AppMetrics.composerRadius

    private var canSend: Bool {
        !text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
    }

    private var draftInput: Binding<String> {
        Binding(get: { text }, set: { draft in
            guard draft != text else { return }
            let grew = draft.count > text.count
            text = draft
            if grew { typingBeat &+= 1 }
        })
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        VStack(alignment: .leading, spacing: 4) {
            TextField("Log a set or ask…", text: draftInput, axis: .vertical)
                .focused($draftFocused)
                .onChange(of: draftFocused, perform: focusChanged)
                .accessibilityIdentifier("chatDraft")
                .lineLimit(1...5)
                .padding(.horizontal, 10)
                .padding(.top, 6)
            if let status = speech.status {
                HStack(spacing: 6) {
                    if speech.active {
                        Circle()
                            .fill(AppPalette.negative)
                            .frame(width: 7, height: 7)
                            .opacity(micPulse ? 0.35 : 1)
                    } else if speech.statusIsError {
                        Image(systemName: "exclamationmark.circle")
                            .font(.caption)
                            .foregroundStyle(AppPalette.negative)
                    }
                    Text(status)
                        .font(.caption)
                        .foregroundStyle(speech.statusIsError ? AppPalette.negative : .secondary)
                }
                .padding(.horizontal, 10)
                .transition(.opacity)
            }
            HStack(spacing: 4) {
                Menu {
                    Button("Add a new exercise", systemImage: "plus", action: add)
                } label: {
                    Image(systemName: "plus")
                        .font(.body.weight(.medium))
                        .foregroundStyle(.secondary)
                        .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
                        .contentShape(Rectangle())
                }
                .disabled(busy)
                .opacity(busy ? 0.4 : 1)
                .accessibilityLabel("More actions")

                Spacer()

                Button {
                    if speech.active {
                        Haptics.impact(.soft, intensity: 0.7)
                        speech.stop()
                    } else {
                        Haptics.impact(.light, intensity: 0.8)
                        speech.start(prefix: text) { text = $0 }
                    }
                } label: {
                    Group {
                        if speech.active {
                            ZStack {
                                if !reduceMotion {
                                    Circle()
                                        .fill(AppPalette.negative.opacity(0.24))
                                        .frame(width: 34, height: 34)
                                        .scaleEffect(micPulse ? 1.18 : 0.92)
                                        .opacity(micPulse ? 0.2 : 0.8)
                                }
                                Circle()
                                    .fill(AppPalette.negative)
                                    .frame(width: 30, height: 30)
                                Image(systemName: "stop.fill")
                                    .font(.system(size: 11, weight: .bold))
                                    .foregroundStyle(.white)
                            }
                        } else {
                            Image(systemName: "mic")
                                .font(.body.weight(.medium))
                                .foregroundStyle(.secondary)
                        }
                    }
                    .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
                    .contentShape(Rectangle())
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.92))
                .disabled(busy)
                .opacity(busy ? 0.4 : 1)
                .accessibilityLabel(speech.active ? "Stop dictation" : "Dictate message")

                Button {
                    if busy {
                        Haptics.impact(.soft, intensity: 0.7)
                        stop()
                    } else {
                        Haptics.impact(.light, intensity: 0.7)
                        speech.stop()
                        send()
                    }
                } label: {
                    ZStack {
                        if busy {
                            Circle()
                                .fill(Color.primary)
                                .frame(width: 32, height: 32)
                            Image(systemName: "stop.fill")
                                .font(.system(size: 11, weight: .bold))
                                .foregroundStyle(AppPalette.canvas)
                        } else {
                            Circle()
                                .fill(canSend ? AppPalette.accent : AppPalette.controlFill)
                                .frame(width: 32, height: 32)
                            Image(systemName: "arrow.up")
                                .font(.system(size: 15, weight: .bold))
                                .foregroundStyle(canSend ? Color.white : Color.secondary)
                        }
                    }
                    .id(busy)
                    .transition(reduceMotion ? .opacity : .opacity.combined(with: .scale(scale: 0.8)))
                    .frame(width: AppMetrics.minimumTap, height: AppMetrics.minimumTap)
                    .contentShape(Rectangle())
                    .animation(.easeInOut(duration: 0.18), value: busy)
                }
                .buttonStyle(TactileButtonStyle(pressedScale: 0.92))
                .disabled(!busy && !canSend)
                .accessibilityLabel(busy ? "Stop" : "Send")
            }
        }
        .padding(8)
        .background {
            ZStack(alignment: .bottom) {
                shape.fill(.ultraThinMaterial)
                shape.fill(AppPalette.surface.opacity(0.78))
                VoiceSpectrumView(
                    generating: busy,
                    typingBeat: typingBeat,
                    voiceLevel: speech.active ? max(0.20, speech.loudness) : 0,
                    cornerRadius: cornerRadius
                )
                .allowsHitTesting(false)
                .accessibilityHidden(true)
            }
        }
        .clipShape(shape)
        .overlay {
            shape
                .strokeBorder(AppPalette.hairline, lineWidth: 0.5)
                .allowsHitTesting(false)
        }
        .shadow(color: .black.opacity(0.07), radius: 8, y: 2)
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.18), value: speech.status)
        .onChange(of: speech.active) { active in
            if active && !reduceMotion {
                withAnimation(.easeInOut(duration: 0.9).repeatForever(autoreverses: true)) {
                    micPulse = true
                }
            } else {
                withAnimation(nil) {
                    micPulse = false
                }
            }
        }
        .onChange(of: busy) { isBusy in
            if isBusy, speech.active { speech.stop() }
        }
        .onDisappear { speech.stop() }
    }
}

@MainActor
private final class DraftDictation: ObservableObject {
    @Published var active = false
    @Published var status: String?
    @Published var statusIsError = false
    @Published var loudness: CGFloat = 0
    private let engine = AVAudioEngine()
    private var recognition: SFSpeechRecognitionTask?
    private var installed = false
    private var generation = UUID()
    private var clearErrorTask: Task<Void, Never>?

    func start(prefix: String, update: @escaping @MainActor (String) -> Void) {
        stop()
        let id = generation
        active = true
        statusIsError = false
        status = "Preparing microphone…"
        Task {
            let auth = await withCheckedContinuation { cont in
                SFSpeechRecognizer.requestAuthorization { @Sendable result in cont.resume(returning: result) }
            }
            let permission = await withCheckedContinuation { cont in
                AVAudioSession.sharedInstance().requestRecordPermission { @Sendable result in cont.resume(returning: result) }
            }
            guard generation == id else { return }
            guard auth == .authorized, permission, let recognizer = SFSpeechRecognizer(), recognizer.isAvailable else {
                stop()
                showError("Dictation unavailable. You can still type.")
                return
            }
            do {
                let audio = AVAudioSession.sharedInstance()
                try audio.setCategory(.record, mode: .measurement, options: .duckOthers)
                try audio.setActive(true)
                let request = SFSpeechAudioBufferRecognitionRequest()
                request.shouldReportPartialResults = true
                let node = engine.inputNode
                let format = node.outputFormat(forBus: 0)
                guard format.sampleRate > 0, format.channelCount > 0 else { throw URLError(.resourceUnavailable) }
                let gate = OSAllocatedUnfairLock(initialState: CFAbsoluteTime(0))
                let onLevel: @Sendable (Float) -> Void = { rms in
                    let emit = gate.withLock { last -> Bool in
                        let now = CFAbsoluteTimeGetCurrent()
                        if now - last < 1.0 / 30 { return false }
                        last = now
                        return true
                    }
                    guard emit else { return }
                    let boosted = min(1, CGFloat(rms) * 14)
                    Task { @MainActor in
                        guard self.generation == id else { return }
                        let target = 0.18 + boosted * 0.82
                        self.loudness = self.loudness * 0.5 + target * 0.5
                    }
                }
                node.installTap(onBus: 0, bufferSize: 1024, format: format, block: Self.tap(request, onLevel: onLevel))
                installed = true
                recognition = recognizer.recognitionTask(with: request) { @Sendable result, error in
                    let transcript = result?.bestTranscription.formattedString
                    let finished = result?.isFinal == true || error != nil
                    Task { @MainActor in
                        guard self.generation == id else { return }
                        if let transcript { update(prefix.isEmpty ? transcript : prefix + " " + transcript) }
                        if finished { self.stop() }
                    }
                }
                engine.prepare()
                try engine.start()
                statusIsError = false
                status = "Listening…"
            } catch {
                stop()
                showError("Microphone unavailable. You can still type.")
            }
        }
    }

    private func showError(_ message: String) {
        clearErrorTask?.cancel()
        statusIsError = true
        status = message
        let id = generation
        clearErrorTask = Task {
            try? await Task.sleep(for: .seconds(4))
            guard !Task.isCancelled, self.generation == id else { return }
            if self.status == message {
                self.status = nil
                self.statusIsError = false
            }
        }
    }

    nonisolated private static func tap(
        _ request: SFSpeechAudioBufferRecognitionRequest,
        onLevel: @escaping @Sendable (Float) -> Void
    ) -> AVAudioNodeTapBlock {
        { buffer, _ in
            request.append(buffer)
            onLevel(Self.loudness(of: buffer))
        }
    }

    nonisolated private static func loudness(of buffer: AVAudioPCMBuffer) -> Float {
        guard let samples = buffer.floatChannelData?[0] else { return 0 }
        let count = Int(buffer.frameLength)
        if count == 0 { return 0 }
        var sum: Float = 0
        var samplesRead = 0
        var index = 0
        while index < count {
            let sample = samples[index]
            sum += sample * sample
            samplesRead += 1
            index += 8
        }
        if samplesRead == 0 { return 0 }
        return sqrt(sum / Float(samplesRead))
    }

    func stop() {
        generation = UUID()
        clearErrorTask?.cancel()
        clearErrorTask = nil
        if installed { engine.stop(); engine.inputNode.removeTap(onBus: 0); installed = false }
        recognition?.cancel()
        recognition = nil
        if active { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        active = false
        loudness = 0
        status = nil
        statusIsError = false
    }
}
