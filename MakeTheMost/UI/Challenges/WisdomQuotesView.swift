import SwiftUI

public struct WisdomQuotesView: View {
    @Environment(\.mtmPalette) private var palette
    
    private let prompt: QuotePrompt
    private let onCompleted: () -> Void
    @State private var userInput: String = ""
    @State private var previousInput: String = ""
    @State private var validationResult: TypingValidationResult? = nil
    @State private var pasteWarningVisible: Bool = false
    @FocusState private var isFieldFocused: Bool
    
    public init(difficulty: ChallengeDifficulty, onCompleted: @escaping () -> Void = {}) {
        self.prompt = ProductivityQuoteLibrary.randomQuote(difficulty: difficulty)
        self.onCompleted = onCompleted
    }
    
    public var body: some View {
        ScrollView {
            VStack(spacing: 20) {
                VStack(spacing: 6) {
                    Text(prompt.topic)
                        .font(.caption)
                        .fontWeight(.bold)
                        .foregroundColor(palette.warning)
                        .textCase(.uppercase)
                        .tracking(1.5)
                    
                    Text("Productivity & Wisdom Quote")
                        .font(.title3)
                        .fontWeight(.heavy)
                        .foregroundColor(palette.textPrimary)
                }
                .padding(.top, 12)
                
                VStack(alignment: .leading, spacing: 10) {
                    Text(prompt.text)
                        .font(.system(size: 16, weight: .medium, design: .serif))
                        .foregroundColor(palette.textPrimary)
                        .lineSpacing(4)
                    
                    HStack {
                        Spacer()
                        Text("— \(prompt.fullReference)")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(palette.textSecondary)
                    }
                }
                .padding(16)
                .frame(maxWidth: .infinity, alignment: .leading)
                .frostedCardStyle()
                
                if pasteWarningVisible {
                    HStack(spacing: 8) {
                        Image(systemName: "exclamationmark.triangle.fill")
                            .foregroundColor(palette.error)
                        Text("Clipboard paste blocked! Please type each character manually.")
                            .font(.caption)
                            .fontWeight(.semibold)
                            .foregroundColor(palette.error)
                    }
                    .padding(10)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .background(palette.alertErrorBg)
                    .cornerRadius(10)
                }
                
                VStack(alignment: .leading, spacing: 8) {
                    Text("Type quote accurately:")
                        .font(.caption)
                        .fontWeight(.semibold)
                        .foregroundColor(palette.textSecondary)
                    
                    TextEditor(text: $userInput)
                        .focused($isFieldFocused)
                        .frame(minHeight: 130)
                        .padding(10)
                        .scrollContentBackground(.hidden)
                        .background(palette.card)
                        .foregroundColor(palette.textPrimary)
                        .cornerRadius(14)
                        .overlay(
                            RoundedRectangle(cornerRadius: 14)
                                .stroke(inputBorderColor, lineWidth: 1.5)
                        )
                        .autocorrectionDisabled()
                        .textInputAutocapitalization(.never)
                        .onChange(of: userInput) { newValue in
                            handleTypingChange(newValue)
                        }
                }
            }
            .padding(24)
        }
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            isFieldFocused = true
        }
    }
    
    private var inputBorderColor: Color {
        guard let res = validationResult else { return palette.border }
        if res.pasteDetected || !res.isValidPrefix { return palette.error }
        return palette.primary
    }
    
    private func handleTypingChange(_ newValue: String) {
        let result = ChallengeEngine.validateTyping(
            targetText: prompt.text,
            previousInput: previousInput,
            newInput: newValue
        )
        validationResult = result
        pasteWarningVisible = result.pasteDetected
        
        if result.pasteDetected {
            userInput = previousInput
            return
        }
        previousInput = newValue
        if result.isComplete {
            isFieldFocused = false
            onCompleted()
        }
    }
}
