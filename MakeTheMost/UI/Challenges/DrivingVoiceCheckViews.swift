import SwiftUI
import Speech
import AVFoundation

/// Slim inline pill for triggering the 3-guardrail Driving Voice Safety Check (Upgrade 10).
public struct DrivingSpeakPromptTag: View {
    @Environment(\.mtmPalette) private var palette
    public let remainingThisHour: Int
    public let cooldownMinutes: Int
    public let onClick: () -> Void
    
    public init(remainingThisHour: Int, cooldownMinutes: Int, onClick: @escaping () -> Void) {
        self.remainingThisHour = remainingThisHour
        self.cooldownMinutes = cooldownMinutes
        self.onClick = onClick
    }
    
    public var body: some View {
        if remainingThisHour > 0 {
            Button(action: onClick) {
                Text("🎙️ Driving? Speak a prompt instead")
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(palette.primary)
                    .frame(maxWidth: .infinity)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 11)
                    .background(palette.primary.opacity(0.10))
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(palette.primary.opacity(0.45), lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        } else {
            Text("Driving voice limit reached (2/hr • resets in \(cooldownMinutes)m)")
                .font(.system(size: 12, weight: .semibold))
                .foregroundColor(palette.textSecondary)
                .frame(maxWidth: .infinity)
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .background(palette.surface)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.border, lineWidth: 1)
                )
        }
    }
}

/// Coordinates on-device `SFSpeechRecognizer` + `AVAudioEngine` with 1-tap auto-start,
/// partial-speech salvage across pauses/road noise, and immediate >= 85% completion callback.
public final class DrivingSpeechController: ObservableObject {
    @Published public var isListening: Bool = false
    @Published public var combinedTranscript: String = ""
    @Published public var errorNotice: String? = nil
    
    private var committedSpeech: String = ""
    private var lastPartialChunk: String = ""
    private var completionDispatched: Bool = false
    private var disposed: Bool = false
    
    private let speechRecognizer = SFSpeechRecognizer(locale: Locale(identifier: "en-US")) ?? SFSpeechRecognizer()
    private var audioEngine: AVAudioEngine?
    private var recognitionRequest: SFSpeechAudioBufferRecognitionRequest?
    private var recognitionTask: SFSpeechRecognitionTask?
    
    public var targetText: String = ""
    public var onCompleted: (() -> Void)?
    
    public init() {}
    
    public func startIfPermitted() {
        guard !disposed, !completionDispatched else { return }
        errorNotice = nil
        
        SFSpeechRecognizer.requestAuthorization { [weak self] authStatus in
            DispatchQueue.main.async {
                guard let self = self, !self.disposed else { return }
                guard authStatus == .authorized else {
                    self.isListening = false
                    self.errorNotice = "Speech recognition permission is needed for voice unlock."
                    return
                }
                AVAudioSession.sharedInstance().requestRecordPermission { granted in
                    DispatchQueue.main.async {
                        guard !self.disposed else { return }
                        if granted {
                            self.beginAudioCapture()
                        } else {
                            self.isListening = false
                            self.errorNotice = "Microphone permission is needed for voice unlock."
                        }
                    }
                }
            }
        }
    }
    
    public func stopCapture() {
        salvagePendingPartialIfAny()
        tearDownAudioOnly()
        isListening = false
    }
    
    public func resetTranscript() {
        tearDownAudioOnly()
        isListening = false
        committedSpeech = ""
        lastPartialChunk = ""
        combinedTranscript = ""
        errorNotice = nil
    }
    
    public func dispose() {
        disposed = true
        tearDownAudioOnly()
        isListening = false
    }
    
    private func salvagePendingPartialIfAny() {
        let trimmedPartial = lastPartialChunk.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmedPartial.isEmpty else { return }
        let merged = [committedSpeech, trimmedPartial]
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
            .joined(separator: " ")
        committedSpeech = merged
        lastPartialChunk = ""
        combinedTranscript = merged
        checkCompletion(merged)
    }
    
