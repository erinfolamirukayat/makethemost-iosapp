import Foundation
import CryptoKit

// MARK: - Auth & Input Validators (1:1 Parity with Android v1.0.4 MakeTheMostRepository)

public struct AuthValidationError: LocalizedError, Equatable {
    public let message: String
    public init(_ message: String) { self.message = message }
    public var errorDescription: String? { message }
}

public enum AuthValidators {
    public static let minPasswordLength = 8
    public static let signOutCoolingSeconds = 5

    /// Splits a stored `fullName` on the first whitespace run into `(firstName, lastName)`.
    public static func splitFullName(_ fullName: String?) -> (firstName: String, lastName: String) {
        let cleaned = (fullName ?? "").trimmingCharacters(in: .whitespacesAndNewlines)
        guard !cleaned.isEmpty else { return ("", "") }

        if let spaceRange = cleaned.rangeOfCharacter(from: .whitespacesAndNewlines) {
            let first = String(cleaned[..<spaceRange.lowerBound]).trimmingCharacters(in: .whitespacesAndNewlines)
            let last = String(cleaned[spaceRange.upperBound...])
                .trimmingCharacters(in: .whitespacesAndNewlines)
                .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
            return (first, last)
        }
        return (cleaned, "")
    }

    /// Validates required First Name and Last Name fields and combines them as `"<First> <Last>"`.
    public static func validateAndCombineName(firstName: String, lastName: String) -> Result<String, AuthValidationError> {
        let trimmedFirst = firstName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)
        let trimmedLast = lastName
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .replacingOccurrences(of: #"\s+"#, with: " ", options: .regularExpression)

        if trimmedFirst.isEmpty {
            return .failure(AuthValidationError("Please enter your first name."))
        }
        if trimmedLast.isEmpty {
            return .failure(AuthValidationError("Please enter your last name."))
        }
        return .success("\(trimmedFirst) \(trimmedLast)")
    }

    /// Strict structural email validation (`local@domain.tld`):
    /// - Length `5...254`, no internal whitespace, single `@`
    /// - Local part `1...64` chars in `[A-Za-z0-9._+\-%']+`, no leading/trailing `.` or `..`
    /// - Domain part: >= 2 dot-separated labels (`1...63` chars each, `[A-Za-z0-9-]+`, no leading/trailing `-`)
    /// - Alphabetic TLD of `2...24` ASCII letters (`[A-Za-z]{2,24}`)
    public static func isValidEmailAddress(_ email: String) -> Bool {
        let cleaned = email.trimmingCharacters(in: .whitespacesAndNewlines)
        guard (5...254).contains(cleaned.count) else { return false }
        if cleaned.unicodeScalars.contains(where: { CharacterSet.whitespacesAndNewlines.contains($0) }) {
            return false
        }

        let parts = cleaned.split(separator: "@", omittingEmptySubsequences: false)
        guard parts.count == 2 else { return false }

        let local = String(parts[0])
        let domain = String(parts[1])

        guard (1...64).contains(local.count),
              !local.hasPrefix("."),
              !local.hasSuffix("."),
              !local.contains("..") else {
            return false
        }

        let allowedLocalPunctuation: Set<Character> = [".", "_", "-", "+", "%", "'"]
        for ch in local {
            let isAsciiLetter = (ch >= "a" && ch <= "z") || (ch >= "A" && ch <= "Z")
            let isAsciiDigit = (ch >= "0" && ch <= "9")
            if !isAsciiLetter && !isAsciiDigit && !allowedLocalPunctuation.contains(ch) {
                return false
            }
        }

        guard domain.contains(".") else { return false }
        let labels = domain.split(separator: ".", omittingEmptySubsequences: false).map(String.init)
        guard labels.count >= 2 else { return false }

        for label in labels {
            guard (1...63).contains(label.count),
                  !label.hasPrefix("-"),
                  !label.hasSuffix("-") else {
                return false
            }
            for ch in label {
                let isAsciiLetter = (ch >= "a" && ch <= "z") || (ch >= "A" && ch <= "Z")
                let isAsciiDigit = (ch >= "0" && ch <= "9")
                if !isAsciiLetter && !isAsciiDigit && ch != "-" {
                    return false
                }
            }
        }

        guard let tld = labels.last, (2...24).contains(tld.count) else { return false }
        for ch in tld {
            let isAsciiLetter = (ch >= "a" && ch <= "z") || (ch >= "A" && ch <= "Z")
            if !isAsciiLetter {
                return false
            }
        }

        return true
    }

    /// Validates new password strength on Sign Up ONLY (8+ chars, >= 1 letter, >= 1 number).
    /// Returns `nil` when valid, or a user-facing error message when invalid.
    /// Intentionally NOT applied on Sign In so legacy accounts continue signing in seamlessly.
    public static func validateNewPasswordStrength(_ password: String) -> String? {
        if password.count < minPasswordLength {
            return "Password must be at least \(minPasswordLength) characters long."
        }
        let hasLetter = password.contains(where: { $0.isLetter })
        let hasDigit = password.contains(where: { $0.isNumber })
        if !hasLetter || !hasDigit {
            return "Password must include at least 1 letter and 1 number."
        }
        return nil
    }

    public static func canExecuteSignOutAfterCooling(elapsedCoolingSeconds: Int) -> Bool {
        elapsedCoolingSeconds >= signOutCoolingSeconds
    }
}

// MARK: - Enums matching Android v1.0.4 & Spec

public enum InterceptionAction: String, Codable, CaseIterable {
    case directAppSwap = "DIRECT_APP_SWAP"
    case motivationCard = "MOTIVATION_CARD"
    case productivityHub = "PRODUCTIVITY_HUB"
    
    public var displayName: String {
        switch self {
        case .directAppSwap: return "Direct App Swap"
        case .motivationCard: return "Motivation Card"
        case .productivityHub: return "Productivity Hub"
        }
    }
    
    public var subtitle: String {
        switch self {
        case .directAppSwap:
            return "Automatically launch a helpful app (e.g., Bible App) instead"
        case .motivationCard:
            return "Display preset or custom prompt cards (Pray, Take a walk, Drink water)"
        case .productivityHub:
            return "Open an instant purposeful experience inside MakeTheMost with optional companion app launch"
        }
    }
}

public enum LanguageSparkLanguage: String, Codable, CaseIterable, Identifiable {
    case spanish = "SPANISH"
    case french = "FRENCH"
    case german = "GERMAN"
    case yoruba = "YORUBA"
    case italian = "ITALIAN"
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .spanish: return "Spanish"
        case .french: return "French"
        case .german: return "German"
        case .yoruba: return "Yoruba"
        case .italian: return "Italian"
        }
    }
    
    public var flagEmoji: String {
        switch self {
        case .spanish: return "🇪🇸"
        case .french: return "🇫🇷"
        case .german: return "🇩🇪"
        case .yoruba: return "🇳🇬"
        case .italian: return "🇮🇹"
        }
    }
}

public enum HubExperienceType: String, Codable, CaseIterable, Identifiable, Hashable {
    case verseOfTheDay = "VERSE_OF_THE_DAY"
    case languageSpark = "LANGUAGE_SPARK"
    case bookInsight = "BOOK_INSIGHT"
    case quickNote = "QUICK_NOTE"
    case sixtySecondReset = "SIXTY_SECOND_RESET"
    case customMotivationPrompt = "CUSTOM_MOTIVATION_PROMPT"
    
    public var id: String { rawValue }
    
    public var title: String {
        switch self {
        case .verseOfTheDay: return "Verse of the Day"
        case .languageSpark: return "Language Spark"
        case .bookInsight: return "1-Minute Book Insight"
        case .quickNote: return "Quick Note & Gratitude"
        case .sixtySecondReset: return "60-Second Reset"
        case .customMotivationPrompt: return "Personal Prompt (Preset or Custom)"
        }
    }
    
