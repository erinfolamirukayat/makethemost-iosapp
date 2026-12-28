import SwiftUI
import UIKit

/// Detects installed companion apps on the user's iPhone for a given `HubExperienceType`.
public enum HubCompanionAppDetector {
    public static func installedCompanionApps(for experience: HubExperienceType) -> [PresetCatalog.ReplacementAppOption] {
        experience.companionAppCandidates.filter { option in
            #if targetEnvironment(simulator)
            // Show top primary companion in Simulator so layout can be previewed cleanly
            return option == experience.companionAppCandidates.first
            #else
            guard let url = URL(string: option.scheme) else { return false }
            return UIApplication.shared.canOpenURL(url)
            #endif
        }
    }
    
    public static func openCompanionApp(_ option: PresetCatalog.ReplacementAppOption, onOpened: (() -> Void)? = nil) {
        guard let url = URL(string: option.scheme) else { return }
        UIApplication.shared.open(url, options: [:]) { success in
            if success {
                onOpened?()
            }
        }
    }
}

/// Full-screen MakeTheMost Productivity Hub container used both:
/// 1. Automatically after the 5-second Mindful Redirection pause (or from the Screen Time shield)
/// 2. Voluntarily anytime from the Dashboard "Focus Hub" pill
public struct ProductivityHubExperienceScreen: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    
    public let schedule: MakeTheMostSchedule?
    public let interceptedTargetName: String?
    public let availableExperiences: [HubExperienceType]
    public let isInterceptionContext: Bool
    public let onClose: () -> Void
    public let onStartChallengeBypass: (() -> Void)?
    
    @State private var activeExperience: HubExperienceType
    @State private var showAddCustomPromptModal: Bool = false
    
    public init(
        schedule: MakeTheMostSchedule? = nil,
        initialExperience: HubExperienceType? = nil,
        interceptedTargetName: String? = nil,
        isInterceptionContext: Bool = false,
        onClose: @escaping () -> Void,
        onStartChallengeBypass: (() -> Void)? = nil
    ) {
        self.schedule = schedule
        self.interceptedTargetName = interceptedTargetName
        self.isInterceptionContext = isInterceptionContext
        self.onClose = onClose
        self.onStartChallengeBypass = onStartChallengeBypass
        
        let configured: [HubExperienceType]
        if isInterceptionContext, let sched = schedule, !sched.hubExperiences.isEmpty {
            configured = sched.hubExperiences
        } else {
            configured = HubExperienceType.allCases
        }
        self.availableExperiences = configured
        let resolvedInitial = initialExperience ?? schedule?.pickRandomHubExperience() ?? configured.first ?? .verseOfTheDay
        _activeExperience = State(initialValue: resolvedInitial)
    }
    
    private var installedCompanions: [PresetCatalog.ReplacementAppOption] {
        HubCompanionAppDetector.installedCompanionApps(for: activeExperience)
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            // Top Bar
            HStack(spacing: 10) {
                VStack(alignment: .leading, spacing: 2) {
                    if let target = interceptedTargetName, isInterceptionContext {
                        Text("PAUSED \(target.uppercased()) • FOCUS HUB")
                            .font(.system(size: 10.5, weight: .heavy))
                            .tracking(0.6)
                            .foregroundColor(palette.primary)
                    } else {
                        Text("MAKETHEMOST FOCUS HUB")
                            .font(.system(size: 10.5, weight: .heavy))
                            .tracking(0.6)
                            .foregroundColor(palette.primary)
                    }
                    
                    Text("\(activeExperience.emoji) \(activeExperience.shortTitle)")
                        .font(.system(size: 19, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                }
                
                Spacer()
                
                Button(action: onClose) {
                    HStack(spacing: 4) {
                        Image(systemName: "checkmark")
                            .font(.system(size: 11, weight: .bold))
                        Text("Done")
                            .font(.system(size: 13, weight: .bold))
                    }
                    .foregroundColor(palette.textPrimary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 7)
                    .background(palette.chipBackground)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(palette.chipBorder, lineWidth: 1)
                    )
                }
                .buttonStyle(.plain)
            }
            .padding(.horizontal, 20)
            .padding(.top, 12)
            .padding(.bottom, 10)
            
            // Experience Switcher Pills (shown whenever > 1 experience is available)
            if availableExperiences.count > 1 {
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(availableExperiences) { exp in
                            let selected = (exp == activeExperience)
                            Button(action: {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    activeExperience = exp
                                }
                            }) {
                                HStack(spacing: 5) {
                                    Text(exp.emoji)
                                        .font(.system(size: 13))
                                    Text(exp.shortTitle)
                                        .font(.system(size: 12.5, weight: selected ? .heavy : .semibold))
                                }
                                .foregroundColor(selected ? palette.buttonOnPrimary : palette.textPrimary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 7)
                                .background(selected ? palette.primary : palette.card)
                                .clipShape(Capsule())
                                .overlay(
                                    Capsule().stroke(selected ? palette.primary : palette.border, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.horizontal, 20)
                }
                .padding(.bottom, 10)
            }
            
            Divider().background(palette.border.opacity(0.6))
            
            // Scrollable Active Hub Experience Content
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    switch activeExperience {
                    case .verseOfTheDay:
                        VerseOfTheDayHubCard()
                    case .languageSpark:
                        LanguageSparkHubCard(initialLanguage: schedule?.languageSparkLanguage ?? AppGroupStorage.shared.preferredLanguageSpark)
                    case .bookInsight:
                        BookInsightHubCard()
                    case .quickNote:
                        QuickNoteHubCard(installedNotesApps: installedCompanions, onCloseHub: onClose)
                    case .sixtySecondReset:
                        SixtySecondResetHubCard()
                    case .customMotivationPrompt:
                        PersonalPromptHubCard(
                            configuredPrompts: schedule?.defaultMotivationCards ?? appState.motivationCards,
                            onAddCustomPromptTap: { showAddCustomPromptModal = true }
                        )
                    }
                    
                    // Optional Companion App Deep-Dive Section (ONLY rendered when installed on this iPhone!)
                    if activeExperience != .quickNote && !installedCompanions.isEmpty {
                        CompanionAppLaunchCard(
                            companions: installedCompanions,
                            onLaunch: { app in
                                HubCompanionAppDetector.openCompanionApp(app) {
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                        onClose()
                                    }
                                }
                            }
                        )
                    }
                }
                .padding(.horizontal, 20)
                .padding(.vertical, 16)
            }
            
            // Sticky Bottom Action Bar
            VStack(spacing: 10) {
                if let primaryCompanion = installedCompanions.first, activeExperience != .quickNote {
                    Button(action: {
                        HubCompanionAppDetector.openCompanionApp(primaryCompanion) {
                            DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                onClose()
                            }
                        }
                    }) {
                        HStack(spacing: 6) {
                            Text("Continue in \(primaryCompanion.label)")
                            Image(systemName: "arrow.up.right")
                                .font(.system(size: 13, weight: .heavy))
                        }
                        .primaryButtonStyle()
                    }
                } else {
                    Button(action: onClose) {
                        Text("I'm Refreshed — Back to Focus")
                            .primaryButtonStyle()
                    }
                }
                
                // Single clean bordered Bypass action button during active schedule interceptions
                if isInterceptionContext, let sched = schedule, let onBypass = onStartChallengeBypass {
                    Button(action: onBypass) {
                        HStack(spacing: 6) {
                            Image(systemName: "bolt.fill")
                                .font(.system(size: 13))
                            Text("Bypass via \(sched.challengeCategory.displayName) (\(sched.challengeDifficulty.displayName))")
                                .font(.system(size: 12.5, weight: .bold))
                        }
                        .foregroundColor(palette.warning)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 12)
                        .background(palette.card)
                        .cornerRadius(13)
                        .overlay(
                            RoundedRectangle(cornerRadius: 13)
                                .stroke(palette.border, lineWidth: 1)
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 20)
            .padding(.top, 10)
            .padding(.bottom, 14)
            .background(palette.background)
        }
        .background(palette.background.ignoresSafeArea())
        .sheet(isPresented: $showAddCustomPromptModal) {
            AddCustomMotivationCardModal { newPrompt in
                appState.addCustomMotivationCard(newPrompt)
            }
        }
    }
}