    private func checkCompletion(_ transcript: String) {
        guard !disposed, !completionDispatched else { return }
        let eval = ChallengeEngine.validateSpokenChallenge(targetText: targetText, spokenTranscript: transcript)
        if eval.isComplete {
            completionDispatched = true
            isListening = false
            tearDownAudioOnly()
            onCompleted?()
        }
    }
    
    private func tearDownAudioOnly() {
        recognitionRequest?.endAudio()
        recognitionRequest = nil
        recognitionTask?.cancel()
        recognitionTask = nil
        if let engine = audioEngine {
            if engine.isRunning {
                engine.stop()
            }
            engine.inputNode.removeTap(onBus: 0)
        }
        audioEngine = nil
        try? AVAudioSession.sharedInstance().setActive(false, options: .notifyOthersOnDeactivation)
    }
    
    private func beginAudioCapture() {
        guard !disposed, !completionDispatched else { return }
        guard let recognizer = speechRecognizer, recognizer.isAvailable else {
            isListening = false
            errorNotice = "Speech recognition is unavailable on this device."
            return
        }
        
        tearDownAudioOnly()
        lastPartialChunk = ""
        errorNotice = nil
        
        do {
            let session = AVAudioSession.sharedInstance()
            try session.setCategory(.record, mode: .measurement, options: .duckOthers)
            try session.setActive(true, options: .notifyOthersOnDeactivation)
            
            let engine = AVAudioEngine()
            let request = SFSpeechAudioBufferRecognitionRequest()
            request.shouldReportPartialResults = true
            if #available(iOS 13.0, *), recognizer.supportsOnDeviceRecognition {
                request.requiresOnDeviceRecognition = true
            }
            
            let inputNode = engine.inputNode
            let recordingFormat = inputNode.outputFormat(forBus: 0)
            inputNode.removeTap(onBus: 0)
            inputNode.installTap(onBus: 0, bufferSize: 1024, format: recordingFormat) { [weak request] buffer, _ in
                request?.append(buffer)
            }
            
            engine.prepare()
            try engine.start()
            
            self.audioEngine = engine
            self.recognitionRequest = request
            self.isListening = true
            
            self.recognitionTask = recognizer.recognitionTask(with: request) { [weak self] result, error in
                DispatchQueue.main.async {
                    guard let self = self, !self.disposed else { return }
                    if let result = result {
                        let chunk = result.bestTranscription.formattedString.trimmingCharacters(in: .whitespacesAndNewlines)
                        if !chunk.isEmpty {
                            self.lastPartialChunk = chunk
                            let merged = [self.committedSpeech, chunk]
                                .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
                                .filter { !$0.isEmpty }
                                .joined(separator: " ")
                            self.combinedTranscript = merged
                            self.checkCompletion(merged)
                            if result.isFinal && !self.completionDispatched {
                                self.committedSpeech = merged
                                self.lastPartialChunk = ""
                                self.isListening = false
                                self.tearDownAudioOnly()
                            }
                        }
                    }
                    
                    if error != nil && !self.completionDispatched {
                        let hadPartial = !self.lastPartialChunk.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty
                        self.salvagePendingPartialIfAny()
                        self.isListening = false
                        self.tearDownAudioOnly()
                        if !hadPartial && !self.completionDispatched {
                            self.errorNotice = "Didn't catch that — tap the mic and speak clearly."
                        }
                    }
                }
            }
        } catch {
            isListening = false
            tearDownAudioOnly()
            errorNotice = "Voice check paused — tap the mic to continue."
        }
    }
}

public struct DrivingPromptFallbackView: View {
    @Environment(\.mtmPalette) private var palette
    public let pledgeText: String
    public let originalCategoryLabel: String
    public let remainingThisHour: Int
    public let onBackToOriginal: () -> Void
    public let onCompleted: () -> Void
    
    @StateObject private var speechController = DrivingSpeechController()
    
