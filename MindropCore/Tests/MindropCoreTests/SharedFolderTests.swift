import Foundation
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