    public var shortTitle: String {
        switch self {
        case .verseOfTheDay: return "Verse of the Day"
        case .languageSpark: return "Language Spark"
        case .bookInsight: return "Book Insight"
        case .quickNote: return "Quick Note"
        case .sixtySecondReset: return "60s Reset"
        case .customMotivationPrompt: return "Personal Prompt"
        }
    }
    
    public var subtitle: String {
        switch self {
        case .verseOfTheDay:
            return "YouVersion-style daily Scripture card, brief reflection, and optional Bible app launch"
        case .languageSpark:
            return "Interactive daily phrase & 1-tap mini-quiz, plus optional Duolingo / Babbel launch"
        case .bookInsight:
            return "1-minute wisdom takeaway on focus & habits, plus optional Kindle / Books launch"
        case .quickNote:
            return "Instant distraction-free thought or gratitude pad, plus optional Notes / Notion launch"
        case .sixtySecondReset:
            return "Guided 4-4-4 calm breathing & prayer pause to break the social-media urge"
        case .customMotivationPrompt:
            return "Choose restorative prompts or type your own custom reminder text"
        }
    }
    
    public var emoji: String {
        switch self {
        case .verseOfTheDay: return "📖"
        case .languageSpark: return "🌍"
        case .bookInsight: return "📚"
        case .quickNote: return "✍️"
        case .sixtySecondReset: return "🌬️"
        case .customMotivationPrompt: return "✨"
        }
    }
    
    public var sfSymbol: String {
        switch self {
        case .verseOfTheDay: return "book.pages.fill"
        case .languageSpark: return "character.bubble.fill"
        case .bookInsight: return "text.book.closed.fill"
        case .quickNote: return "square.and.pencil"
        case .sixtySecondReset: return "wind"
        case .customMotivationPrompt: return "sparkles"
        }
    }
    
    /// Ordered candidate companion apps checked via `UIApplication.shared.canOpenURL` on the device.
    public var companionAppCandidates: [PresetCatalog.ReplacementAppOption] {
        switch self {
        case .verseOfTheDay:
            return [
                .init(scheme: "youversion://", label: "YouVersion Bible"),
                .init(scheme: "logos://", label: "Logos Bible"),
                .init(scheme: "olivetree://", label: "Olive Tree Bible"),
                .init(scheme: "blb://", label: "Blue Letter Bible"),
                .init(scheme: "dwell://", label: "Dwell Audio Bible"),
                .init(scheme: "hallow://", label: "Hallow")
            ]
        case .languageSpark:
            return [
                .init(scheme: "duolingo://", label: "Duolingo"),
                .init(scheme: "babbel://", label: "Babbel"),
                .init(scheme: "anki://", label: "Anki"),
                .init(scheme: "quizlet://", label: "Quizlet")
            ]
        case .bookInsight:
            return [
                .init(scheme: "kindle://", label: "Kindle"),
                .init(scheme: "ibooks://", label: "Apple Books"),
                .init(scheme: "audible://", label: "Audible"),
                .init(scheme: "blinkist://", label: "Blinkist"),
                .init(scheme: "goodreads://", label: "Goodreads"),
                .init(scheme: "medium://", label: "Medium"),
                .init(scheme: "substack://", label: "Substack")
            ]
        case .quickNote:
            return [
                .init(scheme: "mobilenotes://", label: "Apple Notes"),
                .init(scheme: "notion://", label: "Notion"),
                .init(scheme: "obsidian://", label: "Obsidian"),
                .init(scheme: "goodnotes5://", label: "GoodNotes"),
                .init(scheme: "onenote://", label: "OneNote"),
                .init(scheme: "evernote://", label: "Evernote"),
                .init(scheme: "x-apple-reminderkit://", label: "Apple Reminders"),
                .init(scheme: "todoist://", label: "Todoist")
            ]
        case .sixtySecondReset:
            return [
                .init(scheme: "calm://", label: "Calm"),
                .init(scheme: "headspace://", label: "Headspace"),
                .init(scheme: "hallow://", label: "Hallow"),
                .init(scheme: "pray://", label: "Pray.com")
            ]
        case .customMotivationPrompt:
            return []
        }
    }
    
    public static func inferLegacyExperience(
        action: InterceptionAction,
        replacementPackages: String?
    ) -> HubExperienceType {
        if action == .motivationCard {
            return .customMotivationPrompt
        }
        let lower = (replacementPackages ?? "").lowercased()
        if lower.contains("duolingo") || lower.contains("babbel") || lower.contains("anki") || lower.contains("quizlet") {
            return .languageSpark
        }
        if lower.contains("kindle") || lower.contains("ibooks") || lower.contains("audible") || lower.contains("blinkist") {
            return .bookInsight
        }
        if lower.contains("mobilenotes") || lower.contains("notion") || lower.contains("obsidian") || lower.contains("goodnotes") {
            return .quickNote
        }
        if lower.contains("calm") || lower.contains("headspace") || lower.contains("pray") {
            return .sixtySecondReset
        }
        return .verseOfTheDay
    }
}

public struct QuickHubNote: Identifiable, Codable, Equatable {
    public var id: String
    public var text: String
    public var createdAtMs: Int64
    
    public init(
        id: String = UUID().uuidString,
        text: String,
        createdAtMs: Int64 = Int64(Date().timeIntervalSince1970 * 1000)
    ) {
        self.id = id
        self.text = text
        self.createdAtMs = createdAtMs
    }
}

public enum EnforcementMode: String, Codable, CaseIterable {
    case makeTheMost = "MAKE_THE_MOST"
    case brutal = "BRUTAL"
    
    public var title: String {
        switch self {
        case .makeTheMost: return "MakeTheMost Mode"
        case .brutal: return "Brutal Mode"
        }
    }
}

public enum ChallengeCategory: String, Codable, CaseIterable, Identifiable {
    case faithScripture = "FAITH_SCRIPTURE"
    case productivityQuotes = "PRODUCTIVITY_QUOTES"
    case cognitiveMath = "COGNITIVE_MATH"
    case physicalSquats = "PHYSICAL_SQUATS"
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .faithScripture: return "Faith & Scripture Typing"
        case .productivityQuotes: return "Wisdom Quotes"
        case .cognitiveMath: return "Cognitive Mental Math"
        case .physicalSquats: return "Physical Squats"
        }
    }
    
    public var description: String {
        switch self {
        case .faithScripture:
            return "Type out an exact NKJV Bible passage with 100% character accuracy (no copy-paste)"
        case .productivityQuotes:
            return "Type out an inspiring quote on focus, deep work, and discipline with 100% accuracy"
        case .cognitiveMath:
            return "Solve multi-step mental arithmetic problems to sharpen your focus"
        case .physicalSquats:
            return "Complete verified bodyweight squats tracked by your phone's motion sensor"
        }
    }
    
    public var sfSymbol: String {
        switch self {
        case .faithScripture: return "book.fill"
        case .productivityQuotes: return "quote.opening"
        case .cognitiveMath: return "plus.forwardslash.minus"
        case .physicalSquats: return "figure.strengthtraining.functional"
        }
    }
}

public enum ChallengeDifficulty: String, Codable, CaseIterable, Identifiable {
    case easy = "EASY"
    case medium = "MEDIUM"
    case brutal = "BRUTAL"
    
    public var id: String { rawValue }
    
    public init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        let raw = ((try? container.decode(String.self)) ?? "EASY").uppercased()
        switch raw {
        case "EASY", "STANDARD":
            self = .easy
        case "MEDIUM", "CHALLENGING":
            self = .medium
        case "HARD", "BRUTAL", "INTENSE", "RELENTLESS":
            self = .brutal
        default:
            self = .easy
        }
    }
    
    public var displayName: String {
        switch self {
        case .easy: return "Standard"
        case .medium: return "Challenging"
        case .brutal: return "Intense"
        }
    }
    
    public var multiplierLabel: String {
        switch self {
        case .easy: return "1x Friction"
        case .medium: return "2x Friction"
        case .brutal: return "4x Friction"
        }
    }
    
    public var squatCount: Int {
        switch self {
        case .easy: return 15
        case .medium: return 30
        case .brutal: return 60
        }
    }
    
    public var mathProblemCount: Int {
        switch self {
        case .easy: return 3
        case .medium: return 5
        case .brutal: return 8
        }
    }
    
    public var timeLimitSeconds: Int {
        switch self {
        case .easy: return 90
        case .medium: return 120
        case .brutal: return 180
        }
    }

    public var ordinal: Int {
        switch self {
        case .easy: return 0
        case .medium: return 1
        case .brutal: return 2
        }
    }
}

