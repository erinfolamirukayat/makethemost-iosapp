import SwiftUI

/// Auth view bridged to OnboardingFlowView for consistent experience.
public struct AuthView: View {
    public init() {}
    public var body: some View {
        OnboardingFlowView(isFromDashboard: false)
    }
}
