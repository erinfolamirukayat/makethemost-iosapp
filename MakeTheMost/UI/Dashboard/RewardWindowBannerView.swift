import SwiftUI

public struct RewardWindowBannerView: View {
    @Environment(\.mtmPalette) private var palette
    @EnvironmentObject var appState: AppState
    @EnvironmentObject var screenTimeManager: ScreenTimeManager
    
    public init() {}
    
    public var body: some View {
        if screenTimeManager.rewardWindowRemainingSeconds > 0 &&
            ScheduleEvaluator.hasAnyActiveScheduleWindow(schedules: appState.schedules) {
            HStack(spacing: 12) {
                Image(systemName: "timer")
                    .font(.system(size: 18, weight: .bold))
                    .foregroundColor(palette.alertWarningText)
                
                VStack(alignment: .leading, spacing: 2) {
                    Text("15-Min Temporary Unlock Active")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("Shields restore automatically when timer ends")
                        .font(.system(size: 11))
                        .foregroundColor(palette.textSecondary)
                }
                
                Spacer()
                
                Text(formattedRemainingTime)
                    .font(.system(size: 16, weight: .heavy, design: .monospaced))
                    .foregroundColor(palette.primary)
            }
            .padding(.horizontal, 14)
            .padding(.vertical, 11)
            .background(palette.alertWarningBg)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(palette.alertWarningBorder, lineWidth: 1)
            )
        }
    }
    
    private var formattedRemainingTime: String {
        let seconds = screenTimeManager.rewardWindowRemainingSeconds
        let mins = seconds / 60
        let secs = seconds % 60
        return String(format: "%02d:%02d", mins, secs)
    }
}
