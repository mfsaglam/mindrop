import Foundation
import MindropDomain
import Observation

/// The single owner of memories: stores them, and announces every change it makes.
///
/// What follows a change lives elsewhere and subscribes to `observe`: Spotlight
/// (`SpotlightUpdater`), the categorizer (`MemoryCategorization`), and in the app iCloud
/// sync, Drive backups, widgets and the Apple Watch. Reading the library is `LibraryQuery`;
/// merging backups is `BackupMerge`.
///
/// Used by the app and, for saving, by the share extension. Not by the Apple Watch, which
/// keeps no library and runs as far back as watchOS 9.
@available(watchOS 10.0, *)
@MainActor
@Observable
public final class MemoryRepository {
    /// Most recently touched first.
    public private(set) var memories: [Memory] = [] {
        didSet { observers.send(.stackContentChanged) }
    }

    public let folders: MemoryFolders
    private let stack: MemoryStack
    private let store: MemoryStore
    private let now: @Sendable () -> Date

    @ObservationIgnored private let observers = MemoryRepositoryObservers()
    @ObservationIgnored private let spotlight: SpotlightUpdater
    @ObservationIgnored private let categorization: MemoryCategorization?

    public init(
        store: MemoryStore,
        synchronizer: SpotlightSynchronizer,
        categorizer: (any MemoryCategorizing)? = nil,
        folders: MemoryFolders = MemoryFolders(),
        stack: MemoryStack = MemoryStack(),
        now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.folders = folders
        self.stack = stack
        self.store = store
        self.now = now
        synchronizer.isInStack = { [weak stack] id in stack?.contains(id) ?? false }
        let spotlight = SpotlightUpdater(synchronizer: synchronizer)
        let categorization = categorizer.map(MemoryCategorization.init(categorizer:))
        self.spotlight = spotlight
        self.categorization = categorization
        categorization?.target = self
        _ = observers.add { event in
            guard case .changed(let change) = event else { return }
            spotlight.follow(change)
            categorization?.follow(change)
        }
        folders.onLocalChange = { [weak self] in self?.publish(.library) }
    }

    // MARK: - Following changes

    /// Calls `handler` after every change, on the main actor, in registration order.
    @discardableResult
    public func observe(_ handler: @escaping (MemoryRepositoryEvent) -> Void) -> MemoryRepositoryObservation {
        observers.add(handler)
    }

    private func publish(_ change: MemoryChange) {
        observers.send(.changed(change))
    }

    /// The most recent background indexing work. Exposed so callers that must not
    /// outlive it — and tests — can wait for Spotlight to settle.
    public var indexingTask: Task<Void, Never>? { spotlight.task }

    /// The categorisation pass in progress, if any. Exposed for the same reason as
    /// `indexingTask`.
    public var categorizationTask: Task<Void, Never>? { categorization?.task }

    // MARK: - Loading

    /// Re-reads storage. Called at launch and when returning to the foreground, since
    /// the share extension may have added memories in the meantime.
    public func load() throws {
        memories = try store.load().sorted(by: Self.isOrderedBefore)
    }

    #if os(macOS)
    public func importMacShares() throws {
        try importMacShares(from: MacShareInbox.file())
    }

    func importMacShares(from inbox: CoordinatedFile) throws {
        var imported: [Memory] = []
        defer {
            if !imported.isEmpty { publish(MemoryChange(saved: imported)) }
        }
        try MacShareInbox.drain(from: inbox) { pending in
            var additions: [Memory] = []
            let updated = try store.update { stored in
                var knownIDs = Set(stored.map(\.id))
                additions = pending.filter { knownIDs.insert($0.id).inserted }
                guard !additions.isEmpty else { return nil }
                return (stored + additions).sorted(by: Self.isOrderedBefore)
            }
            if let updated {
                memories = updated
                imported = additions
            }
        }
    }
    #endif

    // MARK: - Spotlight

    /// Finishes any Spotlight work left over from the last run. Call this after `load`,
    /// and never before showing the UI: talking to Core Spotlight can take seconds.
    public func resumeSpotlightSync() async {
        await spotlight.synchronizer.resume(allMemories: memories.filter { !$0.isDeleted })
    }

