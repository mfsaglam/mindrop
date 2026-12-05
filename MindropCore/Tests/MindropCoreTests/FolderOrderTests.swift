import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Folder order")
@MainActor
struct FolderOrderTests {
    private func makeFolders(_ names: [String], url: URL? = nil) throws -> (MemoryFolders, [String: UUID]) {
        let folders = MemoryFolders(url: url)
        for name in names { try folders.add(named: name) }
        let ids = Dictionary(uniqueKeysWithValues: folders.custom.map { ($0.name, $0.id) })
        return (folders, ids)
    }

    private func names(_ folders: MemoryFolders) -> [String] {
        folders.custom.map(\.name)
    }

    @Test("A folder moves before another, to the end, and the order survives reopening")
    func movesAndPersists() throws {
        let directory = URL.temporaryDirectory.appending(path: "mindrop-folder-order-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let url = directory.appending(path: "folders.json")
        let (folders, ids) = try makeFolders(["Work", "Travel", "Home"], url: url)

        try folders.move([ids["Home"]!], before: ids["Work"])
        #expect(names(folders) == ["Home", "Work", "Travel"])

        try folders.move([ids["Home"]!], before: nil)
        #expect(names(folders) == ["Work", "Travel", "Home"])

        try folders.move([ids["Work"]!], before: ids["Home"])
        #expect(names(folders) == ["Travel", "Work", "Home"])

        let reopened = MemoryFolders(url: url)
        try reopened.load()
        #expect(names(reopened) == ["Travel", "Work", "Home"])
    }

    @Test("Several folders move together in the order given")
    func movesSeveral() throws {
        let (folders, ids) = try makeFolders(["A", "B", "C", "D"])
        try folders.move([ids["D"]!, ids["B"]!], before: ids["A"])
        #expect(names(folders) == ["D", "B", "A", "C"])
    }

    @Test("A List's onMove offsets move the same way")
    func movesByOffsets() throws {
        let (folders, _) = try makeFolders(["A", "B", "C", "D"])
        try folders.move(fromOffsets: [3], toOffset: 0)
        #expect(names(folders) == ["D", "A", "B", "C"])
        try folders.move(fromOffsets: [0, 2], toOffset: 4)
        #expect(names(folders) == ["A", "C", "D", "B"])
        try folders.move(fromOffsets: [1], toOffset: 2)
        #expect(names(folders) == ["A", "C", "D", "B"])
        #expect(throws: MemoryFolders.ValidationError.unknownFolder) {
            try folders.move(fromOffsets: [4], toOffset: 0)
        }
    }

    @Test("Dropping a folder where it already is changes nothing")
    func dropInPlaceIsNoChange() throws {
        let (folders, ids) = try makeFolders(["A", "B", "C"])
        let before = folders.definitions
        var changes = 0
        folders.onLocalChange = { changes += 1 }

        try folders.move([ids["A"]!], before: ids["B"])
        try folders.move([ids["B"]!], before: ids["B"])
        try folders.move([ids["C"]!], before: nil)
        try folders.move([], before: ids["A"])

        #expect(names(folders) == ["A", "B", "C"])
        #expect(folders.definitions == before)
        #expect(changes == 0)
    }

    @Test("A move between spaced neighbours changes only the moved folder")
    func laterMovesTouchOnlyTheMovedFolder() throws {
        let (folders, ids) = try makeFolders(["A", "B", "C", "D"])
        // Folders created one after another sit next to each other, so the first move renumbers.
        try folders.move([ids["D"]!], before: ids["B"])
        #expect(names(folders) == ["A", "D", "B", "C"])

        let before = folders.definitions
        try folders.move([ids["A"]!], before: ids["C"])
        #expect(names(folders) == ["D", "B", "A", "C"])
        let changed = folders.definitions.keys.filter { folders.definitions[$0] != before[$0] }
        #expect(changed == [ids["A"]!])
    }

    @Test("Moving General or an unknown folder is refused")
    func refusesUnknownFolders() throws {
        let (folders, ids) = try makeFolders(["A", "B"])
        #expect(throws: MemoryFolders.ValidationError.unknownFolder) {
            try folders.move([MemoryFolders.generalID], before: ids["A"])
        }
        #expect(throws: MemoryFolders.ValidationError.unknownFolder) {
            try folders.move([ids["B"]!], before: UUID())
        }
        #expect(names(folders) == ["A", "B"])
    }

    @Test("A move on one device and a rename on another both survive sync")
    func moveAndRenameMerge() throws {
        let (phone, _, _) = try makeRepository()
        let (mac, _, _) = try makeRepository()
        for name in ["A", "B", "C", "D"] { try phone.folders.add(named: name) }
        let ids = Dictionary(uniqueKeysWithValues: phone.folders.custom.map { ($0.name, $0.id) })
        // Space the folders out so the later move touches one record.
        try phone.folders.move([ids["D"]!], before: ids["A"])
        try mac.applyRemoteLibrary(records(in: phone))
        #expect(names(mac.folders) == ["D", "A", "B", "C"])

        try phone.folders.move([ids["C"]!], before: ids["A"])
        try mac.folders.rename(ids["B"]!, to: "Bills")
        let phoneChanges = records(in: phone)
        try phone.applyRemoteLibrary(records(in: mac))
        try mac.applyRemoteLibrary(phoneChanges)

        #expect(names(phone.folders) == ["D", "C", "A", "Bills"])
        #expect(names(mac.folders) == ["D", "C", "A", "Bills"])
    }

    private func records(in repository: MemoryRepository) -> [LibraryRecordID: LibraryRecord] {
        Dictionary(uniqueKeysWithValues: repository.libraryRevisions.keys.compactMap { id in
            repository.libraryRecord(for: id).map { (id, $0) }
        })
    }
}