// MARK: - Companion App Optional Deep-Dive Card

private struct CompanionAppLaunchCard: View {
    @Environment(\.mtmPalette) private var palette
    let companions: [PresetCatalog.ReplacementAppOption]
    let onLaunch: (PresetCatalog.ReplacementAppOption) -> Void
    
    var body: some View {
        if companions.count > 1 {
            VStack(alignment: .leading, spacing: 8) {
                Text("INSTALLED COMPANION APPS")
                    .font(.system(size: 10.5, weight: .heavy))
                    .tracking(0.5)
                    .foregroundColor(palette.textMuted)
                
                ScrollView(.horizontal, showsIndicators: false) {
                    HStack(spacing: 8) {
                        ForEach(companions) { app in
                            Button(action: { onLaunch(app) }) {
                                HStack(spacing: 5) {
                                    Text("Open \(app.label)")
                                        .font(.system(size: 12.5, weight: .bold))
                                    Image(systemName: "arrow.up.right")
                                        .font(.system(size: 10.5, weight: .bold))
                                }
                                .foregroundColor(palette.primary)
                                .padding(.horizontal, 12)
                                .padding(.vertical, 8)
                                .background(palette.alertSuccessBg)
                                .cornerRadius(10)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 10)
                                        .stroke(palette.alertSuccessBorder, lineWidth: 1)
                                )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                }
            }
        }
    }
}

// MARK: - 1. YouVersion-Style Verse of the Day Experience

private struct VerseOfTheDayHubCard: View {
    @Environment(\.mtmPalette) private var palette
    @State private var offset: Int = AppGroupStorage.shared.hubDailyOffset(for: "verse")
    @State private var savedRefs: Set<String> = AppGroupStorage.shared.savedVerseReferences
    
