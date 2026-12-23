import Foundation
import AppIntents

/// Exposes MakeTheMost AppIntents & pre-built App Shortcut to the Apple Shortcuts library.
public struct MakeTheMostShortcutsProvider: AppShortcutsProvider {
    @AppShortcutsBuilder
    public static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: PerformAppSwapIntent(),
            phrases: [
                "Swap \(.applicationName) distractions",
                "Run \(.applicationName) swap",
                "Make the most of my time with \(.applicationName)"
            ],
            shortTitle: "MakeTheMost App Swap",
            systemImageName: "bolt.shield.fill"
        )
    }
}
