import AppIntents
import CloudKit
import MindropBackup
import MindropCloud
import MindropCore
import MindropDomain
import MindropEntities
import MindropIntents
#if os(iOS)
import MindropLiveActivity
#endif
import MindropNotifications
import MindropSaveUI
import MindropSpotlight
import SwiftUI
#if os(macOS)
import AppKit
#else
import MindropFeatures
import MindropStore
import MindropTheme
import MindropWidgetData
import UIKit
import WidgetKit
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

#if os(iOS) && DEBUG
/// A store for reviewing the support screen and the perks without Xcode's StoreKit testing.
/// Launch with `--supporter-demo` to be a supporter, or `--supporter-offer` to see the
/// screen before buying, with its price (the App Review screenshot).
private struct SupporterDemoStore: SupportPurchasing {
    var supporter: Bool
    func product() async throws -> SupportProduct? {
        SupportProduct(id: StoreKitSupportPurchasing.productID, displayName: "Mindrop Supporter", displayPrice: "$4.99")
    }
    func purchase() async throws -> SupportPurchaseOutcome { .purchased }
    func restore() async throws {}
    func isSupporter() async -> Bool { supporter }
    func supporterChanges() -> AsyncStream<Bool> { AsyncStream { _ in } }
}
#endif

@main
struct MindropApp: App {
    #if os(iOS)
    @UIApplicationDelegateAdaptor(HomeScreenActionAppDelegate.self) private var appDelegate
    @State private var session = MindropSession()
    /// Mindrop Supporter. Kept here, not in the session: started with the first screen so
    /// a refund or an approved Ask to Buy is heard while the app runs.
    @State private var support = SupportModel(
        store: Self.supportStore,
        icon: AppIcon(alternateIconName: UIApplication.shared.alternateIconName),
        setIcon: { try await UIApplication.shared.setAlternateIconName($0.alternateIconName) },
        themeChanged: { WidgetCenter.shared.reloadTimelines(ofKind: StackWidgetSnapshot.homeScreenKind) }
    )

    private static var supportStore: any SupportPurchasing {
        #if DEBUG
        let arguments = ProcessInfo.processInfo.arguments
        if arguments.contains("--supporter-demo") { return SupporterDemoStore(supporter: true) }
        if arguments.contains("--supporter-offer") { return SupporterDemoStore(supporter: false) }
        #endif
        return StoreKitSupportPurchasing()
    }
    #else
    @NSApplicationDelegateAdaptor(MacServices.self) private var appDelegate
    @State private var session = MindropSession.shared
    #endif

    var body: some Scene {
        #if os(macOS)
        // No window: on the Mac, Mindrop lives in the menu bar (`MenuBarController`).
        // Settings is the one window it opens, from the panel.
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
        #else
        WindowGroup {
            RootView(session: session)
                .environment(support)
                .task { await support.start() }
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
    @ObservationIgnored private var previewPreparationTask: Task<Void, Never>?
    private var driveBackups: DriveBackupCoordinator?
    private var expiryReminders: ExpiryReminderCoordinator?
    /// One memory on the Lock Screen and in the Dynamic Island (README "Live Activity").
    private(set) var liveMemory: LiveMemoryCoordinator?
    /// Photos kept with memories: their files, and clearing out the ones no memory names.
    private(set) var photos: MemoryPhotos?
    private(set) var cloudSync: CloudSync?
    /// Folders other people share with this account.
    private(set) var sharedFolders: SharedFolderSync?
    #if os(iOS)
    private let watchLink: WatchLink
    private let stackWidgetPublisher = StackWidgetPublisher()
    #else
    static let shared = MindropSession()
    #endif

    init() {
        #if os(iOS)
        watchLink = WatchLink(syncsWithICloud: Self.syncsWithICloud)
        #endif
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
                await self?.driveBackups?.restartDiscovery()
            }
        }
    }

