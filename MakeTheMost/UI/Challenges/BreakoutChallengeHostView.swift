import SwiftUI

/// Shared word-aligned `AttributedString` renderer for Scripture & Wisdom Quote typing challenges
/// matching Android v1.0.4 `buildHighlightedPassageText` 1:1.
public enum HighlightedPromptBuilder {
    public static func build(
        targetText: String,
        wordSpans: [PromptWordSpan],
        palette: MakeTheMostPalette
    ) -> AttributedString {
        let cleanTarget = ChallengeEngine.normalizeKeyboardTypography(targetText)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleanTarget.isEmpty else { return AttributedString("") }

        let chars = Array(cleanTarget)
        if wordSpans.isEmpty {
            var base = AttributedString(cleanTarget)
            base.foregroundColor = palette.textPrimary.opacity(0.88)
            base.font = .system(size: 16, weight: .semibold)
            return base
        }

        var result = AttributedString()
        var cursor = 0

        for span in wordSpans {
            let safeStart = min(max(cursor, span.startIndex), chars.count)
            let safeEnd = min(max(safeStart, span.endIndex), chars.count)

            if safeStart > cursor {
                var gap = AttributedString(String(chars[cursor..<safeStart]))
                gap.foregroundColor = palette.textPrimary.opacity(0.88)
                gap.font = .system(size: 16, weight: .semibold)
                result.append(gap)
            }

            if safeEnd > safeStart {
                let wordChars = Array(chars[safeStart..<safeEnd])
                switch span.status {
                case .correct:
                    var piece = AttributedString(String(wordChars))
                    piece.foregroundColor = palette.primary
                    piece.font = .system(size: 16, weight: .bold)
                    result.append(piece)

                case .error, .activeMismatch:
                    var piece = AttributedString(String(wordChars))
                    piece.foregroundColor = palette.error
                    piece.backgroundColor = palette.error.opacity(0.18)
                    piece.font = .system(size: 16, weight: .black)
                    piece.underlineStyle = .single
                    result.append(piece)

                case .activePrefix:
                    let matchedLen = min(max(0, span.activeMatchedPrefixLen), wordChars.count)
                    if matchedLen > 0 {
                        var typedPrefix = AttributedString(String(wordChars[0..<matchedLen]))
                        typedPrefix.foregroundColor = palette.primary
                        typedPrefix.font = .system(size: 16, weight: .bold)
                        typedPrefix.underlineStyle = .single
                        result.append(typedPrefix)
                    }
                    if matchedLen < wordChars.count {
                        var remaining = AttributedString(String(wordChars[matchedLen..<wordChars.count]))
                        remaining.foregroundColor = palette.textPrimary
                        remaining.font = .system(size: 16, weight: .semibold)
                        remaining.underlineStyle = .single
                        result.append(remaining)
                    }

                case .untyped:
                    var piece = AttributedString(String(wordChars))
                    piece.foregroundColor = palette.textPrimary.opacity(0.88)
                    piece.font = .system(size: 16, weight: .semibold)
                    result.append(piece)
                }
            }
            cursor = safeEnd
        }

        if cursor < chars.count {
            var tail = AttributedString(String(chars[cursor..<chars.count]))
            tail.foregroundColor = palette.textPrimary.opacity(0.88)
            tail.font = .system(size: 16, weight: .semibold)
            result.append(tail)
        }

        return result
    }
}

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
                // Header Section matching Android ChallengeScreen.kt
                VStack(alignment: .leading, spacing: 6) {
                    Text("15-MIN TEMPORARY BYPASS CHALLENGE")
                        .font(.system(size: 11, weight: .heavy))
                        .foregroundColor(palette.warning)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(palette.warning.opacity(0.16))
                        .cornerRadius(8)
                    
                    Text(category.displayName)
                        .font(.system(size: 24, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("Unlocking \(targetName) • Difficulty: \(difficulty.displayName)")
                        .font(.system(size: 13))
                        .foregroundColor(palette.textSecondary)
                }
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding(.horizontal, 24)
                .padding(.top, 16)
                .padding(.bottom, 12)
                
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
                
                // Bottom Cancel Action (unchanged per spec item 6)
                Button(action: {
                    appState.currentScreen = .dashboard
                }) {
                    Text("Give Up & Keep 75% Compliance Streak Intact")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.textSecondary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 13)
                }
                .padding(.horizontal, 24)
                .padding(.bottom, 12)
            }
            .background(palette.background.ignoresSafeArea())
        }
    }
}
