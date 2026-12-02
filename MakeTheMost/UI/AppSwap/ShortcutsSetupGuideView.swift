import SwiftUI

public struct ShortcutsSetupGuideView: View {
    @Environment(\.mtmPalette) private var palette
    @Environment(\.dismiss) private var dismiss
    
    public init() {}
    
    public var body: some View {
        NavigationView {
            ScrollView {
                VStack(alignment: .leading, spacing: 20) {
                    VStack(alignment: .leading, spacing: 8) {
                        Text("Zero-Click Instant Redirection")
                            .font(.system(size: 22, weight: .heavy))
                            .foregroundColor(palette.textPrimary)
                        
                        Text("Follow these 3 quick steps in Apple's Shortcuts app to redirect distracting apps immediately upon launch.")
                            .font(.system(size: 14))
                            .foregroundColor(palette.textSecondary)
                            .lineSpacing(3)
                    }
                    
                    StepCard(
                        number: "1",
                        title: "Open Shortcuts & Create Personal Automation",
                        description: "Open the iOS Shortcuts app, tap the 'Automation' tab at the bottom, and tap '+' to create a Personal Automation."
                    )
                    
                    StepCard(
                        number: "2",
                        title: "Choose 'App' Trigger",
                        description: "Select 'App', choose your distracting apps (e.g., Instagram, TikTok, YouTube), select 'Is Opened', and select 'Run Immediately'."
                    )
                    
                    StepCard(
                        number: "3",
                        title: "Add Action: 'Perform MakeTheMost App Swap'",
                        description: "Search for 'MakeTheMost' in Actions and select 'Perform MakeTheMost App Swap'. Tap Done."
                    )
                    
                    Button(action: openShortcutsApp) {
                        HStack {
                            Image(systemName: "square.stack.3d.up.fill")
                            Text("Open Apple Shortcuts App")
                        }
                        .primaryButtonStyle()
                    }
                    .padding(.top, 8)
                }
                .padding(24)
            }
            .background(palette.background.ignoresSafeArea())
            .navigationTitle("Zero-Click App Swap")
            .navigationBarTitleDisplayMode(.inline)
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                        .fontWeight(.bold)
                        .foregroundColor(palette.primary)
                }
            }
        }
    }
    
    private func openShortcutsApp() {
        if let url = URL(string: "shortcuts://") {
            UIApplication.shared.open(url)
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
                    .frame(width: 30, height: 30)
                Text(number)
                    .font(.system(size: 15, weight: .heavy))
                    .foregroundColor(palette.buttonOnPrimary)
            }
            
            VStack(alignment: .leading, spacing: 4) {
                Text(title)
                    .font(.system(size: 16, weight: .bold))
                    .foregroundColor(palette.textPrimary)
                
                Text(description)
                    .font(.system(size: 13.5))
                    .foregroundColor(palette.textSecondary)
                    .lineSpacing(2)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
        .padding(16)
        .frame(maxWidth: .infinity, alignment: .leading)
        .frostedCardStyle()
    }
}