    private var totalCount: Int {
        ProductivityHubLibrary.versesOfTheDay.count
    }
    
    private var displayNumber: Int {
        ((ProductivityHubLibrary.dayOfYearSeed() + offset) % max(1, totalCount)) + 1
    }
    
    private var devotion: VerseOfTheDayDevotion {
        ProductivityHubLibrary.verseForToday(offset: offset)
    }
    
    private var isSaved: Bool {
        savedRefs.contains(devotion.reference)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Editorial Hero Scripture Card (YouVersion Verse of the Day inspired)
            VStack(alignment: .leading, spacing: 16) {
                HStack {
                    Text("\(devotion.themeTag) • #\(displayNumber)/\(totalCount)")
                        .font(.system(size: 10.5, weight: .heavy))
                        .tracking(0.7)
                        .foregroundColor(Color(hex: 0x34D399))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.10))
                        .clipShape(Capsule())
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            offset = AppGroupStorage.shared.advanceHubDailyOffset(for: "verse")
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.triangle.2.circlepath")
                                .font(.system(size: 11, weight: .bold))
                            Text("Next Verse")
                                .font(.system(size: 11.5, weight: .bold))
                        }
                        .foregroundColor(Color.white.opacity(0.88))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(Color.white.opacity(0.12))
                        .clipShape(Capsule())
                    }
                    .buttonStyle(.plain)
                }
                
                Text(devotion.verseText)
                    .font(.system(size: 21, weight: .semibold, design: .serif))
                    .foregroundColor(.white)
                    .lineSpacing(6)
                    .fixedSize(horizontal: false, vertical: true)
                
                HStack(alignment: .center) {
                    Text(devotion.reference)
                        .font(.system(size: 14, weight: .heavy))
                        .foregroundColor(Color(hex: 0x6EE7B7))
                    
                    Spacer()
                    
                    HStack(spacing: 10) {
                        Button(action: {
                            _ = AppGroupStorage.shared.toggleSavedVerseReference(devotion.reference)
                            savedRefs = AppGroupStorage.shared.savedVerseReferences
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: isSaved ? "heart.fill" : "heart")
                                    .foregroundColor(isSaved ? Color(hex: 0xF43F5E) : .white)
                                Text(isSaved ? "Saved" : "Save")
                                    .font(.system(size: 12, weight: .bold))
                                    .foregroundColor(.white)
                            }
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.13))
                            .clipShape(Capsule())
                        }
                        .buttonStyle(.plain)
                        
                        ShareLink(item: "\(devotion.verseText) — \(devotion.reference)") {
                            HStack(spacing: 4) {
                                Image(systemName: "square.and.arrow.up")
                                Text("Share")
                                    .font(.system(size: 12, weight: .bold))
                            }
                            .foregroundColor(.white)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(Color.white.opacity(0.13))
                            .clipShape(Capsule())
                        }
                    }
                }
            }
            .padding(22)
            .background(
                LinearGradient(
                    colors: [
                        Color(hex: 0x064E3B),
                        Color(hex: 0x0F172A),
                        Color(hex: 0x090D16)
                    ],
                    startPoint: .topLeading,
                    endPoint: .bottomTrailing
                )
            )
            .cornerRadius(22)
            .overlay(
                RoundedRectangle(cornerRadius: 22)
                    .stroke(Color(hex: 0x10B981).opacity(0.45), lineWidth: 1.5)
            )
            
            // Today's Reflection Card
            VStack(alignment: .leading, spacing: 8) {
                Label("Today's Reflection", systemImage: "sparkles")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(palette.primary)
                
                Text(devotion.reflection)
                    .font(.system(size: 14.5))
                    .foregroundColor(palette.textPrimary)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .frostedCardStyle()
            
            // Prayer Focus Callout
            VStack(alignment: .leading, spacing: 6) {
                Text("PRAYER FOCUS")
                    .font(.system(size: 10.5, weight: .heavy))
                    .tracking(0.6)
                    .foregroundColor(palette.textMuted)
                
                Text("“\(devotion.prayerFocus)”")
                    .font(.system(size: 13.5, weight: .medium, design: .serif))
                    .italic()
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(15)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.alertSuccessBg)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(palette.alertSuccessBorder, lineWidth: 1)
            )
        }
    }
}

