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
        return "your distracting apps (e.g., Instagram, TikTok, YouTube)"
    }
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 18) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Add Apps to Apple Shortcuts")
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundColor(palette.textPrimary)
                        
                        Text("MakeTheMost has already pre-installed the \"Perform MakeTheMost App Swap\" action on your iPhone. Link \(targetAppsPhrase) in 3 quick taps, then swipe right back here to finish saving your schedule.")
                            .font(.system(size: 13.5))
                            .foregroundColor(palette.textSecondary)
                            .lineSpacing(3)
                    }
                    
                    StepCard(
                        number: "1",
                        title: "Tap 'Automation' → '+'",
                        description: "In Apple Shortcuts, open the 'Automation' tab at the bottom and tap '+' to add a Personal Automation."
                    )
                    
                    StepCard(
                        number: "2",
                        title: "Select 'App' & Pick Your Distracting Apps",
                        description: "Tap 'App', choose \(targetAppsPhrase), keep 'Is Opened' checked, and select 'Run Immediately'."
                    )
                    
                    StepCard(
                        number: "3",
                        title: "Select 'Perform MakeTheMost App Swap'",
                        description: "Tap Next, choose MakeTheMost's pre-installed 'Perform MakeTheMost App Swap' action, tap Done, and swipe back to MakeTheMost."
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
