import SwiftUI

public struct BreakoutChallengeHostView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    
    public let targetId: String
    public let targetName: String
    public let category: ChallengeCategory
    public let difficulty: ChallengeDifficulty
    
    @State private var isCompleted: Bool = false
    
    public init(
        targetId: String = "ALL_APPS",
        targetName: String = "Blocked App",
        category: ChallengeCategory,
        difficulty: ChallengeDifficulty
    ) {
        self.targetId = targetId
        self.targetName = targetName
        self.category = category
        self.difficulty = difficulty
    }
    
    public var body: some View {
        if isCompleted {
            ChallengeSuccessView(
                targetName: targetName,
                onDone: {
                    appState.completeBreakoutChallenge(targetId: targetId)
                }
            )
        } else {
            VStack(spacing: 0) {
                // Top Bar
                HStack {
                    HStack(spacing: 8) {
                        Image(systemName: category.sfSymbol)
                            .foregroundColor(palette.primary)
                        Text(category.displayName)
                            .font(.system(size: 16, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                    }
                    Spacer()
                    Button("Cancel") {
                        appState.currentScreen = .dashboard
                    }
                    .font(.system(size: 14, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
                
                Divider().background(palette.border)
                
                switch category {
                case .physicalSquats:
                    SquatsChallengeView(
                        difficulty: difficulty,
                        onCompleted: { isCompleted = true }
                    )
                case .faithScripture:
                    ScriptureTypingView(
                        difficulty: difficulty,
                        onCompleted: { isCompleted = true }
                    )
                case .productivityQuotes:
                    WisdomQuotesView(
                        difficulty: difficulty,
                        onCompleted: { isCompleted = true }
                    )
                case .cognitiveMath:
                    MathChallengeView(
                        difficulty: difficulty,
                        onCompleted: { isCompleted = true }
                    )
                }
            }
            .background(palette.background.ignoresSafeArea())
        }
    }
}
