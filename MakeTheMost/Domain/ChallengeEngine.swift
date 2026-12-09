import Foundation

public enum PromptWordHighlightStatus: Equatable {
    /// Completed word that matches the expected word 100% (case & punctuation exact) -> Emerald Green
    case correct
    /// Completed word with a typo, wrong case/punctuation, or skipped word -> Bold Crimson Red + Underline
    case error
    /// Currently active word being typed whose characters so far match the expected word prefix -> Underline cursor
    case activePrefix
    /// Currently active word being typed that already has a typo -> Bold Crimson Red + Underline
    case activeMismatch
    /// Future word not yet reached -> Neutral Primary Text
    case untyped
}

public struct PromptWordSpan: Equatable {
    public let word: String
    public let startIndex: Int
    public let endIndex: Int
    public let status: PromptWordHighlightStatus
    public let activeMatchedPrefixLen: Int
    public let typedWord: String?
    public let isSkipped: Bool

    public init(
        word: String,
        startIndex: Int,
        endIndex: Int,
        status: PromptWordHighlightStatus,
        activeMatchedPrefixLen: Int = 0,
        typedWord: String? = nil,
        isSkipped: Bool = false
    ) {
        self.word = word
        self.startIndex = startIndex
        self.endIndex = endIndex
        self.status = status
        self.activeMatchedPrefixLen = activeMatchedPrefixLen
        self.typedWord = typedWord
        self.isSkipped = isSkipped
    }
}

public struct TypingValidationResult: Equatable {
    public let isComplete: Bool
    public let isValidPrefix: Bool
    public let pasteDetected: Bool
    public let firstErrorIndex: Int?
    public let accuracyPercentage: Int
    public let wordSpans: [PromptWordSpan]
    public let errorWordCount: Int
    public let errorHint: String?

    public init(
        isComplete: Bool,
        isValidPrefix: Bool,
        pasteDetected: Bool,
        firstErrorIndex: Int?,
        accuracyPercentage: Int,
        wordSpans: [PromptWordSpan] = [],
        errorWordCount: Int = 0,
        errorHint: String? = nil
    ) {
        self.isComplete = isComplete
        self.isValidPrefix = isValidPrefix
        self.pasteDetected = pasteDetected
        self.firstErrorIndex = firstErrorIndex
        self.accuracyPercentage = accuracyPercentage
        self.wordSpans = wordSpans
        self.errorWordCount = errorWordCount
        self.errorHint = errorHint
    }
}

public struct MathProblem: Identifiable, Equatable {
    public var id: String { expression }
    public let expression: String
    public let expectedAnswer: Int

    public init(expression: String, expectedAnswer: Int) {
        self.expression = expression
        self.expectedAnswer = expectedAnswer
    }
}

public struct MathSubmissionEvaluation: Equatable {
    public let isCorrect: Bool
    public let isGauntletComplete: Bool
    public let nextProblemIndex: Int
    public let feedbackMessage: String

    public init(
        isCorrect: Bool,
        isGauntletComplete: Bool,
        nextProblemIndex: Int,
        feedbackMessage: String
    ) {
        self.isCorrect = isCorrect
        self.isGauntletComplete = isGauntletComplete
        self.nextProblemIndex = nextProblemIndex
        self.feedbackMessage = feedbackMessage
    }
}

/// Pure Swift Challenge Engine matching Android v1.0.4 `ChallengeEngine.kt` 1:1:
/// 1. Semi-global word-sequence alignment for Scripture & Wisdom Quote typing
/// 2. Freshly randomized non-duplicate Cognitive Mental Math problems (without resetting to Problem 1)
public enum ChallengeEngine {

    private struct RawWordToken {
        let word: String
        let startIndex: Int
        let endIndex: Int
    }

    private enum AlignOp {
        case match
        case substitute
        case skipTarget
        case extraInput
    }

    private static let costMatch = 0
    private static let costSkipTarget = 8
    private static let costSubstitute = 10
    private static let costExtraInput = 12