// MARK: - 2. Language Spark Flashcard & 1-Tap Mini-Quiz (Solves Duolingo!)

private struct LanguageSparkHubCard: View {
    @Environment(\.mtmPalette) private var palette
    @State private var selectedLanguage: LanguageSparkLanguage
    @State private var offset: Int
    @State private var showTranslation: Bool = false
    @State private var selectedQuizAnswer: String? = nil
    @State private var shuffledQuizOptions: [String] = []
    
    init(initialLanguage: LanguageSparkLanguage) {
        _selectedLanguage = State(initialValue: initialLanguage)
        _offset = State(initialValue: AppGroupStorage.shared.hubDailyOffset(for: "lang_\(initialLanguage.rawValue)"))
    }
    
    private var totalForLanguage: Int {
        ProductivityHubLibrary.languageCards[selectedLanguage]?.count ?? 30
    }
    
    private var displayNumber: Int {
        ((ProductivityHubLibrary.dayOfYearSeed() + offset) % max(1, totalForLanguage)) + 1
    }
    
    private var card: LanguageSparkCard {
        ProductivityHubLibrary.languageCard(for: selectedLanguage, offset: offset)
    }
    
    private var activeQuizChoices: [String] {
        shuffledQuizOptions.count == card.quizOptions.count ? shuffledQuizOptions : card.quizOptions
    }
    
