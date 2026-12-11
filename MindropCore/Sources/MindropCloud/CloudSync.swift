import CloudKit
import Foundation
import MindropCore
import MindropDomain
import os

/// Keeps memories the same on every device signed in to the same iCloud account, through
/// the private database and `CKSyncEngine`.
///
/// The local file stays the source of truth: the app works the same offline, and this
/// sends what changed and takes in what other devices changed. The engine handles
/// retries, push notifications and batching; this decides what a change is and how two
/// versions of a memory become one (`Memory.merged`).
///
/// Only the app runs it. The share extension saves locally, and its memory is sent the
/// next time the app runs. Not on the Apple Watch, which only adds memories
/// (`CloudRecordUpload`) and runs as far back as watchOS 9.
@available(watchOS 10.0, *)
@MainActor
public final class CloudSync {
    nonisolated public static let containerIdentifier = CloudRecord.containerIdentifier

    let library: any CloudSyncLibrary
    /// Memories synced elsewhere, through a folder someone shares with this account
    /// (`SharedFolderSync.tracks`). Never sent to this account's own iCloud.
    public var isSyncedElsewhere: (UUID) -> Bool = { _ in false }
    /// Kept photos travel inside their memory's record.
    private let photos: (any MemoryPhotoStoring)?
    private let stateStore: CloudSyncStateStore
    let containerIdentifier: String
    private(set) var state: CloudSyncState
    private var engine: CKSyncEngine?
    private let log = Logger(subsystem: "mfsaglam.Mindrop", category: "icloud")

    public convenience init(
        repository: MemoryRepository, photos: (any MemoryPhotoStoring)? = nil, stateStore: CloudSyncStateStore,
        containerIdentifier: String = containerIdentifier
    ) {
        self.init(library: repository, photos: photos, stateStore: stateStore, containerIdentifier: containerIdentifier)
    }

    package init(
        library: any CloudSyncLibrary, photos: (any MemoryPhotoStoring)? = nil, stateStore: CloudSyncStateStore,
        containerIdentifier: String = containerIdentifier
    ) {
        self.library = library
        self.photos = photos
        self.stateStore = stateStore
        self.containerIdentifier = containerIdentifier
        self.state = (try? stateStore.load()) ?? CloudSyncState()
    }

    public static func live(repository: MemoryRepository) throws -> CloudSync {
        CloudSync(
            repository: repository, photos: try? FileMemoryPhotoStore.shared(),
            stateStore: try FileCloudSyncStateStore.shared()
        )
    }

    public var isRunning: Bool { engine != nil }

