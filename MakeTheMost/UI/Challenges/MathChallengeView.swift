import SwiftUI

/// Randomized Cognitive Mental Math Challenge View matching Android v1.0.4 `CognitiveMathChallengeView`:
/// - Freshly randomized problems every session (`Standard = 3`, `Challenging = 5`, `Intense = 8`)
/// - Submitting a wrong answer keeps the user on the current problem (`"Incorrect — try Problem X again."`)
///   instead of resetting back to Problem 1.
public struct MathChallengeView: View {
    @Environment(\.mtmPalette) private var palette
    
    @State private var problems: [MathProblem]
    private let onCompleted: () -> Void
    @State private var currentIndex: Int = 0
    @State private var answerInput: String = ""
    @State private var feedback: String = "Solve each problem to unlock."
    @State private var lastSubmitWasCorrect: Bool? = nil
    @FocusState private var isFieldFocused: Bool
    
    private let hapticFeedback = UINotificationFeedbackGenerator()
    
    public init(difficulty: ChallengeDifficulty, onCompleted: @escaping () -> Void = {}) {
        _problems = State(initialValue: ChallengeEngine.generateMathGauntlet(difficulty: difficulty))
        self.onCompleted = onCompleted
    }
    
    private var activeProblem: MathProblem {
        problems[min(max(0, currentIndex), max(0, problems.count - 1))]
    }
    
    private var feedbackColor: Color {
        switch lastSubmitWasCorrect {
        case .some(true): return palette.primary
        case .some(false): return palette.error
        case .none: return palette.textSecondary
        }
    }
    
    public var body: some View {
        ScrollView {
            VStack(spacing: 16) {
                VStack(spacing: 14) {
                    Text("Problem \(currentIndex + 1) of \(problems.count)")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.warning)
                    
                    Text("\(activeProblem.expression) = ?")
                        .font(.system(size: 30, weight: .heavy, design: .rounded))
                        .foregroundColor(palette.textPrimary)
                        .multilineTextAlignment(.center)
                    
                    TextField("Enter exact integer answer", text: $answerInput)
                        .focused($isFieldFocused)
                        .keyboardType(.numberPad)
                        .font(.system(size: 17, weight: .semibold))
                        .mtmOutlinedField()
                    
                    Text(feedback)
                        .font(.system(size: 12.5, weight: lastSubmitWasCorrect != nil ? .semibold : .regular))
                        .foregroundColor(feedbackColor)
                        .multilineTextAlignment(.center)
                    
                    Button(action: submitAnswer) {
                        Text("Submit Answer")
                            .primaryButtonStyle()
                    }
                }
                .padding(20)
                .frame(maxWidth: .infinity)
                .frostedCardStyle()
            }
            .padding(24)
        }
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            isFieldFocused = true
        }
    }
    
    private func submitAnswer() {
        let eval = ChallengeEngine.evaluateMathSubmission(
            currentIndex: currentIndex,
            totalProblems: problems.count,
            expectedAnswer: activeProblem.expectedAnswer,
            rawAnswerInput: answerInput
        )
        answerInput = ""
        lastSubmitWasCorrect = eval.isCorrect
        feedback = eval.feedbackMessage
        
        if eval.isCorrect {
            hapticFeedback.notificationOccurred(.success)
        } else {
            hapticFeedback.notificationOccurred(.error)
        }
        
        if eval.isGauntletComplete {
            isFieldFocused = false
            onCompleted()
        } else {
            currentIndex = eval.nextProblemIndex
        }
    }
}
