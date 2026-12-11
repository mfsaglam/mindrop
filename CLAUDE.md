# Mindrop — notes for agents

Save a value under a keyword, or with no keyword as a quick memory, and find it through
Spotlight. iOS 26 app plus macOS, share/action
extensions, Control Center widgets and an Apple Watch app. README.md is the product and
behaviour reference; DESIGN.md and `skills/mindrop-design` cover the look.

## Build and test

```bash
DEVELOPER_DIR=/Applications/Xcode-27.2.0.app/Contents/Developer swift test --package-path MindropCore
```

Plain `swift test` fails when `xcode-select` points at the Command Line Tools: they have no
`xcstringstool`, which `MindropSaveUI`'s string catalog needs. Use the full Xcode toolchain
as above (and do not export `SDKROOT` to the CLT SDK).

```bash
xcodebuild -project Mindrop.xcodeproj -scheme Mindrop -destination 'platform=iOS Simulator,name=iPhone 17 Pro Max' build
```

**Film and TV lookup (TMDB) is on hold.** `TMDBClient.isEnabled` is `false`, so the app sends
no request to TMDB, its image servers or the proxy, whatever token or proxy URL is set. The code stays as a
future feature: keep `MediaLookup`, its ports, `TMDBClient`, the media views and the proxy
compiling and tested, but don't turn the switch on or build new features on it until the
owner says so.

