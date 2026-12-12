import os
import SwiftUI
@preconcurrency import Speech
@preconcurrency import AVFoundation

struct ComposerBar: View {
    @Binding var text: String
    var turn: Binding<FloorTurn> = .constant(.log)
    let busy: Bool
    var add: () -> Void
    var send: () -> Void
    var stop: () -> Void
    @StateObject private var speech = DraftDictation()
    @State private var typingBeat: UInt = 0
    private let cornerRadius: CGFloat = 23

    private var draftInput: Binding<String> {
        Binding(get: { text }, set: { draft in
            guard draft != text else { return }
            text = draft
            typingBeat &+= 1
        })
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            TextField(placeholder, text: draftInput, axis: .vertical)
                .font(.title3)
                .accessibilityIdentifier("chatDraft")
                .lineLimit(1)
                .padding(.horizontal, 8)
                .padding(.top, 10)
            if let status = speech.status {
                Text(status).font(.subheadline).foregroundStyle(.secondary).padding(.leading, 8)
            }
            HStack(spacing: 4) {
                Menu { Button("Add a new exercise", systemImage: "plus", action: add) } label: {
                    Image(systemName: "plus").frame(width: 44, height: 44)
                }.disabled(busy).accessibilityLabel("More actions")
                ComposerTurnChip(title: "Log", selected: turn.wrappedValue == .log, accessibilityID: "turnLog", choose: chooseLog)
                ComposerTurnChip(title: "Ask", selected: turn.wrappedValue == .ask, accessibilityID: "turnAsk", choose: chooseAsk)
                Spacer(minLength: 4)
                Button(action: toggleDictation) {
                    Image(systemName: speech.active ? "stop.fill" : "mic").frame(width: 44, height: 44)
                }.accessibilityLabel(speech.active ? "Stop dictation" : "Dictate message")
                Button(action: primaryAction) {
                    Image(systemName: busy ? "stop.circle.fill" : "arrow.up.circle.fill")
                        .font(.system(size: 32))
                        .foregroundStyle(AppPalette.accent)
                        .frame(width: 44, height: 44)
                }
                .disabled(!busy && text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                .accessibilityLabel(busy ? "Stop" : "Send")
            }
        }
        .padding(8)
        .background {
            ZStack(alignment: .bottom) {
                RoundedRectangle(cornerRadius: cornerRadius)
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
        .clipShape(RoundedRectangle(cornerRadius: cornerRadius))
        .shadow(color: .black.opacity(0.07), radius: 7, y: 2)
        .onDisappear { speech.stop() }
    }

    private var placeholder: String {
        turn.wrappedValue == .log ? "Log a set or hold to speak" : "Ask a question"
    }

    private func chooseLog() { turn.wrappedValue = .log }

    private func chooseAsk() { turn.wrappedValue = .ask }

    private func toggleDictation() {
        if speech.active { speech.stop() }
        else { speech.start(prefix: text) { text = $0 } }
    }

    private func primaryAction() {
        if busy { stop() } else { speech.stop(); send() }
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