    public init(
        pledgeText: String,
        originalCategoryLabel: String,
        remainingThisHour: Int,
        onBackToOriginal: @escaping () -> Void,
        onCompleted: @escaping () -> Void
    ) {
        self.pledgeText = pledgeText
        self.originalCategoryLabel = originalCategoryLabel
        self.remainingThisHour = remainingThisHour
        self.onBackToOriginal = onBackToOriginal
        self.onCompleted = onCompleted
    }
    
    private var evaluation: TypingValidationResult {
        ChallengeEngine.validateSpokenChallenge(
            targetText: pledgeText,
            spokenTranscript: speechController.combinedTranscript
        )
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("Driving Voice Check (2m Unlock)")
                                .font(.system(size: 16, weight: .black))
                                .foregroundColor(palette.primary)
                            Text("\(remainingThisHour) of \(ChallengeEngine.maxDrivingVoiceChecksPerHour) left this hour")
                                .font(.system(size: 11.5, weight: .semibold))
                                .foregroundColor(palette.textSecondary)
                        }
                        
                        Spacer()
                        
                        Button(action: {
                            speechController.stopCapture()
                            onBackToOriginal()
                        }) {
                            Text("← Back to \(originalCategoryLabel)")
                                .font(.system(size: 11.5, weight: .bold))
                                .foregroundColor(palette.textPrimary)
                                .padding(.horizontal, 10)
                                .padding(.vertical, 6)
                                .background(palette.surface)
                                .cornerRadius(8)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 8)
                                        .stroke(palette.border, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    
                    Text(
                        HighlightedPromptBuilder.build(
                            targetText: pledgeText,
                            wordSpans: evaluation.wordSpans,
                            palette: palette
                        )
                    )
                    .lineSpacing(5)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frostedCardStyle()
                
                // Auto-Starting Mic Action Button
                Button(action: {
                    if speechController.isListening {
                        speechController.stopCapture()
                    } else {
                        speechController.targetText = pledgeText
                        speechController.onCompleted = onCompleted
                        speechController.startIfPermitted()
                    }
                }) {
                    let btnLabel: String = {
                        if speechController.isListening {
                            return "⏹ Listening... Tap when done"
                        } else if !speechController.combinedTranscript.isEmpty && !evaluation.isComplete {
                            return "🎙️ Continue Speaking (\(evaluation.accuracyPercentage)%)"
                        } else {
                            return "🎙️ Tap & Speak Aloud"
                        }
                    }()
                    Text(btnLabel)
                        .font(.system(size: 15, weight: .heavy))
                        .foregroundColor(speechController.isListening ? .white : palette.buttonOnPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 15)
                        .background(speechController.isListening ? palette.error : palette.primary)
                        .cornerRadius(14)
                }
                .buttonStyle(.plain)
                
                // Always-Visible Safety Reminder + Match Percentage
                if !speechController.combinedTranscript.isEmpty && !speechController.isListening {
                    VStack(alignment: .leading, spacing: 4) {
                        HStack {
                            Text("Matched: \(evaluation.accuracyPercentage)% (85% needed)")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.primary)
                            Spacer()
                            Button("Reset") {
                                speechController.resetTranscript()
                            }
                            .font(.system(size: 12, weight: .semibold))
                            .foregroundColor(palette.textSecondary)
                        }
                        Text("For your safety, please speak only when safely stopped.")
                            .font(.system(size: 11.5, weight: .medium))
                            .foregroundColor(palette.textSecondary)
                    }
                } else {
                    let reminderText = speechController.errorNotice ?? (
                        speechController.isListening
                            ? "Speak clearly when safely stopped (\(evaluation.accuracyPercentage)% matched)..."
                            : "For your safety, please speak aloud only when safely stopped."
                    )
                    Text(reminderText)
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundColor(speechController.errorNotice != nil ? palette.error : palette.textSecondary)
                }
            }
            .padding(24)
        }
        .onAppear {
            speechController.targetText = pledgeText
            speechController.onCompleted = onCompleted
            // 1-tap auto-start listening immediately on mount (zero second tap!)
            speechController.startIfPermitted()
        }
        .onDisappear {
            speechController.dispose()
        }
    }
}
