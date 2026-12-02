import SwiftUI

/// Breakout Confirmation screen matching Android's ChallengeScreen.kt
public struct ChallengeSuccessView: View {
    @Environment(\.mtmPalette) private var palette
    public let targetName: String
    public let onDone: () -> Void
    
    public init(targetName: String = "Blocked App", onDone: @escaping () -> Void = {}) {
        self.targetName = targetName
        self.onDone = onDone
    }
    
    public var body: some View {
        VStack {
            Spacer()
            
            VStack(spacing: 18) {
                ZStack {
                    Circle()
                        .fill(palette.primary.opacity(0.18))
                        .frame(width: 72, height: 72)
                        .overlay(
                            Circle().stroke(palette.primary, lineWidth: 1.5)
                        )
                    Image(systemName: "checkmark.circle.fill")
                        .font(.system(size: 38))
                        .foregroundColor(palette.primary)
                }
                
                Text("You Have Broken Out!")
                    .font(.system(size: 26, weight: .heavy))
                    .foregroundColor(palette.textPrimary)
                    .multilineTextAlignment(.center)
                
                Text("Challenge completed! \(targetName) is now unlocked for 15 minutes.")
                    .font(.system(size: 15, weight: .semibold))
                    .foregroundColor(palette.primary)
                    .multilineTextAlignment(.center)
                
                Text("Reminder: This 15-minute bypass counts toward your monthly lock adherence goal (aiming for ≥75% locked across 30+ scheduled hours).")
                    .font(.system(size: 13))
                    .foregroundColor(palette.warning)
                    .multilineTextAlignment(.center)
                    .lineSpacing(3)
                    .padding(16)
                    .frame(maxWidth: .infinity)
                    .frostedCardStyle()
            }
            
            Spacer()
            
            Button(action: onDone) {
                Text("Done • Continue")
                    .primaryButtonStyle()
            }
        }
        .padding(28)
        .background(palette.background.ignoresSafeArea())
    }
}
