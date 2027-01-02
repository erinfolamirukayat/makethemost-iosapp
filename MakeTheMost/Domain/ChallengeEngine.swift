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

    /// Normalizes mobile smart quotes, curly apostrophes (`’` -> `'`), em/en dashes, ellipsis, NBSPs,
    /// and invisible zero-width Unicode format characters to standard ASCII while preserving case & punctuation.
    public static func normalizeKeyboardTypography(_ text: String) -> String {
        guard !text.isEmpty else { return text }
        let lineNormalized = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        var out = String()
        out.reserveCapacity(lineNormalized.count + 4)
        for scalar in lineNormalized.unicodeScalars {
            switch scalar.value {
            case 0x2018, 0x2019, 0x02BC, 0x201A, 0x2032, 0x0060:
                out.append("'")
            case 0x201C, 0x201D, 0x201E, 0x00AB, 0x00BB, 0x2033:
                out.append("\"")
            case 0x2010, 0x2011, 0x2012, 0x2013, 0x2014, 0x2015, 0x2212:
                out.append("-")
            case 0x00A0, 0x2007, 0x202F:
                out.append(" ")
            case 0x2026:
                out.append("...")
            case 0x200B, 0x200C, 0x200D, 0x2060, 0xFEFF, 0x00AD:
                continue
            default:
                if scalar.properties.generalCategory == .format {
                    continue
                }
                out.unicodeScalars.append(scalar)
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

    // MARK: - Upgrade 10: Strict 3-Guardrail Driving Voice Safety Check (~85% Monotonic Word Match)

    public static let spokenMatchRequiredRatio: Double = 0.85
    public static let drivingVoiceUnlockMinutes: Int = 2
    public static let maxDrivingVoiceChecksPerHour: Int = 2
    public static let drivingVoiceRollingWindowMs: Int64 = 60 * 60 * 1000

    /// Eligible messaging, chat, SMS & email bundle/package identifiers.
    /// Pure feed/video/entertainment apps (TikTok, Instagram, YouTube, Reddit, Facebook feed, X, Snapchat, games)
    /// and all browser websites are strictly excluded.
    public static let drivingLogisticsAppPackages: Set<String> = [
        // Android package IDs (1:1 parity)
        "com.whatsapp",
        "com.whatsapp.w4b",
        "org.telegram.messenger",
        "org.telegram.messenger.web",
        "org.thunderdog.challegram",
        "org.thoughtcrime.securesms",
        "com.facebook.orca",
        "com.facebook.mlite",
        "com.google.android.apps.messaging",
        "com.samsung.android.messaging",
        "com.android.mms",
        "com.google.android.gm",
        "com.google.android.gm.lite",
        "com.android.email",
        "com.microsoft.office.outlook",
        "com.yahoo.mobile.client.android.mail",
        "ch.protonmail.android",
        "com.samsung.android.email.provider",
        "com.slack",
        "com.microsoft.teams",
        "com.google.android.apps.dynamite",
        "com.discord",
        "com.viber.voip",
        "jp.naver.line.android",
        "com.tencent.mm",
        "com.kakao.talk",
        "com.imo.android.imoim",
        "im.thebot.messenger",
        // iOS bundle IDs
        "net.whatsapp.whatsapp",
        "net.whatsapp.whatsappsmb",
        "ph.telegra.telegraph",
        "org.whispersystems.signal",
        "com.facebook.messenger",
        "com.apple.mobilesms",
        "com.apple.mobilemail",
        "com.google.gmail",
        "com.yahoo.aerogram",
        "ch.protonmail.protonmail",
        "com.tinyspeck.chatlyio",
        "com.microsoft.skype.teams",
        "com.google.dynamite",
        "com.hammerandchisel.discord",
        "com.viber",
        "jp.naver.line",
        "com.tencent.xin",
        "com.iwilab.kakaotalk"
    ]

    /// Exact normalized localized app display names on iOS (since Screen Time `Application` exposes
    /// `localizedDisplayName` rather than raw bundle IDs on physical iPhones).
    public static let drivingLogisticsDisplayNames: Set<String> = [
        "whatsapp",
        "whatsapp business",
        "telegram",
        "signal",
        "messenger",
        "facebook messenger",
        "messages",
        "imessage",
        "mail",
        "apple mail",
        "gmail",
        "outlook",
        "microsoft outlook",
        "yahoo mail",
        "proton mail",
        "protonmail",
        "slack",
        "teams",
        "microsoft teams",
        "google chat",
        "discord",
        "viber",
        "line",
        "wechat",
        "kakaotalk",
        "imo",
        "botim"
    ]

    public static func isDrivingVoiceEligibleTarget(
        targetIdentifier: String?,
        targetDisplayName: String? = nil,
        isUrl: Bool = false
    ) -> Bool {
        if isUrl { return false }
        let cleanId = (targetIdentifier ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if !cleanId.isEmpty && cleanId != "all_apps" {
            // Reject website-style domains if passed as identifier
            if !drivingLogisticsAppPackages.contains(cleanId) {
                if cleanId.contains("/") || cleanId.hasSuffix(".com") || cleanId.hasSuffix(".org") || cleanId.hasSuffix(".net") || cleanId.hasSuffix(".tv") || cleanId.hasSuffix(".io") {
                    return false
                }
                if cleanId.contains(".") {
                    return false
                }
            } else {
                return true
            }
        }
        // Check localized display name when iOS Screen Time shield passed the app's display name
        let rawName = (targetDisplayName ?? targetIdentifier ?? "")
        let cleanedName = PresetCatalog.cleanAppLabel(rawName)
            .split(separator: "(").first.map(String.init)?
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .lowercased() ?? ""
        guard !cleanedName.isEmpty else { return false }
        if cleanedName.contains(".com") || cleanedName.contains(".org") || cleanedName.contains(".net") || cleanedName.contains("web") {
            return false
        }
        return drivingLogisticsDisplayNames.contains(cleanedName)
    }

    public static func pruneDrivingVoiceTimestamps(_ timestampsMs: [Int64], nowMs: Int64) -> [Int64] {
        timestampsMs
            .filter { ts in
                let delta = nowMs - ts
                return delta >= 0 && delta < drivingVoiceRollingWindowMs
            }
            .sorted()
    }

    public static func remainingDrivingVoiceChecksThisHour(_ timestampsMs: [Int64], nowMs: Int64) -> Int {
        let active = pruneDrivingVoiceTimestamps(timestampsMs, nowMs: nowMs)
        return max(0, maxDrivingVoiceChecksPerHour - active.count)
    }

    public static func minutesUntilNextDrivingVoiceCheck(_ timestampsMs: [Int64], nowMs: Int64) -> Int {
        let active = pruneDrivingVoiceTimestamps(timestampsMs, nowMs: nowMs)
        guard active.count >= maxDrivingVoiceChecksPerHour, let oldest = active.first else {
            return 0
        }
        let remMs = max(1, oldest + drivingVoiceRollingWindowMs - nowMs)
        return max(1, Int((remMs + 59_999) / 60_000))
    }

    public static func buildDrivingPurposePledge(rawTargetName: String) -> String {
        let beforeParen = rawTargetName.components(separatedBy: "(").first ?? rawTargetName
        let cleaned = beforeParen.trimmingCharacters(in: .whitespacesAndNewlines)
        let target = (cleaned.isEmpty || cleaned == "Distracting App" || cleaned == "Blocked App") ? "this app" : cleaned
        return "I am opening \(target) for one specific task, and I will close it right after."
    }

    private static let spokenNumberWords: [String: String] = [
        "0": "zero", "1": "one", "2": "two", "3": "three", "4": "four",
        "5": "five", "6": "six", "7": "seven", "8": "eight", "9": "nine",
        "10": "ten", "1st": "first", "2nd": "second", "3rd": "third"
    ]

    private static let spokenContractions: [String: [String]] = [
        "i'm": ["i", "am"], "im": ["i", "am"],
        "i'll": ["i", "will"], "i've": ["i", "have"], "i'd": ["i", "would"],
        "you're": ["you", "are"], "you'll": ["you", "will"], "you've": ["you", "have"],
        "we're": ["we", "are"], "we'll": ["we", "will"], "they're": ["they", "are"],
        "it's": ["it", "is"], "that's": ["that", "is"], "there's": ["there", "is"],
        "what's": ["what", "is"], "who's": ["who", "is"], "he's": ["he", "is"],
        "she's": ["she", "is"], "let's": ["let", "us"],
        "don't": ["do", "not"], "dont": ["do", "not"],
        "doesn't": ["does", "not"], "didn't": ["did", "not"],
        "can't": ["can", "not"], "cannot": ["can", "not"],
        "won't": ["will", "not"], "wouldn't": ["would", "not"],
        "shouldn't": ["should", "not"], "couldn't": ["could", "not"],
        "isn't": ["is", "not"], "aren't": ["are", "not"],
        "wasn't": ["was", "not"], "weren't": ["were", "not"]
    ]

    private static let biblicalSpeechEquivalents: [String: Set<String>] = [
        "brethren": ["brothers", "brother", "bretheren"],
        "unto": ["to", "into", "onto"],
        "thee": ["you"], "thou": ["you"], "thy": ["your"],
        "thine": ["your", "yours"], "ye": ["you"],
        "hath": ["has"], "doth": ["does"],
        "shalt": ["shall"], "wilt": ["will"], "art": ["are"]
    ]

    private static func normalizeTokenForSpeech(_ rawWord: String) -> [String] {
        let ascii = normalizeKeyboardTypography(rawWord).lowercased()
        let core = ascii
            .replacingOccurrences(of: #"^[^a-z0-9']+"#, with: "", options: .regularExpression)
            .replacingOccurrences(of: #"[^a-z0-9']+$"#, with: "", options: .regularExpression)
        if core.isEmpty { return [] }

        if let expanded = spokenContractions[core] {
            return expanded
        }

        if core.contains("-") || core.contains(".") {
            return core
                .components(separatedBy: CharacterSet(charactersIn: "-."))
                .compactMap { part -> String? in
                    let cleanPart = String(part.filter { $0.isLetter || $0.isNumber })
                    guard !cleanPart.isEmpty else { return nil }
                    return spokenNumberWords[cleanPart] ?? cleanPart
                }
        }

        let alnum = String(core.filter { $0.isLetter || $0.isNumber })
        guard !alnum.isEmpty else { return [] }
        return [spokenNumberWords[alnum] ?? alnum]
    }

    private static func boundedEditDistance(_ a: String, _ b: String, maxDist: Int = 2) -> Int {
        if a == b { return 0 }
        let aChars = Array(a)
        let bChars = Array(b)
        if abs(aChars.count - bChars.count) > maxDist { return maxDist + 1 }
        if bChars.isEmpty { return aChars.count }

        var prev = Array(0...bChars.count)
        var curr = Array(repeating: 0, count: bChars.count + 1)
        for i in 1...aChars.count {
            curr[0] = i
            var rowMin = curr[0]
            for j in 1...bChars.count {
                let cost = (aChars[i - 1] == bChars[j - 1]) ? 0 : 1
                curr[j] = min(prev[j] + 1, min(curr[j - 1] + 1, prev[j - 1] + cost))
                if curr[j] < rowMin { rowMin = curr[j] }
            }
            if rowMin > maxDist { return maxDist + 1 }
            prev = curr
        }
        return prev[bChars.count]
    }

    internal static func isSpokenWordFuzzyMatch(_ targetWord: String, _ spokenWord: String) -> Bool {
        if targetWord == spokenWord { return true }
        if biblicalSpeechEquivalents[targetWord]?.contains(spokenWord) == true { return true }
        if biblicalSpeechEquivalents[spokenWord]?.contains(targetWord) == true { return true }

        let minLen = min(targetWord.count, spokenWord.count)
        let maxLen = max(targetWord.count, spokenWord.count)
        if minLen >= 4 && (maxLen - minLen) <= 3 {
            let shorter = targetWord.count <= spokenWord.count ? targetWord : spokenWord
            let longer = targetWord.count <= spokenWord.count ? spokenWord : targetWord
            if longer.hasPrefix(shorter) { return true }
        }

        if minLen >= 7 {
            return boundedEditDistance(targetWord, spokenWord, maxDist: 2) <= 2
        } else if minLen >= 4 {
            return boundedEditDistance(targetWord, spokenWord, maxDist: 1) <= 1
        }
        return false
    }

    public static func validateSpokenChallenge(
        targetText: String,
        spokenTranscript: String
    ) -> TypingValidationResult {
        let cleanTarget = normalizeKeyboardTypography(targetText).trimmingCharacters(in: .whitespacesAndNewlines)
        let displayTokens = tokenizeWithOffsets(cleanTarget)
        if displayTokens.isEmpty {
            return TypingValidationResult(
                isComplete: true,
                isValidPrefix: true,
                pasteDetected: false,
                firstErrorIndex: nil,
                accuracyPercentage: 100
            )
        }

        struct IndexedTargetSpeechWord {
            let word: String
            let displayIdx: Int
        }

        var expandedTargets: [IndexedTargetSpeechWord] = []
        for (displayIdx, rawTok) in displayTokens.enumerated() {
            for sub in normalizeTokenForSpeech(rawTok.word) {
                expandedTargets.append(IndexedTargetSpeechWord(word: sub, displayIdx: displayIdx))
            }
        }

        let spokenWords = spokenTranscript
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })
            .flatMap { normalizeTokenForSpeech(String($0)) }

        if expandedTargets.isEmpty {
            return TypingValidationResult(
                isComplete: true,
                isValidPrefix: true,
                pasteDetected: false,
                firstErrorIndex: nil,
                accuracyPercentage: 100
            )
        }

        if spokenWords.isEmpty {
            let initialSpans = displayTokens.map {
                PromptWordSpan(word: $0.word, startIndex: $0.startIndex, endIndex: $0.endIndex, status: .untyped)
            }
            return TypingValidationResult(
                isComplete: false,
                isValidPrefix: true,
                pasteDetected: false,
                firstErrorIndex: nil,
                accuracyPercentage: 0,
                wordSpans: initialSpans
            )
        }

        let n = expandedTargets.count
        let m = spokenWords.count
        var dp = Array(repeating: Array(repeating: 0, count: m + 1), count: n + 1)

        for i in stride(from: n - 1, through: 0, by: -1) {
            let tWord = expandedTargets[i].word
            for j in stride(from: m - 1, through: 0, by: -1) {
                if isSpokenWordFuzzyMatch(tWord, spokenWords[j]) {
                    dp[i][j] = 1 + dp[i + 1][j + 1]
                } else {
                    dp[i][j] = max(dp[i + 1][j], dp[i][j + 1])
                }
            }
        }

        var matchedExpanded = Array(repeating: false, count: n)
        var ti = 0
        var sj = 0
        while ti < n && sj < m {
            if isSpokenWordFuzzyMatch(expandedTargets[ti].word, spokenWords[sj]) &&
                dp[ti][sj] == 1 + dp[ti + 1][sj + 1] {
                matchedExpanded[ti] = true
                ti += 1
                sj += 1
            } else if dp[ti + 1][sj] >= dp[ti][sj + 1] {
                ti += 1
            } else {
                sj += 1
            }
        }

        let matchedCount = matchedExpanded.filter { $0 }.count
        let requiredCount = min(n, max(1, Int(ceil(Double(n) * spokenMatchRequiredRatio))))
        let isComplete = matchedCount >= requiredCount
        let rawPercent = min(100, max(0, (matchedCount * 100) / n))
        let displayPercent = isComplete ? 100 : min(99, rawPercent)

        var countsPerDisplay = Array(repeating: 0, count: displayTokens.count)
        var matchedPerDisplay = Array(repeating: 0, count: displayTokens.count)
        for idx in 0..<n {
            let dIdx = expandedTargets[idx].displayIdx
            countsPerDisplay[dIdx] += 1
            if matchedExpanded[idx] {
                matchedPerDisplay[dIdx] += 1
            }
        }

        let spans = displayTokens.enumerated().map { dIdx, tok -> PromptWordSpan in
            let wordMatched = countsPerDisplay[dIdx] > 0 && (matchedPerDisplay[dIdx] * 2 >= countsPerDisplay[dIdx])
            return PromptWordSpan(
                word: tok.word,
                startIndex: tok.startIndex,
                endIndex: tok.endIndex,
                status: (wordMatched || isComplete) ? .correct : .untyped
            )
        }

        return TypingValidationResult(
            isComplete: isComplete,
            isValidPrefix: true,
            pasteDetected: false,
            firstErrorIndex: nil,
            accuracyPercentage: displayPercent,
            wordSpans: spans
        )
    }

    public static func selectBestSpokenCandidate(targetText: String, candidates: [String]) -> String {
        guard !candidates.isEmpty else { return "" }
        if candidates.count == 1 { return candidates[0] }
        return candidates.max { a, b in
            let resA = validateSpokenChallenge(targetText: targetText, spokenTranscript: a)
            let resB = validateSpokenChallenge(targetText: targetText, spokenTranscript: b)
            let scoreA = (resA.isComplete ? 1000 : 0) + resA.accuracyPercentage
            let scoreB = (resB.isComplete ? 1000 : 0) + resB.accuracyPercentage
            return scoreA < scoreB
        } ?? candidates[0]
    }

    // MARK: - Upgrade 8: Custom Memory Scripture Validation & Multi-Verse YouVersion Smart Paste

    public static let maxMemoryScriptureReferenceLength = 50
    public static let minMemoryScriptureChars = 45
    public static let minMemoryScriptureWords = 8
    public static let maxMemoryScriptureChars = 500

    private static let fullTranslationNameToCode: [String: String] = [
        "new king james version": "NKJV",
        "king james version": "KJV",
        "new international version": "NIV",
        "english standard version": "ESV",
        "new living translation": "NLT",
        "christian standard bible": "CSB",
        "new american standard bible": "NASB",
        "amplified bible": "AMP",
        "the message": "MSG",
        "new revised standard version": "NRSV",
        "legacy standard bible": "LSB",
        "world english bible": "WEB",
        "new english translation": "NET"
    ]

    private static let bibleBookNames: [String] = [
        "Song of Solomon", "Song of Songs",
        "1 Samuel", "2 Samuel", "I Samuel", "II Samuel", "1 Sam", "2 Sam",
        "1 Kings", "2 Kings", "I Kings", "II Kings", "1 Kgs", "2 Kgs",
        "1 Chronicles", "2 Chronicles", "I Chronicles", "II Chronicles", "1 Chron", "2 Chron", "1 Chr", "2 Chr",
        "1 Corinthians", "2 Corinthians", "I Corinthians", "II Corinthians", "1 Cor", "2 Cor",
        "1 Thessalonians", "2 Thessalonians", "I Thessalonians", "II Thessalonians", "1 Thess", "2 Thess", "1 Th", "2 Th",
        "1 Timothy", "2 Timothy", "I Timothy", "II Timothy", "1 Tim", "2 Tim",
        "1 Peter", "2 Peter", "I Peter", "II Peter", "1 Pet", "2 Pet",
        "1 John", "2 John", "3 John", "I John", "II John", "III John", "1 Jhn", "2 Jhn", "3 Jhn", "1 Jn", "2 Jn", "3 Jn",
        "Genesis", "Gen", "Exodus", "Exod", "Ex", "Leviticus", "Lev", "Numbers", "Num",
        "Deuteronomy", "Deut", "Dt", "Joshua", "Josh", "Judges", "Judg", "Jdg", "Ruth",
        "Ezra", "Nehemiah", "Neh", "Esther", "Esth", "Est", "Job",
        "Psalms", "Psalm", "Psa", "Ps", "Proverbs", "Prov", "Prv", "Pro",
        "Ecclesiastes", "Eccl", "Ecc", "Songs", "Song", "SOS",
        "Isaiah", "Isa", "Jeremiah", "Jer", "Lamentations", "Lam", "Ezekiel", "Ezek", "Eze",
        "Daniel", "Dan", "Hosea", "Hos", "Joel", "Amos", "Obadiah", "Obad", "Oba",
        "Jonah", "Jon", "Micah", "Mic", "Nahum", "Nah", "Habakkuk", "Hab",
        "Zephaniah", "Zeph", "Zep", "Haggai", "Hag", "Zechariah", "Zech", "Zec", "Malachi", "Mal",
        "Matthew", "Matt", "Mat", "Mt", "Mark", "Mrk", "Mk", "Luke", "Luk", "Lk",
        "John", "Jhn", "Jn", "Acts", "Act", "Romans", "Rom",
        "Galatians", "Gal", "Ephesians", "Eph", "Philippians", "Phil", "Php",
        "Colossians", "Col", "Titus", "Tit", "Philemon", "Phlm", "Phm",
        "Hebrews", "Heb", "James", "Jas", "Jam", "Jude", "Jud",
        "Revelations", "Revelation", "Rev"
    ]

    private static let bibleBookPattern: String = {
        bibleBookNames.map { NSRegularExpression.escapedPattern(for: $0) }.joined(separator: "|")
    }()

    private static let chapterVersePattern =
        #"\d{1,3}(?::\d{1,3}[a-c]?(?:\s*[-–—]\s*\d{1,3}(?::\d{1,3}[a-c]?)?|\s*,\s*\d{1,3}(?:\s*[-–—]\s*\d{1,3})?)*|\s*[-–—]\s*\d{1,3})?"#

    private static let translationSuffixPattern =
        #"(?:\s*(?:[-–—]\s*)?(?:\([A-Za-z]{2,8}\d{0,4}\)|\[[A-Za-z]{2,8}\d{0,4}\]|[A-Z]{2,8}\d{0,4}))?"#

    private static let shareUrlRegex: NSRegularExpression = {
        try! NSRegularExpression(
            pattern: #"(?i)\b(?:https?://\S+|(?:www\.|my\.bible\.com/|bible\.com/|bible\.us/|biblegateway\.com/)\S+)"#
        )
    }()

    private static let superscriptOrBracketVerseNumRegex: NSRegularExpression = {
        try! NSRegularExpression(
            pattern: #"[\u2070\u00B9\u00B2\u00B3\u2074-\u2079]+|\[\d{1,3}\]"#
        )
    }()

    private static let standaloneBibleRefRegex: NSRegularExpression = {
        try! NSRegularExpression(
            pattern: #"^[\s\-–—~•|]*((?:(?i:\#(bibleBookPattern)))\.?\s+\#(chapterVersePattern)\#(translationSuffixPattern))[\s\-–—~•|]*$"#
        )
    }()

    private static let singleChapterBookPrefixRegex: NSRegularExpression = {
        try! NSRegularExpression(
            pattern: #"^(?i:Obadiah|Obad|Oba|Philemon|Phlm|Phm|2\s+John|3\s+John|II\s+John|III\s+John|2\s+Jn|3\s+Jn|Jude|Jud)\b"#
        )
    }()

    private static let leadingInlineRefRegex: NSRegularExpression = {
        try! NSRegularExpression(
            pattern: #"^[\s]*((?:(?i:\#(bibleBookPattern)))\.?\s+\d{1,3}:\d{1,3}[a-c]?(?:\s*[-–—]\s*\d{1,3}(?::\d{1,3}[a-c]?)?|\s*,\s*\d{1,3}(?:\s*[-–—]\s*\d{1,3})?)*\#(translationSuffixPattern))\s*(?:[-–—:]\s*|\s+(?=[\u201C"]))(.+)$"#
        )
    }()

    private static let trailingDashRefRegex: NSRegularExpression = {
        try! NSRegularExpression(
            pattern: #"^(.+?)\s+[-–—~]\s+((?:(?i:\#(bibleBookPattern)))\.?\s+\#(chapterVersePattern)\#(translationSuffixPattern))\s*$"#
        )
    }()

    private static func regexFirstCaptures(_ regex: NSRegularExpression, in text: String) -> [String]? {
        let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: nsRange) else { return nil }
        var groups: [String] = []
        for idx in 0..<match.numberOfRanges {
            let r = match.range(at: idx)
            if r.location != NSNotFound, let sr = Range(r, in: text) {
                groups.append(String(text[sr]))
            } else {
                groups.append("")
            }
        }
        return groups
    }

    private static func regexContainsMatch(_ regex: NSRegularExpression, in text: String) -> Bool {
        let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
        return regex.firstMatch(in: text, options: [], range: nsRange) != nil
    }

    private static func regexReplaceFirst(_ regex: NSRegularExpression, in text: String, with replacement: String) -> String {
        let nsRange = NSRange(text.startIndex..<text.endIndex, in: text)
        guard let match = regex.firstMatch(in: text, options: [], range: nsRange),
              let sr = Range(match.range, in: text) else {
            return text
        }
        var copy = text
        copy.replaceSubrange(sr, with: replacement)
        return copy
    }

    private static func extractStandaloneBibleReference(_ candidate: String) -> String? {
        let trimmed = candidate.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, trimmed.count <= 65 else { return nil }
        guard let groups = regexFirstCaptures(standaloneBibleRefRegex, in: trimmed), groups.count > 1 else {
            return nil
        }
        let core = groups[1]
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
        if !core.contains(":") && !regexContainsMatch(singleChapterBookPrefixRegex, in: core) {
            return nil
        }
        return core
    }

    private static func collapseMultiParagraphContinuationQuotes(_ text: String) -> (String, Bool) {
        let normalizedNewlines = text
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        let lines = normalizedNewlines
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        guard lines.count > 1 else { return (text, false) }

        var changed = false
        var curlyDepth = 0
        var straightUnclosed = false
        let hasCurlyAnywhere = normalizedNewlines.contains("\u{201C}") || normalizedNewlines.contains("\u{201D}")

        var rebuilt: [String] = []
        rebuilt.reserveCapacity(lines.count)

        for (idx, rawLine) in lines.enumerated() {
            var line = rawLine
            if hasCurlyAnywhere {
                if idx > 0 && curlyDepth > 0 && line.hasPrefix("\u{201C}") {
                    line = String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
                    changed = true
                }
                for ch in line {
                    if ch == "\u{201C}" {
                        curlyDepth += 1
                    } else if ch == "\u{201D}" {
                        curlyDepth = max(0, curlyDepth - 1)
                    }
                }
            } else {
                if idx > 0 && straightUnclosed && line.hasPrefix("\"") {
                    line = String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
                    changed = true
                }
                let quoteCount = line.filter { $0 == "\"" }.count
                if quoteCount % 2 != 0 {
                    straightUnclosed.toggle()
                }
            }
            rebuilt.append(line)
        }
        return (rebuilt.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines), changed)
    }

    private static func stripSequentialInlineVerseNumbers(
        _ passage: String,
        extractedReference: String?
    ) -> (String, Bool) {
        guard let ref = extractedReference?.trimmingCharacters(in: .whitespacesAndNewlines),
              !ref.isEmpty,
              !passage.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty else {
            return (passage, false)
        }

        var startVerse: Int? = nil
        if let colonRegex = try? NSRegularExpression(pattern: #":(\d{1,3})\b"#),
           let groups = regexFirstCaptures(colonRegex, in: ref), groups.count > 1 {
            startVerse = Int(groups[1])
        } else if regexContainsMatch(singleChapterBookPrefixRegex, in: ref),
                  let numRegex = try? NSRegularExpression(pattern: #"\b(\d{1,3})\b"#),
                  let groups = regexFirstCaptures(numRegex, in: ref), groups.count > 1 {
            startVerse = Int(groups[1])
        }

        guard let startV = startVerse,
              let leadRegex = try? NSRegularExpression(pattern: #"^\s*\#(startV)(?:[.)])?\s+(?=[A-Z"'\u201C\u2018])"#),
              regexContainsMatch(leadRegex, in: passage) else {
            return (passage, false)
        }

        var current = regexReplaceFirst(leadRegex, in: passage, with: "")
        for v in (startV + 1)...(startV + 30) {
            if let nextRegex = try? NSRegularExpression(pattern: #"(?<=^|\s)\#(v)(?:[.)])?\s+(?=[A-Z"'\u201C\u2018])"#) {
                let replaced = regexReplaceFirst(nextRegex, in: current, with: "")
                if replaced != current {
                    current = replaced
                }
            }
        }
        return (current.trimmingCharacters(in: .whitespacesAndNewlines), true)
    }

    /// Strips outer wrapper quotation marks AND multi-verse/multi-paragraph YouVersion continuation quotes
    /// while preserving balanced mid-sentence dialogue quotes.
    public static func stripOuterWrapperQuotes(_ raw: String) -> (String, Bool) {
        var current = raw
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
            .trimmingCharacters(in: .whitespacesAndNewlines)
        guard current.count >= 2 else { return (current, false) }
        var changed = false

        let (collapsedInitial, didCollapseInitial) = collapseMultiParagraphContinuationQuotes(current)
        if didCollapseInitial {
            current = collapsedInitial
            changed = true
        }

        func isOpenDouble(_ ch: Character) -> Bool {
            ch == "\u{201C}" || ch == "\"" || ch == "\u{00AB}" || ch == "\u{201E}"
        }
        func isCloseDouble(_ ch: Character) -> Bool {
            ch == "\u{201D}" || ch == "\"" || ch == "\u{00BB}" || ch == "\u{2033}"
        }

        while current.count >= 2, let firstCh = current.first, let lastCh = current.last,
              isOpenDouble(firstCh), isCloseDouble(lastCh) {
            let chars = Array(current)
            let hasCurly = current.contains("\u{201C}") || current.contains("\u{201D}")
            let isSiblingQuotes: Bool
            if hasCurly && firstCh == "\u{201C}" && lastCh == "\u{201D}" {
                var depth = 0
                var droppedToZeroMidway = false
                for i in 0..<chars.count {
                    if chars[i] == "\u{201C}" { depth += 1 }
                    else if chars[i] == "\u{201D}" { depth -= 1 }
                    if depth <= 0 && i < chars.count - 1 {
                        droppedToZeroMidway = true
                    }
                }
                isSiblingQuotes = droppedToZeroMidway && depth == 0
            } else {
                let totalStraight = chars.filter { $0 == "\"" }.count
                isSiblingQuotes = totalStraight >= 4 && !current.hasPrefix("\"\"") && !current.hasSuffix("\"\"")
            }

            if isSiblingQuotes { break }
            let openWasCurly = (firstCh == "\u{201C}")
            let closeWasCurly = (lastCh == "\u{201D}")
            let innerCandidate = String(chars[1..<(chars.count - 1)]).trimmingCharacters(in: .whitespacesAndNewlines)

            if openWasCurly && closeWasCurly &&
                !innerCandidate.hasPrefix("\u{201C}") &&
                innerCandidate.filter({ $0 == "\u{201C}" }).count > innerCandidate.filter({ $0 == "\u{201D}" }).count {
                current = String(current.dropFirst()).trimmingCharacters(in: .whitespaces)
                changed = true
                break
            }
            current = innerCandidate
            changed = true
        }

        let (collapsedAfter, didCollapseAfter) = collapseMultiParagraphContinuationQuotes(current)
        if didCollapseAfter {
            current = collapsedAfter
            changed = true
        }

        let lines = current
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }
        if lines.count > 1 {
            let cleanedLines = lines.map { line -> String in
                if (line.hasPrefix("\u{201C}") && !line.contains("\u{201D}")) ||
                    (line.hasPrefix("\"") && line.filter({ $0 == "\"" }).count == 1) {
                    changed = true
                    return String(line.dropFirst()).trimmingCharacters(in: .whitespaces)
                }
                return line
            }
            current = cleanedLines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)
        }

        while let firstCh = current.first {
            let openCurlyExcess = (firstCh == "\u{201C}" &&
                current.filter({ $0 == "\u{201C}" }).count > current.filter({ $0 == "\u{201D}" }).count)
            let oddStraight = (firstCh == "\"" && current.filter({ $0 == "\"" }).count % 2 != 0)
            let unclosedSingleCurly = (firstCh == "\u{2018}" && !current.dropFirst().contains("\u{2019}"))
            if openCurlyExcess || oddStraight || unclosedSingleCurly {
                current = String(current.dropFirst()).trimmingCharacters(in: .whitespacesAndNewlines)
                changed = true
            } else {
                break
            }
        }

        while let lastCh = current.last {
            let closeCurlyExcess = (lastCh == "\u{201D}" &&
                current.filter({ $0 == "\u{201D}" }).count > current.filter({ $0 == "\u{201C}" }).count)
            let oddStraight = (lastCh == "\"" && current.filter({ $0 == "\"" }).count % 2 != 0)
            if closeCurlyExcess || oddStraight {
                current = String(current.dropLast()).trimmingCharacters(in: .whitespacesAndNewlines)
                changed = true
            } else {
                break
            }
        }

        if !current.contains("\u{201C}") && current.contains("\u{201D}") {
            current = current.replacingOccurrences(of: "\u{201D}", with: "")
            changed = true
        }

        if current.count >= 2, let f = current.first, let l = current.last {
            let singleCurlyWrap = (f == "\u{201C}" && l == "\u{201D}" &&
                current.filter({ $0 == "\u{201C}" }).count == 1 &&
                current.filter({ $0 == "\u{201D}" }).count == 1)
            let singleStraightWrap = (f == "\"" && l == "\"" && current.filter({ $0 == "\"" }).count == 2)
            let singleAposWrap = (f == "\u{2018}" && l == "\u{2019}" &&
                current.filter({ $0 == "\u{2018}" }).count == 1 &&
                current.filter({ $0 == "\u{2019}" }).count == 1)
            if singleCurlyWrap || singleStraightWrap || singleAposWrap {
                let arr = Array(current)
                current = String(arr[1..<(arr.count - 1)]).trimmingCharacters(in: .whitespacesAndNewlines)
                changed = true
            }
        }

        return (current, changed)
    }

    public static func sanitizeMemoryScriptureField(_ raw: String) -> String {
        let normalized = normalizeKeyboardTypography(raw)
        var filtered = String()
        filtered.reserveCapacity(normalized.count)
        for scalar in normalized.unicodeScalars {
            if scalar == "\n" || scalar == "\r" || scalar == "\t" {
                filtered.append(" ")
            } else if CharacterSet.controlCharacters.contains(scalar) {
                continue
            } else {
                filtered.unicodeScalars.append(scalar)
            }
        }
        return filtered
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            .trimmingCharacters(in: .whitespacesAndNewlines)
    }

    public static func countWords(_ text: String) -> Int {
        let trimmed = text.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return 0 }
        return trimmed.split(whereSeparator: { $0.isWhitespace }).count
    }

    /// Parses scripture copied from YouVersion, BibleGateway, or any Bible app (1:1 parity with Android `ChallengeEngine.kt`).
    public static func parseCopiedScripture(_ rawInput: String) -> ParsedScriptureInput {
        let normalizedLinesInput = rawInput
            .replacingOccurrences(of: "\r\n", with: "\n")
            .replacingOccurrences(of: "\r", with: "\n")
        if normalizedLinesInput.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return ParsedScriptureInput(extractedReference: nil, cleanedPassageText: "", didExtractMetadata: false)
        }

        let fullRange = NSRange(normalizedLinesInput.startIndex..<normalizedLinesInput.endIndex, in: normalizedLinesInput)
        let hadUrl = shareUrlRegex.firstMatch(in: normalizedLinesInput, options: [], range: fullRange) != nil
        let withoutUrls = shareUrlRegex.stringByReplacingMatches(
            in: normalizedLinesInput,
            options: [],
            range: fullRange,
            withTemplate: " "
        )

        var lines = withoutUrls
            .components(separatedBy: "\n")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .filter { !$0.isEmpty }

        var extractedRef: String? = nil

        // 1. Trailing line standalone reference (YouVersion standard layout)
        if lines.count >= 2, let bottomRef = extractStandaloneBibleReference(lines[lines.count - 1]) {
            extractedRef = bottomRef
            lines.removeLast()
        }

        // 2. Leading line standalone reference (BibleGateway / web layout)
        if extractedRef == nil && lines.count >= 2, let topRef = extractStandaloneBibleReference(lines[0]) {
            extractedRef = topRef
            lines.removeFirst()
            if lines.count >= 2, let transCode = fullTranslationNameToCode[lines[0].lowercased()] {
                lines.removeFirst()
                if !(extractedRef?.localizedCaseInsensitiveContains(transCode) ?? false) {
                    extractedRef = "\(extractedRef!) \(transCode)"
                }
            }
        }

        // 3. Standalone translation line remaining at bottom
        if lines.count >= 2, let code = fullTranslationNameToCode[lines[lines.count - 1].lowercased()] {
            lines.removeLast()
            if let cur = extractedRef, !cur.localizedCaseInsensitiveContains(code) {
                extractedRef = "\(cur) \(code)"
            }
        }

        var joinedPassage = lines.joined(separator: "\n").trimmingCharacters(in: .whitespacesAndNewlines)

        // 4. Inline reference checks when reference was on the same line
        if extractedRef == nil && !joinedPassage.isEmpty {
            let singleLine = joinedPassage
                .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
                .trimmingCharacters(in: .whitespacesAndNewlines)
            let chars = Array(singleLine)

            // Case A: Quoted verse followed by trailing reference: “Verse text.” Proverbs 3:5 NKJV
            let lastCurlyIdx = chars.lastIndex(of: "\u{201D}") ?? -1
            let lastStraightIdx = chars.lastIndex(of: "\"") ?? -1
            let lastCloseQuoteIdx = max(lastCurlyIdx, lastStraightIdx)
            if (singleLine.hasPrefix("\u{201C}") || singleLine.hasPrefix("\"")) &&
                lastCloseQuoteIdx > 10 &&
                lastCloseQuoteIdx < chars.count - 1 {
                let trailingAfterQuote = String(chars[(lastCloseQuoteIdx + 1)...])
                if let trailingRef = extractStandaloneBibleReference(trailingAfterQuote) {
                    extractedRef = trailingRef
                    joinedPassage = String(chars[0...lastCloseQuoteIdx])
                }
            }

            // Case B: Unquoted verse followed by dash + reference
            if extractedRef == nil,
               let groups = regexFirstCaptures(trailingDashRefRegex, in: singleLine),
               groups.count > 2,
               let candidateRef = extractStandaloneBibleReference(groups[2]) {
                extractedRef = candidateRef
                joinedPassage = groups[1]
            }

            // Case C: Leading reference followed by dash/colon/quote + verse
            if extractedRef == nil,
               let groups = regexFirstCaptures(leadingInlineRefRegex, in: singleLine),
               groups.count > 2,
               let candidateRef = extractStandaloneBibleReference(groups[1]) {
                extractedRef = candidateRef
                joinedPassage = groups[2]
            }
        }

        let (unquotedPassage, strippedQuotes) = stripOuterWrapperQuotes(joinedPassage)
        let unquotedRange = NSRange(unquotedPassage.startIndex..<unquotedPassage.endIndex, in: unquotedPassage)
        var strippedVerseMarkers = superscriptOrBracketVerseNumRegex.firstMatch(in: unquotedPassage, options: [], range: unquotedRange) != nil
        let withoutSuperscriptNums = superscriptOrBracketVerseNumRegex.stringByReplacingMatches(
            in: unquotedPassage,
            options: [],
            range: unquotedRange,
            withTemplate: " "
        )

        let (withoutSeqNums, strippedSeq) = stripSequentialInlineVerseNumbers(withoutSuperscriptNums, extractedReference: extractedRef)
        if strippedSeq { strippedVerseMarkers = true }

        let (reUnquoted, strippedAfterNums) = stripOuterWrapperQuotes(withoutSeqNums)
        let sanitized = sanitizeMemoryScriptureField(reUnquoted)
        let (secondUnquote, secondStripped) = stripOuterWrapperQuotes(sanitized)
        let cleanPassage = secondStripped ? secondUnquote : sanitized

        let didStripAnyQuotes = strippedQuotes || strippedAfterNums || secondStripped
        let cleanExtractedRef: String? = extractedRef.flatMap { rawRef in
            let s = String(sanitizeMemoryScriptureField(rawRef).prefix(maxMemoryScriptureReferenceLength))
            return s.isEmpty ? nil : s
        }

        return ParsedScriptureInput(
            extractedReference: cleanExtractedRef,
            cleanedPassageText: cleanPassage,
            didExtractMetadata: hadUrl || cleanExtractedRef != nil || didStripAnyQuotes || strippedVerseMarkers
        )
    }

    /// Validates and creates a `CustomMemoryScripture` (`>= 8` words, `45...500` chars, reference `1...50` chars).
    public static func validateAndCreateMemoryScripture(
        reference: String,
        text: String,
        existingId: String? = nil
    ) -> Result<CustomMemoryScripture, AuthValidationError> {
        let parsed = parseCopiedScripture(text)
        let trimmedRefInput = reference.trimmingCharacters(in: .whitespacesAndNewlines)
        let effectiveRefInput = trimmedRefInput.isEmpty ? (parsed.extractedReference ?? "") : trimmedRefInput
        let cleanRef = sanitizeMemoryScriptureField(effectiveRefInput)
        let cleanText = parsed.cleanedPassageText

        if cleanRef.isEmpty {
            return .failure(AuthValidationError("Please enter a verse reference (e.g., Romans 12:1-2)."))
        }
        if cleanRef.count > maxMemoryScriptureReferenceLength {
            return .failure(AuthValidationError("Reference must be \(maxMemoryScriptureReferenceLength) characters or fewer."))
        }
        let words = countWords(cleanText)
        if words < minMemoryScriptureWords || cleanText.count < minMemoryScriptureChars {
            return .failure(
                AuthValidationError(
                    "Please enter a complete verse (at least \(minMemoryScriptureWords) words and \(minMemoryScriptureChars) characters)."
                )
            )
        }
        if cleanText.count > maxMemoryScriptureChars {
            return .failure(AuthValidationError("Passage must be \(maxMemoryScriptureChars) characters or fewer."))
        }

        let resolvedId = (existingId?.trimmingCharacters(in: .whitespacesAndNewlines)).flatMap { $0.isEmpty ? nil : $0 }
            ?? UUID().uuidString
        return .success(
            CustomMemoryScripture(
                id: resolvedId,
                reference: cleanRef,
                text: cleanText,
                memorizedAtMs: nil
            )
        )
    }

    public static func resolveEffectiveScripturePrompt(
        settings: MemoryScriptureSettings,
        difficulty: ChallengeDifficulty
    ) -> (prompt: ScripturePrompt, isCustomMemoryVerse: Bool) {
        if settings.source == .myMemoryScripture, let custom = settings.activeVerse {
            return (ScripturePrompt(reference: custom.reference, text: custom.text), true)
        }
        return (NkjvScriptureLibrary.randomPrompt(difficulty: difficulty), false)
    }
}
