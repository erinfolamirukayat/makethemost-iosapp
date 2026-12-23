import SwiftUI
import UIKit

public struct ShortcutsSetupGuideView: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    
    public let selectedAppsSummary: String?
    public let onOpenedShortcuts: (() -> Void)?
    
    @State private var simulatorNotice: String? = nil
    @State private var didOpenShortcuts: Bool = false
    
    public init(
        selectedAppsSummary: String? = nil,
        onOpenedShortcuts: (() -> Void)? = nil
    ) {
        self.selectedAppsSummary = selectedAppsSummary
        self.onOpenedShortcuts = onOpenedShortcuts
    }
    
    private var targetAppsPhrase: String {
        if let summary = selectedAppsSummary, !summary.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty {
            return summary
        }
        return "your distracting apps (e.g., TikTok, Facebook, Instagram)"
    }
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Set Up 0-Tap Auto-Swap")
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundColor(palette.textPrimary)
                        
                        Text("Follow these 4 quick taps in Apple Shortcuts so iOS automatically redirects \(targetAppsPhrase) with zero taps:")
                            .font(.system(size: 13.5))
                            .foregroundColor(palette.textSecondary)
                            .lineSpacing(3)
                    }
                    
                    StepCard(
                        number: "1",
                        title: "Tap 'Automation' → '+' → 'App'",
                        description: "Open the 'Automation' tab at the bottom, tap '+', then scroll down past Daily Routine & Location (or search 'App') and tap 'App'."
                    )
                    
                    StepCard(
                        number: "2",
                        title: "Choose Your Distracting Apps",
                        description: "Tap 'Choose', select \(targetAppsPhrase), keep 'Is Opened' selected, choose 'Run Immediately', and tap 'Next' → 'Create New Shortcut' (or pick 'MakeTheMost App Swap' directly if listed)."
                    )
                    
                    StepCard(
                        number: "3",
                        title: "Tap 'Search Actions' at the Bottom",
                        description: "On the 'New Shortcut' screen (keep 'Enabled' ON and 'Notify' OFF), tap the 'Search Actions' bar at the very bottom, type 'MakeTheMost', and tap 'Perform MakeTheMost App Swap'."
                    )
                    
                    StepCard(
                        number: "4",
                        title: "Save & Return to MakeTheMost",
                        description: "Tap '✓' (or '<') at the top to save, then tap '◀ MakeTheMost' in the top-left corner of your iPhone to finish your schedule."
                    )
                    
                    if let notice = simulatorNotice {
                        Text(notice)
                            .font(.system(size: 12.5, weight: .semibold))
                            .foregroundColor(palette.alertWarningText)
                            .padding(12)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .background(palette.alertWarningBg)
                            .cornerRadius(12)
                            .overlay(
                                RoundedRectangle(cornerRadius: 12)
                                    .stroke(palette.alertWarningBorder, lineWidth: 1)
                            )
                    }
                    
                    VStack(spacing: 10) {
                        Button(action: openShortcutsApp) {
                            HStack(spacing: 8) {
                                Image(systemName: "square.stack.3d.up.fill")
                                Text("Open Apple Shortcuts Now ↗")
                            }
                            .primaryButtonStyle()
                        }
                        
                        if didOpenShortcuts {
                            Button(action: { dismiss() }) {
                                Text("I've Added My Apps — Continue Schedule")
                                    .font(.system(size: 14, weight: .bold))
                                    .foregroundColor(palette.primary)
                                    .frame(maxWidth: .infinity)
                                    .padding(.vertical, 12)
                                    .background(palette.alertSuccessBg)
                                    .cornerRadius(14)
                                    .overlay(
                                        RoundedRectangle(cornerRadius: 14)
                                            .stroke(palette.alertSuccessBorder, lineWidth: 1)
                                    )
                            }
                            .buttonStyle(.plain)
                        }
                    }
                    .padding(.top, 4)
                }
                .padding(24)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("0-Tap Auto-Swap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Skip for Now") { dismiss() }
                        .foregroundColor(palette.textSecondary)
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundColor(palette.primary)
                }
            }
        }
    }
    
    private func openShortcutsApp() {
        didOpenShortcuts = true
        onOpenedShortcuts?()
        
        guard let url = URL(string: "shortcuts://") else { return }
        if UIApplication.shared.canOpenURL(url) {
            simulatorNotice = nil
            UIApplication.shared.open(url)
        } else {
            simulatorNotice = "ℹ️ Apple Shortcuts is built into every physical iPhone and opens automatically there (the Shortcuts app is not included on iOS Simulator / Appetize)."
        }
    }
}

private struct StepCard: View {
    @Environment(\.mtmPalette) private var palette
    let number: String
    let title: String
    let description: String
    
    var body: some View {
        HStack(alignment: .top, spacing: 14) {
            ZStack {
                Circle()
                    .fill(palette.primary)
                    .frame(width: 28, height: 28)
                Text(number)
                    .font(.system(size: 14, weight: .heavy))
                    .foregroundColor(palette.buttonOnPrimary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 15.5, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                
                Text(description)
                    .font(.system(size: 13))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frostedCardStyle()
    }
}