    /// On returning to the foreground, after `load`: gives what the share extension saved
    /// the app entity it could not attach itself.
    public func catchUpSpotlight() async {
        await spotlight.synchronizer.catchUp(allMemories: memories.filter { !$0.isDeleted })
    }

    /// Records that the user opened or copied a memory: Spotlight ranks by it.
    public func recordUse(of memory: Memory) {
        spotlight.recordUse(of: memory)
    }

    /// Checks that Spotlight holds every memory it should, and puts right what it lost.
    /// Nil if Spotlight could not be asked.
    public func checkSpotlight() async -> SpotlightCheck? {
        await spotlight.synchronizer.verify(allMemories: memories.filter { !$0.isDeleted })
    }

    /// Indexes everything again from scratch, after the Spotlight options changed.
    public func reindexSpotlight() async {
        await spotlight.synchronizer.reindexAll(memories.filter { !$0.isDeleted })
    }

    #if DEBUG
    /// Empties Spotlight without updating any record of it, as a restore would.
    public func simulateLostSpotlightIndex() async {
        await spotlight.synchronizer.simulateLostIndex()
    }
    #endif

    // MARK: - Reading

    public func memory(id: UUID) -> Memory? {
        memories.first { $0.id == id }
    }

    private var query: LibraryQuery {
        LibraryQuery(memories: memories, now: now(), folderID: folders.folderID(for:), stackIDs: stack.ids)
    }

    /// In-app filtering, newest first. An empty query and no category return every memory
    /// that has not expired or been deleted.
    public func results(
        for query: String, in category: MemoryCategory? = nil, folderID: UUID? = nil
    ) -> [Memory] {
        self.query.results(for: query, in: category, folderID: folderID)
    }

    /// Expired memories matching the query, most recently expired first. Kept apart from
    /// `results` so they can be recovered but never get in the way.
    public func expiredResults(for query: String, folderID: UUID? = nil) -> [Memory] {
        self.query.expiredResults(for: query, folderID: folderID)
    }

    /// Recently Deleted, most recently deleted first.
    public var deletedMemories: [Memory] { query.deletedMemories }

    /// The categories at least one live memory is in, in declaration order — what a
    /// filter offers.
    public var categoriesInUse: [MemoryCategory] { query.categories(in: nil) }

    public func categories(in folderID: UUID?) -> [MemoryCategory] {
        query.categories(in: folderID)
    }

    public var stackMemories: [Memory] { query.stackMemories }

    /// The memory saving `keyword` again would replace, if any.
    public func memory(withKeyword keyword: String) -> Memory? { query.memory(withKeyword: keyword) }

    public func stackCandidates(matching query: String) -> [Memory] {
        self.query.stackCandidates(matching: query)
    }

    public func isInStack(_ id: UUID) -> Bool { stack.contains(id) }

    public func isEligibleForStack(_ memory: Memory) -> Bool {
        query.isEligibleForStack(memory)
    }

    // MARK: - Creating and editing

    @discardableResult
    public func create(
        keyword: String, value: String, expiresAt: Date? = nil, isSensitive: Bool = false,
        aliases: [String] = [], folderID: UUID = MemoryFolders.generalID, addsToStack: Bool = false
    ) throws -> Memory {
        try insert(
            keyword: keyword, value: value, expiresAt: expiresAt, isSensitive: isSensitive,
            aliases: aliases, folderID: folderID, addsToStack: addsToStack
        )
    }

    /// Creates a memory and waits for Spotlight to accept it.
    ///
    /// The share extension is torn down as soon as it completes its request, so it
    /// cannot leave indexing running in the background the way the app can.
    @discardableResult
    public func createAwaitingIndex(
        keyword: String,
        value: String,
        expiresAt: Date? = nil,
        isSensitive: Bool = false
    ) async throws -> Memory {
        let memory = try insert(keyword: keyword, value: value, expiresAt: expiresAt, isSensitive: isSensitive)
        await spotlight.task?.value
        return memory
    }

