import Foundation
import MindropWidgetData
import Testing

@Suite("Stack widget snapshot")
struct StackWidgetSnapshotTests {
    @Test("Only visible expiry dates produce timeline entries and promote the next eligible record")
    func expiryTimeline() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let firstExpiry = now.addingTimeInterval(900)
        let secondExpiry = now.addingTimeInterval(1_800)
        let snapshot = StackWidgetSnapshot(records: [
            .init(keyword: "Gate", value: "C24", expiresAt: firstExpiry),
            .init(keyword: "Seat", value: "18A", expiresAt: secondExpiry),
            .init(keyword: "Locker", value: "B17", expiresAt: now.addingTimeInterval(600)),
            .init(keyword: "Room", value: "412"),
        ])

        let timeline = snapshot.displayTimeline(startingAt: now, capacity: 2)
        #expect(timeline.frames.map(\.date) == [now, firstExpiry, secondExpiry])
        #expect(timeline.frames.map { $0.records.map(\.value) } == [
            ["C24", "18A"], ["18A", "412"], ["412"],
        ])
        #expect(timeline.refreshAt == nil)
    }

    @Test("Long expiry chains renew the timeline while a valid entry is still visible")
    func renewsLongTimeline() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let snapshot = StackWidgetSnapshot(records: (1...30).map { index in
            .init(keyword: "Room", value: String(index), expiresAt: now.addingTimeInterval(Double(index * 600)))
        })

        let timeline = snapshot.displayTimeline(startingAt: now, capacity: 1)
        #expect(timeline.frames.first?.records.first?.value == "1")
        #expect(timeline.frames.last?.records.first?.value == "24")
        #expect(timeline.refreshAt == timeline.frames.last?.date)
    }

    @Test("A widget opens the memory it shows alone, the Stack otherwise; each record its own memory")
    func links() throws {
        let gate = StackWidgetSnapshot.Record(id: UUID(), keyword: "Gate", value: "C24")
        let seat = StackWidgetSnapshot.Record(id: UUID(), keyword: "Seat", value: "18A")
        let example = StackWidgetSnapshot.Record(keyword: "Room", value: "412")

        #expect(gate.url == MemoryWidgetURL.memory(gate.id!))
        #expect(MemoryWidgetURL.memoryID(from: gate.url) == gate.id)
        #expect(example.url == StackWidgetSnapshot.stackURL)
        #expect(StackWidgetSnapshot.widgetURL(for: [gate]) == gate.url)
        #expect(StackWidgetSnapshot.widgetURL(for: [gate, seat]) == StackWidgetSnapshot.stackURL)
        #expect(StackWidgetSnapshot.widgetURL(for: []) == StackWidgetSnapshot.stackURL)
    }

    @Test("A snapshot written before records carried their memory still reads")
    func olderSnapshot() throws {
        let data = Data(#"{"records":[{"keyword":"Gate","value":"C24"}]}"#.utf8)
        let snapshot = try #require(StackWidgetSnapshot.decode(data))
        #expect(snapshot.records.first?.id == nil)
        #expect(snapshot.records.first?.value == "C24")
    }
}

@Suite("Stack widget: inline and circular")
struct StackWidgetGlanceTests {
    typealias Record = StackWidgetSnapshot.Record

    @Test("Inline is the value's first line, then the keyword; a quick memory its value alone")
    func inline() {
        #expect(StackWidgetGlance.inline(Record(keyword: "gate", value: "C24")) == "C24 · gate")
        #expect(StackWidgetGlance.inline(Record(keyword: "parking", value: "B2 147\nKadıköy")) == "B2 147 · parking")
        #expect(StackWidgetGlance.inline(Record(keyword: "", value: "Buy filter")) == "Buy filter")
    }

    @Test("Circular shows the first short one-line value, else the Stack, else a new memory button")
    func circular() {
        let long = Record(id: UUID(), keyword: "parking", value: "B2 blue 147")
        let twoLines = Record(id: UUID(), keyword: "wifi", value: "Ev\nSuperFast")
        let gate = Record(id: UUID(), keyword: "gate", value: "C24")
        let seat = Record(id: UUID(), keyword: "seat", value: "18A")

        #expect(StackWidgetGlance.circular([long, twoLines, gate, seat]) == .value(gate, text: "C24"))
        #expect(StackWidgetGlance.circular([long, twoLines]) == .stack(count: 2))
        #expect(StackWidgetGlance.circular([]) == .empty)
        #expect(StackWidgetGlance.url(for: .value(gate, text: "C24")) == gate.url)
        #expect(StackWidgetGlance.url(for: .stack(count: 2)) == StackWidgetSnapshot.stackURL)
    }
}

@Suite("Stack widget: countdown")
struct StackWidgetCountdownTests {
    typealias Record = StackWidgetSnapshot.Record

