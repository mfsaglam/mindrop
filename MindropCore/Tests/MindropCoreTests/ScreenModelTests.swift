import Foundation
@testable import MindropCore
@testable import MindropDomain
@testable import MindropFeatures
import Testing

@Suite("The detail screen")
@MainActor
struct MemoryDetailModelTests {
    private let titles = [
        MemoryMedia.Title(kind: .movie, tmdbID: 1, name: "Dune", year: 2021),
        MemoryMedia.Title(kind: .movie, tmdbID: 2, name: "Dune", year: 1984),
    ]

    /// A memory showing film suggestions.
    private func memoryWithSuggestions(in repository: MemoryRepository) throws -> Memory {
        let created = try repository.create(keyword: "film", value: "Dune")
        return try #require(try repository.saveMedia(.suggestions(titles), for: created))
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Dismissing suggestions can be undone, and the undo brings them back")
    func dismissAndUndo() throws {
        let (repository, _, _) = try makeRepository()
        let memory = try memoryWithSuggestions(in: repository)
        let model = MemoryDetailModel(repository: repository)

        model.dismissSuggestions(titles, for: memory, undoUntil: .now.advanced(by: .seconds(5)))
        let dismissed = try #require(model.memory(id: memory.id))
        #expect(dismissed.media == .suggestions([]))
        #expect(model.undoableDismissal(for: dismissed) != nil)

        model.undoDismissal()
        #expect(model.memory(id: memory.id)?.media == .suggestions(titles))
        #expect(model.dismissedSuggestion == nil)
        #expect(!model.changeFailed)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A dismissal cannot be undone once the memory was edited")
    func editEndsUndo() throws {
        let clock = TestClock()
        let (repository, _, _) = try makeRepository(now: clock.reading)
        let memory = try memoryWithSuggestions(in: repository)
        let model = MemoryDetailModel(repository: repository)
        model.dismissSuggestions(titles, for: memory, undoUntil: .now.advanced(by: .seconds(5)))

        clock.now = clock.now.addingTimeInterval(60)
        let current = try #require(model.memory(id: memory.id))
        let edited = try repository.update(current, keyword: "film", value: "Dune: Part One")

        #expect(model.undoableDismissal(for: edited) == nil)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("The category picker shows only a manual choice")
    func chosenCategory() throws {
        let (repository, _, _) = try makeRepository()
        let model = MemoryDetailModel(repository: repository)
        var memory = try repository.create(keyword: "router", value: "SuperFast2026!")
        memory.category = CategoryAssignment(category: .network, source: .automatic, version: 1)
        #expect(model.chosenCategory(of: memory) == nil)

        model.setCategory(.network, for: memory)
        let chosen = try #require(repository.memory(id: memory.id))
        #expect(model.chosenCategory(of: chosen) == .network)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A change that cannot be saved is reported, not lost silently")
    func failureIsReported() throws {
        let (repository, store, _) = try makeRepository()
        let memory = try repository.create(keyword: "gate", value: "C24")
        let model = MemoryDetailModel(repository: repository)
        store.saveError = InMemoryMemoryStore.Failure.disk

        model.setExpiry(.now.addingTimeInterval(3600), for: memory)

        #expect(model.changeFailed)
    }
}

@Suite("The library list")
@MainActor
struct MemoryListModelTests {
    @Test("A category filter is dropped once its last memory leaves the category")
    func staleFilter() throws {
        let (repository, _, _) = try makeRepository()
        let memory = try repository.create(keyword: "router", value: "SuperFast2026!")
        try repository.setCategory(.network, for: memory)
        let model = MemoryListModel(repository: repository)
        model.categoryFilter = .network
        #expect(model.activeCategory == .network)

        try repository.setCategory(.finance, for: memory)

        #expect(model.activeCategory == nil)
        #expect(model.results(for: "").map(\.id) == [memory.id])
    }

    @Test("Expired memories are hidden while filtering by category")
    func expiredHiddenWhileFiltering() throws {
        let clock = TestClock()
        let (repository, _, _) = try makeRepository(now: clock.reading)
        let parking = try repository.create(keyword: "parking", value: "B2", expiresAt: clock.now.addingTimeInterval(60))
        try repository.setCategory(.vehicle, for: parking)
        let gate = try repository.create(keyword: "gate", value: "C24")
        try repository.setCategory(.vehicle, for: gate)
        clock.now = clock.now.addingTimeInterval(120)
        let model = MemoryListModel(repository: repository)

        #expect(model.expiredResults(for: "").map(\.id) == [parking.id])
        model.categoryFilter = .vehicle
        #expect(model.expiredResults(for: "").isEmpty)
    }

    @Test("Folders list their live memories; the selection only counts memories still in the folder")
    func foldersAndSelection() throws {
        let folders = MemoryFolders()
        try folders.add(named: "Travel")
        let travel = try #require(folders.custom.first)
        let (repository, _, _) = try makeRepository(folders: folders)
        let gate = try repository.create(keyword: "gate", value: "C24", folderID: travel.id)
        let seat = try repository.create(keyword: "seat", value: "18A", folderID: travel.id)
        let wifi = try repository.create(keyword: "wifi", value: "SuperFast2026!")
        let model = MemoryListModel(repository: repository, folderID: travel.id)

        #expect(Set(model.memoriesByFolder[travel.id]?.map(\.id) ?? []) == [gate.id, seat.id])
        #expect(model.memoriesByFolder[MemoryFolders.generalID]?.map(\.id) == [wifi.id])

        try repository.move(seat, to: MemoryFolders.generalID)
        #expect(model.selectedMemories([gate.id, seat.id, wifi.id]).map(\.id) == [gate.id])
        #expect(MemoryListModel(repository: repository).selectedMemories([gate.id]).isEmpty)
    }

    @Test("Deleting reports whether it worked, so a failed delete keeps the selection")
    func deleteResult() throws {
        let (repository, store, _) = try makeRepository()
        let gate = try repository.create(keyword: "gate", value: "C24")
        let model = MemoryListModel(repository: repository)

        store.saveError = InMemoryMemoryStore.Failure.disk
        #expect(model.delete(ids: [gate.id]) == false)
        #expect(model.changeFailed)

        store.saveError = nil
        model.changeFailed = false
        #expect(model.delete(ids: [gate.id]))
        #expect(model.deletedCount == 1)
        #expect(!model.changeFailed)
    }
}