    private func insert(
        keyword: String, value: String, expiresAt: Date?, isSensitive: Bool, aliases: [String] = [],
        folderID: UUID = MemoryFolders.generalID, addsToStack: Bool = false
    ) throws -> Memory {
        let memory = try Memory.make(
            keyword: keyword,
            value: value,
            now: now(),
            expiresAt: expiresAt,
            isSensitive: isSensitive,
            aliases: aliases
        )
        if addsToStack, !isEligibleForStack(memory) { throw MemoryStack.SelectionError.unavailableMemory }
        if isSensitive, folders.sharing(of: folderID) != nil { throw MemoryFolders.ValidationError.sensitiveInSharedFolder }
        let isCustom = folderID != MemoryFolders.generalID
        if isCustom { try folders.assign(memory.id, to: folderID) }
        do {
            if addsToStack { try stack.setMembership([memory.id], included: true) }
            // The share extension may have saved since the app last refreshed its list.
            let stored = try store.update { ($0 + [memory]).sorted(by: Self.isOrderedBefore) }
            if let stored { memories = stored }
        } catch {
            if addsToStack { try? stack.setMembership([memory.id], included: false) }
            if isCustom { try? folders.assign(memory.id, to: MemoryFolders.generalID) }
            throw error
        }
        publish(MemoryChange(saved: [memory]))
        return memory
    }

    /// Adds memories made elsewhere (`LibraryTransfer`) in one write, each in the folder
    /// `placements` names, General otherwise. The caller has validated them.
    package func add(_ added: [Memory], placements: [UUID: UUID]) throws {
        guard !added.isEmpty else { return }
        for (folderID, ids) in Dictionary(grouping: placements.keys, by: { placements[$0]! }) {
            try folders.assign(ids, to: folderID)
        }
        do {
            let stored = try store.update { ($0 + added).sorted(by: Self.isOrderedBefore) }
            if let stored { memories = stored }
        } catch {
            try? folders.assign(Array(placements.keys), to: MemoryFolders.generalID)
            throw error
        }
        publish(MemoryChange(saved: added))
    }

    /// Saves an edit of the text, keeping the memory's expiry and sensitivity.
    @discardableResult
    public func update(_ memory: Memory, keyword: String, value: String) throws -> Memory {
        try update(memory, keyword: keyword, value: value, expiresAt: memory.expiresAt, isSensitive: memory.isSensitive)
    }

    /// Saves an edit. Returns the stored memory, unchanged if nothing differed.
    @discardableResult
    public func update(
        _ memory: Memory,
        keyword: String,
        value: String,
        expiresAt: Date?,
        isSensitive: Bool,
        aliases: [String]? = nil
    ) throws -> Memory {
        let position = memories.firstIndex(where: { $0.id == memory.id })
        let current = position.map { memories[$0] } ?? memory
        if isSensitive, !current.isSensitive, folders.sharing(ofFolderHolding: current.id) != nil {
            throw MemoryFolders.ValidationError.sensitiveInSharedFolder
        }
        let edited = try current.updating(
            keyword: keyword,
            value: value,
            expiresAt: expiresAt,
            isSensitive: isSensitive,
            aliases: aliases,
            now: now()
        )
        guard edited != current, let position else {
            return current
        }
        var updated = memories
        updated[position] = edited
        try commit(updated)
        publish(MemoryChange(saved: [edited]))
        return edited
    }

    /// Moves a memory's expiry, or with `nil` keeps it forever. Recovering an expired
    /// memory is this with `nil`: it comes back for good, not on a new timer. Reindexed,
    /// because Spotlight drops an item at its expiry.
    public func setExpiry(_ expiresAt: Date?, for memory: Memory) throws {
        guard let current = self.memory(id: memory.id) else { return }
        try update(
            current,
            keyword: current.keyword,
            value: current.value,
            expiresAt: expiresAt,
            isSensitive: current.isSensitive
        )
    }

    /// Hides a memory's value from Spotlight, or shows it there again. Reindexed, since
    /// that is the whole point; not an edit, so the memory keeps its place in the list.
    public func setSensitive(_ isSensitive: Bool, for memory: Memory) throws {
        guard let current = self.memory(id: memory.id) else { return }
        try update(
            current,
            keyword: current.keyword,
            value: current.value,
            expiresAt: current.expiresAt,
            isSensitive: isSensitive
        )
    }

