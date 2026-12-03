import CloudKit
import MindropBackup
import MindropCloud
import MindropCore
import MindropDomain
import MindropIntents
import MindropSpotlight
import os
import SwiftUI
#if os(macOS)
import AppKit
#else
import MindropWidgetData
import UIKit
#endif

#if os(macOS) && DEBUG
private extension MindropSession {
    static let usesScreenshotDemo = ProcessInfo.processInfo.arguments.contains("--screenshot-demo")
    static let screenshotSpotlightDomain = "mfsaglam.Mindrop.screenshot-demo"

    static func makeScreenshotRepository() throws -> MemoryRepository {
        let samples = [
            ("oslo pnr", "Q7M4LX"),
            ("oslo gate", "C24"),
            ("oslo seat", "18A"),
        ]
        let now = Date()
        let memories = samples.enumerated().map { index, sample in
            let date = now.addingTimeInterval(-Double(index))
            return Memory(keyword: sample.0, value: sample.1, createdAt: date, updatedAt: date)
        }
        let folders = MemoryFolders()
        try folders.add(named: "Oslo Trip")
        let repository = MemoryRepository(
            store: InMemoryMemoryStore(memories),
            synchronizer: SpotlightSynchronizer(
                indexer: CoreSpotlightIndexer(extras: spotlightExtras, domainIdentifier: screenshotSpotlightDomain),
                stateStore: InMemorySpotlightSyncStateStore(),
                options: { .shipping }
            ),
            folders: folders
        )
        try repository.load()
        if let folder = folders.custom.first {
            try repository.move(ids: memories.map(\.id), to: folder.id)
        }
        try repository.setStackMembership(memories.prefix(2).map(\.id), included: true)
        return repository
    }
}
#endif

@main
struct MindropApp: App {
    #if os(iOS)
    @UIApplicationDelegateAdaptor(HomeScreenActionAppDelegate.self) private var appDelegate
    @State private var session = MindropSession()
    #else
    @NSApplicationDelegateAdaptor(MacServices.self) private var appDelegate
    @State private var session = MindropSession.shared
    @AppStorage(Preference.showsMenuBarIcon) private var showsMenuBarIcon = false
    #endif

    var body: some Scene {
        #if os(macOS)
        WindowGroup("Mindrop", id: MacStatusMenu.libraryID, for: Bool.self) { _ in
            RootView(session: session)
        } defaultValue: {
            true
        }
        .defaultSize(width: 760, height: 620)
        .commands {
            MacMemoryCommands(session: session)
        }

        Settings {
            Group {
                switch session.phase {
                case .loading:
                    ProgressView()
                case .ready(let repository):
                    SettingsView(repository: repository, session: session)
                case .failed:
                    ContentUnavailableView {
                        Label("Mindrop can’t open your memories", systemImage: "exclamationmark.triangle")
                    } description: {
                        Text("Try closing Mindrop and opening it again.")
                    }
                }
            }
            .frame(minWidth: 480, idealWidth: 540, minHeight: 420, idealHeight: 520)
            .memoryScreenBackground()
            .preferredColorScheme(.dark)
        }

        MenuBarExtra("Mindrop", image: "MindropMenuBarMark", isInserted: $showsMenuBarIcon) {
            MacStatusMenu(session: session)
        }
        #else
        WindowGroup {
            RootView(session: session)
        }
        #endif
    }
}

/// Owns the repository, the navigation path and the Spotlight deep link.
@MainActor
@Observable
final class MindropSession {
    enum Phase {
        case loading
        case ready(MemoryRepository)
        case failed(String)
    }

    private(set) var phase: Phase = .loading
    /// Back at the list, a highlight from Spotlight has served its purpose.
    var path: [LibraryRoute] = [] {
        didSet {
            #if os(iOS)
            if oldValue.first == .search, path.first != .search { globalSearchQuery = "" }
            #endif
            if case .memory = path.last { return }
            spotlightHighlight = nil
        }
    }
    #if os(macOS)
    var selectedMemoryID: UUID? {
        get {
            guard case .memory(let id) = path.last else { return nil }
            return id
        }
        set { path = newValue.map { [.memory($0)] } ?? [] }
    }
    #endif
    /// A search carried on from Spotlight ("Search in Mindrop"), for the list to show.
    /// The list clears it once shown.
    var pendingSearch: String?
    #if os(iOS)
    /// The dedicated search screen can move between the split and single-column libraries.
    var globalSearchQuery = ""
    #endif
    /// What was typed in Spotlight before the memory on screen was tapped, when Spotlight
    /// passes it along, so the detail screen can mark it.
    private(set) var spotlightHighlight: (memoryID: UUID, query: String)?
    #if DEBUG
    /// The last thing Spotlight handed the app, keys only, for the experiments screen:
    /// whether a tapped result carries the typed text is documented nowhere.
    private(set) var lastSpotlightActivity: (type: String, keys: [String])?
    #endif
    let sensitiveAccess = SensitiveAccess()
    let driveBackup = DriveMemoryBackup()
    let cloudBackups = SavedCloudBackups()
    private let driveBackupQuery = NSMetadataQuery()
    @ObservationIgnored private var driveBackupObservers: [NSObjectProtocol] = []
    @ObservationIgnored private var previewPreparationTask: Task<Void, Never>?
    private var driveBackupTask: Task<Void, Never>?
    private var driveBackupRefreshRequested = false
    private var memoryFileURL: URL?
    private let backupLog = Logger(subsystem: "mfsaglam.Mindrop", category: "drive-backup")
    private(set) var cloudSync: CloudSync?
    #if os(iOS)
    private let watchLink: WatchLink
    private let stackWidgetPublisher = StackWidgetPublisher()
    #else
    static let shared = MindropSession()
    private let macCapture = MacCapture()
    #endif

