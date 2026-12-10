import CloudKit
import Foundation
@testable import MindropCloud
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Shared folders: the rules")
@MainActor
struct SharedFolderTests {
    /// A library with an ordinary folder, one this account shares and one it joined.
    private func library() throws -> (MemoryRepository, MemoryFolders, plain: UUID, shared: UUID, joined: UUID) {
        let folders = MemoryFolders()
        try folders.add(named: "Work")
        try folders.add(named: "Home")
        let plain = try #require(folders.custom.first { $0.name == "Work" }).id
        let shared = try #require(folders.custom.first { $0.name == "Home" }).id
        try folders.setSharing(.owner, for: shared)
        let joined = UUID()
        try folders.join(joined, named: "Ayşe's Home")
        let (repository, _, _) = try makeRepository(folders: folders)
        return (repository, folders, plain, shared, joined)
    }

    @Test("Sharing is kept through a rename and a move, and the list shows it")
    func sharingSurvivesEdits() throws {
        let (_, folders, plain, shared, joined) = try library()
        try folders.rename(shared, to: "Ev")
        try folders.move([shared], before: plain)
        #expect(folders.sharing(of: shared) == .owner)
        #expect(folders.custom.map(\.sharing) == [.owner, nil, .participant])
        #expect(folders.custom.last?.id == joined)
        #expect(folders.sharing(of: MemoryFolders.generalID) == nil)

        try folders.setSharing(nil, for: shared)
        #expect(folders.sharing(of: shared) == nil)
    }

    @Test("A sensitive memory stays out of a shared folder")
    func sensitiveStaysOut() throws {
        let (repository, _, plain, shared, _) = try library()
        let secret = try repository.create(keyword: "safe", value: "4821", isSensitive: true)
        #expect(throws: MemoryFolders.ValidationError.sensitiveInSharedFolder) {
            try repository.move(secret, to: shared)
        }
        #expect(throws: MemoryFolders.ValidationError.sensitiveInSharedFolder) {
            try repository.create(keyword: "alarm", value: "1234", isSensitive: true, folderID: shared)
        }
        try repository.move(secret, to: plain)
        #expect(repository.folders.folderID(for: secret.id) == plain)
    }

    @Test("A memory in a shared folder cannot be made sensitive; elsewhere it can")
    func cannotBecomeSensitive() throws {
        let (repository, _, _, shared, _) = try library()
        let wifi = try repository.create(keyword: "wifi", value: "Ev-5G", folderID: shared)
        #expect(throws: MemoryFolders.ValidationError.sensitiveInSharedFolder) {
            try repository.setSensitive(true, for: wifi)
        }
        #expect(repository.memory(id: wifi.id)?.isSensitive == false)
        try repository.update(wifi, keyword: "wifi", value: "Ev-6G")
        #expect(repository.memory(id: wifi.id)?.value == "Ev-6G")

        try repository.move(wifi, to: MemoryFolders.generalID)
        try repository.setSensitive(true, for: wifi)
        #expect(repository.memory(id: wifi.id)?.isSensitive == true)
    }

    @Test("Memories don't move into or out of a joined folder, but are created there")
    func joinedFolderMoves() throws {
        let (repository, folders, _, shared, joined) = try library()
        let mine = try repository.create(keyword: "router", value: "admin")
        #expect(throws: MemoryFolders.ValidationError.joinedFolder) { try repository.move(mine, to: joined) }

        let theirs = try repository.create(keyword: "door", value: "4821", folderID: joined)
        #expect(throws: MemoryFolders.ValidationError.joinedFolder) { try repository.move(theirs, to: shared) }
        #expect(folders.folderID(for: theirs.id) == joined)

        // Moving within your own folders, shared or not, is fine.
        try repository.move(mine, to: shared)
        #expect(folders.folderID(for: mine.id) == shared)
    }

    @Test("Joining again keeps the place and takes the new name; leaving takes the folder away")
    func joinAndLeave() throws {
        let (repository, folders, _, _, joined) = try library()
        let door = try repository.create(keyword: "door", value: "4821", folderID: joined)
        try folders.join(joined, named: "Ayşe & Can")
        #expect(folders.custom.last?.name == "Ayşe & Can")
        #expect(folders.custom.count == 3)

        try folders.leave(joined)
        #expect(folders.custom.count == 2)
        #expect(folders.sharing(of: joined) == nil)
        #expect(folders.folderID(for: door.id) == MemoryFolders.generalID)
    }
}