public enum DashboardBottomTab: String, Codable, CaseIterable, Identifiable {
    case home = "HOME"
    case growth = "GROWTH"
    case rewards = "REWARDS"
    case help = "HELP"

    public var id: String { rawValue }

    public var label: String {
        switch self {
        case .home: return "Home"
        case .growth: return "Growth"
        case .rewards: return "Rewards"
        case .help: return "Help"
        }
    }

    public var sfSymbol: String {
        switch self {
        case .home: return "house.fill"
        case .growth: return "sparkles"
        case .rewards: return "gift.fill"
        case .help: return "questionmark.circle.fill"
        }
    }

    public var headerSubtitle: String {
        switch self {
        case .home: return ""
        case .growth: return "Track your monthly focus discipline & memory verse"
        case .rewards: return "Invite friends & earn your Founding Ambassador Badge"
        case .help: return "Permissions health, setup tips & direct support"
        }
    }
}

public struct FocusWindowPreset: Identifiable, Equatable {
    public var id: String { title }
    public let title: String
    public let hoursLabel: String
    public let startTimeMinutes: Int
    public let endTimeMinutes: Int
    public let subtitle: String

    public init(
        title: String,
        hoursLabel: String,
        startTimeMinutes: Int,
        endTimeMinutes: Int,
        subtitle: String
    ) {
        self.title = title
        self.hoursLabel = hoursLabel
        self.startTimeMinutes = startTimeMinutes
        self.endTimeMinutes = endTimeMinutes
        self.subtitle = subtitle
    }

    public var emoji: String {
        switch title {
        case "Deep Work Launch": return "🚀"
        case "Midday Momentum": return "⚡"
        case "Afternoon Power Sprint": return "🎯"
        case "Golden Hour Unplug": return "🌅"
        case "Nightfall Sanctuary": return "🌙"
        default: return "⏱️"
        }
    }
}

public struct SchedulePauseState: Codable, Equatable {
    public var pausedUntilMs: Int64
    public var nextPauseAvailableAtMs: Int64

    public init(pausedUntilMs: Int64, nextPauseAvailableAtMs: Int64) {
        self.pausedUntilMs = pausedUntilMs
        self.nextPauseAvailableAtMs = nextPauseAvailableAtMs
    }

    public func isCurrentlyPaused(nowMs: Int64) -> Bool {
        pausedUntilMs > nowMs
    }

    public func isOnCooldown(nowMs: Int64) -> Bool {
        !isCurrentlyPaused(nowMs: nowMs) && nextPauseAvailableAtMs > nowMs
    }

    public func canPauseNow(nowMs: Int64) -> Bool {
        !isCurrentlyPaused(nowMs: nowMs) && nowMs >= nextPauseAvailableAtMs
    }

    public func remainingPauseSeconds(nowMs: Int64) -> Int {
        let remMs = max(0, pausedUntilMs - nowMs)
        return Int((remMs + 999) / 1000)
    }

    public func remainingCooldownMinutes(nowMs: Int64) -> Int {
        let remMs = max(0, nextPauseAvailableAtMs - nowMs)
        return Int((remMs + 59_999) / 60_000)
    }
}

// MARK: - Global Custom Memory Scripture Models (Upgrade 8)

public enum ScriptureChallengeSource: String, Codable, CaseIterable {
    case builtInLibrary = "BUILT_IN_LIBRARY"
    case myMemoryScripture = "MY_MEMORY_SCRIPTURE"
}

public struct CustomMemoryScripture: Identifiable, Codable, Equatable {
    public var id: String
    public var reference: String
    public var text: String
    public var memorizedAtMs: Int64?

    public init(
        id: String = UUID().uuidString,
        reference: String,
        text: String,
        memorizedAtMs: Int64? = nil
    ) {
        self.id = id
        self.reference = reference
        self.text = text
        self.memorizedAtMs = memorizedAtMs
    }
}

public struct MemoryScriptureSettings: Codable, Equatable {
    public var source: ScriptureChallengeSource
    public var activeVerse: CustomMemoryScripture?
    public var memorizedHistory: [CustomMemoryScripture]

    public init(
        source: ScriptureChallengeSource = .builtInLibrary,
        activeVerse: CustomMemoryScripture? = nil,
        memorizedHistory: [CustomMemoryScripture] = []
    ) {
        self.source = source
        self.activeVerse = activeVerse
        self.memorizedHistory = memorizedHistory
    }

    public var isUsingActiveCustomVerse: Bool {
        source == .myMemoryScripture && activeVerse != nil
    }
}

public struct ParsedScriptureInput: Equatable {
    public let extractedReference: String?
    public let cleanedPassageText: String
    public let didExtractMetadata: Bool

    public init(extractedReference: String?, cleanedPassageText: String, didExtractMetadata: Bool) {
        self.extractedReference = extractedReference
        self.cleanedPassageText = cleanedPassageText
        self.didExtractMetadata = didExtractMetadata
    }
}

// MARK: - 5-Friend Referral System & Founding Ambassador Models (Upgrade 9)

public struct ReferralStatus: Codable, Equatable {
    public var referralCode: String
    public var targetCount: Int
    public var validatedCount: Int
    public var pendingCount: Int
    public var hasAmbassadorBadge: Bool
    public var appliedReferralCode: String?
    public var canApplyReferralCode: Bool

    public init(
        referralCode: String = "",
        targetCount: Int = ReferralHelper.referralsRequiredForBadge,
        validatedCount: Int = 0,
        pendingCount: Int = 0,
        hasAmbassadorBadge: Bool = false,
        appliedReferralCode: String? = nil,
        canApplyReferralCode: Bool = false
    ) {
        self.referralCode = referralCode
        self.targetCount = targetCount > 0 ? targetCount : ReferralHelper.referralsRequiredForBadge
        self.validatedCount = max(0, validatedCount)
        self.pendingCount = max(0, pendingCount)
        self.hasAmbassadorBadge = hasAmbassadorBadge || (self.validatedCount >= self.targetCount)
        self.appliedReferralCode = appliedReferralCode
        self.canApplyReferralCode = canApplyReferralCode
    }

    public var remainingForBadge: Int {
        max(0, targetCount - validatedCount)
    }
}

public enum ReferralHelper {
    public static let referralsRequiredForBadge = 5
    private static let alphabet = Array("ABCDEFGHJKLMNPQRSTUVWXYZ23456789")
    public static let inviteBaseUrl = "https://makethemost-backend.vercel.app/r"
    public static let fallbackDownloadUrl = "https://makethemost-backend.vercel.app"
    public static let rewardHoverTooltipText =
        "Refer 5 friends to earn the Gold Founding Ambassador Badge & lock in $0 Lifetime Pro!"

