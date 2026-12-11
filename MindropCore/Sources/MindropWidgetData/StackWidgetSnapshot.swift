import Foundation

/// The display-only copy of the Stack shared by Mindrop and the widget extension.
public struct StackWidgetSnapshot: Codable, Equatable, Sendable {
    public struct Record: Codable, Equatable, Sendable {
        /// The memory it shows. Nil in snapshots written before widgets opened memories,
        /// and in the gallery's examples.
        public let id: UUID?
        public let keyword: String
        public let value: String
        public let expiresAt: Date?

        public init(id: UUID? = nil, keyword: String, value: String, expiresAt: Date? = nil) {
            self.id = id
            self.keyword = keyword
            self.value = value
            self.expiresAt = expiresAt
        }

        /// Opens the memory, or the Stack when the record does not say which memory it is.
        public var url: URL {
            id.map(MemoryWidgetURL.memory) ?? StackWidgetSnapshot.stackURL
        }

        /// What a widget counts down at `date` (`ExpiryCountdown`). The system draws the
        /// timer, so it runs without new entries.
        public func countdown(at date: Date) -> ClosedRange<Date>? {
            expiresAt.flatMap { ExpiryCountdown.interval(until: $0, at: date) }
        }

        /// Moments the widget must be drawn again besides the expiry: its countdown
        /// starts, and its Smart Stack score rises for the last hour.
        var redrawDates: [Date] {
            guard let expiresAt else { return [] }
            return [expiresAt, ExpiryCountdown.start(for: expiresAt), StackWidgetRelevance.finalStart(for: expiresAt)]
        }
    }

    public struct Frame: Sendable {
        public let date: Date
        public let records: [Record]
        /// The shown memory just copied from the widget, which wears a checkmark.
        public var copiedID: UUID? = nil
        /// Memories alive at `date`, shown or not, so a widget can say how many it leaves out.
        public var liveCount: Int = 0

        /// The Smart Stack score for this moment (`StackWidgetRelevance`).
        public var relevance: Float {
            StackWidgetRelevance.score(for: records, at: date)
        }
    }

    public static let lockScreenKind = "mfsaglam.Mindrop.Stack.LockScreen"
    public static let homeScreenKind = "mfsaglam.Mindrop.Stack.HomeScreen"
    /// The Lock Screen's inline and circular widget.
    public static let glanceKind = "mfsaglam.Mindrop.Stack.Glance"
    public static let watchKind = "mfsaglam.Mindrop.Stack.Watch"
    public static let watchCapacity = 6
    public static let stackURL = URL(string: "mindrop://stack")!

    public static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.mfsaglam.Mindrop.widget")
            .map { $0.appending(path: "widget-stack.json") }
    }

    public let records: [Record]

    /// Where tapping a widget that shows `records` goes, outside any tile with its own
    /// link: the memory when it shows one, the Stack otherwise.
    public static func widgetURL(for records: [Record]) -> URL {
        records.count == 1 ? records[0].url : stackURL
    }

    public init(records: [Record]) {
        self.records = records
    }

    public static func read(from url: URL?) -> Self? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return decode(data)
    }

    public static func decode(_ data: Data) -> Self? {
        try? JSONDecoder().decode(Self.self, from: data)
    }

    /// The value a widget copies for the memory `id`, while it is still in the Stack and
    /// not expired at `date`; nil once it has left, so a stale widget copies nothing.
    public func copyableValue(for id: UUID, at date: Date) -> String? {
        records.first { $0.id == id && ($0.expiresAt.map { $0 > date } ?? true) }?.value
    }

    /// The records not yet expired at `date`.
    public func liveCount(at date: Date) -> Int {
        records.count { record in record.expiresAt.map { $0 > date } ?? true }
    }

    public func visibleRecords(at date: Date, capacity: Int) -> [Record] {
        Array(records.lazy.filter { record in
            record.expiresAt.map { $0 > date } ?? true
        }.prefix(capacity))
    }

    /// Only an on-screen record can change the widget: when it expires, when its
    /// countdown starts and when its last hour starts. Prepare the next states now so that a replacement already exists
    /// when the record expires.
    ///
    /// A memory just copied from the widget (`copied`) wears a checkmark until the mark
    /// ends, when the widget is drawn again without it. An off-screen record's expiry draws
    /// it again too, as the count of memories left out changes; `uncounted` are memories
    /// left out of the snapshot itself (a folder's beyond its limit), counted as alive.
    public func displayTimeline(
        startingAt date: Date, capacity: Int, copied: StackWidgetCopyMark? = nil, uncounted: Int = 0
    ) -> (frames: [Frame], refreshAt: Date?) {
        var date = date
        var frames: [Frame] = []
        for _ in 0..<24 {
            let visible = visibleRecords(at: date, capacity: capacity)
            let marked = copied.flatMap { mark in
                mark.isShown(at: date) && visible.contains { $0.id == mark.id } ? mark : nil
            }
            frames.append(Frame(
                date: date, records: visible, copiedID: marked?.id, liveCount: liveCount(at: date) + uncounted
            ))
            let changes = visible.flatMap(\.redrawDates) + [marked?.endsAt].compactMap { $0 }
                + records.compactMap(\.expiresAt)
            guard let next = changes.filter({ $0 > date }).min() else { return (frames, nil) }
            date = next
        }
        return (frames, frames.last?.date)
    }
}
