import SwiftUI

@main
struct MakeTheMostApp: App {
    @StateObject private var appState = AppState()
    @StateObject private var screenTimeManager = ScreenTimeManager.shared
    
    var body: some Scene {
        WindowGroup {
            RootContainerView()
                .environmentObject(appState)
                .environmentObject(screenTimeManager)
                .onOpenURL { url in
                    appState.handleOpenURL(url)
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
                    
                case .challenge(let targetId, let targetName, let category, let difficulty):
                    BreakoutChallengeHostView(
                        targetId: targetId,
                        targetName: targetName,
                        category: category,
                        difficulty: difficulty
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
                    .padding(.bottom, 20)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .environment(\.mtmPalette, activePalette)
        .preferredColorScheme(isDarkTheme ? .dark : .light)
        .task {
            screenTimeManager.checkAuthorizationStatus()
            screenTimeManager.evaluateAndApplyShields()
        }
    }
}
