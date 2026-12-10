import AppIntents
import MindropEntities
import MindropIntents

/// Lets the app's App Intents metadata include the intents and the memory entity from the package.
struct MindropAppIntentsPackage: AppIntentsPackage {
    static var includedPackages: [any AppIntentsPackage.Type] {
        [MindropIntentsPackage.self, MindropEntitiesPackage.self]
    }
}

/// Offered with no setup: under Mindrop when choosing what the Action button does, in the
/// Shortcuts app, and to Siri.
struct MindropShortcuts: AppShortcutsProvider {
    static var appShortcuts: [AppShortcut] {
        AppShortcut(
            intent: NewMemoryIntent(),
            phrases: [
                "New memory in \(.applicationName)",
                "Add a memory to \(.applicationName)",
            ],
            shortTitle: "New Memory",
            systemImageName: "plus"
        )
        // The memory is named by its keyword or an alias: the named memories are refreshed
        // into these phrases whenever the library changes (`updateAppShortcutParameters`).
        AppShortcut(
            intent: ReadMemoryIntent(),
            phrases: [
                "What's my \(\.$memory) in \(.applicationName)",
                "Read \(\.$memory) from \(.applicationName)",
                "Get a memory from \(.applicationName)",
            ],
            shortTitle: "Get Memory",
            systemImageName: "text.bubble"
        )
        #if os(iOS)
        AppShortcut(
            intent: ScanValueIntent(),
            phrases: [
                "Scan with \(.applicationName)",
                "Scan something with \(.applicationName)",
            ],
            shortTitle: "Scan",
            systemImageName: "text.viewfinder"
        )
        #endif
    }
}
