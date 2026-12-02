import Foundation

// MARK: - Enums matching Android & Backend

public enum InterceptionAction: String, Codable, CaseIterable {
    case directAppSwap = "DIRECT_APP_SWAP"
    case motivationCard = "MOTIVATION_CARD"
    
    public var displayName: String {
        switch self {
        case .directAppSwap: return "Direct App Swap"
        case .motivationCard: return "Motivation Card"
        }
    }
    
    public var subtitle: String {
        switch self {
        case .directAppSwap:
            return "Automatically launch a helpful app (e.g., Bible App) instead"
        case .motivationCard:
            return "Display preset or custom prompt cards (Pray, Take a walk, Drink water)"
        }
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
    case physicalSquats = "PHYSICAL_SQUATS"
    case cognitiveMath = "COGNITIVE_MATH"
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .faithScripture: return "Faith & Scripture Typing"
        case .productivityQuotes: return "Productivity & Wisdom Quotes"
        case .physicalSquats: return "Physical Exercise (Squats)"
        case .cognitiveMath: return "Cognitive Mental Math"
        }
    }
    
    public var description: String {
        switch self {
        case .faithScripture:
            return "Type out an exact NKJV Bible passage with 100% character accuracy (no copy-paste)"
        case .productivityQuotes:
            return "Type out an inspiring quote on focus, deep work, and discipline with 100% accuracy"
        case .physicalSquats:
            return "Complete verified bodyweight squats tracked by your phone's motion sensor"
        case .cognitiveMath:
            return "Solve mental arithmetic problems; one wrong answer resets your streak"
        }
    }
    
    public var sfSymbol: String {
        switch self {
        case .faithScripture: return "book.fill"
        case .productivityQuotes: return "quote.opening"
        case .physicalSquats: return "figure.strengthtraining.functional"
        case .cognitiveMath: return "plus.forwardslash.minus"
        }
    }
}

public enum ChallengeDifficulty: String, Codable, CaseIterable, Identifiable {
    case easy = "EASY"
    case medium = "MEDIUM"
    case brutal = "BRUTAL"
    
    public var id: String { rawValue }
    