    /// Records the photo kept with a memory, or with `nil` that it has none. The file is
    /// written before and removed after, by `MemoryPhotos`. Not an edit of the text: the
    /// memory keeps its place in the list. Synced and reindexed, for Spotlight's thumbnail.
    @discardableResult
    public func setPhoto(_ photo: MemoryPhoto?, for memory: Memory) throws -> Memory? {
        // Read under the same coordination so a concurrent share save survives.
        var changed: Memory?
        let updated = try store.update { stored in
            guard let position = stored.firstIndex(where: { $0.id == memory.id }),
                  stored[position].photo != photo
            else { return nil }
            var stored = stored
            stored[position].photo = photo
            stored[position].modifiedAt = now()
            changed = stored[position]
            return stored.sorted(by: Self.isOrderedBefore)
        }
        guard let updated, let changed else { return nil }
        memories = updated
        publish(MemoryChange(saved: [changed]))
        return changed
    }

    // MARK: - Derived data

    /// Saves a derived preview without changing edit dates, Spotlight, or iCloud sync.
    public func saveLinkPreview(_ preview: MemoryLinkPreview, for original: Memory) throws {
        guard let position = memories.firstIndex(where: { $0.id == original.id }),
              memories[position].value == original.value,
              !memories[position].isSensitive, !memories[position].isDeleted,
              memories[position].linkPreview == original.linkPreview,
              memories[position].linkPreview != preview
        else { return }

        let updated = try store.update { stored in
            guard let position = stored.firstIndex(where: { $0.id == original.id }),
                  stored[position].value == original.value,
                  !stored[position].isSensitive, !stored[position].isDeleted,
                  stored[position].linkPreview == original.linkPreview
            else { return nil }
            var stored = stored
            stored[position].linkPreview = preview
            return stored
        }
        if updated != nil { memories[position].linkPreview = preview }
    }

    /// Stores a lookup result and, for a selected title, changes the value in the same write.
    /// Rechecks storage because a different process can edit the record while a lookup is running.
    @discardableResult
    public func saveMedia(_ media: MemoryMedia, for original: Memory, replacingValueWith value: String? = nil) throws -> Memory? {
        let date = now()
        let categoryVersion = categorization?.categorizer.version
        var saved: Memory?
        var categoryChanged = false
        guard let updated = try store.update({ stored in
            guard let position = stored.firstIndex(where: { $0.id == original.id }) else { return nil }
            let current = stored[position]
            guard current.keyword == original.keyword, current.value == original.value,
                  // The JSON store encodes timestamps at whole-second precision.
                  current.updatedAt.timeIntervalSince1970.rounded(.down) == original.updatedAt.timeIntervalSince1970.rounded(.down),
                  current.media == original.media,
                  !current.isSensitive, !current.isDeleted, !current.isExpired(at: date) else { return nil }

            var next = current
            if let value, value != current.value {
                next = try current.updating(keyword: current.keyword, value: value, now: date)
            }
            next.media = media
            if case .matched = media, next.category?.source != .manual, next.category?.category != .media {
                next.category = CategoryAssignment(category: .media, source: .automatic, version: categoryVersion)
                next.modifiedAt = date
            }
            guard next != current else { return nil }
            categoryChanged = next.category != current.category
            saved = next
            var updated = stored
            updated[position] = next
            return next.value == current.value ? updated : updated.sorted(by: Self.isOrderedBefore)
        }), let saved else { return nil }

        memories = updated
        if saved.value != original.value {
            publish(MemoryChange(saved: [saved]))
        } else if categoryChanged {
            publish(MemoryChange(recategorized: [saved]))
        }
        return saved
    }

    // MARK: - Categories