    private func refreshShuffledQuiz() {
        shuffledQuizOptions = card.quizOptions.shuffled()
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // Language Selector Strip
            ScrollView(.horizontal, showsIndicators: false) {
                HStack(spacing: 8) {
                    ForEach(LanguageSparkLanguage.allCases) { lang in
                        let isCurrent = (lang == selectedLanguage)
                        Button(action: {
                            selectedLanguage = lang
                            AppGroupStorage.shared.preferredLanguageSpark = lang
                            offset = AppGroupStorage.shared.hubDailyOffset(for: "lang_\(lang.rawValue)")
                            selectedQuizAnswer = nil
                            showTranslation = false
                            shuffledQuizOptions = ProductivityHubLibrary.languageCard(for: lang, offset: offset).quizOptions.shuffled()
                        }) {
                            HStack(spacing: 5) {
                                Text(lang.flagEmoji)
                                Text(lang.displayName)
                                    .font(.system(size: 12.5, weight: isCurrent ? .heavy : .semibold))
                            }
                            .foregroundColor(isCurrent ? palette.primary : palette.textSecondary)
                            .padding(.horizontal, 11)
                            .padding(.vertical, 6)
                            .background(isCurrent ? palette.primary.opacity(0.14) : palette.card)
                            .clipShape(Capsule())
                            .overlay(
                                Capsule().stroke(isCurrent ? palette.primary : palette.border, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            
            // Main Phrase Flashcard
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("\(selectedLanguage.flagEmoji) \(selectedLanguage.displayName.uppercased()) • \(card.categoryTag) (#\(displayNumber)/\(totalForLanguage))")
                        .font(.system(size: 10.5, weight: .heavy))
                        .tracking(0.5)
                        .foregroundColor(palette.primary)
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            offset = AppGroupStorage.shared.advanceHubDailyOffset(for: "lang_\(selectedLanguage.rawValue)")
                            selectedQuizAnswer = nil
                            showTranslation = false
                            shuffledQuizOptions = ProductivityHubLibrary.languageCard(for: selectedLanguage, offset: offset).quizOptions.shuffled()
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.right.circle.fill")
                            Text("Next Phrase")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.primary)
                    }
                    .buttonStyle(.plain)
                }
                
                Text(card.phrase)
                    .font(.system(size: 28, weight: .black))
                    .foregroundColor(palette.textPrimary)
                
                Text("Pronunciation: \(card.pronunciation)")
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(palette.textSecondary)
                
                Divider().background(palette.border)
                
                VStack(alignment: .leading, spacing: 4) {
                    Text("IN CONTEXT")
                        .font(.system(size: 10, weight: .heavy))
                        .foregroundColor(palette.textMuted)
                    Text("“\(card.exampleSentence)”")
                        .font(.system(size: 14.5, weight: .semibold))
                        .foregroundColor(palette.textPrimary)
                    if showTranslation || selectedQuizAnswer == card.englishMeaning {
                        Text(card.exampleTranslation)
                            .font(.system(size: 13))
                            .foregroundColor(palette.primary)
                            .padding(.top, 2)
                    } else {
                        Button(action: {
                            withAnimation { showTranslation = true }
                        }) {
                            Text("Tap to peek translation")
                                .font(.system(size: 12, weight: .semibold))
                                .foregroundColor(palette.textMuted)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(20)
            .frostedCardStyle()
            
            // 10-Second Interactive Mini-Quiz
            VStack(alignment: .leading, spacing: 10) {
                Text("⚡ Quick Check: What does “\(card.phrase)” mean?")
                    .font(.system(size: 13.5, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                
                ForEach(activeQuizChoices, id: \.self) { option in
                    let isChosen = (selectedQuizAnswer == option)
                    let isCorrectOption = (option == card.englishMeaning)
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.18)) {
                            selectedQuizAnswer = option
                        }
                    }) {
                        HStack {
                            Text(option)
                                .font(.system(size: 14, weight: isChosen ? .heavy : .medium))
                                .foregroundColor(
                                    isChosen
                                    ? (isCorrectOption ? palette.alertSuccessText : palette.alertWarningText)
                                    : palette.textPrimary
                                )
                            Spacer()
                            if isChosen {
                                Text(isCorrectOption ? "✓ Correct!" : "Try another")
                                    .font(.system(size: 12, weight: .heavy))
                                    .foregroundColor(isCorrectOption ? palette.alertSuccessText : palette.alertWarningText)
                            }
                        }
                        .padding(.horizontal, 14)
                        .padding(.vertical, 12)
                        .background(
                            isChosen
                            ? (isCorrectOption ? palette.alertSuccessBg : palette.alertWarningBg)
                            : palette.card
                        )
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(
                                    isChosen
                                    ? (isCorrectOption ? palette.alertSuccessBorder : palette.alertWarningBorder)
                                    : palette.border,
                                    lineWidth: isChosen ? 1.5 : 1
                                )
                        )
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(16)
            .frostedCardStyle()
        }
        .onAppear {
            refreshShuffledQuiz()
        }
    }
}

// MARK: - 3. 1-Minute Book & Wisdom Insight Reader

private struct BookInsightHubCard: View {
    @Environment(\.mtmPalette) private var palette
    @State private var offset: Int = AppGroupStorage.shared.hubDailyOffset(for: "insight")
    
    private var totalCount: Int {
        ProductivityHubLibrary.bookInsights.count
    }
    
    private var displayNumber: Int {
        ((ProductivityHubLibrary.dayOfYearSeed() + offset) % max(1, totalCount)) + 1
    }
    
    private var insight: BookInsightCard {
        ProductivityHubLibrary.bookInsightForToday(offset: offset)
    }
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 14) {
                HStack {
                    Text("\(insight.categoryTag) • #\(displayNumber)/\(totalCount)")
                        .font(.system(size: 10.5, weight: .heavy))
                        .tracking(0.6)
                        .foregroundColor(palette.primary)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(palette.alertSuccessBg)
                        .clipShape(Capsule())
                    
                    Spacer()
                    
                    Button(action: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            offset = AppGroupStorage.shared.advanceHubDailyOffset(for: "insight")
                        }
                    }) {
                        HStack(spacing: 4) {
                            Image(systemName: "arrow.right.circle.fill")
                            Text("Next Insight")
                        }
                        .font(.system(size: 12, weight: .bold))
                        .foregroundColor(palette.primary)
                    }
                    .buttonStyle(.plain)
                }
                
                Text(insight.title)
                    .font(.system(size: 22, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                    .lineSpacing(2)
                
                Text(insight.sourceInspiration)
                    .font(.system(size: 12, weight: .semibold))
                    .foregroundColor(palette.textMuted)
                
                Divider().background(palette.border)
                
                Text(insight.insightBody)
                    .font(.system(size: 15))
                    .foregroundColor(palette.textPrimary)
                    .lineSpacing(5)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(20)
            .frostedCardStyle()
            
            VStack(alignment: .leading, spacing: 6) {
                Label("Put It Into Action Right Now", systemImage: "bolt.circle.fill")
                    .font(.system(size: 13, weight: .heavy))
                    .foregroundColor(palette.primary)
                
                Text(insight.oneMinuteAction)
                    .font(.system(size: 13.5, weight: .medium))
                    .foregroundColor(palette.textPrimary)
                    .lineSpacing(3)
                    .fixedSize(horizontal: false, vertical: true)
            }
            .padding(16)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(palette.alertSuccessBg)
            .cornerRadius(14)
            .overlay(
                RoundedRectangle(cornerRadius: 14)
                    .stroke(palette.alertSuccessBorder, lineWidth: 1)
            )
        }
    }
}

// MARK: - 4. Quick Brain-Dump & Gratitude Scratchpad

private struct QuickNoteHubCard: View {
    @Environment(\.mtmPalette) private var palette
    let installedNotesApps: [PresetCatalog.ReplacementAppOption]
    let onCloseHub: () -> Void
    
    @State private var draftText: String = ""
    @State private var savedNotes: [QuickHubNote] = AppGroupStorage.shared.loadQuickNotes()
    @State private var confirmationBanner: String? = nil
    
    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 10) {
                Text("Clear Your Mind in 30 Seconds")
                    .font(.system(size: 18, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                Text("Capture the thought, task, or gratitude item on your mind right now so it doesn't pull you into distracted scrolling.")
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(2)
                
                ZStack(alignment: .topLeading) {
                    if draftText.isEmpty {
                        Text("Type a quick priority, idea, prayer, or 1 thing you're grateful for...")
                            .font(.system(size: 14))
                            .foregroundColor(palette.textMuted)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 14)
                    }
                    
                    TextEditor(text: $draftText)
                        .font(.system(size: 14.5))
                        .foregroundColor(palette.textPrimary)
                        .scrollContentBackground(.hidden)
                        .frame(minHeight: 105)
                        .padding(6)
                }
                .background(palette.surface)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.border, lineWidth: 1)
                )
                
                if let banner = confirmationBanner {
                    Text(banner)
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(palette.alertSuccessText)
                }
                
                HStack(spacing: 10) {
                    Button(action: saveDraftLocally) {
                        HStack(spacing: 5) {
                            Image(systemName: "checkmark.circle.fill")
                            Text("Save in Focus Hub")
                        }
                        .font(.system(size: 13, weight: .heavy))
                        .foregroundColor(palette.buttonOnPrimary)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 11)
                        .background(draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? palette.border : palette.primary)
                        .cornerRadius(11)
                    }
                    .disabled(draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    .buttonStyle(.plain)
                    
                    if let firstNotesApp = installedNotesApps.first {
                        Button(action: {
                            let trimmed = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
                            if !trimmed.isEmpty {
                                UIPasteboard.general.string = trimmed
                                savedNotes = AppGroupStorage.shared.saveQuickNote(trimmed)
                                draftText = ""
                            }
                            HubCompanionAppDetector.openCompanionApp(firstNotesApp) {
                                DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                    onCloseHub()
                                }
                            }
                        }) {
                            HStack(spacing: 4) {
                                Text(draftText.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty ? "Open \(firstNotesApp.label)" : "Copy & Open \(firstNotesApp.label)")
                                Image(systemName: "arrow.up.right")
                                    .font(.system(size: 11, weight: .bold))
                            }
                            .font(.system(size: 12.5, weight: .bold))
                            .foregroundColor(palette.primary)
                            .padding(.horizontal, 12)
                            .padding(.vertical, 11)
                            .background(palette.alertSuccessBg)
                            .cornerRadius(11)
                            .overlay(
                                RoundedRectangle(cornerRadius: 11)
                                    .stroke(palette.alertSuccessBorder, lineWidth: 1)
                            )
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
            .padding(18)
            .frostedCardStyle()
            
            if !savedNotes.isEmpty {
                VStack(alignment: .leading, spacing: 8) {
                    Text("RECENT FOCUS NOTES (\(savedNotes.count))")
                        .font(.system(size: 10.5, weight: .heavy))
                        .tracking(0.5)
                        .foregroundColor(palette.textMuted)
                    
                    ForEach(savedNotes.prefix(5)) { note in
                        HStack(alignment: .top, spacing: 10) {
                            Text(note.text)
                                .font(.system(size: 13.5))
                                .foregroundColor(palette.textPrimary)
                                .frame(maxWidth: .infinity, alignment: .leading)
                            
                            Button(action: {
                                UIPasteboard.general.string = note.text
                                confirmationBanner = "✓ Copied note to clipboard"
                            }) {
                                Image(systemName: "doc.on.doc")
                                    .font(.system(size: 13))
                                    .foregroundColor(palette.textSecondary)
                            }
                            .buttonStyle(.plain)
                            
                            Button(action: {
                                savedNotes = AppGroupStorage.shared.deleteQuickNote(id: note.id)
                            }) {
                                Image(systemName: "trash")
                                    .font(.system(size: 13))
                                    .foregroundColor(palette.textMuted)
                            }
                            .buttonStyle(.plain)
                        }
                        .padding(12)
                        .background(palette.card)
                        .cornerRadius(11)
                        .overlay(
                            RoundedRectangle(cornerRadius: 11)
                                .stroke(palette.border, lineWidth: 1)
                        )
                    }
                }
            }
        }
    }
    
    private func saveDraftLocally() {
        let trimmed = draftText.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !trimmed.isEmpty else { return }
        savedNotes = AppGroupStorage.shared.saveQuickNote(trimmed)
        draftText = ""
        confirmationBanner = "✓ Saved to your Focus Hub notes"
    }
}

// MARK: - 5. 60-Second Calm Breathing & Prayer Reset

private struct SixtySecondResetHubCard: View {
    @Environment(\.mtmPalette) private var palette
    @State private var secondsRemaining: Int = 60
    @State private var cycleTick: Int = 0
    @State private var isRunning: Bool = true
    
    private let ticker = Timer.publish(every: 1.0, on: .main, in: .common).autoconnect()
    
    private var phaseLabel: String {
        let step = cycleTick % 12
        if step < 4 { return "Breathe In Slowly…" }
        if step < 8 { return "Hold & Be Still…" }
        return "Exhale & Release…"
    }
    
    private var haloScale: CGFloat {
        let step = cycleTick % 12
        if step < 4 { return 1.18 }
        if step < 8 { return 1.18 }
        return 0.84
    }
    
    var body: some View {
        VStack(spacing: 18) {
            Text("Let the Urge Pass in 60 Seconds")
                .font(.system(size: 19, weight: .heavy))
                .foregroundColor(palette.textPrimary)
            
            Text("Follow the calm 4-4-4 rhythm—or use this quiet minute for silent prayer—before deciding what to do next.")
                .font(.system(size: 13))
                .foregroundColor(palette.textSecondary)
                .multilineTextAlignment(.center)
                .lineSpacing(2)
            
            ZStack {
                Circle()
                    .fill(palette.primary.opacity(0.12))
                    .frame(width: 170, height: 170)
                    .scaleEffect(haloScale)
                    .animation(.easeInOut(duration: 3.8), value: haloScale)
                
                Circle()
                    .stroke(palette.primary.opacity(0.55), lineWidth: 2)
                    .frame(width: 135, height: 135)
                    .scaleEffect(haloScale)
                    .animation(.easeInOut(duration: 3.8), value: haloScale)
                
                VStack(spacing: 4) {
                    Text(secondsRemaining > 0 ? "\(secondsRemaining)s" : "✓ Calm")
                        .font(.system(size: 28, weight: .black, design: .rounded))
                        .foregroundColor(palette.primary)
                    Text(secondsRemaining > 0 ? phaseLabel : "Reset Complete")
                        .font(.system(size: 12.5, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                }
            }
            .padding(.vertical, 14)
            
            Button(action: {
                if secondsRemaining == 0 {
                    secondsRemaining = 60
                    cycleTick = 0
                    isRunning = true
                } else {
                    isRunning.toggle()
                }
            }) {
                Text(secondsRemaining == 0 ? "Restart 60s Reset" : (isRunning ? "Pause Timer" : "Resume Timer"))
                    .font(.system(size: 13, weight: .bold))
                    .foregroundColor(palette.primary)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 8)
                    .background(palette.alertSuccessBg)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(palette.alertSuccessBorder, lineWidth: 1)
                    )
            }
            .buttonStyle(.plain)
        }
        .padding(22)
        .frame(maxWidth: .infinity)
        .frostedCardStyle()
        .onReceive(ticker) { _ in
            guard isRunning, secondsRemaining > 0 else { return }
            secondsRemaining -= 1
            cycleTick += 1
        }
    }
}

// MARK: - 6. Personal Motivation Prompt (Preset + User Custom Text!)

private struct PersonalPromptHubCard: View {
    @Environment(\.mtmPalette) private var palette
    let configuredPrompts: [String]
    let onAddCustomPromptTap: () -> Void
    
    @State private var index: Int = 0
    
    private var prompts: [String] {
        configuredPrompts.isEmpty ? PresetCatalog.defaultMotivationCards : configuredPrompts
    }
    
    private var activePrompt: String {
        prompts[index % prompts.count]
    }
    
    var body: some View {
        VStack(spacing: 16) {
            VStack(spacing: 14) {
                HStack {
                    Text("PERSONAL PROMPT")
                        .font(.system(size: 10.5, weight: .heavy))
                        .tracking(0.6)
                        .foregroundColor(palette.warning)
                        .padding(.horizontal, 10)
                        .padding(.vertical, 4)
                        .background(palette.alertWarningBg)
                        .clipShape(Capsule())
                    
                    Spacer()
                    
                    if prompts.count > 1 {
                        Button(action: {
                            withAnimation(.easeInOut(duration: 0.2)) {
                                index += 1
                            }
                        }) {
                            HStack(spacing: 4) {
                                Image(systemName: "arrow.triangle.2.circlepath")
                                Text("Another Prompt")
                            }
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                
                Image(systemName: "sparkles")
                    .font(.system(size: 36))
                    .foregroundColor(palette.primary)
                    .padding(.top, 4)
                
                Text("“\(activePrompt)”")
                    .font(.system(size: 25, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                    .fixedSize(horizontal: false, vertical: true)
                
                Text("Step away from the feed and invest the next few minutes in this intentional habit.")
                    .font(.system(size: 13.5))
                    .foregroundColor(palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(2)
            }
            .padding(24)
            .frame(maxWidth: .infinity)
            .frostedCardStyle()
            
            Button(action: onAddCustomPromptTap) {
                HStack(spacing: 6) {
                    Image(systemName: "plus.circle.fill")
                    Text("+ Type Your Own Custom Prompt")
                }
                .font(.system(size: 13, weight: .bold))
                .foregroundColor(palette.primary)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 11)
                .background(palette.alertSuccessBg)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.alertSuccessBorder, lineWidth: 1)
                )
            }
            .buttonStyle(.plain)
        }
    }
}
