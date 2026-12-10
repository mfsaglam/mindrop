import CloudKit
import Foundation
@testable import MindropCloud
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Aliases")
struct MemoryAliasTests {
    private let now = Date(timeIntervalSince1970: 2_000)

    @Test func aliasesAreNormalizedDeduplicatedAndCapped() throws {
        let aliases = try MemoryAliases.validate(
            ["  kapı  ", "GATE", "Kapı", "", "kapı  no", "door", "porte"], keyword: "gate"
        )
        #expect(aliases == ["kapı", "kapı no", "door"])
    }

    @Test func aShortAliasOrOneWithoutAKeywordIsRefused() {
        #expect(throws: MemoryValidationError.keywordTooShort) { try MemoryAliases.validate(["kp"], keyword: "gate") }
        #expect(throws: MemoryValidationError.aliasNeedsKeyword) { try MemoryAliases.validate(["kapı"], keyword: "") }
        #expect((try? MemoryAliases.validate(["", " "], keyword: "")) == [])
    }

    @Test func plainSpellingFoldsWhatAnEnglishKeyboardCannotType() {
        #expect(MemoryAliases.plainSpelling(of: "Kadıköy") == "Kadikoy")
        #expect(MemoryAliases.plainSpelling(of: "İstanbul şube") == "Istanbul sube")
        #expect(MemoryAliases.plainSpelling(of: "mom’s car") == "mom's car")
        #expect(MemoryAliases.plainSpelling(of: "Straße") == "Strasse")
        #expect(MemoryAliases.plainSpelling(of: "gate") == nil)
        #expect(MemoryAliases.plainSpelling(of: "") == nil)
    }

    @Test func spotlightDrawsAndSplitsEveryKeyword() throws {
        let memory = try Memory.make(keyword: "gate", value: "C24", now: now, aliases: ["kapı no"])
        let attributes = SpotlightAttributesFactory.make(for: memory)
        #expect(attributes.displayName == "C24 · gate · kapı no")
        #expect(attributes.keywords == ["gate", "kapı no", "kapı", "no"])

        let sensitive = try Memory.make(keyword: "door code", value: "4417", now: now, isSensitive: true, aliases: ["kapı kodu"])
        #expect(SpotlightAttributesFactory.make(for: sensitive).displayName == "door code · kapı kodu · 🔒")
    }

    @Test func inAppSearchAndKeywordMatchingSeeAliases() throws {
        let memory = try Memory.make(keyword: "gate", value: "C24", now: now, aliases: ["kapı"])
        #expect(memory.matches(query: "kap"))
        #expect(memory.hasKeyword(matching: "Kapı"))
        #expect(!memory.hasKeyword(matching: "C24"))
    }

    @Test func editingKeepsChangesOrDropsAliases() throws {
        let memory = try Memory.make(keyword: "gate", value: "C24", now: Date(timeIntervalSince1970: 0), aliases: ["kapı"])
        let kept = try memory.updating(keyword: "gate", value: "D7", now: now)
        #expect(kept.aliases == ["kapı"])

        let changed = try memory.updating(
            keyword: "gate", value: "C24", expiresAt: nil, isSensitive: false, aliases: ["kapı", "porte"], now: now
        )
        #expect(changed.aliases == ["kapı", "porte"])
        #expect(changed.updatedAt == now)

        let quick = try memory.updating(keyword: "", value: "C24", expiresAt: nil, isSensitive: false, now: now)
        #expect(quick.aliases.isEmpty)

        // A new keyword equal to an alias takes its place.
        let swapped = try memory.updating(keyword: "kapı", value: "C24", now: now)
        #expect(swapped.aliases.isEmpty)
    }

    @Test func aliasesTravelWithTheNewerTextAndThroughFiles() throws {
        let base = try Memory.make(keyword: "gate", value: "C24", now: Date(timeIntervalSince1970: 0))
        let remote = try base.updating(keyword: "gate", value: "C24", expiresAt: nil, isSensitive: false, aliases: ["kapı"], now: now)
        var local = base
        local.modifiedAt = now.addingTimeInterval(10)
        #expect(Memory.merged(local: local, remote: remote).aliases == ["kapı"])

        let decoded = try JSONDecoder().decode(Memory.self, from: JSONEncoder().encode(remote))
        #expect(decoded.aliases == ["kapı"])
    }

    @Test func aliasesSurviveACloudKitRecord() throws {
        let memory = try Memory.make(keyword: "gate", value: "C24", now: now, aliases: ["kapı"])
        let record = CKRecord(recordType: CloudRecord.recordType, recordID: CloudRecord.recordID(for: memory.id))
        CloudRecord.fill(record, from: memory)
        #expect(record["aliases"] == nil)
        #expect(try #require(CloudRecord.memory(from: record)).aliases == ["kapı"])
    }
}

@Suite("Saving a keyword again, with aliases")
@MainActor
struct NewMemorySavingAliasTests {
    @Test func anAliasMatchesAndReplaceKeepsTheAliases() async throws {
        let existing = try Memory.make(keyword: "gate", value: "C24", now: Date(timeIntervalSince1970: 0), aliases: ["kapı"])
        let (repository, _, _) = try makeRepository(memories: [existing])
        let saving = NewMemorySaving(repository: repository)

        #expect(try await saving.save(NewMemoryDraft(keyword: "Kapı", value: "D7", aliases: ["porte"])) == nil)
        guard case .replaced(let memory) = try await saving.resolve(.replace) else { Issue.record("expected replaced"); return }
        #expect(memory.keyword == "gate")
        #expect(memory.value == "D7")
        #expect(memory.aliases == ["kapı", "porte"])
    }
}
