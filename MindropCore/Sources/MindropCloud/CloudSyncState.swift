import CloudKit
import Foundation
import MindropCore
import MindropDomain

/// What Mindrop remembers between launches about its iCloud sync.
///
/// Changes are found by comparison rather than recorded as they happen, so a memory the
/// share extension saved, or one changed while sync was off, is still sent: anything
/// whose `modifiedAt` differs from what the server last agreed to is pending.
@available(watchOS 10.0, *)
public struct CloudSyncState: Codable, Sendable {
    /// The sync engine's own progress: what it has fetched, what it still has to send.
    public var engineState: CKSyncEngine.State.Serialization?
    /// Each memory's `modifiedAt` as last sent to or received from iCloud.
    public var known: [UUID: Date] = [:]
    /// Each record's system fields, so a save updates the server's version.
    public var systemFields: [UUID: Data] = [:]
    /// Absent only on devices that have never fetched library metadata.
    var library: CloudLibrarySyncState?
    /// Absent until a folder is first shared.
    var sharing: CloudSharingSyncState?

    public init() {}

    /// Memories to send, and ids to delete from iCloud because they were deleted for
    /// good here.
    ///
    /// `parent` gives the shared folder each memory belongs in: one whose folder changed
    /// since iCloud last saw it is sent again, to join or leave the share.
    func pendingChanges(
        for memories: [Memory], parent: (UUID) -> UUID? = { _ in nil }
    ) -> (saves: [UUID], deletes: [UUID]) {
        let parents = sharing?.parents ?? [:]
        let saves = memories
            .filter { memory in
                guard let date = known[memory.id], Self.isSameInstant(date, memory.modifiedAt) else { return true }
                return parents[memory.id] != parent(memory.id)
            }
            .map(\.id)
        let present = Set(memories.map(\.id))
        let deletes = known.keys.filter { !present.contains($0) }
        return (saves, deletes)
    }

    /// CloudKit keeps dates to the millisecond, so a date that went there and back may
    /// differ from the original by less than that.
    static func isSameInstant(_ lhs: Date, _ rhs: Date) -> Bool {
        abs(lhs.timeIntervalSince(rhs)) < 0.001
    }

    /// Forgets what any iCloud account had, after a sign-out, a switch of accounts, or
    /// the zone being deleted. The engine's own state is reset by the engine.
    mutating func forgetServer() {
        known = [:]
        systemFields = [:]
        if library != nil { library = CloudLibrarySyncState() }
        sharing = nil
    }

    /// Records the shared folder a memory's record names, or that it names none.
    mutating func setParent(_ folderID: UUID?, of memoryID: UUID) {
        guard folderID != nil || sharing?.parents[memoryID] != nil else { return }
        var sharing = sharing ?? CloudSharingSyncState()
        sharing.parents[memoryID] = folderID
        self.sharing = sharing
    }

    /// Shared folder records to save, because they are new or renamed, and to delete,
    /// because their folders are no longer shared.
    func pendingSharedFolders(_ desired: [UUID: String]) -> (saves: [UUID], deletes: [UUID]) {
        let names = sharing?.names ?? [:]
        let saves = desired.filter { names[$0.key] != $0.value }.map(\.key)
        let deletes = names.keys.filter { desired[$0] == nil }
        return (saves, deletes)
    }

    mutating func prepareLibrarySync() {
        guard library == nil else { return }
        library = CloudLibrarySyncState()
        // An older app can acknowledge a zone cursor after ignoring library metadata.
        // Fetch the zone from the beginning once, keeping record tags and pending deletions.
        engineState = nil
    }
}

/// What iCloud has of the folders this account shares.
struct CloudSharingSyncState: Codable, Sendable {
    /// The shared folder each memory's record names as its parent, when it names one.
    var parents: [UUID: UUID] = [:]
    /// Each shared folder's name as its record has it.
    var names: [UUID: String] = [:]
    var systemFields: [UUID: Data] = [:]
}

struct CloudLibrarySyncState: Codable, Sendable {
    struct Received: Codable, Sendable {
        let value: LibraryRecord
        let systemFields: Data
    }

    var known: [CloudLibraryRecord.ID: LibraryRecordRevision] = [:]
    var systemFields: [CloudLibraryRecord.ID: Data] = [:]
    /// The engine can advance its cursor while a local file write fails. Keep the payload
    /// until both the folder and Stack stores have applied it.
    var inbox: [CloudLibraryRecord.ID: Received] = [:]
}

@available(watchOS 10.0, *)
public protocol CloudSyncStateStore: Sendable {
    func load() throws -> CloudSyncState
    func save(_ state: CloudSyncState) throws
}

@available(watchOS 10.0, *)
public struct FileCloudSyncStateStore: CloudSyncStateStore {
    private let file: CoordinatedFile

    public init(url: URL) {
        self.file = CoordinatedFile(url: url)
    }

    public static func shared() throws -> FileCloudSyncStateStore {
        guard let container = AppGroup.containerURL else { throw MemoryStoreError.appGroupUnavailable }
        return FileCloudSyncStateStore(url: container.appending(path: AppGroup.cloudSyncStateFileName))
    }

    public func load() throws -> CloudSyncState {
        guard let data = try file.read(), !data.isEmpty else { return CloudSyncState() }
        return try JSONDecoder.mindrop.decode(CloudSyncState.self, from: data)
    }

    public func save(_ state: CloudSyncState) throws {
        try file.write(try JSONEncoder.mindrop.encode(state))
    }
}