@Suite("Shared folders in iCloud")
struct SharedFolderCloudTests {
    @Test("A shared folder's record keeps its name encrypted, and its memories name it as parent")
    func records() throws {
        let folderID = UUID()
        let record = CKRecord(recordType: CloudSharedFolder.recordType, recordID: CloudSharedFolder.recordID(for: folderID))
        CloudSharedFolder.fill(record, name: "Ev")
        #expect(record["name"] == nil, "only in an encrypted field")
        #expect(CloudSharedFolder.read(record)?.id == folderID)
        #expect(CloudSharedFolder.read(record)?.name == "Ev")
        // Not mistaken for library metadata, which older versions read.
        #expect(LibraryRecordID(record.recordID) == nil)
        #expect(CloudRecord.memoryID(of: record.recordID) == nil)

        let memory = makeMemory()
        let child = CKRecord(recordType: CloudRecord.recordType, recordID: CloudRecord.recordID(for: memory.id))
        child.parent = CloudSharedFolder.parent(for: folderID, in: CloudRecord.zoneID)
        #expect(CloudSharedFolder.folderID(parentOf: child) == folderID)
        child.parent = CloudSharedFolder.parent(for: nil, in: CloudRecord.zoneID)
        #expect(CloudSharedFolder.folderID(parentOf: child) == nil)
    }

    @Test("A memory in someone else's zone, shared with this account, is still a memory")
    func sharedZone() {
        let id = UUID()
        let theirs = CKRecordZone.ID(zoneName: CloudRecord.zoneID.zoneName, ownerName: "_someone")
        #expect(CloudRecord.memoryID(of: CloudRecord.recordID(for: id, in: theirs)) == id)
        #expect(CloudSharedFolder.folderID(of: CloudSharedFolder.recordID(for: id, in: theirs)) == id)
    }

    @Test("Moving a memory into or out of a shared folder sends it again, unchanged otherwise")
    func pendingParents() {
        let folderID = UUID()
        let stays = makeMemory(keyword: "router")
        let joins = makeMemory(keyword: "wifi")
        let leaves = makeMemory(keyword: "door")
        var state = CloudSyncState()
        for memory in [stays, joins, leaves] { state.known[memory.id] = memory.modifiedAt }
        state.setParent(folderID, of: stays.id)
        state.setParent(folderID, of: leaves.id)

        let inFolder: Set<UUID> = [stays.id, joins.id]
        let pending = state.pendingChanges(for: [stays, joins, leaves]) { inFolder.contains($0) ? folderID : nil }
        #expect(Set(pending.saves) == [joins.id, leaves.id])
        #expect(pending.deletes.isEmpty)
    }

    @Test("Shared folder records: new and renamed are saved, unshared are deleted")
    func pendingFolders() {
        let kept = UUID(), renamed = UUID(), unshared = UUID(), new = UUID()
        var state = CloudSyncState()
        state.sharing = CloudSharingSyncState(names: [kept: "Ev", renamed: "Office", unshared: "Old"])
        let pending = state.pendingSharedFolders([kept: "Ev", renamed: "Work", new: "Car"])
        #expect(Set(pending.saves) == [renamed, new])
        #expect(pending.deletes == [unshared])

        state.forgetServer()
        #expect(state.pendingSharedFolders([kept: "Ev"]).saves == [kept])
    }