    /// Normalizes mobile smart quotes, curly apostrophes (`’` -> `'`), em/en dashes, and NBSPs
    /// to standard ASCII characters while keeping strict case sensitivity and punctuation.
    public static func normalizeKeyboardTypography(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        var out = String()
        out.reserveCapacity(text.count)
        for ch in text {
            switch ch {
            case "\u{2018}", "\u{2019}", "\u{02BC}", "\u{2032}", "`":
                out.append("'")
            case "\u{201C}", "\u{201D}", "\u{2033}":
                out.append("\"")
            case "\u{2013}", "\u{2014}", "\u{2212}":
                out.append("-")
            case "\u{00A0}", "\u{2007}", "\u{202F}":
                out.append(" ")
            default:
                out.append(ch)
            }
        }
        return out
    }

    private static func tokenizeWithOffsets(_ text: String) -> [RawWordToken] {
        let chars = Array(text)
        var tokens: [RawWordToken] = []
        var i = 0
        while i < chars.count {
            while i < chars.count && chars[i].isWhitespace {
                i += 1
            }
            if i >= chars.count { break }
            let start = i
            while i < chars.count && !chars[i].isWhitespace {
                i += 1
            }
            let word = String(chars[start..<i])
            tokens.append(RawWordToken(word: word, startIndex: start, endIndex: i))
        }
        return tokens
    }

