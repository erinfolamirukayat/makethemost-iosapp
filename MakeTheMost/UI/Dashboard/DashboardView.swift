import SwiftUI

/// Clean, Uncluttered Dashboard matching Spec Section 4 & DashboardScreen.kt
public struct DashboardView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    @State private var showProfileScreen: Bool = false
    @State private var viewingScheduleDetails: MakeTheMostSchedule? = nil
    @State private var currentTime: Date = Date()
    
    private let minuteTicker = Timer.publish(every: 30, on: .main, in: .common).autoconnect()
    
    public init() {}
    
    public var body: some View {
        if showProfileScreen {
            ProfileView(onBack: { showProfileScreen = false })
        } else {
            VStack(spacing: 0) {
                // 1. Top Header Row
                VStack(alignment: .leading, spacing: 12) {
                    HStack(alignment: .center) {
                        VStack(alignment: .leading, spacing: 2) {
                            Text("MakeTheMost")
                                .font(.system(size: 24, weight: .black))
                                .tracking(-0.5)
                                .foregroundColor(palette.textPrimary)
                            
                            if let name = appState.userAccount?.fullName, !name.trimmingCharacters(in: .whitespaces).isEmpty {
                                Text("Hi, \(name)")
                                    .font(.system(size: 14, weight: .semibold))
                                    .foregroundColor(palette.textSecondary)
                            }
                        }
                        
                        Spacer()
                        
                        // Single 40pt Circular Profile Avatar Button (FrostedCard fill, 1pt border)
                        Button(action: { showProfileScreen = true }) {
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
                    }
                    
                    // 2. Conditional Red Permission Warning Banner (ONLY visible when Screen Time is OFF)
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
                    
                    // 3. End-of-Month Compliance Banner (ONLY shown after day 30 of the cycle)
                    if appState.isEndOfMonthEvaluationReady {
                        EndOfMonthComplianceBanner(report: appState.complianceReport)
                    }
                    
                    // Active 15-Min Bypass Countdown (only visible when an active bypass timer is ticking)
                    RewardWindowBannerView()
                }
                .padding(.horizontal, 24)
                .padding(.top, 14)
                .padding(.bottom, 8)
                
                // 4. Schedules List Section
                ScrollView {
                    VStack(alignment: .leading, spacing: 12) {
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
                            // Empty State Card
                            VStack(spacing: 8) {
                                Text("No schedules created yet")
                                    .font(.system(size: 15, weight: .bold))
                                    .foregroundColor(palette.textPrimary)
                                
                                Text("Create a schedule to swap distracting apps or show Motivation Cards.")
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
                                let isLocked = !ScheduleEvaluator.canEditScheduleSettings(
                                    schedule: schedule,
                                    now: currentTime
                                )
                                CompactScheduleRow(
                                    schedule: schedule,
                                    isLocked: isLocked,
                                    onClick: {
                                        viewingScheduleDetails = schedule
                                    },
                                    onEdit: {
                                        if isLocked {
                                            appState.showToast("Locked! Settings cannot be changed while this schedule is active.")
                                        } else {
                                            appState.currentScreen = .ruleBuilder(scheduleToEdit: schedule)
                                        }
                                    },
                                    onDelete: {
                                        _ = appState.deleteScheduleIfUnlocked(schedule.id)
                                    }
                                )
                            }
                        }
                    }
                    .padding(.horizontal, 24)
                    .padding(.vertical, 16)
                }
            }
            .background(palette.background.ignoresSafeArea())
            .onReceive(minuteTicker) { now in
                currentTime = now
            }
            .sheet(item: $viewingScheduleDetails) { schedule in
                ScheduleDetailsModal(schedule: schedule) {
                    appState.currentScreen = .ruleBuilder(scheduleToEdit: schedule)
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
