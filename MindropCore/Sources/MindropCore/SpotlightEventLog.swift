import Foundation
import MindropDomain

/// What Mindrop told Spotlight and how results came back, newest first, for following
/// the Top Hit work on a real iPhone. Shown in Debug's Spotlight Experiments.
///
/// Kept in the App Group, so what the share extension indexed shows up too. Never holds a
/// sensitive memory's value: entries name memories by `label(for:)`.
public final class SpotlightEventLog: @unchecked Sendable {
    public struct Entry: Codable, Equatable, Sendable, Identifiable {
        public let id: UUID
        public let date: Date
        public let message: String

        public init(id: UUID = UUID(), date: Date, message: String) {
            self.id = id
            self.date = date
            self.message = message
        }
    }

    private let defaults: UserDefaults?
    private let key: String
    private let capacity: Int
    private let lock = NSLock()
    /// Used when there are no defaults, as in tests.
    private var stored: [Entry] = []

    public init(defaults: UserDefaults? = nil, key: String = "spotlightEventLog", capacity: Int = 300) {
        self.defaults = defaults
        self.key = key
        self.capacity = capacity
    }

    /// The App Group's log in Debug builds; nil in Release, which logs nothing.
    public static let shared: SpotlightEventLog? = {
        #if DEBUG
        SpotlightEventLog(defaults: UserDefaults(suiteName: AppGroup.identifier))
        #else
        nil
        #endif
    }()

    /// Newest first.
    public var entries: [Entry] { lock.withLock { read() } }

    public func add(_ message: String, at date: Date = Date()) {
        lock.withLock {
            var entries = read()
            entries.insert(Entry(date: date, message: message), at: 0)
            write(Array(entries.prefix(capacity)))
        }
    }

    public func clear() {
        lock.withLock { write([]) }
    }

    /// How an entry names a memory: its keyword, or for a quick memory the start of its
    /// value. A sensitive memory always has a keyword, and its value is never used.
    public static func label(for memory: Memory) -> String {
        if memory.hasKeyword || memory.isSensitive { return "“\(memory.keyword)”" }
        let value = memory.value.prefix(24)
        return "“\(value)\(memory.value.count > 24 ? "…" : "")”"
    }

    private func read() -> [Entry] {
        guard let defaults else { return stored }
        guard let data = defaults.data(forKey: key) else { return [] }
        return (try? JSONDecoder().decode([Entry].self, from: data)) ?? []
    }

    private func write(_ entries: [Entry]) {
        guard let defaults else {
            stored = entries
            return
        }
        defaults.set(try? JSONEncoder().encode(entries), forKey: key)
    }
}