    /// Validates user typing with word-sequence alignment so a single typo or skipped word highlights
    /// ONLY that word in crimson red without cascading red across all subsequent accurate words.
    public static func validateTyping(
        targetText: String,
        previousInput: String,
        newInput: String
    ) -> TypingValidationResult {
        let cleanTarget = normalizeKeyboardTypography(targetText).trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanPrev = normalizeKeyboardTypography(previousInput)
        let cleanNew = normalizeKeyboardTypography(newInput)
        let targetTokens = tokenizeWithOffsets(cleanTarget)

        // Anti-paste / anti-autocomplete burst guard (> 2 characters inserted in a single event)
        if cleanNew.count - cleanPrev.count > 2 {
            let untypedSpans = targetTokens.map { token in
                PromptWordSpan(
                    word: token.word,
                    startIndex: token.startIndex,
                    endIndex: token.endIndex,
                    status: .untyped
                )
            }
            return TypingValidationResult(
                isComplete: false,
                isValidPrefix: false,
                pasteDetected: true,
                firstErrorIndex: cleanPrev.count,
                accuracyPercentage: 0,
                wordSpans: untypedSpans,
                errorWordCount: 0,
                errorHint: nil
            )
        }

        let trimmedStartInput = String(cleanNew.drop(while: { $0.isWhitespace }))
        if trimmedStartInput.isEmpty {
            let initialSpans = targetTokens.enumerated().map { idx, token in
                PromptWordSpan(
                    word: token.word,
                    startIndex: token.startIndex,
                    endIndex: token.endIndex,
                    status: idx == 0 ? .activePrefix : .untyped,
                    activeMatchedPrefixLen: 0
                )
            }
            return TypingValidationResult(
                isComplete: false,
                isValidPrefix: true,
                pasteDetected: false,
                firstErrorIndex: nil,
                accuracyPercentage: 0,
                wordSpans: initialSpans,
                errorWordCount: 0,
                errorHint: nil
            )
        }

        let endsWithWhitespace = cleanNew.last?.isWhitespace == true
        let rawInputWords = trimmedStartInput
            .split(whereSeparator: { $0.isWhitespace })
            .map(String.init)
            .filter { !$0.isEmpty }

        let committedWords: [String]
        let inProgressWord: String?
        if endsWithWhitespace {
            committedWords = rawInputWords
            inProgressWord = nil
        } else {
            committedWords = Array(rawInputWords.dropLast())
            inProgressWord = rawInputWords.last
        }

        let m = committedWords.count
        let n = targetTokens.count

        // Semi-global DP alignment of committedWords[0..<m] against a prefix of targetTokens[0..<n]
        var dp = Array(repeating: Array(repeating: Int.max / 4, count: n + 1), count: m + 1)
        var back = Array(repeating: Array<AlignOp?>(repeating: nil, count: n + 1), count: m + 1)
        dp[0][0] = 0

        if n > 0 {
            for j in 1...n {
                dp[0][j] = j * costSkipTarget
                back[0][j] = .skipTarget
            }
        }
        if m > 0 {
            for i in 1...m {
                dp[i][0] = i * costExtraInput
                back[i][0] = .extraInput
            }
        }

        if m > 0 && n > 0 {
            for i in 1...m {
                for j in 1...n {
                    let isExactMatch = (committedWords[i - 1] == targetTokens[j - 1].word)
                    var bestCost = dp[i - 1][j - 1] + (isExactMatch ? costMatch : costSubstitute)
                    var bestOp: AlignOp = isExactMatch ? .match : .substitute

                    let skipCost = dp[i][j - 1] + costSkipTarget
                    if skipCost < bestCost {
                        bestCost = skipCost
                        bestOp = .skipTarget
                    }

                    let extraCost = dp[i - 1][j] + costExtraInput
                    if extraCost < bestCost {
                        bestCost = extraCost
                        bestOp = .extraInput
                    }

                    dp[i][j] = bestCost
                    back[i][j] = bestOp
                }
            }
        }

        // Smallest j in 0...n minimizing dp[m][j] so trailing untyped words stay .untyped
        var bestJ = 0
        var minCost = dp[m][0]
        if n > 0 {
            for j in 1...n {
                if dp[m][j] < minCost {
                    minCost = dp[m][j]
                    bestJ = j
                }
            }
        }

        var targetStatuses = Array(repeating: PromptWordHighlightStatus.untyped, count: n)
        var targetTypedWords = Array<String?>(repeating: nil, count: n)
        var targetSkipped = Array(repeating: false, count: n)
        var extraWords: [String] = []

        var ci = m
        var cj = bestJ
        while ci > 0 || cj > 0 {
            let op = back[ci][cj]
            switch op {
            case .match:
                targetStatuses[cj - 1] = .correct
                targetTypedWords[cj - 1] = committedWords[ci - 1]
                ci -= 1
                cj -= 1
            case .substitute:
                targetStatuses[cj - 1] = .error
                targetTypedWords[cj - 1] = committedWords[ci - 1]
                ci -= 1
                cj -= 1
            case .skipTarget:
                targetStatuses[cj - 1] = .error
                targetSkipped[cj - 1] = true
                cj -= 1
            case .extraInput:
                extraWords.append(committedWords[ci - 1])
                ci -= 1
            case .none:
                break
            }
            if op == nil { break }
        }
        extraWords.reverse()

        // Evaluate the active word currently being typed (if any)
        var nextTargetIdx = bestJ
        var activePrefixLengths = Array(repeating: 0, count: n)
        if let active = inProgressWord {
            if nextTargetIdx < n {
                let expectedWord = targetTokens[nextTargetIdx].word
                if active == expectedWord {
                    // Exact match on active word allows immediate completion on the final word!
                    targetStatuses[nextTargetIdx] = .correct
                    targetTypedWords[nextTargetIdx] = active
                    nextTargetIdx += 1
                } else if expectedWord.hasPrefix(active) {
                    targetStatuses[nextTargetIdx] = .activePrefix
                    activePrefixLengths[nextTargetIdx] = active.count
                    targetTypedWords[nextTargetIdx] = active
                } else {
                    targetStatuses[nextTargetIdx] = .activeMismatch
                    targetTypedWords[nextTargetIdx] = active
                }
            } else {
                extraWords.append(active)
            }
        } else if nextTargetIdx < n {
            targetStatuses[nextTargetIdx] = .activePrefix
            activePrefixLengths[nextTargetIdx] = 0
        }

        let spans: [PromptWordSpan] = targetTokens.enumerated().map { idx, token in
            PromptWordSpan(
                word: token.word,
                startIndex: token.startIndex,
                endIndex: token.endIndex,
                status: targetStatuses[idx],
                activeMatchedPrefixLen: activePrefixLengths[idx],
                typedWord: targetTypedWords[idx],
                isSkipped: targetSkipped[idx]
            )
        }

        var issueHints: [String] = []
        var firstErrCharIdx: Int? = nil

        for span in spans {
            if span.status == .error || span.status == .activeMismatch {
                if firstErrCharIdx == nil {
                    firstErrCharIdx = span.startIndex
                }
                if span.isSkipped {
                    issueHints.append("Skipped word: \"\(span.word)\"")
                } else {
                    issueHints.append("\"\(span.typedWord ?? "")\" → \"\(span.word)\"")
                }
            }
        }
        for extra in extraWords {
            if firstErrCharIdx == nil {
                firstErrCharIdx = cleanTarget.count
            }
            issueHints.append("Remove extra word: \"\(extra)\"")
        }

        let errorWordCount = issueHints.count
        let allTargetWordsCorrect = n > 0 && spans.allSatisfy { $0.status == .correct }
        let isComplete = allTargetWordsCorrect && extraWords.isEmpty

        let correctChars = spans.reduce(0) { sum, span in
            switch span.status {
            case .correct:
                return sum + span.word.count
            case .activePrefix:
                return sum + span.activeMatchedPrefixLen
            default:
                return sum
            }
        }
        let totalWordChars = max(1, targetTokens.reduce(0) { $0 + $1.word.count })
        let accuracy = isComplete ? 100 : min(99, max(0, (correctChars * 100) / totalWordChars))

        let errorHint: String?
        if issueHints.isEmpty {
            errorHint = nil
        } else if issueHints.count == 1 && nextTargetIdx >= n {
            errorHint = "Almost done! Fix 1 word: \(issueHints[0])"
        } else if issueHints.count == 1 {
            errorHint = "Fix word: \(issueHints[0])"
        } else {
            errorHint = "Fix \(issueHints.count) highlighted words (first: \(issueHints[0]))"
        }

        return TypingValidationResult(
            isComplete: isComplete,
            isValidPrefix: errorWordCount == 0,
            pasteDetected: false,
            firstErrorIndex: firstErrCharIdx,
            accuracyPercentage: accuracy,
            wordSpans: spans,
            errorWordCount: errorWordCount,
            errorHint: errorHint
        )
    }

