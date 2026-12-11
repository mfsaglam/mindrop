import CloudKit
import Foundation
import MindropCore
import MindropDomain
import os

/// Keeps the folders other people share with this account in step, through the shared
/// database and a second `CKSyncEngine`. The owner's sync (`CloudSync`) puts a shared
/// folder's memories under its record; here they arrive as that share's records, are
/// placed in a joined folder, and every edit made here is saved back into the owner's zone.
///
/// Leaving a folder, or the owner no longer sharing it, takes it and its memories off this
/// device; nothing of the owner's is deleted.
@available(watchOS 10.0, *)
@MainActor
public final class SharedFolderSync {
    private let library: any SharedFolderLibrary
    private let photos: (any MemoryPhotoStoring)?
    private let stateStore: SharedFolderSyncStateStore
    private let containerIdentifier: String
    private var state: SharedFolderSyncState
    private var engine: CKSyncEngine?
    private let log = Logger(subsystem: "mfsaglam.Mindrop", category: "shared-folders")

    package init(
        library: any SharedFolderLibrary, photos: (any MemoryPhotoStoring)? = nil,
        stateStore: SharedFolderSyncStateStore, containerIdentifier: String = CloudRecord.containerIdentifier
    ) {
        self.library = library
        self.photos = photos
        self.stateStore = stateStore
        self.containerIdentifier = containerIdentifier
        self.state = (try? stateStore.load()) ?? SharedFolderSyncState()
    }

    public static func live(repository: MemoryRepository) throws -> SharedFolderSync {
        SharedFolderSync(
            library: repository, photos: try? FileMemoryPhotoStore.shared(),
            stateStore: try SharedFolderSyncStateStore.shared()
        )
    }

    private var container: CKContainer { CKContainer(identifier: containerIdentifier) }

    public func start() {
        guard engine == nil else { return }
        engine = CKSyncEngine(CKSyncEngine.Configuration(
            database: container.sharedCloudDatabase,
            stateSerialization: state.engineState,
            delegate: self
        ))
        sendLocalChanges()
    }

    public func stop() {
        guard let engine else { return }
        self.engine = nil
        Task { await engine.cancelOperations() }
    }

    /// Accepts an invitation opened on this device, then fetches the folder.
    public func accept(_ metadata: CKShare.Metadata) async throws {
        _ = try await container.accept(metadata)
        await fetchChanges()
    }

    public func fetchChanges() async {
        guard let engine else { return }
        do {
            try await engine.fetchChanges()
        } catch {
            log.error("Fetching shared folders failed: \(error.localizedDescription, privacy: .public)")
        }
    }

    /// Leaves a folder someone shares with this account: they keep it, and it goes from
    /// every device signed in to this account.
    public func leave(folderID: UUID) async throws {
        if let zone = state.zones[folderID]?.id {
            let database = container.sharedCloudDatabase
            do {
                let root = try await database.record(for: CloudSharedFolder.recordID(for: folderID, in: zone))
                if let reference = root.share { _ = try await database.deleteRecord(withID: reference.recordID) }
            } catch let error as CKError where [.unknownItem, .zoneNotFound].contains(error.code) {
                // Already gone.
            }
        }
        removeFolder(folderID)
    }

    /// Whether the memory belongs to a folder shared with this account, as far as this
    /// sync knows. The private sync leaves such a memory alone, even while its folder is
    /// already gone here and the share's own removal has yet to arrive.
    public func tracks(_ memoryID: UUID) -> Bool {
        state.folderOfMemory[memoryID] != nil
    }

    /// Queues what changed here in joined folders. Must only read the in-memory library.
    public func sendLocalChanges() {
        guard let engine else { return }
        let pending = state.pendingChanges(
            for: library.memories, folder: { library.sharedFolder(holding: $0).flatMap { $0.sharing == .participant ? $0.id : nil } },
            exists: { library.memory(id: $0) != nil }
        )
        mutateState { state in
            for (id, folderID) in pending.saves { state.folderOfMemory[id] = folderID }
        }
        let changes: [CKSyncEngine.PendingRecordZoneChange] =
            pending.saves.compactMap { id, _ in state.recordID(for: id).map { .saveRecord($0) } }
            + pending.deletes.compactMap { state.recordID(for: $0).map { .deleteRecord($0) } }
        guard !changes.isEmpty else { return }
        engine.state.add(pendingRecordZoneChanges: changes)
    }

    // MARK: Events

