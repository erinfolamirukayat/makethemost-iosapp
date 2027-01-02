import SwiftUI
import UIKit

/// 5-Second Mindful Redirection Notice -> Seamless In-App MakeTheMost Focus Hub Transition!
/// Includes Hourly 3–5 Minute Quick Pause (Upgrade 6) + Option 1 Smart Swap into Driving Voice Safety Check
/// when hourly pause is on cooldown for eligible messaging/email apps (Upgrade 10).
public struct InterceptFlowContainerView: View {
    @EnvironmentObject var appState: AppState
    
    public let schedule: MakeTheMostSchedule
    public let matchedTargetName: String
    public let isUrlTarget: Bool
    public let skipCountdownNotice: Bool
    
    @State private var showHubExperience: Bool
    @State private var chosenExperience: HubExperienceType
    @State private var cancelledForChallenge: Bool = false
    
    public init(
        schedule: MakeTheMostSchedule,
        matchedTargetName: String = "Distracting App",
        isUrlTarget: Bool = false,
        skipCountdownNotice: Bool = false
    ) {
        self.schedule = schedule
        self.matchedTargetName = matchedTargetName
        self.isUrlTarget = isUrlTarget
        self.skipCountdownNotice = skipCountdownNotice
        _showHubExperience = State(initialValue: skipCountdownNotice)
        let resolvedExperience = AppGroupStorage.shared.consumePendingHubExperience() ?? schedule.pickRandomHubExperience()
        _chosenExperience = State(initialValue: resolvedExperience)
    }
    
    public var body: some View {
        Group {
            if !showHubExperience {
                RedirectNoticeView(
                    schedule: schedule,
                    chosenExperience: chosenExperience,
                    matchedTargetName: matchedTargetName,
                    isUrlTarget: isUrlTarget,
                    onCountdownFinished: {
                        if !ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: appState.schedules) {
                            ScreenTimeManager.shared.clearExpiredOrInactiveRewardWindow()
                            ScreenTimeManager.shared.liftShields()
                            appState.currentScreen = .dashboard
                            appState.showToast("Schedule has ended — apps are already unlocked.")
                            return
                        }
                        guard !cancelledForChallenge else { return }
                        withAnimation(.easeInOut(duration: 0.25)) {
                            showHubExperience = true
                        }
                    },
                    onOpenImmediately: {
                        withAnimation(.easeInOut(duration: 0.2)) {
                            showHubExperience = true
                        }
                    },
                    onQuickPauseSchedule: { durationMinutes in
                        cancelledForChallenge = true
                        if appState.quickPauseSchedule(scheduleId: schedule.id, durationMinutes: durationMinutes) {
                            appState.currentScreen = .dashboard
                        }
                    },
                    onStartChallengeBypass: { startChallenge(initialDrivingVoiceMode: false) },
                    onStartDrivingVoiceBypass: { startChallenge(initialDrivingVoiceMode: true) }
                )
            } else {
                ProductivityHubExperienceScreen(
                    schedule: schedule,
                    initialExperience: chosenExperience,
                    interceptedTargetName: matchedTargetName,
                    isInterceptionContext: true,
                    onClose: {
                        appState.currentScreen = .dashboard
                    },
                    onStartChallengeBypass: { startChallenge(initialDrivingVoiceMode: false) }
                )
            }
        }
        .onAppear {
            AppGroupStorage.shared.recordVerifiedInterceptionDay()
        }
    }
    
    private func startChallenge(initialDrivingVoiceMode: Bool) {
        cancelledForChallenge = true
        guard ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: appState.schedules) else {
            ScreenTimeManager.shared.clearExpiredOrInactiveRewardWindow()
            ScreenTimeManager.shared.liftShields()
            appState.currentScreen = .dashboard
            appState.showToast("Schedule has ended — apps are already unlocked.")
            return
        }
        let resolvedId = schedule.targetConfigs.first(where: {
            PresetCatalog.cleanAppLabel($0.displayName).caseInsensitiveCompare(matchedTargetName) == .orderedSame
        })?.identifier ?? matchedTargetName
        
        appState.currentScreen = .challenge(
            targetId: resolvedId,
            targetName: matchedTargetName,
            isUrlTarget: isUrlTarget,
            category: schedule.challengeCategory,
            difficulty: schedule.challengeDifficulty,
            initialDrivingVoiceMode: initialDrivingVoiceMode
        )
    }
}

// MARK: - 5-Second Mindful Redirection Notice

