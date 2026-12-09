import Foundation
@testable import MindropCore
@testable import MindropDomain
@testable import MindropEntities
import Testing

@Suite("Spotlight entity and priority")
struct SpotlightEntityTests {
    @Test("The Stack ranks above use, and use above the rest")
    func priorityTiers() {
        let rest = SpotlightEntity.priority(inStack: false, usage: nil)
        let usedOnce = SpotlightEntity.priority(inStack: false, usage: SpotlightUsage(lastUsedAt: .now, count: 1))
        let usedOften = SpotlightEntity.priority(inStack: false, usage: SpotlightUsage(lastUsedAt: .now, count: 500))
        let stacked = SpotlightEntity.priority(inStack: true, usage: nil)
        let stackedAndUsed = SpotlightEntity.priority(inStack: true, usage: SpotlightUsage(lastUsedAt: .now, count: 3))

        #expect(rest == 1)
        #expect(usedOnce == 21)
        #expect(usedOften == 101)
        #expect(stacked == 200)
        #expect(stackedAndUsed == 240)
        #expect(rest < usedOnce && usedOnce < usedOften && usedOften < stacked && stacked < stackedAndUsed)
    }

    @Test("The value leads with the keyword under it")
    func keywordMemory() {
        let memory = makeMemory(keyword: "gate", value: "C24")
        let entity = SpotlightEntity.make(for: memory, inStack: false, usage: nil)
        #expect(entity.id == memory.id)
        #expect(entity.title == "C24")
        #expect(entity.subtitle == "gate")
    }

    @Test("A quick memory has its value alone")
    func quickMemory() {
        let entity = SpotlightEntity.make(for: makeMemory(keyword: "", value: "Buy milk"), inStack: false, usage: nil)
        #expect(entity.title == "Buy milk")
        #expect(entity.subtitle == nil)
    }

    @Test("A sensitive memory's value never reaches the entity")
    func sensitiveMemory() {
        let memory = Memory(keyword: "bank pin", value: "4321", createdAt: .now, updatedAt: .now, isSensitive: true)
        let entity = SpotlightEntity.make(for: memory, inStack: false, usage: nil)
        #expect(entity.title == "bank pin")
        #expect(entity.subtitle == SpotlightAttributesFactory.sensitivePlaceholder)
        #expect(!entity.title.contains("4321") && entity.subtitle?.contains("4321") != true)
    }

    @Test("The attributes carry the entity only while the option is on, which is not shipped")
    func followsOption() {
        let memory = makeMemory()
        #expect(SpotlightAttributesFactory.make(for: memory).entity == nil)
        #expect(SpotlightAttributesFactory.make(for: memory, options: .withEntity).entity?.priority == 1)
    }

    @Test("The note experiment wins over the plain entity, and is off as shipped")
    func entityKind() {
        #expect(SpotlightOptions.shipping.entityKind == nil)
        #expect(SpotlightOptions(associatesEntity: true).entityKind == .memory)
        #expect(SpotlightOptions(associatesEntity: true, associatesNoteEntity: true).entityKind == .note)
        let note = SpotlightAttributesFactory.make(for: makeMemory(), options: SpotlightOptions(associatesNoteEntity: true))
        #expect(note.entity?.kind == .note)
    }

    @Test("Options stored before the entity existed decode with it as shipped, off")
    func oldOptionsDecode() throws {
        let data = Data(#"{"showsCategoryIcon":false,"offersCall":true,"offersDirections":false}"#.utf8)
        let options = try JSONDecoder().decode(SpotlightOptions.self, from: data)
        #expect(!options.associatesEntity)
        #expect(!options.showsCategoryIcon)
    }

    @Test("With the shipped options, joining the Stack does not reindex")
    @MainActor
    func stackWithoutEntity() async throws {
        let memory = makeMemory()
        let (repository, _, indexer) = try makeRepository(memories: [memory])
        try repository.setStackMembership([memory.id], included: true)
        await repository.indexingTask?.value
        #expect(indexer.operations.isEmpty)
    }
}

@Suite("Spotlight priority follows the Stack and use")
@MainActor
struct SpotlightPriorityTests {
    @Test("Joining and leaving the Stack reindexes with the new priority")
    func stackMembership() async throws {
        let memory = makeMemory(keyword: "gate", value: "C24")
        let (repository, _, indexer) = try makeRepository(memories: [memory], options: .withEntity)

        try repository.setStackMembership([memory.id], included: true)
        await repository.indexingTask?.value
        #expect(indexer.attributes(of: memory.id)?.entity?.priority == SpotlightEntity.stackPriority)

        try repository.setStackMembership([memory.id], included: false)
        await repository.indexingTask?.value
        #expect(indexer.attributes(of: memory.id)?.entity?.priority == SpotlightEntity.basePriority)
    }