**Shared folders are on hold** (owner's decision, 11 December 2026). `SharedFolders.isOffered`
(`Mindrop/Features/MemoryList/FolderActions.swift`) is `false`: no folder can be newly shared and
no invitation is accepted; a folder already shared can still be managed or left. The sync
(`SharedFolderSync`, `CloudSharedFolder`), the rules and their tests stay. Turning it on needs
the owner's go-ahead, a test with two Apple Accounts, and the `SharedFolder` record type in the
production CloudKit schema.

The TMDB proxy is a Cloudflare Worker in `Server/tmdb-proxy` (plain JavaScript, no
dependencies but Wrangler). Its tests need Node.js 22 or later: `npm test` there. Never put
the TMDB token in its config or code; it is the `TMDB_TOKEN` Wrangler secret.

`Mindrop.xcodeproj/project.xcproj` is Xcode's JSON project format with synchronized folders:
a new file in a target's folder joins that target with no project edit.

## Architecture — the layers

`MindropCore/Package.swift` splits the shared code into targets, inner to outer; a target
depends only on targets above it, and the compiler enforces it:

| Target | Holds | May import |
|---|---|---|
| `MindropDomain` | `Memory`, categories, lifetime, `ValueLayout`, `ValueDetector`, `MediaInput`, media/link-preview models, library revisions, `PortableMemory` (export and import formats) | Foundation only |
| `MindropCore` | `MemoryRepository`, `MemoryStore`, folders, Stack, Spotlight synchronisation and attributes, `DriveBackupCoordinator`, `MediaLookup`, `LibraryTransfer` (plain export and import), the ports, backup data types | + Observation, os, CryptoKit |
| `MindropSpotlight` | `CoreSpotlightIndexer`, `SpotlightRouter`, `MemoryRepository.live` | + CoreSpotlight |
| `MindropCloud` | `CloudSync`, `SharedFolderSync` (folders shared with this account), CloudKit records and shares, CloudKit backups | + CloudKit |
| `MindropBackup` | `DriveMemoryBackup` (iCloud Drive, Keychain key), `MetadataQueryDriveDiscovery` | + Security |
| `MindropNotifications` | `UserNotificationReminders` (expiry reminders, their buttons) | + UserNotifications |
| `MindropLiveActivity` | `ActivityKitLiveMemory` (one memory on the Lock Screen, iPhone only) | + ActivityKit, `MindropWidgetData` |
| `MindropFeatures` | Screen models: `MemoryDetailModel`, `MemoryListModel`, `MenuBarModel` (the Mac panel), `SupportModel` (Mindrop Supporter) | + Observation, `MindropTheme` (no SwiftUI) |
| `MindropEntities` | `MemoryEntity`, `OpenMemoryIntent`, `SearchMindropIntent`, `MemoryOpenRequest`, `MemoryEntityLibrary` | + AppIntents, CoreSpotlight |

Beside them, small targets that extensions link on their own: `MindropSaveUI`,
`MindropIntents`, `MindropWidgetData` and `MindropTheme` (the theme palettes and the rule
for which one is drawn, shared by the app and the Home Screen widget; Foundation only).
`MindropStore` is an adapter like `MindropCloud` but its own product, linked only by the
iPhone and iPad app: `StoreKitSupportPurchasing`, buying Mindrop Supporter with StoreKit.

`MindropEntities` is its own product, linked only by the iPhone/iPad and Mac apps: the
entity query reads the library, and the entity's type is registered through the app's App
Intents metadata, so extensions index without it and the app adds it (`withoutEntity`).

The `MindropCore` *product* bundles all eight, so Xcode targets link one product and import
the modules they use. The app target has `MemberImportVisibility` on: a file must import
every module whose members it touches. Cross-target internals use `package` access, which
stays invisible to the app and extensions.

## Architecture — the rules

The owner cares about clean architecture. Every change should move the code toward these
rules, never away from them.

1. **Dependencies point inward.** Keep each target to the imports in the table above. A
   new Apple service framework means a new adapter target (or an existing adapter), with a
   protocol owned by `MindropCore`. Never add a dependency from an inner target to an
   outer one; never make something `public` just to cross a layer — use `package`.
2. **Ports for every outside service.** Existing ports: `MemoryStore`, `SpotlightIndexing`,
   `SpotlightSyncStateStore`, `CloudSyncStateStore`, `MemoryCategorizing`,
   `CloudSyncLibrary`, `DriveBackupStoring`, `DriveBackupDiscovering`, `MediaCatalog`,
   `MediaTitleRefining`, `SupportPurchasing`, `ExpiryReminderScheduling`, `LiveMemoryPresenting`,
   `CurrentPlaceLocating`, `MemoryPhotoStoring`, `SharedFolderLibrary`. Outside services still without one (link metadata, the Watch
   link) get a port the same way, with an in-memory fake in `MindropCore/Tests/MindropCoreTests/Support.swift`.
3. **Business rules live in the package, not in the app target.** The app target has no
   test target; logic left there is untested. Views render state and forward intent; a
   screen with real logic gets a model in `MindropFeatures`.
4. **No new responsibilities on `MemoryRepository` or `MindropSession`.** Add a focused
   type and have them delegate to it; to react to a change, `observe` the repository.
5. **Keep the existing good habits:** inject time (`now`), route every cross-process write
   through `store.update` (the share extension and Save to Mindrop write the same file),
   expose background tasks (`indexingTask`) so tests await instead of sleeping, test with
   Swift Testing.
6. **Pragmatic, not ceremonial.** ~20k lines: no protocol for a type with one
   implementation and no test need, no use-case class per method, no view model for a view
   that only displays data.

## Known architectural debt (priority order)

Work on these is welcome; do them as separate, behaviour-preserving changes with tests green.

1. ~~Domain and infrastructure in one target~~ — done: see the layer table.
2. **`MemoryRepository` as a god object** — largely done. Every write now publishes one
   `MemoryChange` through `observe`; Spotlight (`SpotlightUpdater`), categorisation
   (`MemoryCategorization`), iCloud, Drive backups, widgets and the Watch subscribe to it.
   Reading is `LibraryQuery`, backup rules `BackupMerge`, and `CloudSync` depends on the
   `CloudSyncLibrary` port. Left: the repository (~730 lines) still owns folders and the
   Stack and still does file I/O itself (`FileMemoryStore`, `CoordinatedFile`, and
   `MemoryFolders`/`MemoryStack` persisting their own JSON). New behaviour that reacts to a
   change belongs in a subscriber, not in the repository's write methods.
3. ~~Drive backup orchestration in `MindropSession`~~ — done: `DriveBackupCoordinator`
   (package) runs discovery, first-install recovery, automatic backups and pruning behind
   the `DriveBackupStoring` and `DriveBackupDiscovering` ports, with tests. The session
   still combines composition root and navigation; split it only if it grows again.
4. **Infrastructure and rules inside `Mindrop/Features/MemoryDetail`** — media done:
   `MediaInput` (title and IMDb rules) is in `MindropDomain`, `MediaLookup` in
   `MindropCore` behind the `MediaCatalog` and `MediaTitleRefining` ports, with tests;
   `TMDBClient` and `AppleIntelligenceTitleRefiner` stay in the app as adapters, like
   `AppleIntelligenceCategorizer`. Left: link previews. `LinkPreview` (the background loop
   and fetching), `LinkPreviewMetadata` (HTML parsing) and `MemoryLink`/`MapLink` (URL
   rules) are untested and mix rules with URLSession, MapKit and image work; move the
   parsing and URL rules into the package and put fetching behind a port.
5. **Screen logic in views** — done for the two largest screens. The first review
   overstated this: views already reported failures through a "Couldn't save" alert,
   rarely `try?`. What was missing was testable screen logic. `MemoryDetailModel` and
   `MemoryListModel` in `MindropFeatures` now own the actions, the failure flag, the
   suggestion dismiss/undo rule and the list's filtering and folder grouping, with tests.
   Left: `SplitLibraryView`, `RecentlyDeleted` and the editor still call the repository
   directly; move them to a model when they next change.
7. **Unreachable Mac library views.** On the Mac, Mindrop now lives only in the menu bar
   panel (`Mindrop/App/MenuBar/`, README "The Mac: menu bar only"). `MacLibraryView`,
   `RootView`'s Mac branch and the Mac branches of the detail, Stack and Recently Deleted
   views compile but nothing opens them. Reuse what the panel's later stages need (search,
   folders, detail) and delete the rest; don't build new Mac features on them.
6. ~~No CI for code~~ — done: `.github/workflows/tests.yml` runs the package tests on
   macOS for pushes to `main` and `develop` and for pull requests that touch `MindropCore`.
   The app targets are not built in CI yet.