    /// Starts syncing: sends whatever changed since the last time and fetches what other
    /// devices changed. Without an iCloud account the engine waits for one.
    public func start() {
        guard engine == nil else { return }
        if state.library == nil { mutateState { $0.prepareLibrarySync() } }
        let configuration = CKSyncEngine.Configuration(
            database: CKContainer(identifier: containerIdentifier).privateCloudDatabase,
            stateSerialization: state.engineState,
            delegate: self
        )
        let engine = CKSyncEngine(configuration)
        self.engine = engine
        if state.engineState == nil {
            engine.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: CloudRecord.zoneID))])
        }
        applyLibraryInbox()
        sendLocalChanges()
    }

    /// Stops syncing. Nothing is deleted, here or in iCloud: turning it back on sends what
    /// changed in the meantime.
    public func stop() {
        guard let engine else { return }
        self.engine = nil
        Task { await engine.cancelOperations() }
    }

    /// Queues changes to memories and their library metadata. This can run inside a local
    /// file transaction and must only read the in-memory library here.
    public func sendLocalChanges() {
        guard let engine else { return }
        // A folder someone else shares lives in their iCloud, synced by `SharedFolderSync`.
        let own = library.memories.filter {
            library.sharedFolder(holding: $0.id)?.sharing != .participant && !isSyncedElsewhere($0.id)
        }
        let pending = state.pendingChanges(for: own, parent: ownedSharedFolder(holding:))
        let folders = state.pendingSharedFolders(library.ownedSharedFolders)
        var changes: [CKSyncEngine.PendingRecordZoneChange] =
            pending.saves.map { .saveRecord(CloudRecord.recordID(for: $0)) }
            + pending.deletes.map { .deleteRecord(CloudRecord.recordID(for: $0)) }
            + folders.saves.map { .saveRecord(CloudSharedFolder.recordID(for: $0)) }
            + folders.deletes.map { .deleteRecord(CloudSharedFolder.recordID(for: $0)) }
        if state.library?.inbox.isEmpty != false {
            let known = state.library?.known ?? [:]
            changes += library.libraryRevisions.compactMap { id, revision in
                known[id] == revision ? nil : .saveRecord(id.cloudID)
            }
        }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    /// Asks iCloud for changes now, rather than waiting for a push. For returning to the
    /// foreground.
    public func fetchChanges() async {
        guard let engine else { return }
        if state.library?.inbox.isEmpty == false {
            applyLibraryInbox()
            sendLocalChanges()
        }
        do {
            try await engine.fetchChanges()
        } catch {
            // The engine retries by itself; nothing to tell the user.
            log.error("Fetching changes failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    // MARK: Events

    private func handle(_ event: CKSyncEngine.Event) {
        switch event {
        case .stateUpdate(let update):
            mutateState { $0.engineState = update.stateSerialization }

        case .accountChange(let change):
            switch change.changeType {
            case .signIn, .switchAccounts:
                // A new account starts empty: everything here is sent to it.
                mutateState { $0.forgetServer() }
                engine?.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: CloudRecord.zoneID))])
                sendLocalChanges()
            case .signOut:
                // The memories stay on this device; only what iCloud had is forgotten.
                mutateState { $0.forgetServer() }
            @unknown default:
                break
            }

        case .fetchedDatabaseChanges(let changes):
            // The zone was deleted, for example from iCloud settings, or its encryption
            // keys were reset. The memories on this device are sent again.
            if changes.deletions.contains(where: { $0.zoneID == CloudRecord.zoneID }) {
                mutateState { $0.forgetServer() }
                engine?.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: CloudRecord.zoneID))])
                sendLocalChanges()
            }

        case .fetchedRecordZoneChanges(let changes):
            take(
                records: changes.modifications.map(\.record),
                deletedIDs: changes.deletions.compactMap { CloudRecord.memoryID(of: $0.recordID) },
                deletedLibraryIDs: changes.deletions.compactMap { CloudLibraryRecord.ID($0.recordID) },
                deletedRecordIDs: changes.deletions.map(\.recordID)
            )
            sendLocalChanges()

        case .sentRecordZoneChanges(let sent):
            handleSent(sent)
            sendLocalChanges()

        default:
            break
        }
    }

    /// Merges records from iCloud into the local memories. A memory whose merged version is
    /// exactly what iCloud has is in step; one that kept something of its own stays pending
    /// and is sent back.
    private func take(
        records: [CKRecord], deletedIDs: [UUID], deletedLibraryIDs: [CloudLibraryRecord.ID] = [],
        deletedRecordIDs: [CKRecord.ID] = []
    ) {
        let libraryRecords = records.compactMap { record -> (CloudLibraryRecord.ID, CloudLibrarySyncState.Received)? in
            guard let (id, value) = CloudLibraryRecord.read(record) else { return nil }
            return (id, .init(value: value, systemFields: CloudRecord.systemFields(of: record)))
        }
        if !libraryRecords.isEmpty || !deletedLibraryIDs.isEmpty {
            mutateState { state in
                var library = state.library ?? CloudLibrarySyncState()
                for (id, record) in libraryRecords { library.inbox[id] = record }
                for id in deletedLibraryIDs {
                    library.inbox[id] = nil
                    library.known[id] = nil
                    library.systemFields[id] = nil
                }
                state.library = library
            }
            applyLibraryInbox()
        }

        let sharedFolders = records.compactMap { record in CloudSharedFolder.read(record).map { (record, $0) } }
        let deletedSharedFolders = deletedRecordIDs.compactMap(CloudSharedFolder.folderID(of:))
        if !sharedFolders.isEmpty || !deletedSharedFolders.isEmpty {
            mutateState { state in
                var sharing = state.sharing ?? CloudSharingSyncState()
                for (record, folder) in sharedFolders {
                    sharing.names[folder.id] = folder.name
                    sharing.systemFields[folder.id] = CloudRecord.systemFields(of: record)
                }
                for id in deletedSharedFolders {
                    sharing.names[id] = nil
                    sharing.systemFields[id] = nil
                }
                state.sharing = sharing
            }
        }

        let incoming = records.compactMap { record -> (CKRecord, Memory)? in
            guard let memory = CloudRecord.memory(from: record) else { return nil }
            // Fetching the same server version again must not undo a pending local deletion.
            if library.memory(id: memory.id) == nil, let known = state.known[memory.id],
               CloudSyncState.isSameInstant(known, memory.modifiedAt) { return nil }
            return (record, memory)
        }
        guard !incoming.isEmpty || !deletedIDs.isEmpty else { return }
        storePhotos(of: incoming)
        let applied: [UUID: Memory]
        do {
            applied = try library.applyRemote(incoming.map(\.1), deletedIDs: deletedIDs)
        } catch {
            // Left as it is: the engine has already moved past these changes, but the next
            // change to the same memory, here or there, brings them in step again.
            log.error("Could not store \(incoming.count, privacy: .public) change(s) from iCloud")
            return
        }
        mutateState { state in
            for (record, memory) in incoming {
                state.systemFields[memory.id] = CloudRecord.systemFields(of: record)
                if applied[memory.id] == memory { state.known[memory.id] = memory.modifiedAt }
                state.setParent(CloudSharedFolder.folderID(parentOf: record), of: memory.id)
            }
            for id in deletedIDs {
                state.known[id] = nil
                state.systemFields[id] = nil
                state.sharing?.parents[id] = nil
            }
        }
    }

    private func applyLibraryInbox() {
        guard let inbox = state.library?.inbox, !inbox.isEmpty else { return }
        do {
            try library.applyRemoteLibrary(inbox.mapValues(\.value))
        } catch {
            log.error("Could not store library metadata from iCloud")
            return
        }
        mutateState { state in
            for (id, record) in inbox {
                state.library?.known[id] = record.value.revision
                state.library?.systemFields[id] = record.systemFields
                state.library?.inbox[id] = nil
            }
        }
    }

    private func handleSent(_ sent: CKSyncEngine.Event.SentRecordZoneChanges) {
        mutateState { state in
            var library = state.library ?? CloudLibrarySyncState()
            for record in sent.savedRecords {
                if let (id, value) = CloudLibraryRecord.read(record) {
                    library.systemFields[id] = CloudRecord.systemFields(of: record)
                    library.known[id] = value.revision
                    continue
                }
                if let folder = CloudSharedFolder.read(record) {
                    var sharing = state.sharing ?? CloudSharingSyncState()
                    sharing.names[folder.id] = folder.name
                    sharing.systemFields[folder.id] = CloudRecord.systemFields(of: record)
                    state.sharing = sharing
                    continue
                }
                guard let id = CloudRecord.memoryID(of: record.recordID) else { continue }
                state.systemFields[id] = CloudRecord.systemFields(of: record)
                state.known[id] = record["modifiedAt"] as? Date
                state.setParent(CloudSharedFolder.folderID(parentOf: record), of: id)
            }
            for recordID in sent.deletedRecordIDs {
                if let folderID = CloudSharedFolder.folderID(of: recordID) {
                    state.sharing?.names[folderID] = nil
                    state.sharing?.systemFields[folderID] = nil
                    continue
                }
                guard let id = CloudRecord.memoryID(of: recordID) else { continue }
                state.known[id] = nil
                state.systemFields[id] = nil
                state.sharing?.parents[id] = nil
            }
            // Already gone from iCloud, which is what was wanted.
            for (recordID, error) in sent.failedRecordDeletes where error.code == .unknownItem {
                if let folderID = CloudSharedFolder.folderID(of: recordID) {
                    state.sharing?.names[folderID] = nil
                    state.sharing?.systemFields[folderID] = nil
                    continue
                }
                guard let id = CloudRecord.memoryID(of: recordID) else { continue }
                state.known[id] = nil
                state.systemFields[id] = nil
                state.sharing?.parents[id] = nil
            }
            state.library = library
        }

        for failure in sent.failedRecordSaves {
            let recordID = failure.record.recordID
            let memoryID = CloudRecord.memoryID(of: recordID)
            let libraryID = CloudLibraryRecord.ID(recordID)
            if let folderID = CloudSharedFolder.folderID(of: recordID) {
                // Saved first by another of this account's devices: send the name on top.
                mutateState { $0.sharing?.systemFields[folderID] = nil; $0.sharing?.names[folderID] = nil }
                if failure.error.code == .serverRecordChanged, let server = failure.error.serverRecord {
                    mutateState { $0.sharing?.systemFields[folderID] = CloudRecord.systemFields(of: server) }
                }
                engine?.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
                continue
            }
            guard memoryID != nil || libraryID != nil else { continue }
            switch failure.error.code {
            case .serverRecordChanged:
                // Another device saved first. Merge with its version; whatever this device
                // keeps of its own stays pending and is sent on top of the server's record.
                if let serverRecord = failure.error.serverRecord {
                    take(records: [serverRecord], deletedIDs: [])
                }
            case .zoneNotFound:
                engine?.state.add(pendingDatabaseChanges: [.saveZone(CKRecordZone(zoneID: CloudRecord.zoneID))])
                forgetSystemFields(memoryID: memoryID, libraryID: libraryID)
                engine?.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
            case .unknownItem:
                // Deleted from iCloud in the meantime. Kept: an edit here outweighs a
                // deletion elsewhere, and is saved as a new record.
                forgetSystemFields(memoryID: memoryID, libraryID: libraryID)
                engine?.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
            default:
                // Network trouble, rate limits and the like are retried by the engine.
                log.error("Saving to iCloud failed: \(failure.error.code.rawValue, privacy: .public)")
            }
        }
    }

    private func forgetSystemFields(memoryID: UUID?, libraryID: CloudLibraryRecord.ID?) {
        mutateState { state in
            if let memoryID { state.systemFields[memoryID] = nil }
            if let libraryID { state.library?.systemFields[libraryID] = nil }
        }
    }

    /// The record to send for a pending save, or nil if the memory is gone, in which case
    /// the save is dropped.
    private func record(for recordID: CKRecord.ID) -> CKRecord? {
        if let id = CloudLibraryRecord.ID(recordID) { return libraryRecord(for: id) }
        if let folderID = CloudSharedFolder.folderID(of: recordID) { return sharedFolderRecord(for: folderID) }
        guard let id = CloudRecord.memoryID(of: recordID), let memory = library.memory(id: id) else {
            engine?.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
            return nil
        }
        let record = state.systemFields[id].flatMap(CloudRecord.record(fromSystemFields:))
            ?? CKRecord(recordType: CloudRecord.recordType, recordID: recordID)
        CloudRecord.fill(record, from: memory, photoData: memory.photo.flatMap { photos?.data(for: $0.id) })
        record.parent = CloudSharedFolder.parent(for: ownedSharedFolder(holding: id), in: recordID.zoneID)
        return record
    }

    /// The folder this account shares that holds the memory, if it is in one.
    private func ownedSharedFolder(holding memoryID: UUID) -> UUID? {
        guard let folder = library.sharedFolder(holding: memoryID), folder.sharing == .owner else { return nil }
        return folder.id
    }

    private func sharedFolderRecord(for folderID: UUID) -> CKRecord? {
        let recordID = CloudSharedFolder.recordID(for: folderID)
        guard let name = library.ownedSharedFolders[folderID] else {
            engine?.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
            return nil
        }
        let record = state.sharing?.systemFields[folderID].flatMap(CloudRecord.record(fromSystemFields:))
            ?? CKRecord(recordType: CloudSharedFolder.recordType, recordID: recordID)
        CloudSharedFolder.fill(record, name: name)
        return record
    }

    /// Writes the photos that arrived before their memories are stored, so a memory never
    /// names a photo that is not on disk. One already here is not written again; one that
    /// ends up unused is cleared out by `MemoryPhotos`.
    private func storePhotos(of incoming: [(CKRecord, Memory)]) {
        guard let photos else { return }
        for (record, memory) in incoming {
            guard let photo = memory.photo, photos.data(for: photo.id) == nil,
                  let data = CloudRecord.photoData(from: record)
            else { continue }
            try? photos.write(data, for: photo.id)
        }
    }

    private func libraryRecord(for id: CloudLibraryRecord.ID) -> CKRecord? {
        guard state.library?.inbox[id] == nil else { return nil }
        guard let value = library.libraryRecord(for: id) else {
            engine?.state.remove(pendingRecordZoneChanges: [.saveRecord(id.cloudID)])
            return nil
        }
        let record = state.library?.systemFields[id].flatMap(CloudRecord.record(fromSystemFields:))
            ?? CKRecord(recordType: CloudLibraryRecord.recordType, recordID: id.cloudID)
        do {
            try CloudLibraryRecord.fill(record, from: value)
            return record
        } catch {
            log.error("Could not encode library metadata for iCloud")
            return nil
        }
    }

    func mutateState(_ change: (inout CloudSyncState) -> Void) {
        change(&state)
        do {
            try stateStore.save(state)
        } catch {
            log.error("Could not persist iCloud sync state")
        }
    }
}

@available(watchOS 10.0, *)
extension CloudSync: CKSyncEngineDelegate {
    public func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
        // An engine stopped by `stop` may still deliver what it was doing.
        guard syncEngine === engine else { return }
        handle(event)
    }

    public func nextRecordZoneChangeBatch(
        _ context: CKSyncEngine.SendChangesContext,
        syncEngine: CKSyncEngine
    ) async -> CKSyncEngine.RecordZoneChangeBatch? {
        let pending = syncEngine.state.pendingRecordZoneChanges.filter { context.options.scope.contains($0) }
        guard !pending.isEmpty else { return nil }
        return await CKSyncEngine.RecordZoneChangeBatch(pendingChanges: pending) { recordID in
            await self.record(for: recordID)
        }
    }
}