    /// Files a memory under a category the user picked, or with `nil` hands it back to
    /// the categorizer. Not an edit: the memory keeps its place in the list. Reindexed,
    /// since Spotlight shows the category's icon.
    public func setCategory(_ category: MemoryCategory?, for memory: Memory) throws {
        var stored = try store.load()
        guard let position = stored.firstIndex(where: { $0.id == memory.id }) else { return }
        stored[position].category = category.map { CategoryAssignment(category: $0, source: .manual) }
        stored[position].modifiedAt = now()
        try commit(stored)
        publish(MemoryChange(recategorized: [stored[position]]))
        if category == nil { categorization?.retry(stored[position]) }
    }

    /// Drops every automatic category and categorises everything again. Manual choices
    /// stay. For trying out a changed prompt without bumping the categorizer version.
    public func resetAutomaticCategories() throws {
        var stored = try store.load()
        for position in stored.indices where stored[position].category?.source == .automatic {
            stored[position].category = nil
            stored[position].modifiedAt = now()
        }
        try commit(stored)
        publish(MemoryChange())
        categorization?.retryAll()
    }

    /// Categorises every memory that has no category yet, or one from an older categorizer.
    /// Cheap to call often: it does nothing without a categorizer, and coalesces with a
    /// pass already running.
    public func categorizePending() {
        categorization?.categorizePending()
    }

    // MARK: - Deleting

    /// Deletes for good every memory past its retention: expired more than 7 days ago, or
    /// in Recently Deleted for more than 30 days. Call at launch and on returning to the
    /// foreground.
    public func purge() throws {
        let now = now()
        try deletePermanently(ids: memories.filter { $0.isDueForDeletion(at: now) }.map(\.id))
    }

    /// Moves memories to Recently Deleted: out of the list and out of Spotlight, and
    /// deleted for good 30 days later unless recovered.
    public func delete(ids: [UUID]) throws {
        let doomed = Set(ids)
        guard !doomed.isEmpty else { return }
        try moveToRecentlyDeleted { _, _ in doomed }
    }

    @discardableResult
    private func moveToRecentlyDeleted(_ selection: ([Memory], Date) -> Set<UUID>) throws -> Int {
        let now = now()
        var moved: [UUID] = []
        // Read and write under the same coordination so a concurrent share save survives.
        let updated = try store.update { stored in
            let doomed = selection(stored, now)
            var updated = stored
            for position in updated.indices where doomed.contains(updated[position].id) && !updated[position].isDeleted {
                updated[position].deletedAt = now
                updated[position].modifiedAt = now
                moved.append(updated[position].id)
            }
            return moved.isEmpty ? nil : updated.sorted(by: Self.isOrderedBefore)
        }
        guard let updated else { return 0 }
        memories = updated
        publish(MemoryChange(removedIDs: moved))
        return moved.count
    }

    /// Brings a memory back from Recently Deleted, into Spotlight again. An expired one
    /// goes back to the Expired section.
    public func recoverDeleted(_ memory: Memory) throws {
        guard let position = memories.firstIndex(where: { $0.id == memory.id }), memories[position].isDeleted else {
            return
        }
        var updated = memories
        updated[position].deletedAt = nil
        updated[position].modifiedAt = now()
        try commit(updated)
        publish(MemoryChange(saved: [updated[position]]))
    }

    /// Deletes for good, here and, through iCloud, on every device. Recently Deleted's
    /// Delete Now, and the end of every retention.
    public func deletePermanently(ids: [UUID]) throws {
        let doomed = Set(ids)
        guard memories.contains(where: { doomed.contains($0.id) }) else { return }
        try commit(memories.filter { !doomed.contains($0.id) })
        publish(MemoryChange(removedIDs: ids))
    }

    // MARK: - Folders and the Stack

    public func move(_ memory: Memory, to folderID: UUID) throws {
        try move(ids: [memory.id], to: folderID)
    }

    /// Moves existing, non-deleted memories in one folder index update.
    public func move(ids: [UUID], to folderID: UUID) throws {
        guard !ids.isEmpty else { return }
        let selection = Set(ids)
        let movable = memories.filter { selection.contains($0.id) && !$0.isDeleted }
        guard !movable.isEmpty else { return }
        if let refusal = folders.refusal(moving: movable, to: folderID) { throw refusal }
        try folders.assign(movable.map(\.id), to: folderID)
    }