    @Test("A memory saved straight into the Stack is indexed with the Stack's priority")
    func createdInStack() async throws {
        let (repository, _, indexer) = try makeRepository(options: .withEntity)
        let memory = try repository.create(keyword: "room", value: "512", addsToStack: true)
        await repository.indexingTask?.value
        #expect(indexer.attributes(of: memory.id)?.entity?.priority == SpotlightEntity.stackPriority)
    }

    @Test("Opening a memory raises its priority")
    func use() async throws {
        let memory = makeMemory()
        let (repository, _, indexer) = try makeRepository(memories: [memory], options: .withEntity)
        repository.recordUse(of: memory)
        await repository.indexingTask?.value
        #expect(indexer.attributes(of: memory.id)?.entity?.priority == 21)
    }
}

@Suite("App entity for what a share extension indexed")
@MainActor
struct SpotlightEntityCatchUpTests {
    private let current = SpotlightSyncState(indexFormatVersion: SpotlightSynchronizer.currentIndexFormatVersion)

    @Test("The app adds the entity to what the extension indexed without it")
    func catchUp() async {
        let state = InMemorySpotlightSyncStateStore(current)
        let appIndexer = SpotlightIndexerSpy()
        appIndexer.attachesEntities = true
        // The app's synchronizer is created first and reads the state before the extension writes.
        let app = SpotlightSynchronizer(indexer: appIndexer, stateStore: state, options: { .withEntity })
        let extensionIndexer = SpotlightIndexerSpy()
        let shared = SpotlightSynchronizer(indexer: extensionIndexer, stateStore: state, options: { .withEntity })

        let memory = makeMemory()
        await shared.index([memory])
        #expect(shared.memoriesWithoutEntity == [memory.id])

        await app.catchUp(allMemories: [memory])
        #expect(appIndexer.operations == [.index([memory.id])])
        #expect(app.memoriesWithoutEntity.isEmpty)
        #expect(try! state.load().withoutEntity.isEmpty)

        // Nothing left to do the next time.
        await app.catchUp(allMemories: [memory])
        #expect(appIndexer.operations.count == 1)
    }

    @Test("A memory deleted or expired before the app came back is not indexed again")
    func settledMemories() async {
        let deleted = makeMemory(keyword: "a")
        var gone = deleted
        gone.deletedAt = Date(timeIntervalSince1970: 50)
        let expired = Memory(
            keyword: "b", value: "x", createdAt: .distantPast, updatedAt: .distantPast,
            expiresAt: Date(timeIntervalSince1970: 10)
        )
        var waiting = current
        waiting.withoutEntity = [deleted.id, expired.id, UUID()]
        let state = InMemorySpotlightSyncStateStore(waiting)
        let indexer = SpotlightIndexerSpy()
        indexer.attachesEntities = true
        let app = SpotlightSynchronizer(
            indexer: indexer, stateStore: state, options: { .withEntity }, now: { Date(timeIntervalSince1970: 100) }
        )

        await app.catchUp(allMemories: [gone, expired])
        #expect(indexer.operations.isEmpty)
        #expect(app.memoriesWithoutEntity.isEmpty)
    }

    @Test("An indexer that cannot attach the entity leaves the list alone")
    func extensionDoesNotCatchUp() async {
        var waiting = current
        let memory = makeMemory()
        waiting.withoutEntity = [memory.id]
        let indexer = SpotlightIndexerSpy()
        let synchronizer = SpotlightSynchronizer(
            indexer: indexer, stateStore: InMemorySpotlightSyncStateStore(waiting), options: { .withEntity }
        )
        await synchronizer.catchUp(allMemories: [memory])
        #expect(indexer.operations.isEmpty)
        #expect(synchronizer.memoriesWithoutEntity == [memory.id])
    }

    @Test("With the option off, nothing waits for an entity")
    func optionOff() async {
        let synchronizer = SpotlightSynchronizer(
            indexer: SpotlightIndexerSpy(), stateStore: InMemorySpotlightSyncStateStore(current),
            options: { SpotlightOptions(associatesEntity: false) }
        )
        await synchronizer.index([makeMemory()])
        #expect(synchronizer.memoriesWithoutEntity.isEmpty)
    }