    public static func normalizeReferralCode(_ raw: String?) -> String {
        guard let raw = raw else { return "" }
        let cleaned = raw
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .uppercased()
            .replacingOccurrences(of: #"\s+"#, with: "", options: .regularExpression)
        guard cleaned.range(of: #"^[A-Z0-9-]{4,20}$"#, options: .regularExpression) != nil else {
            return ""
        }
        return cleaned
    }

    /// Generates the exact same deterministic `FIRSTNAME-XXXX` referral code as Android `ReferralHelper.kt`.
    public static func generateLocalReferralCode(fullName: String?, userId: String?, email: String?) -> String {
        let firstWord = (fullName ?? "")
            .trimmingCharacters(in: .whitespacesAndNewlines)
            .split(whereSeparator: { $0.isWhitespace })
            .first
            .map { word in
                String(word.filter { ($0 >= "A" && $0 <= "Z") || ($0 >= "a" && $0 <= "z") }).uppercased()
            } ?? ""
        let prefix = firstWord.count >= 3 ? String(firstWord.prefix(6)) : "MTM"
        let cleanEmail = (email ?? "").trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        let seed = "\(userId ?? ""):\(cleanEmail):"
        let digest = Array(SHA256.hash(data: Data(seed.utf8)))
        var suffix = ""
        for i in 0..<4 {
            let idx = Int(digest[i]) % alphabet.count
            suffix.append(alphabet[idx])
        }
        return "\(prefix)-\(suffix)"
    }

    public static func buildInviteLink(_ referralCode: String) -> String {
        let clean = normalizeReferralCode(referralCode)
        return clean.isEmpty ? fallbackDownloadUrl : "\(inviteBaseUrl)/\(clean)"
    }

    public static func buildShareInviteMessage(_ referralCode: String) -> String {
        let clean = normalizeReferralCode(referralCode)
        let link = buildInviteLink(clean)
        if !clean.isEmpty {
            return "I've been using MakeTheMost to replace doomscrolling with purposeful habits. Download it free and enter my invite code \(clean) when signing up:\n\(link)"
        } else {
            return "I've been using MakeTheMost to replace doomscrolling with purposeful habits. Download it free:\n\(fallbackDownloadUrl)"
        }
    }

    public static func buildShareBadgeAchievementMessage(
        referralCode: String,
        validatedCount: Int = referralsRequiredForBadge
    ) -> String {
        let clean = normalizeReferralCode(referralCode)
        let link = buildInviteLink(clean)
        let count = max(referralsRequiredForBadge, validatedCount)
        if !clean.isEmpty {
            return "Just earned my Founding Ambassador Badge on MakeTheMost after helping \(count) friends trade doomscrolling for purposeful habits! 🏅 Join us free (code: \(clean)):\n\(link)"
        } else {
            return "Just earned my Founding Ambassador Badge on MakeTheMost after helping \(count) friends trade doomscrolling for purposeful habits! 🏅 Join us free:\n\(fallbackDownloadUrl)"
        }
    }

    /// Extracts referral code from `makethemost://referral?code=...` or `/r/<CODE>` or query strings.
    public static func extractReferralCodeFromReferrerOrUri(_ rawQueryOrUri: String?) -> String {
        guard let raw = rawQueryOrUri?.trimmingCharacters(in: .whitespacesAndNewlines), !raw.isEmpty else {
            return ""
        }
        let decoded = raw.removingPercentEncoding ?? raw
        if let queryRange = decoded.range(
            of: #"(?:^|[?&])(?:ref_code|code|referral)=([A-Za-z0-9-]{4,20})"#,
            options: .regularExpression
        ) {
            let sub = String(decoded[queryRange])
            if let eqIdx = sub.firstIndex(of: "=") {
                return normalizeReferralCode(String(sub[sub.index(after: eqIdx)...]))
            }
        }
        if let pathRange = decoded.range(of: #"/r/([A-Za-z0-9-]{4,20})"#, options: .regularExpression) {
            let sub = String(decoded[pathRange])
            return normalizeReferralCode(String(sub.dropFirst(3)))
        }
        return ""
    }
}

public enum AppSwapStrategy: String, Codable, CaseIterable {
    case defaultShield = "DEFAULT_SHIELD"
    case powerUserShortcuts = "POWER_USER_SHORTCUTS"
}

// MARK: - Target & Schedule Models (Strictly Local V1 Persistence)

public struct InterceptionTargetConfig: Identifiable, Codable, Equatable, Hashable {
    public var id: String { identifier }
    public var identifier: String
    public var displayName: String
    public var isUrl: Bool
    public var action: InterceptionAction
    public var replacementPackageName: String?
    public var replacementAppLabel: String?
    public var motivationCards: [String]
    
    public init(
        identifier: String,
        displayName: String,
        isUrl: Bool,
        action: InterceptionAction = .directAppSwap,
        replacementPackageName: String? = "youversion://",
        replacementAppLabel: String? = "Bible App (YouVersion)",
        motivationCards: [String] = ["Pray", "Study the Bible"]
    ) {
        self.identifier = identifier
        self.displayName = displayName
        self.isUrl = isUrl
        self.action = action
        self.replacementPackageName = replacementPackageName
        self.replacementAppLabel = replacementAppLabel
        self.motivationCards = motivationCards
    }
    
    enum CodingKeys: String, CodingKey {
        case identifier
        case displayName
        case isUrl
        case action
        case replacementPackageName
        case replacementAppLabel
        case motivationCards
    }
    
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        let idVal = (try? c.decode(String.self, forKey: .identifier)) ?? UUID().uuidString
        self.identifier = idVal
        self.displayName = (try? c.decode(String.self, forKey: .displayName)) ?? idVal
        self.isUrl = (try? c.decode(Bool.self, forKey: .isUrl)) ?? false
        let rawAct = (try? c.decode(String.self, forKey: .action)) ?? ""
        self.action = InterceptionAction(rawValue: rawAct) ?? .directAppSwap
        let rawPkg = try? c.decodeIfPresent(String.self, forKey: .replacementPackageName)
        self.replacementPackageName = (rawPkg?.isEmpty == true) ? nil : rawPkg
        let rawLbl = try? c.decodeIfPresent(String.self, forKey: .replacementAppLabel)
        self.replacementAppLabel = (rawLbl?.isEmpty == true) ? nil : rawLbl
        let cards = (try? c.decode([String].self, forKey: .motivationCards)) ?? []
        self.motivationCards = cards.isEmpty ? ["Pray"] : cards
    }
}

public final class IndirectScheduleBox: Codable, Equatable {
    public let value: MakeTheMostSchedule
    public init(_ value: MakeTheMostSchedule) {
        self.value = value
    }
    public static func == (lhs: IndirectScheduleBox, rhs: IndirectScheduleBox) -> Bool {
        lhs.value == rhs.value
    }
    public required init(from decoder: Decoder) throws {
        let container = try decoder.singleValueContainer()
        self.value = try container.decode(MakeTheMostSchedule.self)
    }
    public func encode(to encoder: Encoder) throws {
        var container = encoder.singleValueContainer()
        try container.encode(value)
    }
}

public struct MakeTheMostSchedule: Identifiable, Codable, Equatable {
    public var id: String
    public var name: String
    public var applySameChoiceToAll: Bool
    public var defaultAction: InterceptionAction
    public var defaultReplacementPackage: String?
    public var defaultReplacementLabel: String?
    public var defaultMotivationCards: [String]
    public var hubExperiences: [HubExperienceType]
    public var languageSparkLanguage: LanguageSparkLanguage
    public var targetConfigs: [InterceptionTargetConfig]
    public var startTimeMinutes: Int
    public var endTimeMinutes: Int
    public var activeDaysOfWeek: [Int]
    public var challengeCategory: ChallengeCategory
    public var challengeDifficulty: ChallengeDifficulty
    public var isEnabled: Bool
    public var usesShortcutsAutoSwap: Bool
    public var selectionTokenData: Data? // Local iOS opaque FamilyActivitySelection data
    private var pendingNextDayBox: IndirectScheduleBox?
    public var pendingDelete: Bool
    public var pendingChangeEffectiveAtMs: Int64?

    public var pendingNextDaySchedule: MakeTheMostSchedule? {
        get { pendingNextDayBox?.value }
        set { pendingNextDayBox = newValue.map { IndirectScheduleBox($0) } }
    }

    public var hasPendingChange: Bool {
        pendingChangeEffectiveAtMs != nil && (pendingNextDayBox != nil || pendingDelete)
    }
    