    /// Removes a custom folder and sends its memories through the usual recoverable deletion flow.
    public func deleteFolder(_ id: UUID) throws {
        try folders.remove(id) { try delete(ids: $0) }
    }

    public func setStackMembership(_ ids: [UUID], included: Bool) throws {
        if included {
            let eligible = Set(results(for: "").filter { !$0.isSensitive }.map(\.id))
            guard eligible.isSuperset(of: ids) else { throw MemoryStack.SelectionError.unavailableMemory }
        }
        let changed = Set(ids.filter { stack.contains($0) != included })
        try stack.setMembership(ids, included: included)
        observers.send(.stackContentChanged)
        publish(MemoryChange(restacked: memories.filter { changed.contains($0.id) }))
    }

    public func reorderStack(_ orderedIDs: [UUID]) throws {
        let visible = Set(stackMemories.map(\.id))
        guard orderedIDs.count == visible.count, Set(orderedIDs) == visible else {
            throw MemoryStack.SelectionError.invalidOrder
        }
        try stack.reorder(orderedIDs)
        observers.send(.stackContentChanged)
        publish(.library)
    }

    // MARK: - Backups

    /// Captures the active library, including saves from the share extension.
    public func memoriesForBackup() throws -> [Memory] {
        let now = now()
        return try store.load().compactMap { memory in
            guard !memory.isDeleted, !memory.isExpired(at: now) else { return nil }
            var copy = memory
            copy.linkPreview = nil
            copy.media = nil
            return copy
        }
    }

    #if os(iOS) || os(macOS)
    public var backupDuplicates: [BackupDuplicate] {
        backupDuplicates(in: memories, at: now())
    }

    public func deleteBackupDuplicates(_ approved: [BackupDuplicate]) throws -> Int {
        try folders.load()
        let approved = Set(approved)
        return try moveToRecentlyDeleted { stored, date in
            Set(backupDuplicates(in: stored, at: date).filter(approved.contains).map(\.id))
        }
    }

    private func backupDuplicates(in stored: [Memory], at date: Date) -> [BackupDuplicate] {
        BackupMerge.duplicates(in: stored, at: date, folderID: folders.folderID(for:)) { id in
            if folders.folderID(for: id) != MemoryFolders.generalID { return 0 }
            return folders.placements[id] != nil || stack.contains(id) ? 1 : 2
        }
    }

    public func driveBackupLibrary() throws -> DriveBackupLibrary {
        try folders.load()
        let memories = try memoriesForBackup()
        let members = Dictionary(grouping: memories.map(\.id), by: folders.folderID(for:))
        let folders = folders.custom.map { folder in
            DriveBackupLibrary.Folder(id: folder.id, name: folder.name, memoryIDs: members[folder.id] ?? [])
        }
        return DriveBackupLibrary(memories: memories, folders: folders)
    }

    /// First-install recovery keeps the original IDs so iCloud Sync can match its records.
    public func recoverDriveBackup(_ snapshot: DriveBackupSnapshot) throws {
        let now = now()
        let active = snapshot.library.memories.filter { !$0.isDeleted && !$0.isExpired(at: now) }
        let updated = try store.update { stored in
            guard stored.isEmpty else { return nil }
            let ids = Dictionary(uniqueKeysWithValues: active.map { ($0.id, $0.id) })
            try folders.restore(snapshot.library.folders, memoryIDs: ids)
            return active.sorted(by: Self.isOrderedBefore)
        }
        finishBackupRestore(updated, restored: active)
    }

