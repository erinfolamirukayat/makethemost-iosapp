import SwiftUI
import UIKit

/// Reliably launches an external replacement app URL scheme even when MakeTheMost is mid-transition
/// from background/notification activation (`applicationState == .inactive` -> `.active`).
fileprivate enum ReplacementAppLauncher {
    static func openReliably(_ url: URL, onOpened: (() -> Void)? = nil) {
        let attemptOpen = {
            UIApplication.shared.open(url, options: [:]) { success in
                if success {
                    onOpened?()
                } else {
                    // One short retry in case SpringBoard was still finishing foreground transition
                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.35) {
                        UIApplication.shared.open(url, options: [:]) { retrySuccess in
                            if retrySuccess {
                                onOpened?()
                            }
                        }
                    }
                }
            }
        }
        
        if UIApplication.shared.applicationState == .active {
            attemptOpen()
        } else {
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.25) {
                attemptOpen()
            }
        }
    }
}

/// 5-Second Mindful Redirection Notice & Clean Interception / Motivation Card Screens
/// Mirroring Android v1.0.4 `RedirectNoticeScreen.kt` & `InterceptScreen.kt` 1:1.
/// Note (Update 6): Zero compliance reminder text/box above the single clean bordered `Bypass via ...` button.
public struct InterceptFlowContainerView: View {
    @EnvironmentObject var appState: AppState
    
    public let schedule: MakeTheMostSchedule
    public let matchedTargetName: String
    public let skipCountdownNotice: Bool
    
    @State private var showFinalInterceptCard: Bool
    @State private var cancelledForChallenge: Bool = false
    
    public init(
        schedule: MakeTheMostSchedule,
        matchedTargetName: String = "Distracting App",
        skipCountdownNotice: Bool = false
    ) {
        self.schedule = schedule
        self.matchedTargetName = matchedTargetName
        self.skipCountdownNotice = skipCountdownNotice
        _showFinalInterceptCard = State(initialValue: skipCountdownNotice)
    }
    
    public var body: some View {
        Group {
            if !showFinalInterceptCard {
                RedirectNoticeView(
                    schedule: schedule,
                    matchedTargetName: matchedTargetName,
                    onCountdownFinished: {
                        if !ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: appState.schedules) {
                            ScreenTimeManager.shared.clearExpiredOrInactiveRewardWindow()
                            ScreenTimeManager.shared.liftShields()
                            appState.currentScreen = .dashboard
                            appState.showToast("Schedule has ended — apps are already unlocked.")
                            return
                        }
                        guard !cancelledForChallenge else { return }
                        
                        // For Direct App Swap, launch the installed replacement app directly at 0s with ZERO extra button tap!
                        if schedule.defaultAction == .directAppSwap {
                            let picked = schedule.pickRandomReplacementApp()
                            if let url = URL(string: picked.scheme), UIApplication.shared.canOpenURL(url) {
                                ReplacementAppLauncher.openReliably(url) {
                                    DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                                        appState.currentScreen = .dashboard
                                    }
                                }
                                return
                            }
                        }
                        
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showFinalInterceptCard = true
                        }
                    },
                    onStartChallengeBypass: startChallengeSingleTap
                )
            } else {
                InterceptCardScreenView(
                    schedule: schedule,
                    matchedTargetName: matchedTargetName,
                    onCloseToDashboard: {
                        appState.currentScreen = .dashboard
                    },
                    onStartChallengeBypass: startChallengeSingleTap
                )
            }
        }
        .onAppear {
            AppGroupStorage.shared.recordVerifiedInterceptionDay()
        }
    }
    
    private func startChallengeSingleTap() {
        cancelledForChallenge = true
        // If the user left the Redirection screen open past the schedule end time, don't start a challenge or 15-min unlock!
        guard ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: appState.schedules) else {
            ScreenTimeManager.shared.clearExpiredOrInactiveRewardWindow()
            ScreenTimeManager.shared.liftShields()
            appState.currentScreen = .dashboard
            appState.showToast("Schedule has ended — apps are already unlocked.")
            return
        }
        // Single-tap straight into ChallengeScreen without resetting back to Redirection!
        appState.currentScreen = .challenge(
            targetId: "ALL_APPS",
            targetName: matchedTargetName,
            category: schedule.challengeCategory,
            difficulty: schedule.challengeDifficulty
        )
    }
}

// MARK: - 5-Second Mindful Redirection Notice (Mirrors RedirectNoticeScreen.kt)

private struct RedirectNoticeView: View {
    @Environment(\.mtmPalette) private var palette
    let schedule: MakeTheMostSchedule
    let matchedTargetName: String
    let onCountdownFinished: () -> Void
    let onStartChallengeBypass: () -> Void
    
    @State private var progress: CGFloat = 0.0
    @State private var secondsRemaining: Int = 5
    @State private var isActive: Bool = true
    
    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    @State private var startDate: Date = Date()
    
