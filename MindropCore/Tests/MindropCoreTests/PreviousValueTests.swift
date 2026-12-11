import Foundation
@testable import MindropCore
@testable import MindropDomain
@testable import MindropFeatures
import Testing

@Suite("Previous values")
struct PreviousValueTests {
    private let now = Date(timeIntervalSince1970: 2_000)

    @Test func changingTheValueKeepsTheOldOneOnTop() throws {
        let memory = makeMemory(keyword: "gate", value: "B12")
        let edited = try memory.updating(keyword: "gate", value: "C24", now: now)
        #expect(edited.previousValues == [PreviousValue(value: "B12", replacedAt: now)])
    }

    @Test func changingOnlyTheKeywordOrExpiryAddsNothing() throws {
        let memory = makeMemory(keyword: "gate", value: "B12")
        #expect(try memory.updating(keyword: "my gate", value: "B12", now: now).previousValues.isEmpty)
        #expect(try memory.updating(keyword: "gate", value: "B12", expiresAt: now, isSensitive: false, now: now)
            .previousValues.isEmpty)
    }

    @Test func historyIsCappedAndRestoringDoesNotListAValueTwice() {
        var history: [PreviousValue] = []
        var current = "v0"
        for index in 1...12 {
            history = Memory.previousValues(history, replacing: current, with: "v\(index)", at: now)
            current = "v\(index)"
        }
        #expect(history.count == Memory.previousValueLimit)
        #expect(history.first?.value == "v11")
        // Bringing back v5 takes it out of the history and puts v12 on top.
        history = Memory.previousValues(history, replacing: "v12", with: "v5", at: now)
        #expect(history.first?.value == "v12")
        #expect(!history.contains { $0.value == "v5" })
    }

    @Test func oldFilesDecodeWithNoHistoryAndNewOnesRoundTrip() throws {
        let old = #"{"id":"6E9C3B1A-0F4B-4C1F-9D63-2B9E5F7A1C11","keyword":"gate","value":"B12","createdAt":0,"updatedAt":0}"#
        let decoded = try JSONDecoder().decode(Memory.self, from: Data(old.utf8))
        #expect(decoded.previousValues.isEmpty)

        let edited = try decoded.updating(keyword: "gate", value: "C24", now: now)
        let roundTripped = try JSONDecoder().decode(Memory.self, from: JSONEncoder().encode(edited))
        #expect(roundTripped.previousValues == edited.previousValues)
    }

    @Test func mergingKeepsTheHistoryOfTheNewerText() throws {
        let base = makeMemory(keyword: "gate", value: "B12")
        let remote = try base.updating(keyword: "gate", value: "C24", now: now)
        var local = base
        local.isSensitive = false
        local.modifiedAt = now.addingTimeInterval(10)
        let merged = Memory.merged(local: local, remote: remote)
        #expect(merged.value == "C24")
        #expect(merged.previousValues.map(\.value) == ["B12"])
    }

    @Test func keywordsMatchIgnoringCaseAndSpacing() {
        let memory = makeMemory(keyword: "Gate", value: "B12")
        #expect(memory.hasKeyword(matching: "gate"))
        #expect(memory.hasKeyword(matching: "  GATE "))
        #expect(!memory.hasKeyword(matching: "gate 2"))
        #expect(!makeMemory(keyword: "", value: "gate").hasKeyword(matching: "gate"))
    }
}

@Suite("Saving a keyword again")
@MainActor
struct NewMemorySavingTests {
    @Test func aNewKeywordIsSavedWithoutAsking() async throws {
        let (repository, _, _) = try makeRepository()
        let saving = NewMemorySaving(repository: repository)
        let outcome = try await saving.save(NewMemoryDraft(keyword: "gate", value: "B12"))
        guard case .created = outcome else { Issue.record("expected created"); return }
        #expect(saving.match == nil)
    }

    @Test func aUsedKeywordAsksAndReplaceKeepsOneMemory() async throws {
        let existing = makeMemory(keyword: "Gate", value: "B12")
        let (repository, _, _) = try makeRepository(memories: [existing])
        let saving = NewMemorySaving(repository: repository)

        #expect(try await saving.save(NewMemoryDraft(keyword: "gate", value: "C24")) == nil)
        #expect(saving.match?.id == existing.id)

        let outcome = try await saving.resolve(.replace)
        guard case .replaced(let memory) = outcome else { Issue.record("expected replaced"); return }
        #expect(memory.id == existing.id)
        #expect(memory.keyword == "Gate")
        #expect(memory.value == "C24")
        #expect(memory.previousValues.map(\.value) == ["B12"])
        #expect(repository.memories.count == 1)
        #expect(saving.match == nil)
    }

    @Test func keepBothAddsAnotherMemory() async throws {
        let (repository, _, _) = try makeRepository(memories: [makeMemory(keyword: "gate", value: "B12")])
        let saving = NewMemorySaving(repository: repository)
        _ = try await saving.save(NewMemoryDraft(keyword: "gate", value: "C24"))
        let outcome = try await saving.resolve(.keepBoth)
        guard case .created = outcome else { Issue.record("expected created"); return }
        #expect(repository.memories.count == 2)
    }