    @Test("The launch pass adds missing entities too")
    func resumeCatchesUp() async {
        let memory = makeMemory()
        var waiting = current
        waiting.withoutEntity = [memory.id]
        let indexer = SpotlightIndexerSpy()
        indexer.attachesEntities = true
        let app = SpotlightSynchronizer(
            indexer: indexer, stateStore: InMemorySpotlightSyncStateStore(waiting), options: { .withEntity }
        )
        await app.resume(allMemories: [memory])
        #expect(indexer.attributes(of: memory.id)?.entity != nil)
        #expect(app.memoriesWithoutEntity.isEmpty)
    }

    @Test("What the extension indexed is logged as waiting for the app")
    func logs() async {
        let log = SpotlightEventLog()
        let synchronizer = SpotlightSynchronizer(
            indexer: SpotlightIndexerSpy(), stateStore: InMemorySpotlightSyncStateStore(current),
            options: { .withEntity }, eventLog: log
        )
        await synchronizer.index([makeMemory(keyword: "gate", value: "C24")])
        #expect(log.entries.map(\.message) == ["Indexed “gate”: no entity yet, app adds it (priority 1)"])
    }
}

@Suite("Spotlight event log")
struct SpotlightEventLogTests {
    @Test("Newest first, and capped")
    func capped() {
        let log = SpotlightEventLog(capacity: 2)
        log.add("one")
        log.add("two")
        log.add("three")
        #expect(log.entries.map(\.message) == ["three", "two"])
        log.clear()
        #expect(log.entries.isEmpty)
    }

    @Test("Memories are named without a sensitive value")
    func labels() {
        let sensitive = Memory(keyword: "pin", value: "4321", createdAt: .now, updatedAt: .now, isSensitive: true)
        #expect(SpotlightEventLog.label(for: sensitive) == "“pin”")
        #expect(SpotlightEventLog.label(for: makeMemory(keyword: "gate", value: "C24")) == "“gate”")
        let long = makeMemory(keyword: "", value: String(repeating: "a", count: 30))
        #expect(SpotlightEventLog.label(for: long) == "“\(String(repeating: "a", count: 24))…”")
    }
}

@Suite("Memory entities")
@MainActor
struct MemoryEntityTests {
    @Test("The query offers live memories only, in the order asked")
    func query() {
        let kept = makeMemory(keyword: "gate", value: "C24")
        let other = makeMemory(keyword: "room", value: "512")
        var deleted = makeMemory(keyword: "old")
        deleted.deletedAt = Date(timeIntervalSince1970: 500)
        let expired = Memory(
            keyword: "parking", value: "B2", createdAt: .distantPast, updatedAt: .distantPast,
            expiresAt: Date(timeIntervalSince1970: 10)
        )

        let found = MemoryEntityLookup.contents(
            for: [other.id, kept.id, deleted.id, expired.id, UUID()],
            in: [kept, other, deleted, expired],
            isInStack: { $0 == kept.id },
            now: Date(timeIntervalSince1970: 1_000),
            kind: .memory
        )
        #expect(found.map(\.id) == [other.id, kept.id])
        #expect(found.last?.title == "C24")
        #expect(found.last?.subtitle == "gate")
        #expect(found.last?.isInStack == true)
    }

    @Test("A note entity takes the value as its name, the keyword as content, and the Stack as pinned")
    @available(macOS 27.0, *)
    func noteEntity() {
        let memory = Memory(
            keyword: "gate", value: "C24",
            createdAt: Date(timeIntervalSince1970: 10), updatedAt: Date(timeIntervalSince1970: 20)
        )
        let note = MemoryNoteEntity(SpotlightEntity.make(for: memory, inStack: true, usage: nil, kind: .note))
        #expect(note.id == memory.id)
        #expect(note.name == "C24")
        #expect(note.content.map { String($0.characters) } == "gate")
        #expect(note.isPinned)
        #expect(note.creationDate == Date(timeIntervalSince1970: 10))
        #expect(note.modificationDate == Date(timeIntervalSince1970: 20))
        #expect(note.folder == nil && note.attachments.isEmpty)
    }

    @Test("An open request waits for the app, then goes straight through")
    func openRequest() {
        let request = MemoryOpenRequest()
        let id = UUID()
        request.request(.memory(id))
        #expect(request.pending == .memory(id))

        var handled: [MemoryOpenRequest.Destination] = []
        request.handle { handled.append($0) }
        #expect(handled == [.memory(id)])
        #expect(request.pending == nil)

        request.request(.search("gate"))
        #expect(handled == [.memory(id), .search("gate")])
    }

    @Test("A tapped result always runs in the app")
    @available(macOS 26.0, *)
    func opensApp() {
        #expect(OpenMemoryIntent.supportedModes == .foreground)
    }
}

extension SpotlightOptions {
    /// The shipped options with the app entity on, as Debug's switch sets them.
    static let withEntity = SpotlightOptions(associatesEntity: true)
}