    // MARK: - Randomized Cognitive Mental Math (Without Streak Reset to Problem 1)

    /// Dynamically generates a fresh, non-duplicate set of mental arithmetic problems every session
    /// (`Standard = 3`, `Challenging = 5`, `Intense = 8`) with exact integer division and positive whole-number answers.
    public static func generateMathGauntlet(
        difficulty: ChallengeDifficulty,
        using rng: inout some RandomNumberGenerator
    ) -> [MathProblem] {
        let count = difficulty.mathProblemCount
        var problems: [MathProblem] = []
        var seenExpressions = Set<String>()
        var attempts = 0

        while problems.count < count && attempts < count * 30 {
            attempts += 1
            let candidate = generateSingleMathProblem(difficulty: difficulty, problemSlot: problems.count, rng: &rng)
            if candidate.expectedAnswer > 0 && seenExpressions.insert(candidate.expression).inserted {
                problems.append(candidate)
            }
        }
        return problems
    }

    public static func generateMathGauntlet(difficulty: ChallengeDifficulty) -> [MathProblem] {
        var sysRng = SystemRandomNumberGenerator()
        return generateMathGauntlet(difficulty: difficulty, using: &sysRng)
    }

    private static func generateSingleMathProblem(
        difficulty: ChallengeDifficulty,
        problemSlot: Int,
        rng: inout some RandomNumberGenerator
    ) -> MathProblem {
        switch difficulty {
        case .easy:
            switch (problemSlot + Int.random(in: 0...3, using: &rng)) % 4 {
            case 0:
                let a = Int.random(in: 12...26, using: &rng)
                let b = Int.random(in: 3...6, using: &rng)
                let c = Int.random(in: 14...49, using: &rng)
                return MathProblem(expression: "(\(a) × \(b)) + \(c)", expectedAnswer: (a * b) + c)
            case 1:
                let a = Int.random(in: 15...29, using: &rng)
                let b = Int.random(in: 3...6, using: &rng)
                let product = a * b
                let c = Int.random(in: 11...max(12, product - 12), using: &rng)
                return MathProblem(expression: "(\(a) × \(b)) - \(c)", expectedAnswer: product - c)
            case 2:
                let divisor = Int.random(in: 4...9, using: &rng)
                let quotient = Int.random(in: 7...16, using: &rng)
                let dividend = divisor * quotient
                let c = Int.random(in: 18...59, using: &rng)
                return MathProblem(expression: "(\(dividend) ÷ \(divisor)) + \(c)", expectedAnswer: quotient + c)
            default:
                let divisor = Int.random(in: 4...9, using: &rng)
                let quotient = Int.random(in: 6...14, using: &rng)
                let dividend = divisor * quotient
                let c = Int.random(in: 3...7, using: &rng)
                return MathProblem(expression: "(\(dividend) ÷ \(divisor)) × \(c)", expectedAnswer: quotient * c)
            }

        case .medium:
            switch (problemSlot + Int.random(in: 0...3, using: &rng)) % 4 {
            case 0:
                let a = Int.random(in: 23...49, using: &rng)
                let b = Int.random(in: 4...8, using: &rng)
                let c = Int.random(in: 27...89, using: &rng)
                return MathProblem(expression: "(\(a) × \(b)) + \(c)", expectedAnswer: (a * b) + c)
            case 1:
                let a = Int.random(in: 26...54, using: &rng)
                let b = Int.random(in: 4...8, using: &rng)
                let product = a * b
                let c = Int.random(in: 24...min(96, max(25, product - 15)), using: &rng)
                return MathProblem(expression: "(\(a) × \(b)) - \(c)", expectedAnswer: product - c)
            case 2:
                let divisor = Int.random(in: 6...14, using: &rng)
                let quotient = Int.random(in: 9...19, using: &rng)
                let dividend = divisor * quotient
                let c = Int.random(in: 6...15, using: &rng)
                return MathProblem(expression: "(\(dividend) ÷ \(divisor)) × \(c)", expectedAnswer: quotient * c)
            default:
                let divisor = Int.random(in: 7...15, using: &rng)
                let quotient = Int.random(in: 11...24, using: &rng)
                let dividend = divisor * quotient
                let c = Int.random(in: 35...98, using: &rng)
                return MathProblem(expression: "(\(dividend) ÷ \(divisor)) + \(c)", expectedAnswer: quotient + c)
            }

        case .brutal:
            switch (problemSlot + Int.random(in: 0...3, using: &rng)) % 4 {
            case 0:
                let a = Int.random(in: 42...89, using: &rng)
                let b = Int.random(in: 6...11, using: &rng)
                let c = Int.random(in: 115...265, using: &rng)
                return MathProblem(expression: "(\(a) × \(b)) + \(c)", expectedAnswer: (a * b) + c)
            case 1:
                let a = Int.random(in: 46...94, using: &rng)
                let b = Int.random(in: 6...11, using: &rng)
                let product = a * b
                let c = Int.random(in: 110...min(260, max(111, product - 25)), using: &rng)
                return MathProblem(expression: "(\(a) × \(b)) - \(c)", expectedAnswer: product - c)
            case 2:
                let divisor = Int.random(in: 8...16, using: &rng)
                let quotient = Int.random(in: 13...27, using: &rng)
                let dividend = divisor * quotient
                let c = Int.random(in: 9...18, using: &rng)
                return MathProblem(expression: "(\(dividend) ÷ \(divisor)) × \(c)", expectedAnswer: quotient * c)
            default:
                let divisor = Int.random(in: 9...18, using: &rng)
                let quotient = Int.random(in: 14...29, using: &rng)
                let dividend = divisor * quotient
                let c = Int.random(in: 12...28, using: &rng)
                let d = Int.random(in: 5...9, using: &rng)
                return MathProblem(expression: "(\(dividend) ÷ \(divisor)) + (\(c) × \(d))", expectedAnswer: quotient + (c * d))
            }
        }
    }

