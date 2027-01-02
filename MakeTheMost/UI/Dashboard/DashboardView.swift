import SwiftUI
import UserNotifications

/// Clean, Uncluttered 4-Tab Dashboard Host (`Home · Growth · Rewards · Help` — Upgrade 7)
public struct DashboardView: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.scenePhase) private var scenePhase
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    @State private var showFocusHubSheet: Bool = false
    @State private var showTroubleshootingSheet: Bool = false
    @State private var viewingScheduleDetails: MakeTheMostSchedule? = nil
    @State private var pendingDeleteActiveSchedule: MakeTheMostSchedule? = nil
    @State private var currentTime: Date = Date()
    @State private var isBannerDismissed: Bool = AppGroupStorage.shared.isTroubleshootingBannerDismissed
    @State private var verifiedDayCount: Int = AppGroupStorage.shared.verifiedInterceptionDayCount
    
    private let clockTicker = Timer.publish(every: 1, on: .main, in: .common).autoconnect()
    
    public init() {}
    
    private var shouldShowTroubleshootingBanner: Bool {
        appState.selectedBottomTab == .home &&
        TroubleshootingHelper.shouldShowDashboardBanner(
            hasAtLeastOneSchedule: !appState.schedules.isEmpty,
            isScreenTimeAuthorized: screenTimeManager.isAuthorized,
            isBannerDismissedByUser: isBannerDismissed,
            verifiedInterceptionDayCount: verifiedDayCount
        )
    }
    
    private func refreshBannerState() {
        currentTime = Date()
        appState.promoteDuePendingScheduleChangesIfNeeded(now: currentTime)
        isBannerDismissed = AppGroupStorage.shared.isTroubleshootingBannerDismissed
        verifiedDayCount = AppGroupStorage.shared.verifiedInterceptionDayCount
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            // 1. Top Header Row Across All 4 Tabs (Single Clean Circular Profile Avatar on Right!)
            VStack(alignment: .leading, spacing: 12) {
                HStack(alignment: .center) {
                    VStack(alignment: .leading, spacing: 2) {
                        if appState.selectedBottomTab == .home {
                            Text("MakeTheMost")
                                .font(.system(size: 24, weight: .black))
                                .tracking(-0.5)
                                .foregroundColor(palette.textPrimary)
                            
                            if let name = appState.userAccount?.fullName,
                               !name.trimmingCharacters(in: .whitespaces).isEmpty {
                                Text("Hi, \(name)")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(palette.textSecondary)
                            }
                        } else {
                            Text(appState.selectedBottomTab.label)
                                .font(.system(size: 24, weight: .black))
                                .tracking(-0.5)
                                .foregroundColor(palette.textPrimary)
                            
                            Text(appState.selectedBottomTab.headerSubtitle)
                                .font(.system(size: 13, weight: .medium))
                                .foregroundColor(palette.textSecondary)
                                .lineLimit(1)
                        }
                    }
                    
                    Spacer()
                    
                    // Single 40pt Circular Profile Avatar Button (Standard Emerald/Slate Theme Unchanged on Badge Unlock)
                    Button(action: { appState.currentScreen = .profile }) {
                        ZStack {
                            Circle()
                                .fill(palette.card)
                                .frame(width: 40, height: 40)
                                .overlay(
                                    Circle().stroke(palette.border, lineWidth: 1)
                                )
                            
                            if let firstChar = appState.userAccount?.fullName.trimmingCharacters(in: .whitespaces).first {
                                Text(String(firstChar).uppercased())
                                    .font(.system(size: 16, weight: .heavy))
                                    .foregroundColor(palette.primary)
                            } else {
                                Image(systemName: "person.fill")
                                    .font(.system(size: 18))
                                    .foregroundColor(palette.textPrimary)
                            }
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Open Profile")
                }
                
                if appState.selectedBottomTab == .home {
                    if !screenTimeManager.isAuthorized {
                        Button(action: {
                            appState.currentScreen = .onboarding(isFromDashboard: true)
                        }) {
                            Text("⚠️ App Swapping Disabled: Screen Time permission is off. Tap here to enable.")
                                .font(.system(size: 12, weight: .bold))
                                .foregroundColor(palette.alertErrorText)
                                .multilineTextAlignment(.leading)
                                .lineSpacing(2)
                                .padding(.horizontal, 14)
                                .padding(.vertical, 10)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .background(palette.alertErrorBg)
                                .cornerRadius(12)
                                .overlay(
                                    RoundedRectangle(cornerRadius: 12)
                                        .stroke(palette.alertErrorBorder, lineWidth: 1)
                                )
                        }
                        .buttonStyle(.plain)
                    }
                    
                    if appState.isEndOfMonthEvaluationReady {
                        EndOfMonthComplianceBanner(report: appState.complianceReport)
                    }
                    
                    RewardWindowBannerView()
                }
            }
            .padding(.horizontal, 24)
            .padding(.top, 14)
            .padding(.bottom, 8)
            
            // 2. Active Tab Content
            ScrollView {
                VStack(alignment: .leading, spacing: 12) {
                    switch appState.selectedBottomTab {
                    case .home:
                        homeTabSchedulesSection
                        
                    case .growth:
                        GrowthTabView(onOpenFocusHub: { showFocusHubSheet = true })
                        
                    case .rewards:
                        RewardsTabView()
                        
                    case .help:
                        HelpTabView(
                            onOpenPermissionsSetup: {
                                appState.currentScreen = .onboarding(isFromDashboard: true)
                            },
                            onOpenTroubleshootingGuide: {
                                showTroubleshootingSheet = true
                            }
                        )
                    }
                }
                .padding(.horizontal, 24)
                .padding(.vertical, 14)
            }
            
            // 3. Bottom Dismissible Troubleshooting Banner (Home tab only)
            if shouldShowTroubleshootingBanner {
                HStack(spacing: 8) {
                    Button(action: { showTroubleshootingSheet = true }) {
                        Text("💡 \(TroubleshootingHelper.dashboardBannerText)")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.alertWarningText)
                            .multilineTextAlignment(.leading)
                            .lineSpacing(2)
                            .frame(maxWidth: .infinity, alignment: .leading)
                    }
                    .buttonStyle(.plain)
                    
                    Button(action: {
                        AppGroupStorage.shared.dismissTroubleshootingBannerPermanently()
                        isBannerDismissed = true
                    }) {
                        Image(systemName: "xmark")
                            .font(.system(size: 12, weight: .bold))
                            .foregroundColor(palette.alertWarningText)
                            .frame(width: 28, height: 28)
                    }
                    .buttonStyle(.plain)
                    .accessibilityLabel("Dismiss troubleshooting banner")
                }
                .padding(.leading, 14)
                .padding(.trailing, 6)
                .padding(.vertical, 8)
                .background(palette.alertWarningBg)
                .cornerRadius(12)
                .overlay(
                    RoundedRectangle(cornerRadius: 12)
                        .stroke(palette.alertWarningBorder, lineWidth: 1)
                )
                .padding(.horizontal, 24)
                .padding(.bottom, 10)
            }
        }
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            screenTimeManager.checkAuthorizationStatus()
            screenTimeManager.evaluateAndApplyShields()
            refreshBannerState()
            UNUserNotificationCenter.current().getNotificationSettings { settings in
                if settings.authorizationStatus == .notDetermined {
                    UNUserNotificationCenter.current().requestAuthorization(options: [.alert, .sound, .badge]) { _, _ in }
                }
            }
        }
        .onChange(of: scenePhase) { newPhase in
            if newPhase == .active {
                screenTimeManager.checkAuthorizationStatus()
                refreshBannerState()
            }
        }
        .onReceive(clockTicker) { now in
            let nowMs = Int64(now.timeIntervalSince1970 * 1000)
            let hasActivePause = appState.schedulePauseStates.values.contains { $0.isCurrentlyPaused(nowMs: nowMs) }
            if hasActivePause || Calendar.current.component(.second, from: now) == 0 {
                currentTime = now
                appState.promoteDuePendingScheduleChangesIfNeeded(now: now)
            }
        }
        .sheet(isPresented: $showTroubleshootingSheet, onDismiss: refreshBannerState) {
            TroubleshootingModalView()
        }
        .fullScreenCover(isPresented: $showFocusHubSheet) {
            ProductivityHubExperienceScreen(
                schedule: appState.schedules.first,
                isInterceptionContext: false,
                onClose: { showFocusHubSheet = false }
            )
            .environmentObject(appState)
        }
        .sheet(item: $viewingScheduleDetails) { selected in
            let liveSchedule = appState.schedules.first(where: { $0.id == selected.id }) ?? selected
            ScheduleDetailsModal(
                schedule: liveSchedule,
                pauseState: appState.schedulePauseStates[liveSchedule.id],
                onEditSchedule: {
                    appState.currentScreen = .ruleBuilder(scheduleToEdit: liveSchedule)
                },
                onUndoPendingChange: {
                    appState.undoPendingScheduleChange(liveSchedule.id)
                },
                onQuickPause: { mins in
                    _ = appState.quickPauseSchedule(scheduleId: liveSchedule.id, durationMinutes: mins)
                },
                onResumePauseEarly: {
                    appState.resumeSchedulePauseEarly(scheduleId: liveSchedule.id)
                }
            )
        }
        .alert(
            "Delete After Active Window?",
            isPresented: Binding(
                get: { pendingDeleteActiveSchedule != nil },
                set: { if !$0 { pendingDeleteActiveSchedule = nil } }
            )
        ) {
            if let target = pendingDeleteActiveSchedule {
                let endLabel = Theme.formatMinutes(target.endTimeMinutes)
                Button("Delete at \(endLabel)", role: .destructive) {
                    _ = appState.deleteScheduleIfUnlocked(target.id)
                    pendingDeleteActiveSchedule = nil
                }
            }
            Button("Cancel", role: .cancel) {
                pendingDeleteActiveSchedule = nil
            }
        } message: {
            if let target = pendingDeleteActiveSchedule {
                Text("This schedule is currently active. It will finish running until \(Theme.formatMinutes(target.endTimeMinutes)), then delete automatically.")
            }
        }
    }
    
    private var homeTabSchedulesSection: some View {
        let nowMs = Int64(currentTime.timeIntervalSince1970 * 1000)
        return VStack(alignment: .leading, spacing: 12) {
            HStack {
                Text("Your Schedules (\(appState.schedules.count))")
                    .font(.system(size: 17, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                
                Spacer()
                
                Button(action: {
                    appState.currentScreen = .ruleBuilder(scheduleToEdit: nil)
                }) {
                    Text("+ New Schedule")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.primary)
                }
            }
            .padding(.bottom, 2)
            
            if appState.schedules.isEmpty {
                VStack(spacing: 8) {
                    Text("No schedules created yet")
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("Create a schedule to replace distracting apps & websites with purposeful habits.")
                        .font(.system(size: 12))
                        .foregroundColor(palette.textSecondary)
                        .multilineTextAlignment(.center)
                    
                    Button(action: {
                        appState.currentScreen = .ruleBuilder(scheduleToEdit: nil)
                    }) {
                        Text("+ Create Schedule")
                            .font(.system(size: 14, weight: .bold))
                            .foregroundColor(palette.buttonOnPrimary)
                            .padding(.horizontal, 18)
                            .padding(.vertical, 11)
                            .background(palette.primary)
                            .cornerRadius(12)
                    }
                    .padding(.top, 6)
                }
                .padding(24)
                .frame(maxWidth: .infinity)
                .frostedCardStyle()
            } else {
                ForEach(appState.schedules) { schedule in
                    let isActiveNow = ScheduleEvaluator.isScheduleCurrentlyActive(
                        schedule: schedule,
                        now: currentTime
                    )
                    CompactScheduleRow(
                        schedule: schedule,
                        isActiveNow: isActiveNow,
                        pauseState: appState.schedulePauseStates[schedule.id],
                        nowMs: nowMs,
                        onClick: {
                            viewingScheduleDetails = schedule
                        },
                        onEdit: {
                            appState.currentScreen = .ruleBuilder(scheduleToEdit: schedule)
                        },
                        onDelete: {
                            if isActiveNow {
                                pendingDeleteActiveSchedule = schedule
                            } else {
                                _ = appState.deleteScheduleIfUnlocked(schedule.id)
                            }
                        },
                        onUndoPendingChange: {
                            appState.undoPendingScheduleChange(schedule.id)
                        }
                    )
                }
            }
        }
    }
}