    var body: some View {
        VStack {
            // Top Brand Header
            HStack {
                Text("MakeTheMost")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1.0)
                    .foregroundColor(palette.textSecondary)
                
                Spacer()
                
                Text("Habit Redirection")
                    .font(.system(size: 11, weight: .bold))
                    .foregroundColor(palette.primary)
                    .padding(.horizontal, 9)
                    .padding(.vertical, 4)
                    .background(palette.primary.opacity(0.16))
                    .cornerRadius(8)
            }
            
            Spacer()
            
            // Center Content
            VStack(spacing: 24) {
                ZStack {
                    Circle()
                        .fill(palette.primary.opacity(0.16))
                        .frame(width: 80, height: 80)
                        .overlay(
                            Circle().stroke(palette.primary.opacity(0.6), lineWidth: 2)
                        )
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 36, weight: .bold))
                        .foregroundColor(palette.primary)
                }
                
                Text("MakeTheMost is redirecting you to help you stay more productive and purposeful.")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                
                // Action Context Card
                VStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Text(matchedTargetName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(palette.textSecondary)
                        
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.primary)
                        
                        Text(schedule.defaultAction == .directAppSwap ? schedule.swapAppLabel : "Motivation Card")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.primary)
                    }
                    
                    GeometryReader { geo in
                        ZStack(alignment: .leading) {
                            Capsule()
                                .fill(palette.surface)
                                .frame(height: 5)
                            Capsule()
                                .fill(palette.primary)
                                .frame(width: geo.size.width * min(1.0, progress), height: 5)
                        }
                    }
                    .frame(height: 5)
                    
                    Text(
                        schedule.defaultAction == .directAppSwap
                        ? "Opening \(schedule.swapAppLabel) in \(secondsRemaining)s..."
                        : "Opening motivation card in \(secondsRemaining)s..."
                    )
                    .font(.system(size: 12, weight: .medium))
                    .foregroundColor(palette.textSecondary)
                }
                .padding(16)
                .frostedCardStyle()
            }
            
            Spacer()
            
            // Single clean bordered Bypass action button (no compliance reminder wrapper above it)
            Button(action: {
                isActive = false
                onStartChallengeBypass()
            }) {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 14))
                    Text("Bypass via \(schedule.challengeCategory.displayName) (\(schedule.challengeDifficulty.displayName))")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(palette.warning)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(palette.card)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(palette.border, lineWidth: 1)
                )
            }
        }
        .padding(28)
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            startDate = Date()
        }
        .onReceive(timer) { now in
            guard isActive else { return }
            let elapsed = now.timeIntervalSince(startDate)
            progress = CGFloat(min(1.0, elapsed / 5.0))
            secondsRemaining = max(0, Int(ceil(5.0 - elapsed)))
            if elapsed >= 5.0 {
                isActive = false
                onCountdownFinished()
            }
        }
    }
}

// MARK: - Intercept Card & Missing Replacement App Fallback (Mirrors InterceptScreen.kt)

private struct InterceptCardScreenView: View {
    @Environment(\.mtmPalette) private var palette
    let schedule: MakeTheMostSchedule
    let matchedTargetName: String
    let onCloseToDashboard: () -> Void
    let onStartChallengeBypass: () -> Void
    
    @State private var chosenReplacement: (scheme: String, label: String) = ("youversion://", "YouVersion Bible")
    @State private var isReplacementAppMissing: Bool = false
    @State private var activePromptCard: String = "Pray"
    
    var body: some View {
        VStack {
            // Top Interception Pill
            VStack(spacing: 6) {
                Text("MAKETHEMOST MODE • INTERCEPTED \(matchedTargetName.uppercased())")
                    .font(.system(size: 11, weight: .heavy))
                    .foregroundColor(palette.primary)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 6)
                    .background(palette.primary.opacity(0.18))
                    .clipShape(Capsule())
                
                Text(schedule.name)
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
            }
            
            Spacer()
            
            if schedule.defaultAction == .directAppSwap && isReplacementAppMissing {
                // Missing Replacement App Fallback Card
                VStack(spacing: 14) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 40))
                        .foregroundColor(palette.primary)
                    
                    Text("Make The Most of this time")
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                        .multilineTextAlignment(.center)
                    
