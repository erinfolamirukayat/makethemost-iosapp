import SwiftUI
import UIKit
import UserNotifications
import AppIntents

final class NotificationRouterDelegate: NSObject, UIApplicationDelegate, UNUserNotificationCenterDelegate {
    var onSelectDestination: ((String) -> Void)?
    
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        UNUserNotificationCenter.current().delegate = self
        MakeTheMostShortcutsProvider.updateAppShortcutParameters()
        return true
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        willPresent notification: UNNotification,
        withCompletionHandler completionHandler: @escaping (UNNotificationPresentationOptions) -> Void
    ) {
        completionHandler([.banner, .sound])
    }
    
    func userNotificationCenter(
        _ center: UNUserNotificationCenter,
        didReceive response: UNNotificationResponse,
        withCompletionHandler completionHandler: @escaping () -> Void
    ) {
        if let dest = response.notification.request.content.userInfo["dest"] as? String {
            AppGroupStorage.shared.pendingExtensionDestination = nil
            DispatchQueue.main.async { [weak self] in
                self?.onSelectDestination?(dest)
            }
        }
        completionHandler()
    }
}

@main
struct MakeTheMostApp: App {
    @UIApplicationDelegateAdaptor(NotificationRouterDelegate.self) private var appDelegate
    @StateObject private var appState = AppState()
    @StateObject private var screenTimeManager = ScreenTimeManager.shared
    @Environment(\.scenePhase) private var scenePhase
    
    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environmentObject(appState)
                .environmentObject(screenTimeManager)
                .onAppear {
                    MakeTheMostShortcutsProvider.updateAppShortcutParameters()
                    appDelegate.onSelectDestination = { dest in
                        appState.routeInterceptionDestination(dest)
                    }
                    appState.promoteDuePendingScheduleChangesIfNeeded()
                    appState.consumePendingExtensionDestinationIfNeeded()
                }
                .onOpenURL { url in
                    appState.handleOpenURL(url)
                }
                .onReceive(NotificationCenter.default.publisher(for: .mtmShortcutRedirectTriggered)) { _ in
                    appState.consumePendingExtensionDestinationIfNeeded()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    appState.promoteDuePendingScheduleChangesIfNeeded()
                    screenTimeManager.checkAuthorizationStatus()
                    screenTimeManager.evaluateAndApplyShields()
                    appState.consumePendingExtensionDestinationIfNeeded()
                }
                .onChange(of: scenePhase) { newPhase in
                    if newPhase == .active {
                        appState.promoteDuePendingScheduleChangesIfNeeded()
                        screenTimeManager.checkAuthorizationStatus()
                        screenTimeManager.evaluateAndApplyShields()
                        appState.consumePendingExtensionDestinationIfNeeded()
                    }
                }
        }
    }
}

struct RootContainerView: View {
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    @Environment(\.colorScheme) private var systemColorScheme
    
    @State private var pendingTabSwitchDuringRuleSetup: DashboardBottomTab? = nil
    
    private var isDarkTheme: Bool {
        switch appState.themeMode {
        case "LIGHT": return false
        case "DARK": return true
        default: return systemColorScheme == .dark
        }
    }
    
    private var activePalette: MakeTheMostPalette {
        isDarkTheme ? .dark : .light
    }
    
    private var highlightedBottomTab: DashboardBottomTab? {
        switch appState.currentScreen {
        case .dashboard:
            return appState.selectedBottomTab
        case .onboarding(let isFromDashboard):
            return isFromDashboard ? .help : nil
        case .profile, .ruleBuilder, .interceptFlow, .challenge:
            return nil
        }
    }
    
