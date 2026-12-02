import SwiftUI

public struct SquatsChallengeView: View {
    @Environment(\.mtmPalette) private var palette
    @StateObject private var detector: SquatMotionDetector
    
    private let targetReps: Int
    private let onCompleted: () -> Void
    private let hapticFeedback = UIImpactFeedbackGenerator(style: .medium)
    
    public init(difficulty: ChallengeDifficulty, onCompleted: @escaping () -> Void = {}) {
        self.targetReps = difficulty.squatCount
        self.onCompleted = onCompleted
        _detector = StateObject(wrappedValue: SquatMotionDetector(targetReps: difficulty.squatCount))
    }
    
    public var body: some View {
        VStack(spacing: 28) {
            VStack(spacing: 8) {
                Text("Physical Exercise")
                    .font(.caption)
                    .fontWeight(.bold)
                    .foregroundColor(palette.warning)
                    .textCase(.uppercase)
                    .tracking(2)
                
                Text("Complete \(targetReps) Bodyweight Squats")
                    .font(.title3)
                    .fontWeight(.heavy)
                    .foregroundColor(palette.textPrimary)
                
                Text("Place phone in your pocket or hold firmly against your chest while performing full squats.")
                    .font(.subheadline)
                    .foregroundColor(palette.textSecondary)
                    .multilineTextAlignment(.center)
                    .padding(.horizontal, 16)
            }
            .padding(.top, 16)
            
            Spacer()
            
            ZStack {
                Circle()
                    .stroke(palette.border, lineWidth: 16)
                    .frame(width: 200, height: 200)
                
                Circle()
                    .trim(from: 0, to: CGFloat(detector.repCount) / CGFloat(max(1, targetReps)))
                    .stroke(
                        LinearGradient(
                            colors: [palette.primary, palette.primaryGlow],
                            startPoint: .topLeading,
                            endPoint: .bottomTrailing
                        ),
                        style: StrokeStyle(lineWidth: 16, lineCap: .round)
                    )
                    .rotationEffect(.degrees(-90))
                    .frame(width: 200, height: 200)
                    .animation(.easeInOut, value: detector.repCount)
                
                VStack(spacing: 4) {
                    Text("\(detector.repCount)")
                        .font(.system(size: 64, weight: .black, design: .rounded))
                        .foregroundColor(palette.textPrimary)
                    
                    Text("of \(targetReps) reps")
                        .font(.subheadline)
                        .fontWeight(.semibold)
                        .foregroundColor(palette.textMuted)
                }
            }
            
            HStack(spacing: 8) {
                Image(systemName: "figure.strengthtraining.functional")
                    .foregroundColor(phaseColor)
                
                Text(detector.currentPhase.instructionText)
                    .font(.headline)
                    .foregroundColor(palette.textPrimary)
            }
            .padding(.horizontal, 20)
            .padding(.vertical, 12)
            .background(palette.surface)
            .cornerRadius(12)
            .overlay(
                RoundedRectangle(cornerRadius: 12)
                    .stroke(phaseColor.opacity(0.5), lineWidth: 1)
            )
            
            Spacer()
        }
        .padding(24)
        .background(palette.background.ignoresSafeArea())
        .onAppear {
            detector.onRepCounted = { _ in
                hapticFeedback.impactOccurred()
            }
            detector.onChallengeCompleted = {
                hapticFeedback.impactOccurred()
                onCompleted()
            }
            detector.start(targetReps: targetReps)
        }
        .onDisappear {
            detector.stop()
        }
    }
    
    private var phaseColor: Color {
        switch detector.currentPhase {
        case .ready: return palette.primary
        case .descending: return palette.warning
        case .ascending: return palette.secondary
        case .completed: return palette.primary
        }
    }
}