    isolated deinit {
        previewPreparationTask?.cancel()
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
            let memoryFileURL = container.appending(path: AppGroup.memoriesFileName)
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
                guard let repository else { return }
                switch event {
                case .stackContentChanged:
                    let snapshot = StackWidgetSnapshot(
                        records: repository.stackMemories.map(StackWidgetSnapshot.Record.init(memory:))
                    )
                    stackWidgetPublisher.publish(snapshot)
                    watchLink.setStackSnapshot(snapshot)
                case .changed:
                    stackWidgetPublisher.publish(WidgetFolders.folders(in: repository))
                }
            }
            #endif
            try repository.load()
            #if os(iOS)
            stackWidgetPublisher.publish(WidgetFolders.folders(in: repository))
            #endif
            #if os(macOS)
            try? repository.importMacShares()
            #endif
            let photos = MemoryPhotos(repository: repository, store: try FileMemoryPhotoStore.shared())
            self.photos = photos
            try? repository.purge()
            photos.follow()
            // Show the list first: reconciling the Spotlight index can take seconds.
            phase = .ready(repository)
            // App Intents can now find memories: a tapped Spotlight result's entity among them.
            MemoryEntityLibrary.shared.connect(repository)
            // Siri's "What's my ‹gate› in Mindrop" knows the memories by name: tell it when
            // they change.
            MindropShortcuts.updateAppShortcutParameters()
            repository.observe { event in
                guard case .changed = event else { return }
                MindropShortcuts.updateAppShortcutParameters()
            }
            preparePreviews(in: repository)
            startCloudSync(for: repository)
            // Registered only now: what loading and purging changed is sent once sync starts.
            repository.observe { [weak self] event in
                guard case .changed(let change) = event, change.isLocal else { return }
                self?.cloudSync?.sendLocalChanges()
                self?.sharedFolders?.sendLocalChanges()
            }
            let driveBackups = DriveBackupCoordinator(
                repository: repository,
                photos: photos,
                store: driveBackup,
                discovery: MetadataQueryDriveDiscovery(),
                isAutomatic: { Preference.makesAutomaticDriveBackups },
                libraryFileExists: { FileManager.default.fileExists(atPath: memoryFileURL.path) }
            )
            self.driveBackups = driveBackups
            driveBackups.start()
            startExpiryReminders(for: repository)
            #if os(iOS)
            let liveMemory = LiveMemoryCoordinator(repository: repository, presenter: ActivityKitLiveMemory())
            self.liveMemory = liveMemory
            liveMemory.start()
            #endif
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
    /// New Memory in the menu bar panel, with details to start from.
    func showMacCapture(details: String = "", folderID: UUID = MemoryFolders.generalID) {
        MenuBarController.shared.showCapture(value: details)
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
        // A temporary memory in its last 8 hours goes on the Lock Screen by itself: only an
        // app on screen may start a Live Activity.
        liveMemory?.appBecameActive()
        if let repository {
            preparePreviews(in: repository)
            // What the share extension saved meanwhile gets the app entity it could not attach.
            Task { await repository.catchUpSpotlight() }
        }
    }

    private func preparePreviews(in repository: MemoryRepository) {
        previewPreparationTask?.cancel()
        previewPreparationTask = Task(priority: .utility) {
            async let links: Void = LinkPreview.prepareMissing(in: repository)
            async let media: Void = Self.lookUpMedia(in: repository)
            _ = await (links, media)
        }
    }

    /// Film and TV titles, when a TMDB connection is configured. On hold: `TMDBClient.isEnabled`
    /// is false, so `configured` is nil and this returns without a request.
    private static func lookUpMedia(in repository: MemoryRepository) async {
        guard let catalog = TMDBClient.configured else { return }
        let lookup = MediaLookup(
            repository: repository,
            catalog: catalog,
            refiner: AppleIntelligenceTitleRefiner(),
            prefetchArtwork: { await LinkPreviewArtwork.prepare(.thumbnail($0)) }
        )
        await lookup.run()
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
        sharedFolders?.sendLocalChanges()
        Task {
            await cloudSync?.fetchChanges()
            await sharedFolders?.fetchChanges()
            if checksDriveBackup { refreshDriveBackups() }
        }
    }

    /// Checks iCloud Drive backups now: after a manual backup, or on returning to the foreground.
    func refreshDriveBackups() {
        driveBackups?.refresh()
    }

    /// On unless the user turned it off in Settings.
    static var syncsWithICloud: Bool {
        UserDefaults.standard.object(forKey: Preference.syncsWithICloud) as? Bool ?? true
    }

    /// Follows the Settings switch, here and on the Apple Watch.
    /// A notification an hour before a temporary memory expires (README "Temporary
    /// memories"). A tapped reminder opens the memory; its 1 More Day and Keep Forever
    /// buttons change the expiry without opening Mindrop.
    private func startExpiryReminders(for repository: MemoryRepository) {
        let reminders = ExpiryReminderCoordinator(
            repository: repository,
            scheduler: UserNotificationReminders.shared,
            isEnabled: { Preference.remindsBeforeExpiry }
        )
        expiryReminders = reminders
        reminders.start()
        UserNotificationReminders.shared.connect { response, id in
            if response == .open {
                MemoryOpenRequest.shared.request(.memory(id))
            } else {
                try? reminders.handle(response, memoryID: id)
            }
        }
    }

    func expiryReminderPreferenceChanged() {
        expiryReminders?.refresh(askingPermission: true)
    }

