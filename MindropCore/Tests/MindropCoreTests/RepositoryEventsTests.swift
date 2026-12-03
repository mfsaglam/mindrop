import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Repository changes and library reading")
@MainActor
struct RepositoryEventsTests {
    @Test("Every observer hears a change, and a cancelled one stops hearing")
    func observersAndCancellation() throws {
        let (repository, _, _) = try makeRepository()
        var first = 0
        var second = 0
        let firstObservation = repository.observe { event in
            if case .changed = event { first += 1 }
        }
        repository.observe { event in
            if case .changed = event { second += 1 }
        }

        try repository.create(keyword: "wifi", value: "SuperFast2026!")
        firstObservation.cancel()
        try repository.create(keyword: "office door", value: "4821#")

        #expect(first == 1)
        #expect(second == 2)
    }

    @Test("A change taken in from iCloud is reported, but not as local")
    func remoteChangeIsNotLocal() throws {
        let (repository, _, _) = try makeRepository()
        var changes: [MemoryChange] = []
        repository.observe { event in
            if case .changed(let change) = event { changes.append(change) }
        }

        try repository.applyRemote([makeMemory()], deletedIDs: [])

        #expect(changes.count == 1)
        #expect(changes.first?.isLocal == false)
        #expect(changes.first?.saved.count == 1)
    }

    @Test("A change the categorizer made does not start another categorisation pass")
    func categorizerWritesDoNotLoop() async throws {
        let categorizer = CategorizerStub(["wifi": .network])
        let (repository, _, _) = try makeRepository(categorizer: categorizer)

        try repository.create(keyword: "wifi", value: "SuperFast2026!")
        await repository.categorizationTask?.value

        #expect(categorizer.requests == ["wifi"])
        #expect(repository.categorizationTask == nil)
    }

    @Test("The Stack shows live members in its own order, never sensitive, expired or deleted ones")
    func stackReading() {
        let now = Date(timeIntervalSince1970: 1_000)
        let gate = makeMemory(keyword: "gate", value: "C24")
        let seat = makeMemory(keyword: "seat", value: "18A")
        var pin = makeMemory(keyword: "pin", value: "1234")
        pin.isSensitive = true
        var expired = makeMemory(keyword: "parking", value: "B2")
        expired.expiresAt = now.addingTimeInterval(-1)
        var deleted = makeMemory(keyword: "locker", value: "17")
        deleted.deletedAt = now
        let query = LibraryQuery(
            memories: [gate, seat, pin, expired, deleted],
            now: now,
            folderID: { _ in MemoryFolders.generalID },
            stackIDs: [seat.id, pin.id, expired.id, deleted.id, gate.id]
        )

        #expect(query.stackMemories == [seat, gate])
        #expect(query.stackCandidates(matching: "").isEmpty)
    }
}