    public init(
        id: String = UUID().uuidString,
        name: String = "Daily Focus",
        applySameChoiceToAll: Bool = true,
        defaultAction: InterceptionAction = .productivityHub,
        defaultReplacementPackage: String? = "youversion://",
        defaultReplacementLabel: String? = "Bible App (YouVersion)",
        defaultMotivationCards: [String] = ["Pray", "Study the Bible"],
        hubExperiences: [HubExperienceType]? = nil,
        languageSparkLanguage: LanguageSparkLanguage = .spanish,
        targetConfigs: [InterceptionTargetConfig] = [],
        startTimeMinutes: Int = 9 * 60,
        endTimeMinutes: Int = 17 * 60,
        activeDaysOfWeek: [Int] = [1, 2, 3, 4, 5, 6, 7],
        challengeCategory: ChallengeCategory = .faithScripture,
        challengeDifficulty: ChallengeDifficulty = .easy,
        isEnabled: Bool = true,
        usesShortcutsAutoSwap: Bool = false,
        selectionTokenData: Data? = nil,
        pendingNextDaySchedule: MakeTheMostSchedule? = nil,
        pendingDelete: Bool = false,
        pendingChangeEffectiveAtMs: Int64? = nil
    ) {
        self.id = id
        self.name = name
        self.applySameChoiceToAll = applySameChoiceToAll
        self.defaultAction = defaultAction
        self.defaultReplacementPackage = defaultReplacementPackage
        self.defaultReplacementLabel = defaultReplacementLabel
        self.defaultMotivationCards = defaultMotivationCards
        if let explicitHub = hubExperiences, !explicitHub.isEmpty {
            self.hubExperiences = explicitHub
        } else {
            self.hubExperiences = [HubExperienceType.inferLegacyExperience(action: defaultAction, replacementPackages: defaultReplacementPackage)]
        }
        self.languageSparkLanguage = languageSparkLanguage
        self.targetConfigs = targetConfigs
        self.startTimeMinutes = startTimeMinutes
        self.endTimeMinutes = endTimeMinutes
        self.activeDaysOfWeek = activeDaysOfWeek
        self.challengeCategory = challengeCategory
        self.challengeDifficulty = challengeDifficulty
        self.isEnabled = isEnabled
        self.usesShortcutsAutoSwap = usesShortcutsAutoSwap
        self.selectionTokenData = selectionTokenData
        self.pendingNextDayBox = pendingNextDaySchedule.map { IndirectScheduleBox($0) }
        self.pendingDelete = pendingDelete
        self.pendingChangeEffectiveAtMs = pendingChangeEffectiveAtMs
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case applySameChoiceToAll
        case defaultAction
        case defaultReplacementPackage
        case defaultReplacementLabel
        case defaultMotivationCards
        case hubExperiences
        case languageSparkLanguage
        case targets
        case targetConfigs
        case startTimeMinutes
        case endTimeMinutes
        case activeDaysOfWeek
        case challengeCategory
        case challengeDifficulty
        case isEnabled
        case usesShortcutsAutoSwap
        case selectionTokenData
        case pendingNextDaySchedule
        case pendingDelete
        case pendingDeleteTomorrow
        case pendingChangeEffectiveAtMs
    }
    
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        self.name = (try? c.decode(String.self, forKey: .name)) ?? "Daily Focus"
        self.applySameChoiceToAll = (try? c.decode(Bool.self, forKey: .applySameChoiceToAll)) ?? true
        let rawAction = (try? c.decode(String.self, forKey: .defaultAction)) ?? ""
        let decodedAction = InterceptionAction(rawValue: rawAction) ?? .productivityHub
        self.defaultAction = decodedAction
        let rawPkg = try? c.decodeIfPresent(String.self, forKey: .defaultReplacementPackage)
        self.defaultReplacementPackage = (rawPkg?.isEmpty == true) ? nil : rawPkg
        let rawLbl = try? c.decodeIfPresent(String.self, forKey: .defaultReplacementLabel)
        self.defaultReplacementLabel = (rawLbl?.isEmpty == true) ? nil : rawLbl
        let cards = (try? c.decode([String].self, forKey: .defaultMotivationCards)) ?? []
        self.defaultMotivationCards = cards.isEmpty ? ["Pray"] : cards
        if let decodedHub = try? c.decode([HubExperienceType].self, forKey: .hubExperiences), !decodedHub.isEmpty {
            self.hubExperiences = decodedHub
        } else {
            self.hubExperiences = [HubExperienceType.inferLegacyExperience(action: decodedAction, replacementPackages: rawPkg)]
        }
        let rawLang = (try? c.decode(String.self, forKey: .languageSparkLanguage)) ?? ""
        self.languageSparkLanguage = LanguageSparkLanguage(rawValue: rawLang) ?? .spanish
        if let t = try? c.decode([InterceptionTargetConfig].self, forKey: .targets) {
            self.targetConfigs = t
        } else if let t2 = try? c.decode([InterceptionTargetConfig].self, forKey: .targetConfigs) {
            self.targetConfigs = t2
        } else {
            self.targetConfigs = []
        }
        self.startTimeMinutes = (try? c.decode(Int.self, forKey: .startTimeMinutes)) ?? 540
        self.endTimeMinutes = (try? c.decode(Int.self, forKey: .endTimeMinutes)) ?? 1020
        self.activeDaysOfWeek = (try? c.decode([Int].self, forKey: .activeDaysOfWeek)) ?? [1, 2, 3, 4, 5, 6, 7]
        let rawCat = (try? c.decode(String.self, forKey: .challengeCategory)) ?? ""
        self.challengeCategory = ChallengeCategory(rawValue: rawCat) ?? .faithScripture
        self.challengeDifficulty = (try? c.decode(ChallengeDifficulty.self, forKey: .challengeDifficulty)) ?? .easy
        self.isEnabled = (try? c.decode(Bool.self, forKey: .isEnabled)) ?? true
        self.usesShortcutsAutoSwap = (try? c.decode(Bool.self, forKey: .usesShortcutsAutoSwap)) ?? false
        self.selectionTokenData = try? c.decodeIfPresent(Data.self, forKey: .selectionTokenData)
        self.pendingNextDayBox = try? c.decodeIfPresent(IndirectScheduleBox.self, forKey: .pendingNextDaySchedule)
        let pDel = (try? c.decode(Bool.self, forKey: .pendingDelete))
            ?? (try? c.decode(Bool.self, forKey: .pendingDeleteTomorrow))
            ?? false
        self.pendingDelete = pDel
        self.pendingChangeEffectiveAtMs = try? c.decodeIfPresent(Int64.self, forKey: .pendingChangeEffectiveAtMs)
    }
    
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(applySameChoiceToAll, forKey: .applySameChoiceToAll)
        try c.encode(defaultAction.rawValue, forKey: .defaultAction)
        try c.encode(defaultReplacementPackage ?? "", forKey: .defaultReplacementPackage)
        try c.encode(defaultReplacementLabel ?? "", forKey: .defaultReplacementLabel)
        try c.encode(defaultMotivationCards, forKey: .defaultMotivationCards)
        try c.encode(hubExperiences, forKey: .hubExperiences)
        try c.encode(languageSparkLanguage.rawValue, forKey: .languageSparkLanguage)
        try c.encode(targetConfigs, forKey: .targets)
        try c.encode(startTimeMinutes, forKey: .startTimeMinutes)
        try c.encode(endTimeMinutes, forKey: .endTimeMinutes)
        try c.encode(activeDaysOfWeek, forKey: .activeDaysOfWeek)
        try c.encode(challengeCategory.rawValue, forKey: .challengeCategory)
        try c.encode(challengeDifficulty.rawValue, forKey: .challengeDifficulty)
        try c.encode(isEnabled, forKey: .isEnabled)
        try c.encode(usesShortcutsAutoSwap, forKey: .usesShortcutsAutoSwap)
        try c.encodeIfPresent(selectionTokenData, forKey: .selectionTokenData)
        try c.encodeIfPresent(pendingNextDayBox, forKey: .pendingNextDaySchedule)
        try c.encode(pendingDelete, forKey: .pendingDelete)
        try c.encodeIfPresent(pendingChangeEffectiveAtMs, forKey: .pendingChangeEffectiveAtMs)
    }

    /// Promotes any due window-end edits or deletions whose `pendingChangeEffectiveAtMs` has arrived.
    public static func resolveDuePendingChanges(
        schedules: [MakeTheMostSchedule],
        nowMs: Int64
    ) -> (schedules: [MakeTheMostSchedule], didChange: Bool) {
        var didChange = false
        var resolved: [MakeTheMostSchedule] = []
        resolved.reserveCapacity(schedules.count)

        for sched in schedules {
            if sched.hasPendingChange,
               let effectiveAt = sched.pendingChangeEffectiveAtMs,
               nowMs >= effectiveAt {
                didChange = true
                if sched.pendingDelete {
                    continue
                }
                if var promoted = sched.pendingNextDaySchedule {
                    promoted.id = sched.id
                    promoted.pendingNextDaySchedule = nil
                    promoted.pendingDelete = false
                    promoted.pendingChangeEffectiveAtMs = nil
                    resolved.append(promoted)
                } else {
                    var cleaned = sched
                    cleaned.pendingNextDaySchedule = nil
                    cleaned.pendingDelete = false
                    cleaned.pendingChangeEffectiveAtMs = nil
                    resolved.append(cleaned)
                }
            } else {
                resolved.append(sched)
            }
        }
        return (resolved, didChange)
    }
    
    public func pickRandomHubExperience() -> HubExperienceType {
        hubExperiences.randomElement() ?? .verseOfTheDay
    }
    
    public var primaryHubExperienceLabel: String {
        if hubExperiences.isEmpty {
            return HubExperienceType.verseOfTheDay.shortTitle
        }
        if hubExperiences.count == 1 {
            return hubExperiences[0].shortTitle
        }
        return hubExperiences.map(\.shortTitle).joined(separator: ", ")
    }
    
    public func pickRandomReplacementApp() -> (scheme: String, label: String) {
        let schemes = (defaultReplacementPackage ?? "")
            .split(separator: "|")
            .map { PresetCatalog.iosUrlScheme(for: String($0).trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.isEmpty }
        let labels = (defaultReplacementLabel ?? "")
            .split(separator: "|")
            .map { PresetCatalog.cleanAppLabel(String($0).trimmingCharacters(in: .whitespacesAndNewlines)) }
            .filter { !$0.isEmpty }
        guard !schemes.isEmpty else {
            return (AppGroupConstants.defaultSwapAppUrl, "Bible App (YouVersion)")
        }
        let idx = Int.random(in: 0..<schemes.count)
        let lbl = idx < labels.count ? labels[idx] : "Bible App (YouVersion)"
        return (schemes[idx], lbl)
    }
    
    public var swapAppUrl: String {
        pickRandomReplacementApp().scheme
    }
    
    public var swapAppLabel: String {
        let firstLbl = (defaultReplacementLabel ?? "")
            .split(separator: "|")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? "Bible App (YouVersion)"
        return PresetCatalog.cleanAppLabel(firstLbl)
    }
}

