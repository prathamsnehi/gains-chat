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
    @StateObject private var speech = DraftDictation()
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var typingLevel: CGFloat = 0
    @State private var decayTask: Task<Void, Never>?

    private var spectrumLevel: CGFloat {
        if speech.active { return max(speech.loudness, 0.45) }
        return typingLevel
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField("Log a set or ask…", text: $text, axis: .vertical)
                .accessibilityIdentifier("chatDraft")
                .lineLimit(1...5).padding(.horizontal, 8).padding(.top, 6)
            if let status = speech.status {
                Text(status).font(.caption).foregroundStyle(.secondary).padding(.leading, 8)
            }
            HStack(spacing: 4) {
                Menu { Button("Add a new exercise", systemImage: "plus", action: add) } label: {
                    Image(systemName: "plus").frame(width: 44, height: 44)
                }.disabled(busy).accessibilityLabel("More actions")
                Spacer()
                Button {
                    if speech.active { speech.stop() }
                    else { speech.start(prefix: text) { text = $0 } }
                } label: {
                    Image(systemName: speech.active ? "stop.fill" : "mic").frame(width: 44, height: 44)
                }.accessibilityLabel(speech.active ? "Stop dictation" : "Dictate message")
                Button {
                    if busy { stop() } else { speech.stop(); send() }
                } label: {
                    Image(systemName: busy ? "stop.circle.fill" : "arrow.up.circle.fill")
                        .font(.title)
                        .frame(width: 44, height: 44)
                }
                .disabled(!busy && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel(busy ? "Stop" : "Send")
            }
        }
        .padding(8)
        .background {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: 23)
                    .fill(AppPalette.surface)
                VoiceSpectrumView(level: spectrumLevel, reduceMotion: reduceMotion)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .clipShape(RoundedRectangle(cornerRadius: 23))
        .shadow(color: .black.opacity(0.07), radius: 7, y: 2)
        .onChange(of: text) { _ in noteTyping() }
        .onChange(of: speech.active) { active in
            guard !active else { return }
            typingLevel = max(typingLevel, 0.28)
            scheduleDecay()
        }
        .onDisappear {
            decayTask?.cancel()
            speech.stop()
        }
    }

    private func noteTyping() {
        guard !speech.active else { return }
        typingLevel = min(1, typingLevel + 0.22)
        scheduleDecay()
    }

    private func scheduleDecay() {
        decayTask?.cancel()
        decayTask = Task { @MainActor in
            while typingLevel > 0.02, !Task.isCancelled {
                try? await Task.sleep(nanoseconds: 50_000_000)
                if speech.active { return }
                typingLevel *= 0.94
            }
            if !Task.isCancelled, !speech.active, typingLevel <= 0.02 {
                typingLevel = 0
            }
        }
    }
}

@MainActor
private final class DraftDictation: ObservableObject {
    @Published var active = false
    @Published var status: String?
    @Published var loudness: CGFloat = 0
    private let engine = AVAudioEngine()
    private var recognition: SFSpeechRecognitionTask?
    private var installed = false
    private var generation = UUID()

    func start(prefix: String, update: @escaping @MainActor (String) -> Void) {
        stop()
        let id = generation
        active = true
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
                stop(); status = "Dictation unavailable. You can still type."; return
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
                status = "Listening…"
            } catch { stop(); status = "Microphone unavailable. You can still type." }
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
        if installed { engine.stop(); engine.inputNode.removeTap(onBus: 0); installed = false }
        recognition?.cancel()
        recognition = nil
        if active { try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation) }
        active = false
        loudness = 0
        status = nil
    }
}