    /// Evaluates a Cognitive Mental Math submission WITHOUT resetting the user back to Problem 1 on a mistake.
    public static func evaluateMathSubmission(
        currentIndex: Int,
        totalProblems: Int,
        expectedAnswer: Int,
        rawAnswerInput: String
    ) -> MathSubmissionEvaluation {
        let safeTotal = max(1, totalProblems)
        let safeIndex = min(max(0, currentIndex), safeTotal - 1)
        let problemNumber = safeIndex + 1
        let parsed = Int(rawAnswerInput.trimmingCharacters(in: .whitespacesAndNewlines))

        guard let parsed = parsed else {
            return MathSubmissionEvaluation(
                isCorrect: false,
                isGauntletComplete: false,
                nextProblemIndex: safeIndex,
                feedbackMessage: "Please enter a valid whole number for Problem \(problemNumber)."
            )
        }

        if parsed == expectedAnswer {
            let isLast = (safeIndex + 1 >= safeTotal)
            return MathSubmissionEvaluation(
                isCorrect: true,
                isGauntletComplete: isLast,
                nextProblemIndex: isLast ? safeIndex : safeIndex + 1,
                feedbackMessage: isLast ? "All problems solved!" : "Correct! Keep going."
            )
        } else {
            return MathSubmissionEvaluation(
                isCorrect: false,
                isGauntletComplete: false,
                nextProblemIndex: safeIndex,
                feedbackMessage: "Incorrect — try Problem \(problemNumber) again."
            )
        }
    }
}