public struct ActiveBypassReward: Codable, Equatable {
    public var targetIdentifier: String
    public var expiresAtTimestampMs: Int64
    
    public init(targetIdentifier: String, expiresAtTimestampMs: Int64) {
        self.targetIdentifier = targetIdentifier
        self.expiresAtTimestampMs = expiresAtTimestampMs
    }
    
    public var isExpired: Bool {
        Int64(Date().timeIntervalSince1970 * 1000) >= expiresAtTimestampMs
    }
    
    public var remainingSeconds: Int {
        let diffMs = expiresAtTimestampMs - Int64(Date().timeIntervalSince1970 * 1000)
        return max(0, Int(diffMs / 1000))
    }
}

// MARK: - Troubleshooting Banner & 3-Day Verification Evaluator

public enum TroubleshootingHelper {
    public static let autoCloseVerifiedDaysThreshold = 3
    public static let dashboardBannerText = "Are your distracting apps not getting blocked as expected? Tap here."

    /// Determines whether the bottom Dashboard troubleshooting banner should appear:
    /// - Only after >= 1 schedule exists
    /// - Only when Screen Time core authorization is granted
    /// - Never again once dismissed manually via `✕`
    /// - Auto-closes permanently once shielding/interception has been verified across 3 distinct calendar days
    public static func shouldShowDashboardBanner(
        hasAtLeastOneSchedule: Bool,
        isScreenTimeAuthorized: Bool,
        isBannerDismissedByUser: Bool,
        verifiedInterceptionDayCount: Int
    ) -> Bool {
        guard hasAtLeastOneSchedule else { return false }
        guard isScreenTimeAuthorized else { return false }
        if isBannerDismissedByUser { return false }
        if verifiedInterceptionDayCount >= autoCloseVerifiedDaysThreshold { return false }
        return true
    }

    /// Pure set-update helper recording distinct calendar days (`YYYY-MM-DD`) on which shielding/interception ran.
    public static func addVerifiedInterceptionDay(
        existingDays: Set<String>,
        todayIso: String
    ) -> Set<String> {
        let trimmed = todayIso.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty, !existingDays.contains(trimmed) else { return existingDays }
        let merged = (existingDays.union([trimmed])).sorted()
        if merged.count > 7 {
            return Set(merged.suffix(7))
        }
        return Set(merged)
    }
}

// MARK: - Preset Catalog

public enum PresetCatalog {
    public static let defaultMotivationCards: [String] = [
        "Pray",
        "Study the Bible",
        "Read 2 pages of a book",
        "Take a brisk walk",
        "Drink a glass of water",
        "Take 5 deep breaths & stretch",
        "Do 15 pushups or squats",
        "Write 3 things you're grateful for",
        "Work on a priority goal",
        "Call or message a loved one"
    ]
    