    public var displayName: String {
        switch self {
        case .easy: return "Standard"
        case .medium: return "Challenging"
        case .brutal: return "Relentless"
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
}

public enum AppSwapStrategy: String, Codable, CaseIterable {
    case defaultShield = "DEFAULT_SHIELD"
    case powerUserShortcuts = "POWER_USER_SHORTCUTS"
}

// MARK: - Target & Schedule Models (100% JSON-compatible with Android & Neon Cloud Sync)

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
        self.identifier = try c.decode(String.self, forKey: .identifier)
        self.displayName = (try? c.decode(String.self, forKey: .displayName)) ?? identifier
        self.isUrl = (try? c.decode(Bool.self, forKey: .isUrl)) ?? false
        self.action = (try? c.decode(InterceptionAction.self, forKey: .action)) ?? .directAppSwap
        let rawPkg = try? c.decodeIfPresent(String.self, forKey: .replacementPackageName)
        self.replacementPackageName = (rawPkg?.isEmpty == true) ? nil : rawPkg
        let rawLbl = try? c.decodeIfPresent(String.self, forKey: .replacementAppLabel)
        self.replacementAppLabel = (rawLbl?.isEmpty == true) ? nil : rawLbl
        let cards = (try? c.decode([String].self, forKey: .motivationCards)) ?? []
        self.motivationCards = cards.isEmpty ? ["Pray"] : cards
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
    public var targetConfigs: [InterceptionTargetConfig]
    public var startTimeMinutes: Int
    public var endTimeMinutes: Int
    public var activeDaysOfWeek: [Int] // 1 = Sun .. 7 = Sat (runs daily by default)
    public var challengeCategory: ChallengeCategory
    public var challengeDifficulty: ChallengeDifficulty
    public var isEnabled: Bool
    
    public init(
        id: String = UUID().uuidString,
        name: String = "Daily Focus",
        applySameChoiceToAll: Bool = true,
        defaultAction: InterceptionAction = .directAppSwap,
        defaultReplacementPackage: String? = "youversion://",
        defaultReplacementLabel: String? = "Bible App (YouVersion)",
        defaultMotivationCards: [String] = ["Pray", "Study the Bible"],
        targetConfigs: [InterceptionTargetConfig] = [],
        startTimeMinutes: Int = 9 * 60,
        endTimeMinutes: Int = 17 * 60,
        activeDaysOfWeek: [Int] = [1, 2, 3, 4, 5, 6, 7],
        challengeCategory: ChallengeCategory = .faithScripture,
        challengeDifficulty: ChallengeDifficulty = .easy,
        isEnabled: Bool = true
    ) {
        self.id = id
        self.name = name
        self.applySameChoiceToAll = applySameChoiceToAll
        self.defaultAction = defaultAction
        self.defaultReplacementPackage = defaultReplacementPackage
        self.defaultReplacementLabel = defaultReplacementLabel
        self.defaultMotivationCards = defaultMotivationCards
        self.targetConfigs = targetConfigs
        self.startTimeMinutes = startTimeMinutes
        self.endTimeMinutes = endTimeMinutes
        self.activeDaysOfWeek = activeDaysOfWeek
        self.challengeCategory = challengeCategory
        self.challengeDifficulty = challengeDifficulty
        self.isEnabled = isEnabled
    }
    
    enum CodingKeys: String, CodingKey {
        case id
        case name
        case applySameChoiceToAll
        case defaultAction
        case defaultReplacementPackage
        case defaultReplacementLabel
        case defaultMotivationCards
        case targets
        case targetConfigs
        case startTimeMinutes
        case endTimeMinutes
        case activeDaysOfWeek
        case challengeCategory
        case challengeDifficulty
        case isEnabled
    }
    
    public init(from decoder: Decoder) throws {
        let c = try decoder.container(keyedBy: CodingKeys.self)
        self.id = (try? c.decode(String.self, forKey: .id)) ?? UUID().uuidString
        self.name = (try? c.decode(String.self, forKey: .name)) ?? "Daily Focus"
        self.applySameChoiceToAll = (try? c.decode(Bool.self, forKey: .applySameChoiceToAll)) ?? true
        self.defaultAction = (try? c.decode(InterceptionAction.self, forKey: .defaultAction)) ?? .directAppSwap
        let rawPkg = try? c.decodeIfPresent(String.self, forKey: .defaultReplacementPackage)
        self.defaultReplacementPackage = (rawPkg?.isEmpty == true) ? nil : rawPkg
        let rawLbl = try? c.decodeIfPresent(String.self, forKey: .defaultReplacementLabel)
        self.defaultReplacementLabel = (rawLbl?.isEmpty == true) ? nil : rawLbl
        let cards = (try? c.decode([String].self, forKey: .defaultMotivationCards)) ?? []
        self.defaultMotivationCards = cards.isEmpty ? ["Pray"] : cards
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
        let rawDiff = (try? c.decode(String.self, forKey: .challengeDifficulty)) ?? ""
        self.challengeDifficulty = ChallengeDifficulty(rawValue: rawDiff) ?? .easy
        self.isEnabled = (try? c.decode(Bool.self, forKey: .isEnabled)) ?? true
    }
    
    public func encode(to encoder: Encoder) throws {
        var c = encoder.container(keyedBy: CodingKeys.self)
        try c.encode(id, forKey: .id)
        try c.encode(name, forKey: .name)
        try c.encode(applySameChoiceToAll, forKey: .applySameChoiceToAll)
        try c.encode(defaultAction, forKey: .defaultAction)
        try c.encode(defaultReplacementPackage ?? "", forKey: .defaultReplacementPackage)
        try c.encode(defaultReplacementLabel ?? "", forKey: .defaultReplacementLabel)
        try c.encode(defaultMotivationCards, forKey: .defaultMotivationCards)
        try c.encode(targetConfigs, forKey: .targets)
        try c.encode(startTimeMinutes, forKey: .startTimeMinutes)
        try c.encode(endTimeMinutes, forKey: .endTimeMinutes)
        try c.encode(activeDaysOfWeek, forKey: .activeDaysOfWeek)
        try c.encode(challengeCategory.rawValue, forKey: .challengeCategory)
        try c.encode(challengeDifficulty.rawValue, forKey: .challengeDifficulty)
        try c.encode(isEnabled, forKey: .isEnabled)
    }
    
    // Effective primary swap URL scheme & label (resolving pipe-delimited selections or Android pkg IDs)
    public var swapAppUrl: String {
        let firstRaw = (defaultReplacementPackage ?? "")
            .split(separator: "|")
            .map { $0.trimmingCharacters(in: .whitespacesAndNewlines) }
            .first { !$0.isEmpty } ?? AppGroupConstants.defaultSwapAppUrl
        return PresetCatalog.iosUrlScheme(for: firstRaw)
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

// MARK: - Preset Catalog matching Android PresetCatalog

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
        InterceptionTargetConfig(identifier: "AlexisBarreyat.BeReal", displayName: "BeReal (Social)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.roblox.robloxmobile", displayName: "Roblox (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.king.candycrushsaga", displayName: "Candy Crush (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.supercell.magic", displayName: "Clash Royale (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.activision.callofduty.shooter", displayName: "Call of Duty Mobile (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.kiloo.subwaysurfers", displayName: "Subway Surfers (Game)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.disney.disneyplus", displayName: "Disney+ (Video)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.amazon.aiv.AIVApp", displayName: "Prime Video (Video)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.hulu.plus", displayName: "Hulu (Video)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.spotify.client", displayName: "Spotify (Audio)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.amazon.Amazon", displayName: "Amazon Shopping (Shopping)", isUrl: false),
        InterceptionTargetConfig(identifier: "com.einnovation.temu", displayName: "Temu (Shopping)", isUrl: false)
    ]).sorted { cleanAppLabel($0.displayName).lowercased() < cleanAppLabel($1.displayName).lowercased() }
    