    var body: some View {
        ZStack(alignment: .bottom) {
            VStack(spacing: 0) {
                Group {
                    switch appState.currentScreen {
                    case .onboarding(let isFromDashboard):
                        OnboardingFlowView(isFromDashboard: isFromDashboard)
                        
                    case .dashboard:
                        DashboardView()
                        
                    case .profile:
                        ProfileView(onBack: {
                            appState.currentScreen = .dashboard
                        })
                        
                    case .ruleBuilder(let scheduleToEdit):
                        RuleSetupView(
                            existingSchedule: scheduleToEdit,
                            existingSchedules: appState.schedules,
                            availableMotivationCards: appState.motivationCards,
                            onAddCustomMotivationCard: { card in
                                appState.addCustomMotivationCard(card)
                            },
                            onSaveSchedule: { updatedSchedule in
                                _ = appState.saveScheduleIfUnlocked(updatedSchedule)
                                appState.currentScreen = .dashboard
                            },
                            onDeleteSchedule: scheduleToEdit != nil ? { id in
                                if appState.deleteScheduleIfUnlocked(id) {
                                    appState.currentScreen = .dashboard
                                }
                            } : nil,
                            onCancel: {
                                appState.currentScreen = .dashboard
                            }
                        )
                        
                    case .interceptFlow(let schedule, let targetName, let isUrlTarget, let skipCountdown):
                        InterceptFlowContainerView(
                            schedule: schedule,
                            matchedTargetName: targetName,
                            isUrlTarget: isUrlTarget,
                            skipCountdownNotice: skipCountdown
                        )
                        .id(appState.interceptionSessionId)
                        
                    case .challenge(let targetId, let targetName, let isUrlTarget, let category, let difficulty, let initialDrivingVoiceMode):
                        BreakoutChallengeHostView(
                            targetId: targetId,
                            targetName: targetName,
                            isUrlTarget: isUrlTarget,
                            category: category,
                            difficulty: difficulty,
                            initialDrivingVoiceMode: initialDrivingVoiceMode
                        )
                        .id(appState.interceptionSessionId)
                    }
                }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                
                // Persistent 4-Tab Bottom Navigation Bar across all signed-in in-app screens (Upgrade 7)
                if appState.shouldShowPersistentBottomNavBar {
                    MakeTheMostBottomNavBar(
                        selectedTab: highlightedBottomTab,
                        onSelectTab: { tappedTab in
                            if case .ruleBuilder = appState.currentScreen {
                                pendingTabSwitchDuringRuleSetup = tappedTab
                            } else {
                                appState.selectedBottomTab = tappedTab
                                appState.currentScreen = .dashboard
                            }
                        }
                    )
                }
            }
            
            if let toast = appState.toastMessage {
                Text(toast)
                    .font(.system(size: 13, weight: .semibold))
                    .foregroundColor(activePalette.textPrimary)
                    .padding(.horizontal, 18)
                    .padding(.vertical, 11)
                    .background(activePalette.surface)
                    .clipShape(Capsule())
                    .overlay(
                        Capsule().stroke(activePalette.border, lineWidth: 1)
                    )
                    .shadow(color: Color.black.opacity(0.25), radius: 8, x: 0, y: 4)
                    .padding(.bottom, appState.shouldShowPersistentBottomNavBar ? 74 : 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .environment(\.mtmPalette, activePalette)
        .preferredColorScheme(isDarkTheme ? .dark : .light)
        .alert(
            "Leave schedule setup?",
            isPresented: Binding(
                get: { pendingTabSwitchDuringRuleSetup != nil },
                set: { if !$0 { pendingTabSwitchDuringRuleSetup = nil } }
            )
        ) {
            Button("Discard & Leave", role: .destructive) {
                if let targetTab = pendingTabSwitchDuringRuleSetup {
                    pendingTabSwitchDuringRuleSetup = nil
                    appState.selectedBottomTab = targetTab
                    appState.currentScreen = .dashboard
                }
            }
            Button("Keep Editing", role: .cancel) {
                pendingTabSwitchDuringRuleSetup = nil
            }
        } message: {
            Text("Your unsaved schedule changes will be discarded.")
        }
        .task {
            appState.promoteDuePendingScheduleChangesIfNeeded()
            screenTimeManager.checkAuthorizationStatus()
            screenTimeManager.evaluateAndApplyShields()
            if appState.userAccount != nil {
                screenTimeManager.registerSchedulesWithDeviceActivity(schedules: appState.schedules)
            }
        }
    }
}