                    Text("You reached for \(matchedTargetName). Pause and invest these minutes intentionally instead.")
                        .font(.system(size: 14))
                        .foregroundColor(palette.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    // Red Crimson Warning Box
                    Text("The selected replacement app (\(chosenReplacement.label)) doesn't exist on this device.")
                        .font(.system(size: 13, weight: .semibold))
                        .foregroundColor(palette.error)
                        .multilineTextAlignment(.center)
                        .lineSpacing(2)
                        .padding(.horizontal, 14)
                        .padding(.vertical, 10)
                        .frame(maxWidth: .infinity)
                        .background(palette.error.opacity(0.12))
                        .cornerRadius(12)
                        .overlay(
                            RoundedRectangle(cornerRadius: 12)
                                .stroke(palette.error.opacity(0.4), lineWidth: 1)
                        )
                    
                    Button(action: onCloseToDashboard) {
                        Text("I'll Make The Most of Now")
                            .primaryButtonStyle()
                    }
                    .padding(.top, 6)
                }
                .padding(26)
                .background(palette.card)
                .cornerRadius(26)
                .overlay(
                    RoundedRectangle(cornerRadius: 26)
                        .stroke(palette.primary.opacity(0.6), lineWidth: 1.5)
                )
            } else if schedule.defaultAction == .directAppSwap {
                // Direct App Swap Installed Card
                VStack(spacing: 14) {
                    Image(systemName: "arrow.up.forward.app.fill")
                        .font(.system(size: 44))
                        .foregroundColor(palette.primary)
                    
                    Text("Direct App Swap Triggered")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.primary)
                    
                    Text(chosenReplacement.label)
                        .font(.system(size: 26, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                        .multilineTextAlignment(.center)
                    
                    Text("Instead of opening \(matchedTargetName), MakeTheMost redirects your attention to \(chosenReplacement.label).")
                        .font(.system(size: 14))
                        .foregroundColor(palette.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    Button(action: launchReplacementApp) {
                        Text("Open \(chosenReplacement.label) Now")
                            .primaryButtonStyle()
                    }
                    .padding(.top, 8)
                }
                .padding(26)
                .background(palette.card)
                .cornerRadius(26)
                .overlay(
                    RoundedRectangle(cornerRadius: 26)
                        .stroke(palette.primary.opacity(0.6), lineWidth: 1.5)
                )
            } else {
                // Motivation Card View
                VStack(spacing: 14) {
                    Image(systemName: "sparkles")
                        .font(.system(size: 40))
                        .foregroundColor(palette.warning)
                    
                    Text("MOTIVATION CARD")
                        .font(.system(size: 12, weight: .heavy))
                        .foregroundColor(palette.warning)
                    
                    Text("\"\(activePromptCard)\"")
                        .font(.system(size: 28, weight: .heavy))
                        .foregroundColor(palette.textPrimary)
                        .multilineTextAlignment(.center)
                    
                    Text("You reached for \(matchedTargetName). Pause and do this restorative habit instead.")
                        .font(.system(size: 14))
                        .foregroundColor(palette.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    Button(action: onCloseToDashboard) {
                        Text("I'll Do This Now")
                            .primaryButtonStyle()
                    }
                    .padding(.top, 8)
                }
                .padding(26)
                .background(palette.card)
                .cornerRadius(26)
                .overlay(
                    RoundedRectangle(cornerRadius: 26)
                        .stroke(palette.warning.opacity(0.6), lineWidth: 1.5)
                )
            }
            
            Spacer()
            
            // Single clean bordered Bypass action button (no compliance reminder wrapper above it)
            Button(action: onStartChallengeBypass) {
                HStack(spacing: 6) {
                    Image(systemName: "bolt.fill")
                        .font(.system(size: 14))
                    Text("Bypass via \(schedule.challengeCategory.displayName) (\(schedule.challengeDifficulty.displayName))")
                        .font(.system(size: 13, weight: .bold))
                }
                .foregroundColor(palette.warning)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 14)
                .background(palette.card)
                .cornerRadius(14)
                .overlay(
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(palette.border, lineWidth: 1)
                )
            }
        }
        .padding(24)
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            let cards = schedule.defaultMotivationCards.isEmpty ? ["Pray", "Study the Bible"] : schedule.defaultMotivationCards
            activePromptCard = cards.randomElement() ?? "Pray"
            
            let picked = schedule.pickRandomReplacementApp()
            chosenReplacement = picked
            
            if schedule.defaultAction == .directAppSwap {
                if let url = URL(string: picked.scheme), UIApplication.shared.canOpenURL(url) {
                    isReplacementAppMissing = false
                    ReplacementAppLauncher.openReliably(url) {
                        DispatchQueue.main.asyncAfter(deadline: .now() + 0.4) {
                            onCloseToDashboard()
                        }
                    }
                } else {
                    isReplacementAppMissing = true
                }
            }
        }
    }
    
    private func launchReplacementApp() {
        if let url = URL(string: chosenReplacement.scheme), UIApplication.shared.canOpenURL(url) {
            UIApplication.shared.open(url)
        } else {
            isReplacementAppMissing = true
        }
    }
}

public struct AppSwapSettingsView: View {
    public init() {}
    public var body: some View {
        ShortcutsSetupGuideView()
    }
}
