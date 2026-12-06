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
    @Test("Delete moves the memory to Recently Deleted and says it went")
    func delete() throws {
        let (repository, _, _) = try makeRepository()
        let memory = try repository.create(keyword: "gate", value: "C24")
        let model = MemoryDetailModel(repository: repository)

        #expect(model.delete(memory))

        #expect(repository.memory(id: memory.id)?.isDeleted == true)
        #expect(!model.canMove(try #require(repository.memory(id: memory.id))))
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A memory moves only once there is a folder of the user's own")
    func moveToFolder() throws {
        let (repository, _, _) = try makeRepository()
        let memory = try repository.create(keyword: "gate", value: "C24")
        let model = MemoryDetailModel(repository: repository)
        #expect(!model.canMove(memory))

        try repository.folders.add(named: "Travel")
        let travel = try #require(repository.folders.custom.first)
        #expect(model.canMove(memory))
        model.move(memory, to: travel.id)

        #expect(model.folderID(of: memory) == travel.id)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A memory kept forever can be given an expiry, counted from now")
    func setLifetime() throws {
        let clock = TestClock()
        let (repository, _, _) = try makeRepository(now: clock.reading)
        let memory = try repository.create(keyword: "gate", value: "C24")
        let model = MemoryDetailModel(repository: repository)
        let calendar = Calendar.current
        #expect(model.canSetLifetime(of: memory))

        model.setLifetime(.week, for: memory, now: clock.now)

        let saved = try #require(repository.memory(id: memory.id))
        #expect(saved.expiresAt == calendar.date(byAdding: .weekOfYear, value: 1, to: clock.now))
        #expect(!model.canSetLifetime(of: saved))
        model.setLifetime(.day, for: saved, now: clock.now)
        #expect(repository.memory(id: memory.id)?.expiresAt == saved.expiresAt)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A wrong title can be taken off, keeping the value")
    func removeMatch() throws {
        let (repository, _, _) = try makeRepository()
        let created = try repository.create(keyword: "film", value: "Dune")
        let memory = try #require(try repository.saveMedia(.matched(titles[1], details: nil), for: created))
        let model = MemoryDetailModel(repository: repository)
        #expect(model.canRemoveMatch(of: memory))

        model.removeMatch(of: memory)

        let current = try #require(model.memory(id: memory.id))
        #expect(current.media == .suggestions([]))
        #expect(current.value == "Dune")
        #expect(!model.canRemoveMatch(of: current))
        #expect(!model.changeFailed)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A Wi-Fi memory that names its network offers its password on its own")
    func wiFiPassword() throws {
        let (repository, _, _) = try makeRepository()
        let model = MemoryDetailModel(repository: repository)
        var named = try repository.create(keyword: "home wifi", value: "Network: Home\nPassword: SuperFast2026!")
        var bare = try repository.create(keyword: "guest wifi", value: "SuperFast2026!")
        let auto = CategoryAssignment(category: .network, source: .automatic, version: 1)
        named.category = auto
        bare.category = auto

        #expect(model.wiFiPassword(in: named) == "SuperFast2026!")
        #expect(model.wiFiPassword(in: bare) == nil)
        named.category = nil
        #expect(model.wiFiPassword(in: named) == nil)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("The edit date shows only once the keyword or value changed")
    func dates() throws {
        let clock = TestClock()
        let (repository, _, _) = try makeRepository(now: clock.reading)
        let memory = try repository.create(keyword: "gate", value: "C24")
        let model = MemoryDetailModel(repository: repository)
        #expect(model.dates(of: memory) == .init(saved: clock.now, edited: nil))

        clock.now = clock.now.addingTimeInterval(3600)
        let edited = try repository.update(memory, keyword: "gate", value: "C25")

        #expect(model.dates(of: edited) == .init(saved: memory.createdAt, edited: clock.now))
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
        let parking = try repository.create(keyword: "parking", value: "B2")
        try repository.setCategory(.vehicle, for: parking)
        let model = MemoryListModel(repository: repository)
        model.categoryFilter = .network
        #expect(model.activeCategory == .network)

        try repository.setCategory(.finance, for: memory)

        #expect(model.activeCategory == nil)
        #expect(Set(model.results(for: "").map(\.id)) == [memory.id, parking.id])
    }

    @Test("Category chips count what the search finds: All first, then each category in menu order")
    func categoryChips() throws {
        let (repository, _, _) = try makeRepository()
        let model = MemoryListModel(repository: repository)
        _ = try repository.create(keyword: "gate", value: "C24")
        #expect(model.categoryChips(for: "").isEmpty)

        let parking = try repository.create(keyword: "parking", value: "B2")
        let router = try repository.create(keyword: "router", value: "SuperFast2026!")
        try repository.setCategory(.vehicle, for: parking)
        #expect(model.categoryChips(for: "").isEmpty, "One category: its chip would repeat All")
        try repository.setCategory(.network, for: router)

        #expect(model.categoryChips(for: "").map(\.category) == [nil, .network, .vehicle])
        #expect(model.categoryChips(for: "").map(\.count) == [3, 1, 1])
        #expect(model.categoryChips(for: "park").map(\.count) == [1, 0, 1])
    }

    @Test("The filter lapses when only one category is left, with no chips to clear it")
    func filterLapsesWithOneCategory() throws {
        let (repository, _, _) = try makeRepository()
        let model = MemoryListModel(repository: repository)
        let parking = try repository.create(keyword: "parking", value: "B2")
        let router = try repository.create(keyword: "router", value: "SuperFast2026!")
        _ = try repository.create(keyword: "gate", value: "C24")
        try repository.setCategory(.vehicle, for: parking)
        try repository.setCategory(.network, for: router)
        model.categoryFilter = .vehicle
        #expect(model.results(for: "").map(\.id) == [parking.id])

        try repository.delete(ids: [router.id])
        #expect(model.activeCategory == nil)
        #expect(model.results(for: "").count == 2)
    }

    @Test("Expired memories are hidden while filtering by category")
    func expiredHiddenWhileFiltering() throws {
        let clock = TestClock()
        let (repository, _, _) = try makeRepository(now: clock.reading)
        let parking = try repository.create(keyword: "parking", value: "B2", expiresAt: clock.now.addingTimeInterval(60))
        try repository.setCategory(.vehicle, for: parking)
        let gate = try repository.create(keyword: "gate", value: "C24")
        try repository.setCategory(.vehicle, for: gate)
        let router = try repository.create(keyword: "router", value: "SuperFast2026!")
        try repository.setCategory(.network, for: router)
        clock.now = clock.now.addingTimeInterval(120)
        let model = MemoryListModel(repository: repository)

        #expect(model.expiredResults(for: "").map(\.id) == [parking.id])
        model.categoryFilter = .vehicle
        #expect(model.expiredResults(for: "").isEmpty)
    }

    @Test("Recently Saved lists the newest live memories across folders, by when they were saved")
    func recentMemories() throws {
        let clock = TestClock()
        let folders = MemoryFolders()
        try folders.add(named: "Travel")
        let travel = try #require(folders.custom.first)
        let (repository, _, _) = try makeRepository(folders: folders, now: clock.reading)
        let model = MemoryListModel(repository: repository)
        #expect(model.recentMemories(limit: 4).isEmpty)

        let parking = try repository.create(keyword: "parking", value: "B2")
        clock.now = clock.now.addingTimeInterval(60)
        let gate = try repository.create(keyword: "gate", value: "C24", folderID: travel.id)
        clock.now = clock.now.addingTimeInterval(60)
        let ticket = try repository.create(keyword: "ticket", value: "Q7M4LX", expiresAt: clock.now.addingTimeInterval(30))
        clock.now = clock.now.addingTimeInterval(60)
        let router = try repository.create(keyword: "router", value: "SuperFast2026!")
        clock.now = clock.now.addingTimeInterval(60)
        let seat = try repository.create(keyword: "seat", value: "18A")

        #expect(model.recentMemories(limit: 3).map(\.id) == [seat.id, router.id, gate.id], "Expired memories are left out")
        #expect(model.liveMemoryCount == 4)
        #expect(!model.recentMemories(limit: 10).contains { $0.id == ticket.id })

        clock.now = clock.now.addingTimeInterval(60)
        try repository.update(parking, keyword: "parking", value: "Level B2 blue zone 147")
        try repository.delete(ids: [seat.id])

        #expect(model.recentMemories(limit: 4).map(\.id) == [router.id, gate.id, parking.id], "Editing doesn't reorder")
        #expect(model.recentMemories(limit: 0).isEmpty)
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