    func syncPreferenceChanged() {
        if Self.syncsWithICloud {
            cloudSync?.start()
            sharedFolders?.start()
        } else {
            cloudSync?.stop()
            sharedFolders?.stop()
        }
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
        let sharedFolders = try? SharedFolderSync.live(repository: repository)
        self.sharedFolders = sharedFolders
        cloudSync.isSyncedElsewhere = { [weak sharedFolders] in sharedFolders?.tracks($0) ?? false }
        // Lets iCloud wake the app when another device changes something.
        #if os(macOS)
        NSApplication.shared.registerForRemoteNotifications()
        #else
        UIApplication.shared.registerForRemoteNotifications()
        #endif
        if Self.syncsWithICloud {
            cloudSync.start()
            sharedFolders?.start()
        }
        SharedFolderInvitation.shared.onAccept = { [weak self] metadata in
            Task { await self?.accept(metadata) }
        }
    }

    /// An invitation to someone's shared folder, opened on this device. Accepting it turns
    /// on nothing else: with iCloud sync off there is nowhere for the folder to come from.
    private func accept(_ metadata: CKShare.Metadata) async {
        guard let sharedFolders, Self.syncsWithICloud else {
            ToastCenter.shared.show(.sharedFolderNeedsSync)
            return
        }
        do {
            try await sharedFolders.accept(metadata)
            ToastCenter.shared.show(.joinedSharedFolder(metadata.share[CKShare.SystemFieldKey.title] as? String))
        } catch {
            ToastCenter.shared.show(.couldNotJoinSharedFolder)
        }
    }

    /// Opens the memory behind a tapped Spotlight result, without animating in from
    /// the list first, so the detail screen is what the user sees. "Search in Mindrop"
    /// goes back to the list, searching for what was typed.
    func open(activity: NSUserActivity, usesSplitLibrary: Bool = false) {
        #if DEBUG
        lastSpotlightActivity = (activity.activityType, (activity.userInfo ?? [:]).keys.map { "\($0)" }.sorted())
        #endif
        let destination = SpotlightRouter.destination(activityType: activity.activityType, userInfo: activity.userInfo)
        SpotlightEventLog.shared?.add(Self.logLine(for: destination))
        switch destination {
        case .memory(let id, let query):
            openMemory(id, query: query)
        case .search(let query):
            search(query, usesSplitLibrary: usesSplitLibrary)
        case nil:
            break
        }
    }

    /// A memory or a search asked for through App Intents: the entity of a tapped Spotlight
    /// result, or Spotlight's search in Mindrop.
    func open(_ destination: MemoryOpenRequest.Destination, usesSplitLibrary: Bool = false) {
        switch destination {
        case .memory(let id): openMemory(id, query: nil)
        case .search(let query): search(query, usesSplitLibrary: usesSplitLibrary)
        }
    }

    private func openMemory(_ id: UUID, query: String?) {
        var transaction = Transaction()
        transaction.disablesAnimations = true
        withTransaction(transaction) {
            path = [.memory(id)]
        }
        spotlightHighlight = query.map { (id, $0) }
    }

    private func search(_ query: String, usesSplitLibrary: Bool) {
        path = usesSplitLibrary ? [.search] : []
        pendingSearch = query
    }

    /// For the Debug log, beside the App Intents path `MemoryOpenRequest` logs.
    static func logLine(for destination: SpotlightRouter.Destination?) -> String {
        switch destination {
        case .memory(let id, let query):
            "Opened through the Spotlight item (CSSearchableItemActionType): \(id.uuidString.prefix(8))\(query.map { ", typed “\($0)”" } ?? "")"
        case .search(let query): "Search in Mindrop through the Spotlight activity: “\(query)”"
        case nil: "A Spotlight activity Mindrop could not read"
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
        SpotlightExtras(
            categoryIcons: SpotlightIcons.make(),
            locate: { await AddressLocator.shared.locate($0) },
            photoThumbnail: photoThumbnail,
            associateEntity: { MemoryEntity.associate($0, with: $1) }
        )
        #else
        SpotlightExtras(
            categoryIcons: SpotlightIcons.make(),
            photoThumbnail: photoThumbnail,
            associateEntity: { MemoryEntity.associate($0, with: $1) }
        )
        #endif
    }

    /// A kept photo, small, as a Spotlight result's thumbnail. Read off the main actor.
    private static let photoThumbnail: @Sendable (MemoryPhoto) async -> Data? = { photo in
        await Task.detached(priority: .utility) {
            (try? FileMemoryPhotoStore.shared())?.data(for: photo.id).flatMap { PhotoEncoding.thumbnail(of: $0) }
        }.value
    }
}
