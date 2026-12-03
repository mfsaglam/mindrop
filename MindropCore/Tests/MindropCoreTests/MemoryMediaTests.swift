import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Saved film and TV matches")
@MainActor
struct MemoryMediaTests {
    private let arrival = MemoryMedia.Title(kind: .movie, tmdbID: 329865, name: "Arrival", year: 2016)

    @Test("A new file-backed record saves the canonical value and match together")
    func selectsAndIndexes() async throws {
        let directory = URL.temporaryDirectory.appending(path: "mindrop-media-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let store = FileMemoryStore(url: directory.appending(path: "memories.json"))
        let indexer = SpotlightIndexerSpy()
        let repository = MemoryRepository(
            store: store,
            synchronizer: SpotlightSynchronizer(indexer: indexer, stateStore: InMemorySpotlightSyncStateStore()),
            now: { Date(timeIntervalSince1970: 1_000.375) }
        )
        try repository.load()
        let original = try repository.create(keyword: "film önerisi", value: "Arrival")
        await repository.indexingTask?.value

        let media = MemoryMedia.matched(arrival, details: nil)
        let result = try repository.saveMedia(media, for: original, replacingValueWith: arrival.formattedName)
        let selected = try #require(result)
        await repository.indexingTask?.value
        try repository.load()
        #expect(selected.id == original.id)
        #expect(repository.memory(id: original.id)?.value == "Arrival (2016)")
        #expect(repository.memory(id: original.id)?.media == media)
        #expect(repository.memory(id: original.id)?.category?.category == .media)
        #expect(indexer.attributes(of: original.id)?.displayName.contains("Arrival (2016)") == true)
    }

    @Test("An edit while a request is in flight prevents the old result from writing")
    func rejectsStaleResult() throws {
        let original = makeMemory(keyword: "film önerisi", value: "Arrival")
        let (repository, store, _) = try makeRepository(memories: [original])
        let matches = MemoryMedia.suggestions([arrival])
        let suggested = try repository.saveMedia(matches, for: original)
        let beforeEdit = try #require(suggested)
        #expect(beforeEdit.category == original.category)

        // Write as another process, so the app's in-memory copy still has the suggestions.
        var edited = beforeEdit
        edited.value = "Alien"
        try store.save([edited])
        let result = try repository.saveMedia(.matched(arrival, details: nil), for: beforeEdit,
                                              replacingValueWith: arrival.formattedName)
        #expect(result == nil)
        #expect(try store.load().first?.value == "Alien")
        #expect(try store.load().first?.media == nil)
    }

    @Test("Local details survive a read and are cleared for sensitive records")
    func savesDetailsLocally() throws {
        let original = makeMemory(keyword: "film önerisi", value: arrival.formattedName)
        let (repository, store, _) = try makeRepository(memories: [original])
        let result = try repository.saveMedia(.matched(arrival, details: nil), for: original)
        let selected = try #require(result)
        let completed = MemoryMedia.matched(arrival, details: .movie(minutes: 116))
        let detailed = try repository.saveMedia(completed, for: selected)
        let saved = try #require(detailed)
        #expect(saved.modifiedAt == selected.modifiedAt)
        #expect(try store.load().first?.media == completed)
        #expect(try repository.memoriesForBackup().first?.media == nil)

        try repository.setSensitive(true, for: saved)
        #expect(try store.load().first?.media == nil)
        #expect(try repository.saveMedia(completed, for: selected) == nil)
    }

    @Test("A confirmed match preserves a manually chosen category")
    func preservesManualCategory() throws {
        var memory = makeMemory(keyword: "film önerisi", value: "Arrival")
        memory.category = CategoryAssignment(category: .link, source: .manual)
        let (repository, _, _) = try makeRepository(memories: [memory])
        let saved = try repository.saveMedia(.matched(arrival, details: nil), for: memory,
                                             replacingValueWith: arrival.formattedName)
        #expect(saved?.category == memory.category)
    }

    @Test("Dismissing and restoring suggestions preserves the original record")
    func restoresDismissedSuggestions() throws {
        let original = makeMemory(keyword: "film önerisi", value: "Arrival")
        let (repository, store, _) = try makeRepository(memories: [original])
        let suggestions = MemoryMedia.suggestions([arrival])
        let proposed = try #require(try repository.saveMedia(suggestions, for: original))
        let dismissed = try #require(try repository.saveMedia(.suggestions([]), for: proposed))
        #expect(try store.load().first?.media == .suggestions([]))

        let restored = try #require(try repository.saveMedia(suggestions, for: dismissed))
        #expect(restored.media == suggestions)
        #expect(restored.value == original.value)
        #expect(restored.category == original.category)
        #expect(try repository.saveMedia(suggestions, for: dismissed) == nil)
    }
}