    /// Restores missing entries by ID and adds older versions of existing entries as copies.
    @discardableResult
    public func restoreDriveBackup(_ snapshot: DriveBackupSnapshot) throws -> Int {
        let library = snapshot.library
        let backup = MemoryBackup(id: snapshot.id, createdAt: snapshot.createdAt, memoryCount: library.memories.count)

        var restored: [Memory] = []
        let now = now()
        let previousDefinitions = folders.definitions
        let previousPlacements = folders.placements
        let updated = try store.update { stored in
            restored = BackupMerge.restoredMemories(
                from: library.memories, in: backup, alongside: stored, now: now, keepingMissingIDs: true
            )
            guard !library.folders.isEmpty else {
                return restored.isEmpty ? nil : (stored + restored).sorted(by: Self.isOrderedBefore)
            }
            let active = (stored + restored).filter { !$0.isDeleted && !$0.isExpired(at: now) }
            let destinations = BackupMerge.driveDestinations(of: library, in: backup, active: active, now: now)
            try folders.restore(library.folders, memoryIDs: destinations, restoredFolderID: backup.restoredID(for:))
            return restored.isEmpty ? nil : (stored + restored).sorted(by: Self.isOrderedBefore)
        }
        finishBackupRestore(updated, restored: restored)
        if updated == nil, previousDefinitions != folders.definitions || previousPlacements != folders.placements {
            publish(.library)
        }
        return restored.count
    }
    #endif

    /// Restores earlier or missing entries as copies, preserving the current library.
    @discardableResult
    public func restore(_ snapshot: [Memory], from backup: MemoryBackup) throws -> Int {
        var restored: [Memory] = []
        let updated = try store.update { stored in
            restored = BackupMerge.restoredMemories(from: snapshot, in: backup, alongside: stored, now: now())
            guard !restored.isEmpty else { return nil }
            return (stored + restored).sorted(by: Self.isOrderedBefore)
        }
        finishBackupRestore(updated, restored: restored)
        return restored.count
    }

    private func finishBackupRestore(_ updated: [Memory]?, restored: [Memory]) {
        guard let updated else { return }
        memories = updated
        publish(MemoryChange(saved: restored))
    }

    // MARK: - Storage

    private func commit(_ updated: [Memory]) throws {
        let sorted = updated.sorted(by: Self.isOrderedBefore)
        try store.save(sorted)
        memories = sorted
    }

    private static func isOrderedBefore(_ lhs: Memory, _ rhs: Memory) -> Bool {
        if lhs.updatedAt != rhs.updatedAt { return lhs.updatedAt > rhs.updatedAt }
        return lhs.keyword.localizedCaseInsensitiveCompare(rhs.keyword) == .orderedAscending
    }
}

// MARK: - Categorisation

@available(watchOS 10.0, *)
extension MemoryRepository: CategorizationTarget {
    /// Stores an automatic category, unless the memory changed while the model was
    /// thinking. Reads storage first so it cannot overwrite what the share extension
    /// saved in the meantime.
    func applyAutomaticCategory(_ category: MemoryCategory, version: Int, to original: Memory) throws {
        var stored = try store.load()
        guard let position = stored.firstIndex(where: { $0.id == original.id }),
              stored[position].keyword == original.keyword, stored[position].value == original.value,
              stored[position].needsCategory(categorizerVersion: version)
        else { return }
        stored[position].category = CategoryAssignment(category: category, source: .automatic, version: version)
        stored[position].modifiedAt = now()
        try commit(stored)
        publish(MemoryChange(recategorized: [stored[position]]))
    }
}

// MARK: - Folders shared with this account

@available(watchOS 10.0, *)
extension MemoryRepository: SharedFolderLibrary {
    package func joinFolder(_ id: UUID, named name: String) throws {
        try folders.join(id, named: name)
    }

    @discardableResult
    package func applyShared(_ remote: [(memory: Memory, folderID: UUID)], removedIDs: [UUID]) throws -> [UUID: Memory] {
        let result = try applyRemote(remote.map(\.memory), deletedIDs: removedIDs)
        let byFolder = Dictionary(grouping: remote, by: \.folderID)
        for (folderID, members) in byFolder {
            let moving = members.map(\.memory.id).filter { folders.folderID(for: $0) != folderID }
            if !moving.isEmpty { try folders.assign(moving, to: folderID) }
        }
        return result
    }

    @discardableResult
    package func leaveFolder(_ id: UUID, memberIDs: [UUID] = []) throws -> [UUID] {
        let known = Set(memberIDs)
        let members = memories.filter { known.contains($0.id) || folders.placements[$0.id]?.value == id }.map(\.id)
        if !members.isEmpty { try applyRemote([], deletedIDs: members) }
        try folders.leave(id)
        return members
    }
}

