import SwiftUI

public struct MathChallengeView: View {
    @Environment(\.mtmPalette) private var palette
    
    private let problems: [MathProblem]
    private let onCompleted: () -> Void
    @State private var currentIndex: Int = 0
    @State private var userStreak: Int = 0
    @State private var answerInput: String = ""
    @State private var errorMessage: String? = nil
    @FocusState private var isFieldFocused: Bool
    
    private let hapticFeedback = UINotificationFeedbackGenerator()
    
    public init(difficulty: ChallengeDifficulty, onCompleted: @escaping () -> Void = {}) {
        self.problems = ChallengeEngine.generateMathGauntlet(difficulty: difficulty)
        self.onCompleted = onCompleted
    }
    
    public var body: some View {
        VStack(spacing: 24) {
            VStack(spacing: 6) {
                Text("Cognitive Mental Math")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(palette.secondary)
                    .textCase(.uppercase)
                    .tracking(1.5)
                
                Text("Solve \(problems.count) in a Row")
                    .font(.title3)
                    .fontWeight(.heavy)
                    .foregroundColor(palette.textPrimary)
                
                Text("One wrong answer resets your streak to 0.")
                    .font(.subheadline)
                    .foregroundColor(palette.textSecondary)
            }
            .padding(.top, 12)
            
            HStack(spacing: 8) {
                ForEach(0..<problems.count, id: \.self) { idx in
                    Circle()
                        .fill(idx < userStreak ? palette.primary : palette.border)
                        .frame(width: 13, height: 13)
                }
            }
            
            Spacer()
            
            VStack(spacing: 16) {
                Text(currentProblem.expression)
                    .font(.system(size: 36, weight: .bold, design: .rounded))
                    .foregroundColor(palette.textPrimary)
                
                TextField("Answer", text: $answerInput)
                    .focused($isFieldFocused)
                    .keyboardType(.numberPad)
                    .multilineTextAlignment(.center)
                    .font(.system(size: 26, weight: .bold, design: .rounded))
                    .padding(.vertical, 12)
                    .frame(maxWidth: 180)
                    .background(palette.surface)
                    .foregroundColor(palette.textPrimary)
                    .cornerRadius(12)
                    .overlay(
                        RoundedRectangle(cornerRadius: 12)
                            .stroke(palette.primary, lineWidth: 1.5)
                    )
            }
            .padding(28)
            .frame(maxWidth: .infinity)
            .frostedCardStyle()
            
            if let error = errorMessage {
                Text(error)
                    .font(.subheadline)
                    .fontWeight(.semibold)
                    .foregroundColor(palette.error)
            }
            
            Spacer()
            
            Button(action: submitAnswer) {
                Text("Submit Answer")
                    .primaryButtonStyle(isEnabled: !answerInput.isEmpty)
            }
            .disabled(answerInput.isEmpty)
        }
        .padding(24)
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            isFieldFocused = true
        }
    }
    
    private var currentProblem: MathProblem {
        problems[min(currentIndex, problems.count - 1)]
    }
    
    private func submitAnswer() {
        guard let entered = Int(answerInput.trimmingCharacters(in: .whitespacesAndNewlines)) else {
            return
        }
        if entered == currentProblem.expectedAnswer {
            hapticFeedback.notificationOccurred(.success)
            errorMessage = nil
            answerInput = ""
            userStreak += 1
            if userStreak >= problems.count {
                onCompleted()
            } else {
                currentIndex = (currentIndex + 1) % problems.count
            }
        } else {
            hapticFeedback.notificationOccurred(.error)
            errorMessage = "Incorrect! Streak reset to 0."
            userStreak = 0
            answerInput = ""
        }
    }
}
