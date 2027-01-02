import SwiftUI
import UIKit

/// Sendwave-inspired persistent 4-tab Bottom Navigation Bar: `Home · Growth · Rewards · Help` (Upgrade 7).
public struct MakeTheMostBottomNavBar: View {
    @Environment(\.mtmPalette) private var palette
    public let selectedTab: DashboardBottomTab?
    public let onSelectTab: (DashboardBottomTab) -> Void
    
    @State private var showRewardTooltipBanner: Bool = false
    
    public init(
        selectedTab: DashboardBottomTab?,
        onSelectTab: @escaping (DashboardBottomTab) -> Void
    ) {
        self.selectedTab = selectedTab
        self.onSelectTab = onSelectTab
    }
    
    public var body: some View {
        VStack(spacing: 0) {
            if showRewardTooltipBanner {
                Text(ReferralHelper.rewardHoverTooltipText)
                    .font(.system(size: 11.5, weight: .semibold))
                    .foregroundColor(palette.textPrimary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 14)
                    .padding(.vertical, 8)
                    .frame(maxWidth: .infinity)
                    .background(palette.surface)
                    .overlay(
                        Rectangle()
                            .frame(height: 1)
                            .foregroundColor(palette.border),
                        alignment: .top
                    )
                    .transition(.opacity)
            }
            
            Rectangle()
                .fill(palette.border)
                .frame(height: 1)
            
            HStack(spacing: 0) {
                ForEach(DashboardBottomTab.allCases) { tab in
                    let isSelected = (selectedTab == tab)
                    Button(action: {
                        onSelectTab(tab)
                    }) {
                        VStack(spacing: 3) {
                            ZStack {
                                Capsule()
                                    .fill(isSelected ? palette.primary.opacity(0.14) : Color.clear)
                                    .frame(width: 50, height: 28)
                                
                                Image(systemName: tab.sfSymbol)
                                    .font(.system(size: 17, weight: isSelected ? .bold : .semibold))
                                    .foregroundColor(isSelected ? palette.primary : palette.textMuted)
                            }
                            
                            Text(tab.label)
                                .font(.system(size: 11.5, weight: isSelected ? .heavy : .semibold))
                                .foregroundColor(isSelected ? palette.primary : palette.textMuted)
                        }
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                        .contentShape(Rectangle())
                    }
                    .buttonStyle(.plain)
                    .simultaneousGesture(
                        LongPressGesture(minimumDuration: 0.45).onEnded { _ in
                            if tab == .rewards {
                                withAnimation(.easeInOut(duration: 0.18)) {
                                    showRewardTooltipBanner = true
                                }
                                DispatchQueue.main.asyncAfter(deadline: .now() + 3.2) {
                                    withAnimation(.easeInOut(duration: 0.18)) {
                                        showRewardTooltipBanner = false
                                    }
                                }
                            }
                        }
                    )
                    .help(tab == .rewards ? ReferralHelper.rewardHoverTooltipText : tab.label)
                }
            }
            .padding(.horizontal, 8)
            .padding(.bottom, 4)
        }
        .background((palette.isDark ? palette.surface : Color.white).ignoresSafeArea(edges: .bottom))
    }
}

/// Tab 2: `Growth` — Discipline Score, Global Memory Scripture Card (`Edit Verse` only), and Focus Hub Explorer.
public struct GrowthTabView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    public let onOpenFocusHub: () -> Void
    
    public init(onOpenFocusHub: @escaping () -> Void) {
        self.onOpenFocusHub = onOpenFocusHub
    }
    
    private var adherencePct: Int {
        Int(appState.complianceReport.combinedAdherencePercentage.rounded())
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            // 1. Discipline Score Card
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(palette.primary.opacity(0.14))
                        .frame(width: 46, height: 46)
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 22))
                        .foregroundColor(palette.primary)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("Discipline Score")
                        .font(.system(size: 17, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    Text("\(adherencePct)% monthly focus rate")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundColor(palette.textMuted)
                }
                
                Spacer()
                
                Text("\(adherencePct)%")
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(palette.alertSuccessText)
                    .padding(.horizontal, 12)
                    .padding(.vertical, 6)
                    .background(palette.alertSuccessBg)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(palette.alertSuccessBorder, lineWidth: 1)
                    )
            }
            .padding(18)
            .frostedCardStyle()
            
            // 2. Global Memory Scripture Card (Edit Verse only — no Memorized archive in V1)
            MemoryScriptureCard(
                settings: appState.memoryScriptureSettings,
                onSelectSource: { src in
                    appState.setMemoryScriptureSource(src)
                },
                onSaveActiveVerse: { ref, txt in
                    appState.saveActiveMemoryScripture(reference: ref, text: txt)
                }
            )
            
            // 3. Voluntary Focus Hub Explorer (keeping top header clean with single Profile avatar)
            Button(action: onOpenFocusHub) {
                HStack(spacing: 14) {
                    ZStack {
                        Circle()
                            .fill(palette.primary.opacity(0.14))
                            .frame(width: 42, height: 42)
                        Image(systemName: "sparkles")
                            .font(.system(size: 18, weight: .bold))
                            .foregroundColor(palette.primary)
                    }
                    
                    VStack(alignment: .leading, spacing: 2) {
                        Text("Focus Hub Library")
                            .font(.system(size: 15.5, weight: .bold))
                            .foregroundColor(palette.textPrimary)
                        Text("Explore Verse of the Day, Language Spark, Book Insights & Quick Notes")
                            .font(.system(size: 12.5))
                            .foregroundColor(palette.textSecondary)
                            .multilineTextAlignment(.leading)
                    }
                    
                    Spacer()
                    
                    Image(systemName: "chevron.right")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.textMuted)
                }
                .padding(16)
                .frostedCardStyle()
            }
            .buttonStyle(.plain)
        }
    }
}

