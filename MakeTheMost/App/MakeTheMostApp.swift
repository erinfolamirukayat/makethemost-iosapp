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
                    appState.consumePendingExtensionDestinationIfNeeded()
                }
                .onOpenURL { url in
                    appState.handleOpenURL(url)
                }
                .onReceive(NotificationCenter.default.publisher(for: .mtmShortcutRedirectTriggered)) { _ in
                    appState.consumePendingExtensionDestinationIfNeeded()
                }
                .onReceive(NotificationCenter.default.publisher(for: UIApplication.didBecomeActiveNotification)) { _ in
                    screenTimeManager.checkAuthorizationStatus()
                    screenTimeManager.evaluateAndApplyShields()
                    appState.consumePendingExtensionDestinationIfNeeded()
                }
                .onChange(of: scenePhase) { newPhase in
                    if newPhase == .active {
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
    
    var body: some View {
        ZStack(alignment: .bottom) {
            Group {
                switch appState.currentScreen {
                case .onboarding(let isFromDashboard):
                    OnboardingFlowView(isFromDashboard: isFromDashboard)
                    
                case .dashboard:
                    DashboardView()
                    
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
                    
                case .interceptFlow(let schedule, let targetName, let skipCountdown):
                    InterceptFlowContainerView(
                        schedule: schedule,
                        matchedTargetName: targetName,
                        skipCountdownNotice: skipCountdown
                    )
                    .id(appState.interceptionSessionId)
                    
                case .challenge(let targetId, let targetName, let category, let difficulty):
                    BreakoutChallengeHostView(
                        targetId: targetId,
                        targetName: targetName,
                        category: category,
                        difficulty: difficulty
                    )
                    .id(appState.interceptionSessionId)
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
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .environment(\.mtmPalette, activePalette)
        .preferredColorScheme(isDarkTheme ? .dark : .light)
        .task {
            screenTimeManager.checkAuthorizationStatus()
            screenTimeManager.evaluateAndApplyShields()
            if appState.userAccount != nil {
                screenTimeManager.registerSchedulesWithDeviceActivity(schedules: appState.schedules)
            }
        }
    }
}