    private func handle(_ event: CKSyncEngine.Event) {
        switch event {
        case .stateUpdate(let update):
            mutateState { $0.engineState = update.stateSerialization }

        case .accountChange(let change):
            // Folders shared with the old account are not this account's to see.
            switch change.changeType {
            case .signIn: break
            default: for folderID in Array(state.zones.keys) { removeFolder(folderID) }
            }

        case .fetchedDatabaseChanges(let changes):
            // Every share of an owner's zone is gone: left, or no longer shared.
            let gone = Set(changes.deletions.map(\.zoneID))
            for (folderID, zone) in state.zones where gone.contains(zone.id) { removeFolder(folderID) }

        case .fetchedRecordZoneChanges(let changes):
            take(records: changes.modifications.map(\.record), deleted: changes.deletions.map(\.recordID))
            sendLocalChanges()

        case .sentRecordZoneChanges(let sent):
            handleSent(sent)
            sendLocalChanges()

        default:
            break
        }
    }

    private func take(records: [CKRecord], deleted: [CKRecord.ID]) {
        // Folders first, so their memories have somewhere to go.
        for record in records {
            guard let folder = CloudSharedFolder.read(record) else { continue }
            do {
                try library.joinFolder(folder.id, named: folder.name)
                mutateState { $0.zones[folder.id] = .init(record.recordID.zoneID) }
            } catch {
                log.error("Could not add a shared folder")
            }
        }
        for folderID in deleted.compactMap(CloudSharedFolder.folderID(of:)) { removeFolder(folderID) }

        let incoming = records.compactMap { record -> (CKRecord, Memory, UUID)? in
            guard let memory = CloudRecord.memory(from: record),
                  let folderID = CloudSharedFolder.folderID(parentOf: record), state.zones[folderID] != nil
            else { return nil }
            return (record, memory, folderID)
        }
        let removedIDs = deleted.compactMap(CloudRecord.memoryID(of:)).filter { state.known[$0] != nil }
        guard !incoming.isEmpty || !removedIDs.isEmpty else { return }
        if let photos {
            for (record, memory, _) in incoming {
                guard let photo = memory.photo, photos.data(for: photo.id) == nil,
                      let data = CloudRecord.photoData(from: record) else { continue }
                try? photos.write(data, for: photo.id)
            }
        }
        let applied: [UUID: Memory]
        do {
            applied = try library.applyShared(incoming.map { ($0.1, $0.2) }, removedIDs: removedIDs)
        } catch {
            log.error("Could not store \(incoming.count, privacy: .public) change(s) to shared folders")
            return
        }
        mutateState { state in
            for (record, memory, folderID) in incoming {
                state.systemFields[memory.id] = CloudRecord.systemFields(of: record)
                state.folderOfMemory[memory.id] = folderID
                if applied[memory.id] == memory { state.known[memory.id] = memory.modifiedAt }
            }
            for id in removedIDs { state.forget(id) }
        }
    }

    private func handleSent(_ sent: CKSyncEngine.Event.SentRecordZoneChanges) {
        mutateState { state in
            for record in sent.savedRecords {
                guard let id = CloudRecord.memoryID(of: record.recordID) else { continue }
                state.systemFields[id] = CloudRecord.systemFields(of: record)
                state.known[id] = record["modifiedAt"] as? Date
            }
            for recordID in sent.deletedRecordIDs { CloudRecord.memoryID(of: recordID).map { state.forget($0) } }
        }
        for failure in sent.failedRecordSaves {
            let recordID = failure.record.recordID
            guard let id = CloudRecord.memoryID(of: recordID) else { continue }
            switch failure.error.code {
            case .serverRecordChanged:
                if let server = failure.error.serverRecord { take(records: [server], deleted: []) }
            case .unknownItem:
                // Deleted by someone else in the meantime: saved again as a new record.
                mutateState { $0.systemFields[id] = nil }
                engine?.state.add(pendingRecordZoneChanges: [.saveRecord(recordID)])
            default:
                log.error("Saving to a shared folder failed: \(failure.error.code.rawValue, privacy: .public)")
            }
        }
    }

    /// The record to send for a pending save, or nil if the memory or its folder is gone.
    private func record(for recordID: CKRecord.ID) -> CKRecord? {
        guard let id = CloudRecord.memoryID(of: recordID), let memory = library.memory(id: id),
              let folderID = state.folderOfMemory[id]
        else {
            engine?.state.remove(pendingRecordZoneChanges: [.saveRecord(recordID)])
            return nil
        }
        let record = state.systemFields[id].flatMap(CloudRecord.record(fromSystemFields:))
            ?? CKRecord(recordType: CloudRecord.recordType, recordID: recordID)
        CloudRecord.fill(record, from: memory, photoData: memory.photo.flatMap { photos?.data(for: $0.id) })
        record.parent = CloudSharedFolder.parent(for: folderID, in: recordID.zoneID)
        return record
    }

