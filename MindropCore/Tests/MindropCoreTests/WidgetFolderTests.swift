import Foundation
@testable import MindropCore
import MindropWidgetData
import Testing

@Suite("Folder widget")
@MainActor
struct WidgetFolderTests {
    @Test("General first, then the custom folders in order; an empty folder too")
    func folders() throws {
        let folders = MemoryFolders()
        let travel = try folders.add(named: "Travel")
        let home = try folders.add(named: "Home")
        let (repository, _, _) = try makeRepository(folders: folders)
        let gate = try repository.create(keyword: "gate", value: "C24", folderID: travel)
        let note = try repository.create(keyword: "note", value: "milk")

        let shown = WidgetFolders.folders(in: repository)
        #expect(shown.map(\.id) == [MemoryFolders.generalID, travel, home])
        #expect(shown.map(\.name) == [nil, "Travel", "Home"])
        #expect(shown.map { $0.memories.map(\.id) } == [[note.id], [gate.id], []])
    }

    @Test("Sensitive memories never reach the widget, and a folder shows at most the limit")
    func sensitiveAndLimit() throws {
        let (repository, _, _) = try makeRepository()
        let pin = try repository.create(keyword: "door pin", value: "4471")
        try repository.setSensitive(true, for: pin)
        for index in 0..<(WidgetFolders.memoryLimit + 3) {
            _ = try repository.create(keyword: "room \(index)", value: String(index))
        }

        let general = try #require(WidgetFolders.folders(in: repository).first)
        #expect(general.memories.count == WidgetFolders.memoryLimit)
        #expect(!general.memories.contains { $0.id == pin.id })
        // The three past the limit are counted, the sensitive one is not.
        #expect(general.moreCount == 3)
    }

    @Test("Tapping a folder widget opens the memory it shows alone, else the folder")
    func links() throws {
        let id = UUID()
        let room = StackWidgetSnapshot.Record(id: UUID(), keyword: "room", value: "412")
        let gate = StackWidgetSnapshot.Record(id: UUID(), keyword: "gate", value: "C24")
        let folder = FolderWidgetSnapshot.Folder(id: id, name: "Travel", records: [room, gate])

        #expect(folder.widgetURL(for: [room]) == room.url)
        #expect(folder.widgetURL(for: [room, gate]) == MemoryWidgetURL.folder(id))
        #expect(folder.widgetURL(for: []) == MemoryWidgetURL.folder(id))
        #expect(MemoryWidgetURL.folderID(from: MemoryWidgetURL.folder(id)) == id)
        #expect(MemoryWidgetURL.memoryID(from: MemoryWidgetURL.folder(id)) == nil)
        #expect(FolderWidgetSnapshot(folders: [folder]).folder(id)?.stack.records == [room, gate])
    }
}
