// swift-tools-version: 6.2
import PackageDescription

// Layers, inner to outer. A target may depend only on targets above it in this list:
//
//   MindropDomain     the model and its rules. Foundation only.
//   MindropCore       the library: repository, storage and Spotlight synchronisation, and the
//                     ports (`MemoryStore`, `SpotlightIndexing`, ...) adapters implement.
//   MindropSpotlight  Core Spotlight adapter, and the live repository configuration.
//   MindropCloud      CloudKit adapters: iCloud sync and backups.
//   MindropBackup     iCloud Drive backups, encrypted with a key in the Keychain.
//   MindropNotifications  expiry reminders as local notifications (UserNotifications).
//   MindropLiveActivity   a memory on the Lock Screen and in the Dynamic Island (ActivityKit).
//   MindropFeatures   screen models: what a screen shows and what its actions do, without
//                     SwiftUI, so they are testable here.
//
// The `MindropCore` product bundles all eight so the app targets link a single product.
//
// Beside them, small targets that extensions link on their own: `MindropSaveUI`,
// `MindropIntents`, `MindropWidgetData` and `MindropTheme` (the palettes, shared by the app
// and the Home Screen widget; Foundation only). And `MindropStore`, the StoreKit adapter for
// Mindrop Supporter, an outer layer like `MindropCloud` that only the iPhone and iPad app links.
// `MindropEntities`, the App Intents adapter for memories (the app entity Spotlight and Siri
// see, and the intents that open one), is linked by the iPhone, iPad and Mac apps only: its
// query reads the library, which only the app can answer.
let package = Package(
    name: "MindropCore",
    defaultLocalization: "en",
    platforms: [.iOS(.v26), .macOS(.v15), .watchOS(.v9)],
    products: [
        .library(
            name: "MindropCore",
            targets: [
                "MindropDomain", "MindropCore", "MindropSpotlight", "MindropCloud", "MindropBackup", "MindropFeatures",
                "MindropNotifications", "MindropLiveActivity",
            ]
        ),
        .library(name: "MindropSaveUI", targets: ["MindropSaveUI"]),
        .library(name: "MindropIntents", targets: ["MindropIntents"]),
        .library(name: "MindropWidgetData", targets: ["MindropWidgetData"]),
        .library(name: "MindropTheme", targets: ["MindropTheme"]),
        .library(name: "MindropStore", targets: ["MindropStore"]),
        .library(name: "MindropEntities", targets: ["MindropEntities"]),
    ],
    targets: [
        .target(name: "MindropDomain"),
        .target(name: "MindropCore", dependencies: ["MindropDomain"]),
        .target(name: "MindropSpotlight", dependencies: ["MindropDomain", "MindropCore"]),
        .target(name: "MindropCloud", dependencies: ["MindropDomain", "MindropCore"]),
        .target(name: "MindropBackup", dependencies: ["MindropDomain", "MindropCore"]),
        .target(name: "MindropLiveActivity", dependencies: ["MindropCore", "MindropWidgetData"]),
        .target(
            name: "MindropNotifications",
            dependencies: ["MindropCore"],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(name: "MindropStore", dependencies: ["MindropCore"]),
        .target(name: "MindropEntities", dependencies: ["MindropDomain", "MindropCore"]),
        .target(name: "MindropFeatures", dependencies: ["MindropDomain", "MindropCore", "MindropTheme"]),
        .target(
            name: "MindropSaveUI",
            dependencies: ["MindropDomain", "MindropCore", "MindropSpotlight"],
            resources: [.process("Localizable.xcstrings")]
        ),
        .target(name: "MindropIntents", dependencies: ["MindropWidgetData"]),
        .target(name: "MindropWidgetData"),
        .target(name: "MindropTheme"),
        .testTarget(
            name: "MindropCoreTests",
            dependencies: [
                "MindropDomain", "MindropCore", "MindropSpotlight", "MindropCloud", "MindropBackup",
                "MindropFeatures", "MindropWidgetData", "MindropIntents", "MindropTheme", "MindropEntities",
                "MindropSaveUI",
            ]
        ),
    ]
)
