import os
import SwiftUI
@preconcurrency import Speech
@preconcurrency import AVFoundation

struct ComposerBar: View {
    @Binding var text: String
    var placeholder = "Log a set or ask"
    let busy: Bool
    var add: () -> Void
    var send: () -> Void
    var stop: () -> Void
    @StateObject private var speech = DraftDictation()
    @State private var typingBeat: UInt = 0
    private let cornerRadius: CGFloat = 26

    private var draftInput: Binding<String> {
        Binding(get: { text }, set: { draft in
            guard draft != text else { return }
            text = draft
            typingBeat &+= 1
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if let status = speech.status {
                Text(status).font(.caption).foregroundStyle(.secondary).padding(.leading, 14)
            }
            HStack(alignment: .bottom, spacing: 2) {
                Menu { Button("Add a new exercise", systemImage: "plus", action: add) } label: {
                    Image(systemName: "plus")
                        .font(.body.weight(.semibold))
                        .frame(width: 44, height: 44)
                }
                .disabled(busy)
                .accessibilityLabel("More actions")
                TextField(placeholder, text: draftInput, axis: .vertical)
                    .accessibilityIdentifier("chatDraft")
                    .lineLimit(1...5)
                    .padding(.vertical, 10)
                Button {
                    if speech.active { speech.stop() }
                    else { speech.start(prefix: text) { text = $0 } }
                } label: {
                    Image(systemName: speech.active ? "stop.fill" : "mic")
                        .frame(width: 36, height: 44)
                }
                .accessibilityLabel(speech.active ? "Stop dictation" : "Dictate message")
                Button {
                    if busy { stop() } else { speech.stop(); send() }
                } label: {
                    ZStack {
                        Circle()
                            .fill(Color.primary)
                            .frame(width: 32, height: 32)
                        Image(systemName: busy ? "stop.fill" : "arrow.up")
                            .font(.system(size: busy ? 11 : 14, weight: .bold))
                            .foregroundStyle(Color(uiColor: .systemBackground))
                    }
                    .frame(width: 44, height: 44)
                }
                .disabled(!busy && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel(busy ? "Stop" : "Send")
            }
            .padding(.leading, 4)
            .padding(.trailing, 2)
            .background {
                ZStack {
                    RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                        .fill(AppPalette.surface)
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
            .clipShape(RoundedRectangle(cornerRadius: cornerRadius, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
                    .strokeBorder(Color.primary.opacity(0.08), lineWidth: 1)
            }
            .shadow(color: .black.opacity(0.06), radius: 10, y: 2)
        }
        .onDisappear { speech.stop() }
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
