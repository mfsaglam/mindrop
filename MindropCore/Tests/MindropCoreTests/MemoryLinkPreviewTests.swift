import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Saved link previews")
@MainActor
struct MemoryLinkPreviewTests {
    private let original = URL(string: "https://example.com/trip")!
    private let replacement = URL(string: "https://example.com/another-trip")!
    private let thumbnail = URL(string: "https://example.com/trip.jpg")!

    private var preview: MemoryLinkPreview {
        MemoryLinkPreview(destination: original, card: .init(
            layout: .web, domain: "example.com", title: "Trip", subtitle: "Places to visit",
            artwork: .thumbnail(thumbnail)
        ))
    }

    @Test("Metadata survives reopening without changing edit dates or entering a backup")
    func persistsLocally() async throws {
        let directory = URL.temporaryDirectory.appending(path: "mindrop-previews-\(UUID())")
        defer { try? FileManager.default.removeItem(at: directory) }
        let file = directory.appending(path: "memories.json")
        let store = FileMemoryStore(url: file)
        let indexer = SpotlightIndexerSpy()
        let repository = MemoryRepository(
            store: store,
            synchronizer: SpotlightSynchronizer(indexer: indexer, stateStore: InMemorySpotlightSyncStateStore())
        )
        let memory = makeMemory(keyword: "trip plan", value: original.absoluteString)
        try store.save([memory])
        try repository.load()
        #expect(repository.memory(id: memory.id)?.linkPreview == nil)

        // A share save from another process can arrive before the preview finishes.
        let shared = makeMemory(keyword: "shared note")
        _ = try store.update { $0 + [shared] }
        var localChanges = 0
        repository.onLocalChange = { localChanges += 1 }
        try repository.saveLinkPreview(preview, for: memory)

        let stored = try FileMemoryStore(url: file).load()
        let saved = try #require(stored.first { $0.id == memory.id })
        #expect(saved.linkPreview == preview)
        #expect(saved.updatedAt == memory.updatedAt && saved.modifiedAt == memory.modifiedAt)
        #expect(stored.contains(shared))
        #expect(localChanges == 0)
        #expect(repository.indexingTask == nil)
        #expect(try repository.memoriesForBackup().first { $0.id == memory.id }?.linkPreview == nil)
    }

    @Test("Keyword edits keep the preview, while new values and sensitive records clear it")
    func invalidatesOnValueOrSensitivity() throws {
        let memory = makeMemory(keyword: "trip plan", value: original.absoluteString)
        let (repository, store, _) = try makeRepository(memories: [memory])
        try repository.saveLinkPreview(preview, for: memory)

        // The editor opened before the preview was written and still has the original memory.
        let renamed = try repository.update(memory, keyword: "weekend plan", value: memory.value)
        #expect(renamed.linkPreview == preview)

        let edited = try repository.update(renamed, keyword: renamed.keyword, value: replacement.absoluteString)
        try repository.saveLinkPreview(preview, for: memory)
        #expect(try store.load().first?.linkPreview == nil)

        let nextPreview = MemoryLinkPreview(destination: replacement, card: nil)
        try repository.saveLinkPreview(nextPreview, for: edited)
        #expect(try store.load().first?.linkPreview == nextPreview)

        try repository.setSensitive(true, for: edited)
        try repository.saveLinkPreview(nextPreview, for: edited)
        #expect(try store.load().first?.linkPreview == nil)
    }

    @Test("A sync change keeps a device's preview only if the value still matches")
    func mergesMetadataLocally() throws {
        let memory = makeMemory(keyword: "trip plan", value: original.absoluteString)
        let (repository, _, _) = try makeRepository(memories: [memory])
        try repository.saveLinkPreview(preview, for: memory)

        let renamed = try memory.updating(keyword: "weekend plan", value: memory.value, now: Date(timeIntervalSince1970: 10))
        let renameResult = try repository.applyRemote([renamed], deletedIDs: [])
        #expect(renameResult[memory.id]?.linkPreview == preview)

        let edited = try renamed.updating(
            keyword: renamed.keyword, value: replacement.absoluteString, now: Date(timeIntervalSince1970: 20)
        )
        let editResult = try repository.applyRemote([edited], deletedIDs: [])
        #expect(editResult[memory.id]?.value == replacement.absoluteString)
        #expect(editResult[memory.id]?.linkPreview == nil)
    }

    @Test("Replacing a preview checks the metadata the request started with")
    func replacesOnlyTheExpectedPreview() throws {
        let memory = makeMemory(keyword: "trip plan", value: original.absoluteString)
        let (repository, store, _) = try makeRepository(memories: [memory])
        try repository.saveLinkPreview(preview, for: memory)
        let current = try #require(repository.memory(id: memory.id))

        let map = MemoryLinkPreview(destination: original, card: .init(layout: .map, domain: "example.com"))
        try repository.saveLinkPreview(map, for: current)
        try repository.saveLinkPreview(preview, for: current)
        #expect(try store.load().first?.linkPreview == map)
    }
}