    public static let top10DistractingApps: [InterceptionTargetConfig] = [
        InterceptionTargetConfig(identifier: "com.burbn.instagram", displayName: "Instagram (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.zhiliaoapp.musically", displayName: "TikTok (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.google.ios.youtube", displayName: "YouTube (Video)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.atebits.Tweetie2", displayName: "X / Twitter (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.facebook.Facebook", displayName: "Facebook (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.toyopagroup.picaboo", displayName: "Snapchat (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.reddit.Reddit", displayName: "Reddit (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "net.whatsapp.WhatsApp", displayName: "WhatsApp (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.hammerandchisel.discord", displayName: "Discord (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.netflix.Netflix", displayName: "Netflix (Video)", isUrl: false)
    ]
    
    public static let allSearchableDeviceApps: [InterceptionTargetConfig] = (top10DistractingApps + [
        InterceptionTargetConfig(identifier: "ph.telegra.Telegraph", displayName: "Telegram (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "pinterest", displayName: "Pinterest (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "tv.twitch", displayName: "Twitch (Video)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.linkedin.LinkedIn", displayName: "LinkedIn (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.burbn.barcelona", displayName: "Threads (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.facebook.Messenger", displayName: "Messenger (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.roblox.robloxmobile", displayName: "Roblox (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.king.candycrushsaga", displayName: "Candy Crush (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.supercell.magic", displayName: "Clash Royale (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.activision.callofduty.shooter", displayName: "Call of Duty Mobile (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.kiloo.subwaysurfers", displayName: "Subway Surfers (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.disney.disneyplus", displayName: "Disney+ (Video)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.amazon.aiv.AIVApp", displayName: "Prime Video (Video)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.hulu.plus", displayName: "Hulu (Video)", isUrl: false)
    ]).sorted { cleanAppLabel($0.displayName).lowercased() < cleanAppLabel($1.displayName).lowercased() }
    
    public static let top10DistractingUrls: [InterceptionTargetConfig] = [
        InterceptionTargetConfig(identifier: "youtube.com", displayName: "youtube.com", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "instagram.com", displayName: "instagram.com", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "tiktok.com", displayName: "tiktok.com", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "x.com", displayName: "x.com", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "reddit.com", displayName: "reddit.com", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "facebook.com", displayName: "facebook.com", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "netflix.com", displayName: "netflix.com", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "twitch.tv", displayName: "twitch.tv", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "pinterest.com", displayName: "pinterest.com", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "web.whatsapp.com", displayName: "web.whatsapp.com", isUrl: true, action: .motivationCard)
    ]
    
    public struct ReplacementAppOption: Identifiable, Equatable, Hashable {
        public var id: String { scheme }
        public let scheme: String
        public let label: String
        
        public init(scheme: String, label: String) {
            self.scheme = scheme
            self.label = label
        }
    }
    
    public static let presetReplacementApps: [ReplacementAppOption] = [
        ReplacementAppOption(scheme: "youversion://", label: "YouVersion Bible"),
        ReplacementAppOption(scheme: "mobilenotes://", label: "Apple Notes"),
        ReplacementAppOption(scheme: "ibooks://", label: "Apple Books"),
        ReplacementAppOption(scheme: "x-apple-reminderkit://", label: "Apple Reminders"),
        ReplacementAppOption(scheme: "podcasts://", label: "Apple Podcasts"),
        ReplacementAppOption(scheme: "calshow://", label: "Apple Calendar"),
        ReplacementAppOption(scheme: "kindle://", label: "Kindle"),
        ReplacementAppOption(scheme: "duolingo://", label: "Duolingo"),
        ReplacementAppOption(scheme: "logos://", label: "Logos Bible Study"),
        ReplacementAppOption(scheme: "notion://", label: "Notion")
    ]
    
    public static let allReplacementApps: [ReplacementAppOption] = (presetReplacementApps + [
        ReplacementAppOption(scheme: "music://", label: "Apple Music"),
        ReplacementAppOption(scheme: "voicememos://", label: "Voice Memos"),
        ReplacementAppOption(scheme: "shareddocuments://", label: "Apple Files"),
        ReplacementAppOption(scheme: "freeform://", label: "Apple Freeform"),
        ReplacementAppOption(scheme: "x-apple-health://", label: "Apple Health"),
        ReplacementAppOption(scheme: "olivetree://", label: "Olive Tree Bible"),
        ReplacementAppOption(scheme: "dwell://", label: "Dwell Audio Bible"),
        ReplacementAppOption(scheme: "hallow://", label: "Hallow"),
        ReplacementAppOption(scheme: "pray://", label: "Pray.com"),
        ReplacementAppOption(scheme: "blb://", label: "Blue Letter Bible"),
        ReplacementAppOption(scheme: "audible://", label: "Audible"),
        ReplacementAppOption(scheme: "blinkist://", label: "Blinkist"),
        ReplacementAppOption(scheme: "goodreads://", label: "Goodreads"),
        ReplacementAppOption(scheme: "anki://", label: "Anki Flashcards"),
        ReplacementAppOption(scheme: "quizlet://", label: "Quizlet"),
        ReplacementAppOption(scheme: "khanacademy://", label: "Khan Academy"),
        ReplacementAppOption(scheme: "coursera://", label: "Coursera"),
        ReplacementAppOption(scheme: "medium://", label: "Medium"),
        ReplacementAppOption(scheme: "substack://", label: "Substack"),
        ReplacementAppOption(scheme: "todoist://", label: "Todoist"),
        ReplacementAppOption(scheme: "obsidian://", label: "Obsidian"),
        ReplacementAppOption(scheme: "goodnotes5://", label: "GoodNotes"),
        ReplacementAppOption(scheme: "mstodo://", label: "Microsoft To Do"),
        ReplacementAppOption(scheme: "onenote://", label: "Microsoft OneNote"),
        ReplacementAppOption(scheme: "googledocs://", label: "Google Docs"),
        ReplacementAppOption(scheme: "comgooglecalendar://", label: "Google Calendar"),
        ReplacementAppOption(scheme: "forest://", label: "Forest"),
        ReplacementAppOption(scheme: "trello://", label: "Trello"),
        ReplacementAppOption(scheme: "calm://", label: "Calm"),
        ReplacementAppOption(scheme: "headspace://", label: "Headspace"),
        ReplacementAppOption(scheme: "strava://", label: "Strava"),
        ReplacementAppOption(scheme: "nikerunclub://", label: "Nike Run Club"),
        ReplacementAppOption(scheme: "chatgpt://", label: "ChatGPT"),
        ReplacementAppOption(scheme: "claude://", label: "Claude"),
        ReplacementAppOption(scheme: "evernote://", label: "Evernote"),
        ReplacementAppOption(scheme: "asana://", label: "Asana"),
        ReplacementAppOption(scheme: "babbel://", label: "Babbel"),
        ReplacementAppOption(scheme: "spotify://", label: "Spotify")
    ]).reduce(into: [ReplacementAppOption]()) { acc, opt in
        if !acc.contains(where: { $0.scheme == opt.scheme }) {
            acc.append(opt)
        }
    }.sorted { $0.label.lowercased() < $1.label.lowercased() }
    
    /// Filters replacement app options to ONLY apps actually installed on the device
    /// (while keeping any already-selected option visible when editing an existing schedule).
    public static func filterInstalledReplacementApps(
        candidates: [ReplacementAppOption],
        currentlySelected: [ReplacementAppOption] = [],
        isSchemeInstalled: (String) -> Bool
    ) -> [ReplacementAppOption] {
        let selectedSchemes = Set(currentlySelected.map(\.scheme))
        return candidates.filter { option in
            selectedSchemes.contains(option.scheme) || isSchemeInstalled(option.scheme)
        }
    }
    
    public static func cleanAppLabel(_ raw: String) -> String {
        if let parenIdx = raw.range(of: " (") {
            let suffix = raw[parenIdx.upperBound...]
            if suffix.hasPrefix("Social)") || suffix.hasPrefix("Video)") || suffix.hasPrefix("Game)") || suffix.hasPrefix("Audio)") || suffix.hasPrefix("Shopping)") || suffix.hasPrefix("Web)") {
                return String(raw[..<parenIdx.lowerBound])
            }
        }
        return raw.trimmingCharacters(in: .whitespacesAndNewlines)
    }
    
    public static func iosUrlScheme(for rawIdentifier: String) -> String {
        if rawIdentifier.contains("://") { return rawIdentifier }
        switch rawIdentifier.lowercased() {
        case "com.sirma.mobile.bible.android": return "youversion://"
        case "com.logos.androidlogos": return "logos://"
        case "com.duolingo": return "duolingo://"
        case "com.amazon.kindle": return "kindle://"
        case "notion.id": return "notion://"
        default: return AppGroupConstants.defaultSwapAppUrl
        }
    }
    
    public static let maxCustomUrlLength = 120
    public static let maxCustomCardLength = 60

    public static let focusWindowPresets: [FocusWindowPreset] = [
        FocusWindowPreset(
            title: "Deep Work Launch",
            hoursLabel: "9:00 AM – 12:00 PM",
            startTimeMinutes: 540,
            endTimeMinutes: 720,
            subtitle: "Protect morning peak focus"
        ),
        FocusWindowPreset(
            title: "Midday Momentum",
            hoursLabel: "12:00 PM – 3:00 PM",
            startTimeMinutes: 720,
            endTimeMinutes: 900,
            subtitle: "Stay sharp after lunch"
        ),
        FocusWindowPreset(
            title: "Afternoon Power Sprint",
            hoursLabel: "1:00 PM – 5:00 PM",
            startTimeMinutes: 780,
            endTimeMinutes: 1020,
            subtitle: "Beat the afternoon slump"
        ),
        FocusWindowPreset(
            title: "Golden Hour Unplug",
            hoursLabel: "4:00 PM – 7:00 PM",
            startTimeMinutes: 960,
            endTimeMinutes: 1140,
            subtitle: "Present evenings & family time"
        ),
        FocusWindowPreset(
            title: "Nightfall Sanctuary",
            hoursLabel: "9:30 PM – 6:30 AM",
            startTimeMinutes: 1290,
            endTimeMinutes: 390,
            subtitle: "Restful, scroll-free sleep"
        )
    ]

    public static let appToCompanionDomainMap: [String: (domain: String, displayName: String)] = [
        // iOS Bundle IDs
        "com.burbn.instagram": ("instagram.com", "Instagram (instagram.com)"),
        "com.zhiliaoapp.musically": ("tiktok.com", "TikTok (tiktok.com)"),
        "com.google.ios.youtube": ("youtube.com", "YouTube (youtube.com)"),
        "com.atebits.tweetie2": ("x.com", "X / Twitter (x.com)"),
        "com.facebook.facebook": ("facebook.com", "Facebook (facebook.com)"),
        "com.reddit.reddit": ("reddit.com", "Reddit (reddit.com)"),
        "net.whatsapp.whatsapp": ("web.whatsapp.com", "WhatsApp Web (web.whatsapp.com)"),
        "net.whatsapp.whatsappsmb": ("web.whatsapp.com", "WhatsApp Web (web.whatsapp.com)"),
        "com.netflix.netflix": ("netflix.com", "Netflix (netflix.com)"),
        "pinterest": ("pinterest.com", "Pinterest (pinterest.com)"),
        "tv.twitch": ("twitch.tv", "Twitch (twitch.tv)"),
        "com.linkedin.linkedin": ("linkedin.com", "LinkedIn (linkedin.com)"),
        "com.burbn.barcelona": ("threads.net", "Threads (threads.net)"),
        "com.toyopagroup.picaboo": ("snapchat.com", "Snapchat (snapchat.com)"),
        "com.hammerandchisel.discord": ("discord.com", "Discord (discord.com)"),
        "ph.telegra.telegraph": ("web.telegram.org", "Telegram Web (web.telegram.org)"),
        // Android Package IDs (for cross-platform parity & tests)
        "com.instagram.android": ("instagram.com", "Instagram (instagram.com)"),
        "com.ss.android.ugc.trill": ("tiktok.com", "TikTok (tiktok.com)"),
        "com.google.android.youtube": ("youtube.com", "YouTube (youtube.com)"),
        "com.twitter.android": ("x.com", "X / Twitter (x.com)"),
        "com.facebook.katana": ("facebook.com", "Facebook (facebook.com)"),
        "com.facebook.lite": ("facebook.com", "Facebook (facebook.com)"),
        "com.reddit.frontpage": ("reddit.com", "Reddit (reddit.com)"),
        "com.whatsapp": ("web.whatsapp.com", "WhatsApp Web (web.whatsapp.com)"),
        "com.whatsapp.w4b": ("web.whatsapp.com", "WhatsApp Web (web.whatsapp.com)"),
        "com.netflix.mediaclient": ("netflix.com", "Netflix (netflix.com)"),
        "com.pinterest": ("pinterest.com", "Pinterest (pinterest.com)"),
        "tv.twitch.android.app": ("twitch.tv", "Twitch (twitch.tv)"),
        "com.linkedin.android": ("linkedin.com", "LinkedIn (linkedin.com)"),
        "com.threads.holder": ("threads.net", "Threads (threads.net)"),
        "com.instagram.barcelona": ("threads.net", "Threads (threads.net)"),
        "com.snapchat.android": ("snapchat.com", "Snapchat (snapchat.com)"),
        "com.discord": ("discord.com", "Discord (discord.com)"),
        "org.telegram.messenger": ("web.telegram.org", "Telegram Web (web.telegram.org)"),
        "org.telegram.messenger.web": ("web.telegram.org", "Telegram Web (web.telegram.org)")
    ]

    /// Returns companion website targets for any selected apps whose browser domain is not yet selected.
    public static func findUnselectedCompanionWebsites(
        selectedTargets: [InterceptionTargetConfig]
    ) -> [InterceptionTargetConfig] {
        let selectedIds = Set(selectedTargets.map { $0.identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() })
        var seenDomains = Set<String>()
        var suggestions: [InterceptionTargetConfig] = []

        for target in selectedTargets where !target.isUrl {
            let key = target.identifier.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
            guard let match = appToCompanionDomainMap[key] else { continue }
            let domain = match.domain.lowercased()
            if !selectedIds.contains(domain) && seenDomains.insert(domain).inserted {
                suggestions.append(
                    InterceptionTargetConfig(
                        identifier: domain,
                        displayName: match.displayName,
                        isUrl: true,
                        action: .motivationCard
                    )
                )
            }
        }
        return suggestions
    }

    /// Formats companion domains preview capped strictly at 2 domains + "+N more".
    public static func formatCompanionDomainsPreview(_ domains: [String]) -> String {
        let clean = domains.map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }.filter { !$0.isEmpty }
        guard !clean.isEmpty else { return "" }
        if clean.count <= 2 {
            return clean.joined(separator: ", ")
        }
        let head = clean.prefix(2).joined(separator: ", ")
        return "\(head) +\(clean.count - 2) more"
    }

    public static func validateAndNormalizeUrl(_ input: String) -> (Bool, String) {
        let trimmedRaw = input.trimmingCharacters(in: .whitespacesAndNewlines)
        if trimmedRaw.isEmpty {
            return (false, "Website domain cannot be empty.")
        }
        if trimmedRaw.count > maxCustomUrlLength {
            return (false, "Website URL must be \(maxCustomUrlLength) characters or fewer.")
        }
        var stripped = trimmedRaw.lowercased()
        for prefix in ["https://", "http://", "www."] {
            if stripped.hasPrefix(prefix) {
                stripped.removeFirst(prefix.count)
            }
        }
        // Strip path, query, and hash cleanly to isolate domain host
        if let slashIdx = stripped.firstIndex(of: "/") {
            stripped = String(stripped[..<slashIdx])
        }
        if let qIdx = stripped.firstIndex(of: "?") {
            stripped = String(stripped[..<qIdx])
        }
        if let hashIdx = stripped.firstIndex(of: "#") {
            stripped = String(stripped[..<hashIdx])
        }
        if stripped.hasPrefix("www.") {
            stripped.removeFirst(4)
        }
        let pattern = #"^([a-z0-9]([a-z0-9\-]{0,61}[a-z0-9])?\.)+[a-z]{2,}$"#
        if stripped.range(of: pattern, options: .regularExpression) != nil {
            return (true, stripped)
        } else {
            return (false, "Please enter a valid domain (e.g., reddit.com, x.com).")
        }
    }
    
    public static func nextDefaultScheduleName(existingSchedules: [MakeTheMostSchedule]) -> String {
        resolveUniqueScheduleName(
            proposedName: focusWindowPresets.first?.title ?? "Deep Work Launch",
            excludingId: nil,
            existingSchedules: existingSchedules
        )
    }

    /// Auto-increments duplicate schedule names cleanly: e.g. `"Deep Work Launch (2)"`, `"Daily Focus (2)"`.
    public static func resolveUniqueScheduleName(
        proposedName: String,
        excludingId: String? = nil,
        existingSchedules: [MakeTheMostSchedule]
    ) -> String {
        let base = proposedName.trimmingCharacters(in: .whitespacesAndNewlines)
        let cleanBase = base.isEmpty ? "Daily Focus" : base
        let existingLower = Set(
            existingSchedules
                .filter { $0.id != excludingId }
                .map { $0.name.trimmingCharacters(in: .whitespacesAndNewlines).lowercased() }
        )
        if !existingLower.contains(cleanBase.lowercased()) {
            return cleanBase
        }
        var counter = 2
        while existingLower.contains("\(cleanBase.lowercased()) (\(counter))") {
            counter += 1
        }
        return "\(cleanBase) (\(counter))"
    }
}
