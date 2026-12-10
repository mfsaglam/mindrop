import Foundation
@testable import MindropCore
@testable import MindropDomain
@testable import MindropEntities
import Testing

@Suite("Siri and Shortcuts")
struct SiriMemoryLookupTests {
    private let now = Date(timeIntervalSince1970: 1_000)

    private func memory(_ keyword: String, _ value: String, aliases: [String] = []) throws -> Memory {
        try Memory.make(keyword: keyword, value: value, now: Date(timeIntervalSince1970: 0), aliases: aliases)
    }

    @Test func onlyLiveMemoriesWithAKeywordAreNamedInOrderAndCapped() throws {
        let gate = try memory("gate", "C24")
        let quick = try memory("", "buy milk")
        var deleted = try memory("old gate", "A1")
        deleted.deletedAt = Date(timeIntervalSince1970: 500)
        let expired = try Memory.make(
            keyword: "parking", value: "B2", now: .distantPast, expiresAt: Date(timeIntervalSince1970: 10)
        )
        let room = try memory("room", "512")
        let named = SiriMemoryLookup.named(in: [gate, quick, deleted, expired, room], now: now)
        #expect(named.map(\.keyword) == ["gate", "room"])
        #expect(SiriMemoryLookup.named(in: [gate, room], now: now, limit: 1).map(\.keyword) == ["gate"])
    }

    @Test func aSpokenNameFindsTheKeywordOrAliasFirst() throws {
        let gate = try memory("gate", "C24", aliases: ["kapı"])
        let gateCode = try memory("gate code", "9911")
        let note = try memory("trip", "the gate opens at 9")
        let all = [gate, gateCode, note]

        #expect(SiriMemoryLookup.memories(named: "Gate", in: all, now: now).map(\.id) == [gate.id])
        // Speech gives no dotless ı: kapi is kapı.
        #expect(SiriMemoryLookup.memories(named: "kapi", in: all, now: now).map(\.id) == [gate.id])
        #expect(SiriMemoryLookup.memories(named: "code", in: all, now: now).map(\.id) == [gateCode.id])
        #expect(SiriMemoryLookup.memories(named: "opens", in: all, now: now).map(\.id) == [note.id])
        #expect(SiriMemoryLookup.memories(named: "  ", in: all, now: now).isEmpty)
        // A word of a sensitive memory's value finds nothing.
        let pin = try Memory.make(keyword: "card", value: "bank pin 4417", now: now, isSensitive: true)
        #expect(SiriMemoryLookup.memories(named: "bank", in: [pin], now: now).isEmpty)
    }

    @Test func aSensitiveMemoryIsNeverRead() throws {
        #expect(SiriMemoryLookup.reading(of: try memory("gate", "C24")) == .value("C24"))
        let code = try Memory.make(keyword: "door code", value: "4417", now: now, isSensitive: true)
        #expect(SiriMemoryLookup.reading(of: code) == .hidden)
    }

    @Test func theEntityIsNamedByTheKeywordWithAliasesAsSynonyms() throws {
        let entity = MemoryEntity(try memory("gate", "C24", aliases: ["kapı"]))
        #expect(entity.title == "gate")
        #expect(entity.subtitle == nil)
        #expect(entity.synonyms == ["kapı"])
        // A quick memory is named by its first line.
        #expect(MemoryEntity(try memory("", "buy milk\nand eggs")).title == "buy milk")
    }
}