// MARK: - iCloud sync

@available(watchOS 10.0, *)
extension MemoryRepository: CloudSyncLibrary {
    public func sharedFolder(holding memoryID: UUID) -> (id: UUID, sharing: FolderSharing)? {
        let folderID = folders.folderID(for: memoryID)
        return folders.sharing(of: folderID).map { (folderID, $0) }
    }

    public var ownedSharedFolders: [UUID: String] {
        Dictionary(uniqueKeysWithValues: folders.custom.filter { $0.sharing == .owner }.map { ($0.id, $0.name) })
    }

    public func setSharing(_ sharing: FolderSharing?, forFolder folderID: UUID) throws {
        try folders.setSharing(sharing, for: folderID)
    }

    /// Takes in what iCloud sent: changed memories, merged with this device's own version
    /// (`Memory.merged`), and memories deleted for good elsewhere. Returns what is now
    /// stored for each changed id. Reported as a change that is not local.
    @discardableResult
    public func applyRemote(_ remote: [Memory], deletedIDs: [UUID]) throws -> [UUID: Memory] {
        // From storage, so a save from the share extension is merged, not overwritten.
        var stored = try store.load()
        var result: [UUID: Memory] = [:]
        var changed: [Memory] = []
        for incoming in remote {
            if let position = stored.firstIndex(where: { $0.id == incoming.id }) {
                let merged = Memory.merged(local: stored[position], remote: incoming)
                if merged != stored[position] {
                    stored[position] = merged
                    changed.append(merged)
                }
                result[incoming.id] = merged
            } else {
                stored.append(incoming)
                changed.append(incoming)
                result[incoming.id] = incoming
            }
        }
        let doomed = Set(deletedIDs)
        let removed = stored.filter { doomed.contains($0.id) }.map(\.id)
        stored.removeAll { doomed.contains($0.id) }
        guard !changed.isEmpty || !removed.isEmpty else { return result }

        try commit(stored)
        publish(MemoryChange(
            isLocal: false,
            saved: changed,
            removedIDs: changed.filter(\.isDeleted).map(\.id) + removed
        ))
        return result
    }

    package var libraryRevisions: [LibraryRecordID: LibraryRecordRevision] {
        var revisions: [LibraryRecordID: LibraryRecordRevision] = [:]
        for (id, change) in folders.definitions {
            revisions[.init(kind: .folder, uuid: id)] = LibraryRecord.folder(change).revision
        }
        for (id, change) in folders.placements {
            revisions[.init(kind: .placement, uuid: id)] = LibraryRecord.placement(change).revision
        }
        for (id, change) in stack.positions {
            revisions[.init(kind: .stack, uuid: id)] = LibraryRecord.stack(change).revision
        }
        return revisions
    }

    package func libraryRecord(for id: LibraryRecordID) -> LibraryRecord? {
        switch id.kind {
        case .folder: folders.definitions[id.uuid].map(LibraryRecord.folder)
        case .placement: folders.placements[id.uuid].map(LibraryRecord.placement)
        case .stack: stack.positions[id.uuid].map(LibraryRecord.stack)
        }
    }

    package func applyRemoteLibrary(_ records: [LibraryRecordID: LibraryRecord]) throws {
        var definitions: [UUID: LibraryChange<LibraryFolderDetails>] = [:]
        var placements: [UUID: LibraryChange<UUID>] = [:]
        var positions: [UUID: LibraryStackPosition] = [:]
        for (id, record) in records {
            switch record {
            case .folder(let change): definitions[id.uuid] = change
            case .placement(let change): placements[id.uuid] = change
            case .stack(let change): positions[id.uuid] = change
            }
        }
        try folders.applyRemote(definitions: definitions, placements: placements)
        let previousStack = stack.positions
        try stack.applyRemote(positions)
        if stack.positions != previousStack {
            observers.send(.stackContentChanged)
            let restacked = memories.filter { memory in
                (previousStack[memory.id]?.isIncluded == true) != stack.contains(memory.id)
            }
            if !restacked.isEmpty { publish(MemoryChange(isLocal: false, restacked: restacked)) }
        }
    }
}