    public static let top10DistractingUrls: [InterceptionTargetConfig] = [
        InterceptionTargetConfig(identifier: "instagram.com", displayName: "Instagram (instagram.com)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "tiktok.com", displayName: "TikTok (tiktok.com)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "youtube.com", displayName: "YouTube (youtube.com)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "x.com", displayName: "X / Twitter (x.com)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "reddit.com", displayName: "Reddit (reddit.com)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "facebook.com", displayName: "Facebook (facebook.com)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "netflix.com", displayName: "Netflix (netflix.com)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "twitch.tv", displayName: "Twitch (twitch.tv)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "pinterest.com", displayName: "Pinterest (pinterest.com)", isUrl: true, action: .motivationCard),
        InterceptionTargetConfig(identifier: "web.whatsapp.com", displayName: "WhatsApp Web (web.whatsapp.com)", isUrl: true, action: .motivationCard)
    ]
    
    public struct ReplacementAppOption: Identifiable, Equatable, Hashable {
        public var id: String { scheme }
        public let scheme: String
        public let label: String
    }
    
    public static let presetReplacementApps: [ReplacementAppOption] = [
        ReplacementAppOption(scheme: "youversion://", label: "Bible App (YouVersion)"),
        ReplacementAppOption(scheme: "logos://", label: "Logos Bible Study"),
        ReplacementAppOption(scheme: "duolingo://", label: "Duolingo"),
        ReplacementAppOption(scheme: "kindle://", label: "Kindle Reading"),
        ReplacementAppOption(scheme: "notion://", label: "Notion Notes")
    ]
    
    public static let allReplacementApps: [ReplacementAppOption] = (presetReplacementApps + [
        ReplacementAppOption(scheme: "ibooks://", label: "Apple Books"),
        ReplacementAppOption(scheme: "mobilenotes://", label: "Apple Notes"),
        ReplacementAppOption(scheme: "x-apple-reminderkit://", label: "Apple Reminders"),
        ReplacementAppOption(scheme: "podcasts://", label: "Apple Podcasts"),
        ReplacementAppOption(scheme: "todoist://", label: "Todoist"),
        ReplacementAppOption(scheme: "obsidian://", label: "Obsidian"),
        ReplacementAppOption(scheme: "anki://", label: "Anki Flashcards"),
        ReplacementAppOption(scheme: "calm://", label: "Calm")
    ]).sorted { $0.label.lowercased() < $1.label.lowercased() }
    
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
    
    public static func validateAndNormalizeUrl(_ input: String) -> (Bool, String) {
        var stripped = input.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
        if stripped.isEmpty {
            return (false, "URL or domain cannot be empty.")
        }
        for prefix in ["https://", "http://", "www."] {
            if stripped.hasPrefix(prefix) {
                stripped.removeFirst(prefix.count)
            }
        }
        while stripped.hasSuffix("/") {
            stripped.removeLast()
        }
        let pattern = #"^([a-z0-9]([a-z0-9\-]{0,61}[a-z0-9])?\.)+[a-z]{2,}(/.*)?$"#
        if stripped.range(of: pattern, options: .regularExpression) != nil {
            return (true, stripped)
        } else {
            return (false, "Please enter a valid domain or URL (e.g., reddit.com, x.com).")
        }
    }
}