private struct RedirectNoticeView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    let schedule: MakeTheMostSchedule
    let chosenExperience: HubExperienceType
    let matchedTargetName: String
    let isUrlTarget: Bool
    let onCountdownFinished: () -> Void
    let onOpenImmediately: () -> Void
    let onQuickPauseSchedule: (Int) -> Void
    let onStartChallengeBypass: () -> Void
    let onStartDrivingVoiceBypass: () -> Void
    
    @State private var progress: CGFloat = 0.0
    @State private var secondsRemaining: Int = 5
    @State private var isActive: Bool = true
    
    private let timer = Timer.publish(every: 0.1, on: .main, in: .common).autoconnect()
    @State private var startDate: Date = Date()
    
    private var nowMs: Int64 {
        Int64(Date().timeIntervalSince1970 * 1000)
    }
    
    private var pauseState: SchedulePauseState? {
        appState.schedulePauseStates[schedule.id]
    }
    
    private var canUseHourlyPause: Bool {
        pauseState == nil || (pauseState?.canPauseNow(nowMs: nowMs) == true)
    }
    
    private var isDrivingEligible: Bool {
        let resolvedId = schedule.targetConfigs.first(where: {
            PresetCatalog.cleanAppLabel($0.displayName).caseInsensitiveCompare(matchedTargetName) == .orderedSame
        })?.identifier ?? matchedTargetName
        return ChallengeEngine.isDrivingVoiceEligibleTarget(
            targetIdentifier: resolvedId,
            targetDisplayName: matchedTargetName,
            isUrl: isUrlTarget
        )
    }
    
    var body: some View {
        VStack {
            // Top Brand Header
            HStack {
                Text("MakeTheMost")
                    .font(.system(size: 14, weight: .bold))
                    .tracking(1.0)
                    .foregroundColor(palette.textSecondary)
                
                Spacer()
                
                Text("Focus Hub")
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
                    Image(systemName: chosenExperience.sfSymbol)
                        .font(.system(size: 33, weight: .bold))
                        .foregroundColor(palette.primary)
                }
                
                Text("Take a breath — MakeTheMost is opening your Focus Hub instead.")
                    .font(.system(size: 20, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                    .multilineTextAlignment(.center)
                    .lineSpacing(4)
                
                VStack(spacing: 12) {
                    HStack(spacing: 8) {
                        Text(matchedTargetName)
                            .font(.system(size: 13, weight: .semibold))
                            .foregroundColor(palette.textSecondary)
                        
                        Image(systemName: "arrow.right")
                            .font(.system(size: 13, weight: .bold))
                            .foregroundColor(palette.primary)
                        
                        Text("\(chosenExperience.emoji) \(chosenExperience.shortTitle)")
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
                    
                    HStack {
                        Text("Opening \(chosenExperience.shortTitle) in \(secondsRemaining)s...")
                            .font(.system(size: 12, weight: .medium))
                            .foregroundColor(palette.textSecondary)
                        
                        Spacer()
                        
                        Button(action: {
                            isActive = false
                            onOpenImmediately()
                        }) {
                            Text("Open Now →")
                                .font(.system(size: 12, weight: .heavy))
                                .foregroundColor(palette.primary)
                        }
                        .buttonStyle(.plain)
                    }
                }
                .padding(16)
                .frostedCardStyle()
            }
            
            Spacer()
            
            // Bottom Action Stack: Hourly Quick Pause OR Smart-Swapped Driving Voice Check + Challenge Bypass
            VStack(spacing: 10) {
                if canUseHourlyPause {
                    VStack(spacing: 6) {
                        Text("Quick pause (once per hour)")
                            .font(.system(size: 11.5, weight: .semibold))
                            .foregroundColor(palette.textSecondary)
                        
                        HStack(spacing: 10) {
                            Button(action: {
                                isActive = false
                                onQuickPauseSchedule(3)
                            }) {
                                Text("Pause 3 min")
                                    .font(.system(size: 12.5, weight: .heavy))
                                    .foregroundColor(palette.primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(palette.alertSuccessBg)
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule().stroke(palette.primary, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                            
                            Button(action: {
                                isActive = false
                                onQuickPauseSchedule(5)
                            }) {
                                Text("Pause 5 min")
                                    .font(.system(size: 12.5, weight: .heavy))
                                    .foregroundColor(palette.primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 10)
                                    .background(palette.alertSuccessBg)
                                    .clipShape(Capsule())
                                    .overlay(
                                        Capsule().stroke(palette.primary, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                } else if isDrivingEligible {
                    // Option 1 Smart Swap: Hourly pause is on cooldown -> surface Driving Voice Safety Check here!
                    let currentNow = nowMs
                    DrivingSpeakPromptTag(
                        remainingThisHour: ChallengeEngine.remainingDrivingVoiceChecksThisHour(
                            appState.drivingVoiceTimestamps,
                            nowMs: currentNow
                        ),
                        cooldownMinutes: ChallengeEngine.minutesUntilNextDrivingVoiceCheck(
                            appState.drivingVoiceTimestamps,
                            nowMs: currentNow
                        ),
                        onClick: {
                            isActive = false
                            onStartDrivingVoiceBypass()
                        }
                    )
                } else if let ps = pauseState {
                    Text("3–5 min pause available in \(ps.remainingCooldownMinutes(nowMs: nowMs))m")
                        .font(.system(size: 11.5, weight: .semibold))
                        .foregroundColor(palette.textMuted)
                }
                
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

public struct AppSwapSettingsView: View {
    public init() {}
    public var body: some View {
        ShortcutsSetupGuideView()
    }
}