    @Test func cancelSavesNothing() async throws {
        let (repository, _, _) = try makeRepository(memories: [makeMemory(keyword: "gate", value: "B12")])
        let saving = NewMemorySaving(repository: repository)
        _ = try await saving.save(NewMemoryDraft(keyword: "gate", value: "C24"))
        saving.cancel()
        #expect(try await saving.resolve(.replace) == nil)
        #expect(repository.memories.map(\.value) == ["B12"])
    }

    @Test func theSameValueIsNotAskedAbout() async throws {
        let existing = makeMemory(keyword: "gate", value: "B12")
        let (repository, _, _) = try makeRepository(memories: [existing])
        let saving = NewMemorySaving(repository: repository)
        let outcome = try await saving.save(NewMemoryDraft(keyword: "GATE", value: "B12"))
        #expect(outcome == .replaced(existing))
        #expect(repository.memories.count == 1)
    }

    @Test func quickMemoriesAndDeletedOnesAreNeverMatched() async throws {
        var deleted = makeMemory(keyword: "gate", value: "B12")
        deleted.deletedAt = Date(timeIntervalSince1970: 500)
        let (repository, _, _) = try makeRepository(memories: [deleted, makeMemory(keyword: "", value: "B12")])
        let saving = NewMemorySaving(repository: repository)
        let outcome = try await saving.save(NewMemoryDraft(keyword: "gate", value: "C24"))
        guard case .created = outcome else { Issue.record("expected created"); return }
        #expect(try await saving.save(NewMemoryDraft(keyword: "", value: "B12")) != nil)
    }

    @Test func replacingASensitiveMemoryKeepsItSensitive() async throws {
        var existing = makeMemory(keyword: "door code", value: "1234")
        existing.isSensitive = true
        let (repository, _, _) = try makeRepository(memories: [existing])
        let saving = NewMemorySaving(repository: repository)
        _ = try await saving.save(NewMemoryDraft(keyword: "door code", value: "5678"))
        guard case .replaced(let memory) = try await saving.resolve(.replace) else { Issue.record("expected replaced"); return }
        #expect(memory.isSensitive)
    }

    @Test func invalidDraftsThrowBeforeAsking() async throws {
        let (repository, _, _) = try makeRepository(memories: [makeMemory(keyword: "gate", value: "B12")])
        let saving = NewMemorySaving(repository: repository)
        await #expect(throws: MemoryValidationError.emptyValue) {
            _ = try await saving.save(NewMemoryDraft(keyword: "gate", value: "  "))
        }
        #expect(saving.match == nil)
    }
}

@Suite("Previous on the detail screen")
@MainActor
struct PreviousOnDetailTests {
    @available(iOS 26.0, macOS 26.0, *)
    @Test func restoringBringsAnOldValueBackAndKeepsTheCurrentOne() throws {
        let (repository, _, _) = try makeRepository()
        let created = try repository.create(keyword: "gate", value: "B12")
        let edited = try repository.update(created, keyword: "gate", value: "C24")
        let model = MemoryDetailModel(repository: repository)

        guard case .value(let old) = try #require(model.history(of: edited).first) else {
            Issue.record("Expected a previous value first"); return
        }
        model.restore(old, for: edited)

        let restored = try #require(repository.memory(id: created.id))
        #expect(restored.value == "B12")
        #expect(restored.previousValues.map(\.value) == ["C24"])
        #expect(!model.changeFailed)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test func recentlyDeletedShowsNoHistory() throws {
        let (repository, _, _) = try makeRepository()
        let created = try repository.create(keyword: "gate", value: "B12")
        var edited = try repository.update(created, keyword: "gate", value: "C24")
        edited.deletedAt = Date(timeIntervalSince1970: 1_000)
        #expect(MemoryDetailModel(repository: repository).history(of: edited).isEmpty)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test func historyListsValuesAndEditsNewestFirstAndShowsThreeUntilShowAll() throws {
        let clock = TestClock()
        let (repository, _, _) = try makeRepository(now: clock.reading)
        var memory = try repository.create(keyword: "gate", value: "B12")
        clock.now += 60
        memory = try repository.update(memory, keyword: "my gate", value: "C24")
        clock.now += 60
        memory = try repository.update(memory, keyword: "my gate", value: "D7")
        clock.now += 60
        try repository.setExpiry(clock.now.addingTimeInterval(3_600), for: memory)
        memory = try #require(repository.memory(id: memory.id))

        let model = MemoryDetailModel(repository: repository)
        let history = model.history(of: memory)
        #expect(history.count == 4)
        guard case .edit(let expiry) = history[0], case .expiry = expiry.kind else {
            Issue.record("Expected the expiry change first"); return
        }
        guard case .value(let c24) = history[1], c24.value == "C24" else {
            Issue.record("Expected C24 second"); return
        }
        // One save changed the keyword and the value: the value comes first.
        guard case .value(let b12) = history[2], b12.value == "B12",
              case .edit(let keyword) = history[3], keyword.kind == .keyword(from: "gate", to: "my gate") else {
            Issue.record("Expected B12, then the keyword change"); return
        }
        #expect(model.visibleHistory(history, showsAll: false).count == MemoryDetailModel.historyPreviewCount)
        #expect(model.visibleHistory(history, showsAll: true).count == 4)
    }
}