    init() {
        #if os(iOS)
        watchLink = WatchLink(syncsWithICloud: Self.syncsWithICloud)
        #else
        NewMemoryRequest.shared.handleMacRequests { [weak self] in self?.showMacCapture() }
        #endif
        driveBackupQuery.searchScopes = [NSMetadataQueryUbiquitousDocumentsScope]
        driveBackupQuery.predicate = NSPredicate(format: "%K LIKE %@", NSMetadataItemFSNameKey, "Mindrop-*.mindropbackup")
        let discoveryEvents: [Notification.Name] = [.NSMetadataQueryDidFinishGathering, .NSMetadataQueryDidUpdate]
        driveBackupObservers = discoveryEvents.map { name in
            NotificationCenter.default.addObserver(forName: name, object: driveBackupQuery, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.refreshDriveBackups() }
            }
        }
        // Started here as well as by the first screen: a push from iCloud can launch the
        // app in the background, where no screen appears to start it.
        Task { await start() }
        // Save to Mindrop writes through a repository of its own; the app may be on screen
        // (Siri over it, or Shortcuts beside it in Split View), so catch up straight away.
        Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: SaveMemoryIntent.didSave) {
                self?.refresh()
            }
        }
        Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: .CKAccountChanged) {
                self?.cloudBackups.accountDidChange()
            }
        }
        Task { [weak self] in
            for await _ in NotificationCenter.default.notifications(named: NSNotification.Name.NSUbiquityIdentityDidChange) {
                await self?.restartDriveDiscovery()
            }
        }
    }

    isolated deinit {
        previewPreparationTask?.cancel()
        for observer in driveBackupObservers {
            NotificationCenter.default.removeObserver(observer)
        }
        driveBackupQuery.stop()
    }

    /// What was asked of Apple Intelligence this launch. Debug builds only: it holds
    /// keywords and the start of each value.
    #if DEBUG
    let categorizationLog: CategorizationLog? = CategorizationLog()
    #else
    let categorizationLog: CategorizationLog? = nil
    #endif

    private var repository: MemoryRepository? {
        guard case .ready(let repository) = phase else { return nil }
        return repository
    }

    func start() async {
        guard case .loading = phase else { return }
        do {
            #if os(macOS) && DEBUG
            if Self.usesScreenshotDemo {
                let repository = try Self.makeScreenshotRepository()
                phase = .ready(repository)
                await repository.resumeSpotlightSync()
                return
            }
            Task { try? await CoreSpotlightIndexer(domainIdentifier: Self.screenshotSpotlightDomain).removeAll() }
            #endif
            guard let container = AppGroup.containerURL else { throw MemoryStoreError.appGroupUnavailable }
            memoryFileURL = container.appending(path: AppGroup.memoriesFileName)
            let folders = MemoryFolders(url: container.appending(path: "folders.json"))
            try? folders.load()
            let stack = MemoryStack(url: container.appending(path: "stack.json"))
            try? stack.load()
            let repository = try MemoryRepository.live(
                categorizer: AppleIntelligenceCategorizer(log: categorizationLog),
                spotlightExtras: Self.spotlightExtras,
                folders: folders,
                stack: stack
            )
            #if os(iOS)
            repository.observe { [weak repository, stackWidgetPublisher, watchLink] event in
                guard case .stackContentChanged = event, let repository else { return }
                let snapshot = StackWidgetSnapshot(
                    records: repository.stackMemories.map(StackWidgetSnapshot.Record.init(memory:))
                )
                stackWidgetPublisher.publish(snapshot)
                watchLink.setStackSnapshot(snapshot)
            }
            #endif
            try repository.load()
            #if os(macOS)
            try? repository.importMacShares()
            #endif
            try? repository.purge()
            // Show the list first: reconciling the Spotlight index can take seconds.
            phase = .ready(repository)
            preparePreviews(in: repository)
            startCloudSync(for: repository)
            // Registered only now: what loading and purging changed is sent once sync starts.
            repository.observe { [weak self] event in
                guard case .changed(let change) = event, change.isLocal else { return }
                self?.cloudSync?.sendLocalChanges()
                self?.refreshDriveBackups()
            }
            if canRecoverDriveBackup { refreshDriveBackups() }
            #if os(iOS)
            watchLink.deliver { [weak self] memory in self?.takeFromWatch(memory) }
            #endif
            repository.categorizePending()
            await repository.resumeSpotlightSync()
        } catch {
            phase = .failed(String(describing: error))
        }
    }

    #if os(macOS)
    func showMacCapture(details: String = "", folderID: UUID = MemoryFolders.generalID) {
        if let repository {
            macCapture.show(repository: repository, details: details, folderID: folderID)
            return
        }
        Task {
            await start()
            if let repository {
                macCapture.show(repository: repository, details: details, folderID: folderID)
            }
        }
    }

    func showMacCaptureFromClipboard() {
        let text = NSPasteboard.general.string(forType: .string) ?? ""
        showMacCapture(details: text)
    }

    func importMacShares() {
        #if DEBUG
        guard !Self.usesScreenshotDemo else { return }
        #endif
        try? repository?.importMacShares()
    }

    func clearSpotlightHighlight() {
        spotlightHighlight = nil
    }
    #endif

    func refreshOnActivation() {
        refresh(checksDriveBackup: true)
        if let repository { preparePreviews(in: repository) }
    }

    private func preparePreviews(in repository: MemoryRepository) {
        previewPreparationTask?.cancel()
        previewPreparationTask = Task(priority: .utility) {
            async let links: Void = LinkPreview.prepareMissing(in: repository)
            async let media: Void = MediaLookup.prepare(in: repository)
            _ = await (links, media)
        }
    }

    /// Picks up memories the share extension added while the app was in the background,
    /// and categorises them, since the extension does not. Also where expired memories
    /// past their 7 days are deleted for good.
    func refresh(checksDriveBackup: Bool = false) {
        try? repository?.load()
        #if os(macOS)
        importMacShares()
        #endif
        try? repository?.purge()
        repository?.categorizePending()
        cloudSync?.sendLocalChanges()
        Task {
            await cloudSync?.fetchChanges()
            if checksDriveBackup { refreshDriveBackups() }
        }
    }

    func refreshDriveBackups() {
        #if os(macOS) && DEBUG
        guard !Self.usesScreenshotDemo else { return }
        #endif
        guard let repository else { return }
        guard driveBackupTask == nil else {
            driveBackupRefreshRequested = true
            return
        }
        driveBackupTask = Task {
            defer {
                driveBackupTask = nil
                if driveBackupRefreshRequested {
                    driveBackupRefreshRequested = false
                    if !Task.isCancelled { refreshDriveBackups() }
                }
            }
            do {
                guard try await driveBackup.prepareDiscovery(automaticBackupsEnabled: Preference.makesAutomaticDriveBackups),
                      !Task.isCancelled else { return }
                if !driveBackupQuery.isStarted || driveBackupQuery.isStopped {
                    if !driveBackupQuery.start() { backupLog.error("Couldn't start the iCloud Drive backup query") }
                    return
                }
                guard !driveBackupQuery.isGathering else { return }
                try await checkDriveBackups(for: repository)
            } catch DriveBackupError.driveUnavailable {
                // Drive is disabled or the user is signed out. An identity change or activation retries.
            } catch is CancellationError {
                return
            } catch {
                backupLog.error("Checking iCloud Drive backups failed: \(error.localizedDescription)")
            }
        }
    }

    private func restartDriveDiscovery() async {
        driveBackupQuery.stop()
        let previous = driveBackupTask
        previous?.cancel()
        await previous?.value
        refreshDriveBackups()
    }

    private var canRecoverDriveBackup: Bool {
        guard let memoryFileURL, repository?.memories.isEmpty == true else { return false }
        // An empty file is still a library. In particular, deleting every memory must
        // never trigger a restore on this installation.
        return !FileManager.default.fileExists(atPath: memoryFileURL.path)
    }

    private func checkDriveBackups(for repository: MemoryRepository) async throws {
        var checkedForNewBackup = false
        for _ in 0..<12 {
            try Task.checkCancellation()
            let discovered = discoveredDriveBackups()
            if Preference.makesAutomaticDriveBackups, !checkedForNewBackup {
                checkedForNewBackup = try await backUpOrRecover(repository, discovered: discovered)
            }
            if checkedForNewBackup || !Preference.makesAutomaticDriveBackups {
                try await driveBackup.prune(discovered: discovered)
                if try await driveBackup.status().uploadPending == false { return }
            }
            try await Task.sleep(for: .seconds(5))
        }
    }

    /// Returns false while a fresh installation is waiting for a download or its key.
    private func backUpOrRecover(_ repository: MemoryRepository, discovered: [URL]) async throws -> Bool {
        if canRecoverDriveBackup {
            do {
                let result = try await driveBackup.latestBackup(discovered: discovered)
                try Task.checkCancellation()
                guard Preference.makesAutomaticDriveBackups else { return false }
                if canRecoverDriveBackup {
                    switch result {
                    case .ready(let snapshot):
                        try repository.recoverDriveBackup(snapshot)
                        return true
                    case .downloading:
                        return false
                    case .notFound:
                        // A library with only custom folders can still be backed up.
                        guard !repository.folders.custom.isEmpty else { return true }
                    }
                }
            } catch DriveBackupError.keyUnavailable {
                // Keychain can catch up after the file has downloaded.
                return false
            }
        }

        let library = try repository.driveBackupLibrary()
        try await driveBackup.create(library: library, automatically: true, discovered: discovered)
        return true
    }

    private func discoveredDriveBackups() -> [URL] {
        driveBackupQuery.disableUpdates()
        defer { driveBackupQuery.enableUpdates() }
        return driveBackupQuery.results.compactMap { result in
            (result as? NSMetadataItem)?.value(forAttribute: NSMetadataItemURLKey) as? URL
        }
    }

    /// On unless the user turned it off in Settings.
    private static var syncsWithICloud: Bool {
        UserDefaults.standard.object(forKey: Preference.syncsWithICloud) as? Bool ?? true
    }

    /// Follows the Settings switch, here and on the Apple Watch.
    func syncPreferenceChanged() {
        if Self.syncsWithICloud { cloudSync?.start() } else { cloudSync?.stop() }
        #if os(iOS)
        watchLink.setSyncsWithICloud(Self.syncsWithICloud)
        #endif
    }

    #if os(iOS)
    /// A memory saved on the Apple Watch, taken in like one synced from another device:
    /// filed, indexed and categorised. It may have come through iCloud already, in which
    /// case nothing changes. Sent on to iCloud, since it may have come only from the watch.
    private func takeFromWatch(_ memory: Memory) {
        guard let repository else { return }
        do {
            try repository.applyRemote([memory], deletedIDs: [])
        } catch {
            // The watch has already let go of it; it stays lost only if storage is broken,
            // which the list would show anyway.
            return
        }
        cloudSync?.sendLocalChanges()
    }
    #endif

    private func startCloudSync(for repository: MemoryRepository) {
        guard let cloudSync = try? CloudSync.live(repository: repository) else { return }
        self.cloudSync = cloudSync
        // Lets iCloud wake the app when another device changes something.
        #if os(macOS)
        NSApplication.shared.registerForRemoteNotifications()
        #else
        UIApplication.shared.registerForRemoteNotifications()
        #endif
        if Self.syncsWithICloud { cloudSync.start() }
    }

    /// Opens the memory behind a tapped Spotlight result, without animating in from
    /// the list first, so the detail screen is what the user sees. "Search in Mindrop"
    /// goes back to the list, searching for what was typed.
    func open(activity: NSUserActivity, usesSplitLibrary: Bool = false) {
        #if DEBUG
        lastSpotlightActivity = (activity.activityType, (activity.userInfo ?? [:]).keys.map { "\($0)" }.sorted())
        #endif
        switch SpotlightRouter.destination(activityType: activity.activityType, userInfo: activity.userInfo) {
        case .memory(let id, let query):
            var transaction = Transaction()
            transaction.disablesAnimations = true
            withTransaction(transaction) {
                path = [.memory(id)]
            }
            spotlightHighlight = query.map { (id, $0) }
        case .search(let query):
            path = usesSplitLibrary ? [.search] : []
            pendingSearch = query
        case nil:
            break
        }
    }

    /// What was typed in Spotlight, if the memory was opened from there with it.
    func highlight(for memoryID: UUID) -> String? {
        spotlightHighlight?.memoryID == memoryID ? spotlightHighlight?.query : nil
    }

    /// What only the app can give Spotlight, also used by Save to Mindrop. Locating addresses is a Debug-only
    /// experiment: it sends them to Apple Maps.
    static var spotlightExtras: SpotlightExtras {
        #if DEBUG
        SpotlightExtras(categoryIcons: SpotlightIcons.make(), locate: { await AddressLocator.shared.locate($0) })
        #else
        SpotlightExtras(categoryIcons: SpotlightIcons.make())
        #endif
    }
}
