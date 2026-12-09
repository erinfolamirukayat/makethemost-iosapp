import SwiftUI

public struct ScriptureTypingView: View {
    @Environment(\.mtmPalette) private var palette
    
    private let difficulty: ChallengeDifficulty
    private let onCompleted: () -> Void
    
    @State private var currentPrompt: ScripturePrompt
    @State private var userInput: String = ""
    @State private var previousInput: String = ""
    @State private var validationResult: TypingValidationResult
    @State private var pasteBlockedWarning: String? = nil
    @FocusState private var isFieldFocused: Bool
    
    public init(difficulty: ChallengeDifficulty, onCompleted: @escaping () -> Void = {}) {
        self.difficulty = difficulty
        self.onCompleted = onCompleted
        let initial = NkjvScriptureLibrary.randomPrompt(difficulty: difficulty)
        _currentPrompt = State(initialValue: initial)
        _validationResult = State(
            initialValue: ChallengeEngine.validateTyping(
                targetText: initial.text,
                previousInput: "",
                newInput: ""
            )
        )
    }
    
    public var body: some View {
        ScrollView {
            VStack(alignment: .leading, spacing: 14) {
                // Prompt Card with Reference + "New Verse ↻" + Live Word-Highlighted Passage
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        Text(currentPrompt.reference)
                            .font(.system(size: 16, weight: .black))
                            .foregroundColor(palette.primary)
                        
                        Spacer()
                        
                        Button(action: loadNewVerse) {
                            Text("New Verse ↻")
                                .font(.system(size: 12, weight: .bold))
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
                            targetText: currentPrompt.text,
                            wordSpans: validationResult.wordSpans,
                            palette: palette
                        )
                    )
                    .lineSpacing(5)
                }
                .padding(18)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frostedCardStyle()
                
                // Input Box
                ZStack(alignment: .topLeading) {
                    if userInput.isEmpty {
                        Text("Begin typing the passage above...")
                            .font(.system(size: 15))
                            .foregroundColor(palette.textMuted)
                            .padding(.horizontal, 14)
                            .padding(.vertical, 16)
                    }
                    
                    TextEditor(text: $userInput)
                        .focused($isFieldFocused)
                        .frame(minHeight: 120)
                        .padding(8)
                        .scrollContentBackground(.hidden)
                        .background(Color.clear)
                        .foregroundColor(palette.textPrimary)
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .onChange(of: userInput) { nextValue in
                            handleTypingChange(nextValue)
                        }
                }
                .background(palette.card)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(hasError ? palette.error : palette.primary, lineWidth: 1.5)
                )
                
                // Live Word-Correction Hint / Accuracy Status
                Text(statusMessage)
                    .font(.system(size: 12.5, weight: .semibold))
                    .foregroundColor(hasError ? palette.error : palette.primary)
                    .lineSpacing(2)
            }
            .padding(24)
        }
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            isFieldFocused = true
        }
    }
    
    private var hasError: Bool {
        pasteBlockedWarning != nil || validationResult.errorWordCount > 0
    }
    
    private var statusMessage: String {
        if let pasteWarning = pasteBlockedWarning {
            return pasteWarning
        }
        if let hint = validationResult.errorHint {
            return hint
        }
        return "\(validationResult.accuracyPercentage)% complete • Type strictly with exact capitalization & punctuation"
    }
    
    private func loadNewVerse() {
        let next = NkjvScriptureLibrary.randomPrompt(
            difficulty: difficulty,
            excluding: currentPrompt.reference
        )
        currentPrompt = next
        previousInput = ""
        userInput = ""
        pasteBlockedWarning = nil
        validationResult = ChallengeEngine.validateTyping(
            targetText: next.text,
            previousInput: "",
            newInput: ""
        )
    }
    
    private func handleTypingChange(_ nextValue: String) {
        // Ignore no-op updates after reverting a blocked paste
        if nextValue == previousInput && pasteBlockedWarning != nil {
            return
        }
        let result = ChallengeEngine.validateTyping(
            targetText: currentPrompt.text,
            previousInput: previousInput,
            newInput: nextValue
        )
        if result.pasteDetected {
            pasteBlockedWarning = "Clipboard paste / autocomplete burst blocked! Type one letter at a time."
            userInput = previousInput
            return
        }
        pasteBlockedWarning = nil
        previousInput = nextValue
        validationResult = result
        if result.isComplete {
            isFieldFocused = false
            onCompleted()
        }
    }
}