    @Test("A memory counts down in its last day only; a permanent one never")
    func countdown() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let soon = now.addingTimeInterval(2 * 3600)
        let later = now.addingTimeInterval(3 * 86_400)
        #expect(Record(keyword: "gate", value: "C24", expiresAt: soon).countdown(at: now) == now...soon)
        #expect(Record(keyword: "trip", value: "PNR", expiresAt: later).countdown(at: now) == nil)
        #expect(Record(keyword: "gate", value: "C24", expiresAt: soon).countdown(at: soon) == nil)
        #expect(Record(keyword: "room", value: "412").countdown(at: now) == nil)
    }

    @Test("Years away, the Live Activity gets no countdown; a day away, it does")
    func farExpiry() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        #expect(ExpiryCountdown.interval(until: now.addingTimeInterval(7 * 365 * 86_400), at: now) == nil)
        let tomorrow = now.addingTimeInterval(ExpiryCountdown.window)
        #expect(ExpiryCountdown.interval(until: tomorrow, at: now) == now...tomorrow)
    }

    @Test("The timeline is drawn again when a visible memory's countdown starts")
    func timelineStartsCountdown() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let expiry = now.addingTimeInterval(3 * 86_400)
        let start = expiry.addingTimeInterval(-ExpiryCountdown.window)
        let snapshot = StackWidgetSnapshot(records: [.init(keyword: "trip", value: "PNR", expiresAt: expiry)])

        let timeline = snapshot.displayTimeline(startingAt: now, capacity: 1)
        let lastHour = expiry.addingTimeInterval(-StackWidgetRelevance.finalWindow)
        #expect(timeline.frames.map(\.date) == [now, start, lastHour, expiry])
        #expect(timeline.frames[1].records.first?.countdown(at: start) == start...expiry)
    }
}

@Suite("Stack widget: Smart Stack relevance")
struct StackWidgetRelevanceTests {
    typealias Record = StackWidgetSnapshot.Record

    @Test("Nothing urgent scores 0; a shown memory's last day 50, its last hour 100")
    func scores() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let room = Record(keyword: "room", value: "412")
        let trip = Record(keyword: "trip", value: "PNR", expiresAt: now.addingTimeInterval(3 * 86_400))
        let gate = Record(keyword: "gate", value: "C24", expiresAt: now.addingTimeInterval(5 * 3600))
        let locker = Record(keyword: "locker", value: "B17", expiresAt: now.addingTimeInterval(30 * 60))

        #expect(StackWidgetRelevance.score(for: [], at: now) == 0)
        #expect(StackWidgetRelevance.score(for: [room, trip], at: now) == 0)
        #expect(StackWidgetRelevance.score(for: [room, gate], at: now) == 50)
        #expect(StackWidgetRelevance.score(for: [gate, locker], at: now) == 100)
        #expect(StackWidgetRelevance.score(for: [locker], at: now.addingTimeInterval(30 * 60)) == 0)
    }

    @Test("Each frame scores what it shows: rising through the last day and hour, back to 0 once gone")
    func timeline() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let expiry = now.addingTimeInterval(2 * 86_400)
        let snapshot = StackWidgetSnapshot(records: [
            .init(keyword: "trip", value: "PNR", expiresAt: expiry),
            .init(keyword: "room", value: "412"),
        ])

        let frames = snapshot.displayTimeline(startingAt: now, capacity: 2).frames
        #expect(frames.map(\.relevance) == [0, 50, 100, 0])
        #expect(frames.last?.records.map(\.value) == ["412"])
    }

    @Test("A memory the widget has no room for does not raise it")
    func hiddenRecord() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let snapshot = StackWidgetSnapshot(records: [
            .init(keyword: "room", value: "412"),
            .init(keyword: "gate", value: "C24", expiresAt: now.addingTimeInterval(1800)),
        ])
        #expect(snapshot.displayTimeline(startingAt: now, capacity: 1).frames.map(\.relevance) == [0])
        #expect(snapshot.displayTimeline(startingAt: now, capacity: 2).frames.first?.relevance == 100)
    }
}

@Suite("Stack widget: copy")
struct StackWidgetCopyTests {
    typealias Record = StackWidgetSnapshot.Record

    @Test("Copies a memory still in the Stack and not expired; nothing for one that left")
    func copyableValue() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let gate = Record(id: UUID(), keyword: "gate", value: "C24", expiresAt: now.addingTimeInterval(60))
        let room = Record(id: UUID(), keyword: "room", value: "412")
        let snapshot = StackWidgetSnapshot(records: [gate, room])

        #expect(snapshot.copyableValue(for: room.id!, at: now) == "412")
        #expect(snapshot.copyableValue(for: gate.id!, at: now) == "C24")
        #expect(snapshot.copyableValue(for: gate.id!, at: now.addingTimeInterval(60)) == nil)
        #expect(snapshot.copyableValue(for: UUID(), at: now) == nil)
    }

    @Test("The copied memory wears a checkmark for two seconds, then the widget is drawn again")
    func checkmark() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let room = Record(id: UUID(), keyword: "room", value: "412")
        let snapshot = StackWidgetSnapshot(records: [room])
        let mark = StackWidgetCopyMark(id: room.id!, copiedAt: now)

        let frames = snapshot.displayTimeline(startingAt: now, capacity: 1, copied: mark).frames
        #expect(frames.map(\.date) == [now, now.addingTimeInterval(StackWidgetCopyMark.duration)])
        #expect(frames.map(\.copiedID) == [room.id, nil])
    }

    @Test("An old mark, or one for a memory the widget does not show, changes nothing")
    func staleMark() {
        let now = Date(timeIntervalSinceReferenceDate: 10_000)
        let room = Record(id: UUID(), keyword: "room", value: "412")
        let gate = Record(id: UUID(), keyword: "gate", value: "C24")
        let snapshot = StackWidgetSnapshot(records: [room, gate])

        let old = StackWidgetCopyMark(id: room.id!, copiedAt: now.addingTimeInterval(-5))
        #expect(snapshot.displayTimeline(startingAt: now, capacity: 1, copied: old).frames.map(\.copiedID) == [nil])
        let hidden = StackWidgetCopyMark(id: gate.id!, copiedAt: now)
        #expect(snapshot.displayTimeline(startingAt: now, capacity: 1, copied: hidden).frames.map(\.copiedID) == [nil])
    }
}