    /// Takes a joined folder off this device. Its memories are forgotten first, so they
    /// are never sent as deletions to the owner.
    private func removeFolder(_ folderID: UUID) {
        let members = state.folderOfMemory.filter { $0.value == folderID }.map(\.key)
        mutateState { $0.forgetFolder(folderID) }
        do {
            try library.leaveFolder(folderID, memberIDs: members)
        } catch {
            log.error("Could not remove a shared folder")
        }
    }

    private func mutateState(_ change: (inout SharedFolderSyncState) -> Void) {
        change(&state)
        do {
            try stateStore.save(state)
        } catch {
            log.error("Could not persist shared folder sync state")
        }
    }
}

@available(watchOS 10.0, *)
extension SharedFolderSync: CKSyncEngineDelegate {
    public func handleEvent(_ event: CKSyncEngine.Event, syncEngine: CKSyncEngine) async {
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

/// What the sync of folders shared with this account remembers between launches.
@available(watchOS 10.0, *)
public struct SharedFolderSyncState: Codable, Sendable {
    /// An owner's zone, as this account sees it in the shared database.
    struct Zone: Codable, Hashable, Sendable {
        let name: String
        let owner: String

        init(_ id: CKRecordZone.ID) {
            name = id.zoneName
            owner = id.ownerName
        }

        var id: CKRecordZone.ID { CKRecordZone.ID(zoneName: name, ownerName: owner) }
    }

    var engineState: CKSyncEngine.State.Serialization?
    /// Each memory's `modifiedAt` as last sent to or received from the owner's zone.
    var known: [UUID: Date] = [:]
    var systemFields: [UUID: Data] = [:]
    /// The joined folder each memory belongs to, so a deletion knows where to go.
    var folderOfMemory: [UUID: UUID] = [:]
    /// The owner's zone each joined folder lives in.
    var zones: [UUID: Zone] = [:]

    public init() {}

    /// Memories of joined folders to send, with their folder, and memories deleted for
    /// good here to delete from the owner's zone.
    func pendingChanges(
        for memories: [Memory], folder: (UUID) -> UUID?, exists: (UUID) -> Bool
    ) -> (saves: [(UUID, UUID)], deletes: [UUID]) {
        let saves = memories.compactMap { memory -> (UUID, UUID)? in
            guard let folderID = folder(memory.id) ?? folderOfMemory[memory.id], zones[folderID] != nil else { return nil }
            if let date = known[memory.id], CloudSyncState.isSameInstant(date, memory.modifiedAt) { return nil }
            return (memory.id, folderID)
        }
        let deletes = known.keys.filter { !exists($0) }
        return (saves, deletes)
    }

    func recordID(for memoryID: UUID) -> CKRecord.ID? {
        guard let folderID = folderOfMemory[memoryID], let zone = zones[folderID] else { return nil }
        return CloudRecord.recordID(for: memoryID, in: zone.id)
    }

    mutating func forget(_ memoryID: UUID) {
        known[memoryID] = nil
        systemFields[memoryID] = nil
        folderOfMemory[memoryID] = nil
    }

    mutating func forgetFolder(_ folderID: UUID) {
        for (memoryID, folder) in folderOfMemory where folder == folderID { forget(memoryID) }
        zones[folderID] = nil
    }
}

@available(watchOS 10.0, *)
public struct SharedFolderSyncStateStore: Sendable {
    private let file: CoordinatedFile

    public init(url: URL) {
        file = CoordinatedFile(url: url)
    }

    public static func shared() throws -> SharedFolderSyncStateStore {
        guard let container = AppGroup.containerURL else { throw MemoryStoreError.appGroupUnavailable }
        return SharedFolderSyncStateStore(url: container.appending(path: AppGroup.sharedFolderSyncStateFileName))
    }

    func load() throws -> SharedFolderSyncState {
        guard let data = try file.read(), !data.isEmpty else { return SharedFolderSyncState() }
        return try JSONDecoder.mindrop.decode(SharedFolderSyncState.self, from: data)
    }

    func save(_ state: SharedFolderSyncState) throws {
        try file.write(try JSONEncoder.mindrop.encode(state))
    }
}