/// Tab 4: `Help` — Live Permissions Health, iPhone Screen Time Guide, Feedback/Support, & Quick Tips.
public struct HelpTabView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    public let onOpenPermissionsSetup: () -> Void
    public let onOpenTroubleshootingGuide: () -> Void
    
    public init(
        onOpenPermissionsSetup: @escaping () -> Void,
        onOpenTroubleshootingGuide: @escaping () -> Void
    ) {
        self.onOpenPermissionsSetup = onOpenPermissionsSetup
        self.onOpenTroubleshootingGuide = onOpenTroubleshootingGuide
    }
    
    public var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            // 1. Live Permissions Health Card
            HelpActionCard(
                iconName: "shield.lefthalf.filled",
                title: "Permissions Status",
                subtitle: screenTimeManager.isAuthorized
                    ? "Screen Time protection is active on this iPhone"
                    : "Action needed — tap to authorize Screen Time protection",
                badgeText: screenTimeManager.isAuthorized ? "Active ✓" : "Fix Now",
                isWarning: !screenTimeManager.isAuthorized,
                onClick: onOpenPermissionsSetup
            )
            
            // 2. iPhone Screen Time & Background Reliability Guide
            HelpActionCard(
                iconName: "gearshape.fill",
                title: "iPhone Screen Time & Background Guide",
                subtitle: "Keep focus schedules and re-locks running reliably on iOS",
                badgeText: "View Steps",
                isWarning: false,
                onClick: onOpenTroubleshootingGuide
            )
            
            // 3. Feedback & Support
            HelpActionCard(
                iconName: "envelope.fill",
                title: "Send Feedback or Get Help",
                subtitle: "Share ideas, report an issue, or reach us directly at info@celebron.co",
                badgeText: "Open",
                isWarning: false,
                onClick: {
                    if let url = URL(string: "https://makethemost-backend.vercel.app/feedback") {
                        UIApplication.shared.open(url)
                    }
                }
            )
            
            // 4. Quick Tips Card
            VStack(alignment: .leading, spacing: 12) {
                Text("Quick Tips")
                    .font(.system(size: 16, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                
                QuickTipBulletRow(
                    title: "3–5 Min Hourly Quick Pause",
                    bodyText: "Need to answer an urgent message? Pause an active schedule for 3 or 5 minutes once every hour — it automatically re-locks when time is up."
                )
                
                QuickTipBulletRow(
                    title: "Editing Active Schedules",
                    bodyText: "Adding apps or tightening hours applies right away. Shortening or deleting an active schedule saves immediately and takes effect once your current focus window ends."
                )
                
                QuickTipBulletRow(
                    title: "Start With 2–4 Hour Sprints",
                    bodyText: "Focused morning, afternoon, or bedtime windows are much easier to stick with long-term than blocking 14 hours on Day 1."
                )
            }
            .padding(18)
            .frostedCardStyle()
        }
    }
}

private struct HelpActionCard: View {
    @Environment(\.mtmPalette) private var palette
    let iconName: String
    let title: String
    let subtitle: String
    let badgeText: String
    let isWarning: Bool
    let onClick: () -> Void
    
    var body: some View {
        Button(action: onClick) {
            HStack(spacing: 14) {
                ZStack {
                    Circle()
                        .fill(isWarning ? palette.alertErrorBg : palette.primary.opacity(0.14))
                        .frame(width: 42, height: 42)
                    Image(systemName: iconName)
                        .font(.system(size: 18, weight: .bold))
                        .foregroundColor(isWarning ? palette.alertErrorText : palette.primary)
                }
                
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .font(.system(size: 15, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                        .multilineTextAlignment(.leading)
                    Text(subtitle)
                        .font(.system(size: 12.5))
                        .foregroundColor(palette.textSecondary)
                        .multilineTextAlignment(.leading)
                        .lineSpacing(2)
                }
                
                Spacer()
                
                Text(badgeText)
                    .font(.system(size: 11.5, weight: .heavy))
                    .foregroundColor(
                        isWarning
                            ? palette.alertErrorText
                            : (badgeText.contains("Active") ? palette.alertSuccessText : palette.primary)
                    )
                    .padding(.horizontal, 10)
                    .padding(.vertical, 5)
                    .background(
                        isWarning
                            ? palette.alertErrorBg
                            : (badgeText.contains("Active") ? palette.alertSuccessBg : palette.chipBackground)
                    )
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(
                            isWarning
                                ? palette.alertErrorBorder
                                : (badgeText.contains("Active") ? palette.alertSuccessBorder : palette.chipBorder),
                            lineWidth: 1
                        )
                    )
            }
            .padding(16)
            .frostedCardStyle()
        }
        .buttonStyle(.plain)
    }
}

private struct QuickTipBulletRow: View {
    @Environment(\.mtmPalette) private var palette
    let title: String
    let bodyText: String
    
    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            Text("• \(title)")
                .font(.system(size: 13.5, weight: .bold))
                .foregroundColor(palette.primary)
            Text(bodyText)
                .font(.system(size: 12.5))
                .foregroundColor(palette.textSecondary)
                .lineSpacing(2)
                .padding(.leading, 10)
        }
    }
}