private struct EndOfMonthComplianceBanner: View {
    @Environment(\.mtmPalette) private var palette
    let report: MonthlyComplianceReport
    
    var body: some View {
        let achieved = report.qualifiesForMonthlyGoal
        let scheduledHours = report.combinedScheduledMinutes / 60
        let pct = Int(report.combinedAdherencePercentage)
        
        VStack(alignment: .leading, spacing: 3) {
            Text("END-OF-MONTH COMPLIANCE SCORE")
                .font(.system(size: 11, weight: .heavy))
                .foregroundColor(achieved ? palette.alertSuccessText : palette.alertWarningText)
            
            Text(
                achieved
                ? "Goal Achieved! \(scheduledHours)h scheduled with \(pct)% locked. Monthly Focus Discipline Goal achieved!"
                : !report.hasMetMinimumScheduledHours
                    ? "\(scheduledHours)h of 30h scheduled (\(pct)% locked). Minimum 30h required for Monthly Goal."
                    : "\(scheduledHours)h scheduled with \(pct)% locked (≥75% lock required for Monthly Goal)."
            )
            .font(.system(size: 13))
            .foregroundColor(palette.textPrimary)
            .lineSpacing(2)
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(achieved ? palette.alertSuccessBg : palette.alertWarningBg)
        .cornerRadius(16)
        .overlay(
            RoundedRectangle(cornerRadius: 16)
                .stroke(achieved ? palette.alertSuccessBorder : palette.alertWarningBorder, lineWidth: 1)
        )
    }
}
