import Foundation
@testable import MindropDomain
@testable import MindropFeatures
import Testing

@Suite("Memory edits: keyword and expiry history")
struct MemoryEditTests {
    let now = Date(timeIntervalSinceReferenceDate: 50_000)

    @Test("An edit records a new keyword and a new expiry; a value change stays a previous value")
    func records() throws {
        let memory = Memory(keyword: "gate", value: "B12", createdAt: now, updatedAt: now)
        let expiry = now.addingTimeInterval(86_400)
        let edited = try memory.updating(
            keyword: "my gate", value: "C24", expiresAt: expiry, isSensitive: false, now: now
        )
        #expect(edited.edits.map(\.kind) == [.keyword(from: "gate", to: "my gate"), .expiry(from: nil, to: expiry)])
        #expect(edited.previousValues == [PreviousValue(value: "B12", replacedAt: now)])

        let forever = try edited.updating(
            keyword: "my gate", value: "C24", expiresAt: nil, isSensitive: false, now: now.addingTimeInterval(60)
        )
        #expect(forever.edits.first?.kind == .expiry(from: expiry, to: nil))
        #expect(forever.edits.count == 3)
    }

    @Test("Changing nothing, or only sensitivity, records no edit")
    func nothing() throws {
        let memory = Memory(keyword: "gate", value: "B12", createdAt: now, updatedAt: now)
        #expect(try memory.updating(keyword: "gate", value: "B12", now: now).edits.isEmpty)
        #expect(try memory.updating(keyword: "gate", value: "B12", expiresAt: nil, isSensitive: true, now: now).edits.isEmpty)
    }

    @Test("Edits are capped, and two devices' edits merge once each, newest first")
    func capAndMerge() {
        let many = (0..<30).map { MemoryEdit(kind: .keyword(from: "a\($0)", to: "b"), changedAt: now.addingTimeInterval(Double($0))) }
        #expect(Memory.edits([], adding: many).count == Memory.editLimit)

        let shared = MemoryEdit(kind: .keyword(from: "a", to: "b"), changedAt: now)
        let local = MemoryEdit(kind: .expiry(from: nil, to: now), changedAt: now.addingTimeInterval(10))
        let remote = MemoryEdit(kind: .keyword(from: "b", to: "c"), changedAt: now.addingTimeInterval(20))
        #expect(Memory.mergedEdits([local, shared], [remote, shared]) == [remote, local, shared])
    }

    @Test("Older files without edits still decode; edits survive a round trip")
    func coding() throws {
        var memory = Memory(keyword: "gate", value: "B12", createdAt: now, updatedAt: now)
        memory = try memory.updating(keyword: "my gate", value: "B12", now: now)
        let decoded = try JSONDecoder().decode(Memory.self, from: JSONEncoder().encode(memory))
        #expect(decoded.edits == memory.edits)

        let old = #"{"id":"6F1F2A4E-0000-4000-8000-000000000001","keyword":"k","value":"v","createdAt":0,"updatedAt":0}"#
        #expect(try JSONDecoder().decode(Memory.self, from: Data(old.utf8)).edits.isEmpty)
    }
}