    @Test("Sync state from before sharing still loads")
    func olderState() throws {
        let data = Data(#"{"known":[],"systemFields":[]}"#.utf8)
        let state = try JSONDecoder.mindrop.decode(CloudSyncState.self, from: data)
        #expect(state.sharing == nil)
    }
}

@Suite("Folders shared with this account")
@MainActor
struct JoinedFolderTests {
    private let zone = CKRecordZone.ID(zoneName: CloudRecord.zoneID.zoneName, ownerName: "_owner")

    @Test("Memories from a share land in the joined folder; edits and new ones there are sent back")
    func applyAndSend() throws {
        let (repository, _, _) = try makeRepository()
        let folderID = UUID()
        try repository.joinFolder(folderID, named: "Ev")
        let door = makeMemory(keyword: "door", value: "4821")
        try repository.applyShared([(door, folderID)], removedIDs: [])
        #expect(repository.folders.folderID(for: door.id) == folderID)
        #expect(repository.sharedFolder(holding: door.id)?.sharing == .participant)

        var state = SharedFolderSyncState()
        state.zones[folderID] = .init(zone)
        state.known[door.id] = door.modifiedAt
        state.folderOfMemory[door.id] = folderID
        let new = try repository.create(keyword: "wifi", value: "Ev-5G", folderID: folderID)
        let mine = try repository.create(keyword: "router", value: "admin")

        let pending = state.pendingChanges(
            for: repository.memories,
            folder: { repository.sharedFolder(holding: $0)?.id },
            exists: { repository.memory(id: $0) != nil }
        )
        #expect(pending.saves.map(\.0) == [new.id], "not the unchanged door, never this account's own")
        #expect(!pending.saves.map(\.0).contains(mine.id))
        #expect(pending.deletes.isEmpty)
        #expect(state.recordID(for: door.id)?.zoneID == zone)
    }

    @Test("A memory deleted for good here is deleted from the owner's zone")
    func deletes() {
        let folderID = UUID(), goneID = UUID()
        var state = SharedFolderSyncState()
        state.zones[folderID] = .init(zone)
        state.known[goneID] = .now
        state.folderOfMemory[goneID] = folderID
        let pending = state.pendingChanges(for: [], folder: { _ in nil }, exists: { _ in false })
        #expect(pending.deletes == [goneID])
    }

    @Test("Leaving forgets the folder's memories first, so nothing is deleted from the owner")
    func leaving() throws {
        let (repository, _, _) = try makeRepository()
        let folderID = UUID()
        try repository.joinFolder(folderID, named: "Ev")
        let door = makeMemory(keyword: "door", value: "4821")
        try repository.applyShared([(door, folderID)], removedIDs: [])
        let mine = try repository.create(keyword: "router", value: "admin")

        var state = SharedFolderSyncState()
        state.zones[folderID] = .init(zone)
        state.known[door.id] = door.modifiedAt
        state.folderOfMemory[door.id] = folderID
        state.forgetFolder(folderID)
        let removed = try repository.leaveFolder(folderID)

        #expect(removed == [door.id])
        #expect(repository.memory(id: door.id) == nil)
        #expect(repository.memory(id: mine.id) != nil)
        #expect(repository.folders.custom.isEmpty)
        #expect(state.pendingChanges(for: repository.memories, folder: { _ in nil }, exists: { _ in false }).deletes.isEmpty)
    }

    @Test("Leaving after the folder already went here, through another device, still takes its memories")
    func leavingAfterFolderWent() throws {
        let (repository, _, _) = try makeRepository()
        let folderID = UUID()
        try repository.joinFolder(folderID, named: "Ev")
        let door = makeMemory(keyword: "door", value: "4821")
        try repository.applyShared([(door, folderID)], removedIDs: [])
        // The folder's removal synced from another device before the share's own did.
        try repository.folders.leave(folderID)
        #expect(repository.memory(id: door.id) != nil)

        let removed = try repository.leaveFolder(folderID, memberIDs: [door.id])
        #expect(removed == [door.id])
        #expect(repository.memory(id: door.id) == nil)
    }
}
