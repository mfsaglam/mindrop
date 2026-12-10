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
    }

    public struct Frame: Sendable {
        public let date: Date
        public let records: [Record]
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

    public func visibleRecords(at date: Date, capacity: Int) -> [Record] {
        Array(records.lazy.filter { record in
            record.expiresAt.map { $0 > date } ?? true
        }.prefix(capacity))
    }

    /// Only expiry of an on-screen record can change the widget. Prepare the next
    /// states now so that a replacement already exists when the record expires.
    public func displayTimeline(startingAt date: Date, capacity: Int) -> (frames: [Frame], refreshAt: Date?) {
        var date = date
        var frames: [Frame] = []
        for _ in 0..<24 {
            let visible = visibleRecords(at: date, capacity: capacity)
            frames.append(Frame(date: date, records: visible))
            guard let nextExpiry = visible.compactMap(\.expiresAt).min() else { return (frames, nil) }
            date = nextExpiry
        }
        return (frames, frames.last?.date)
    }
}
