import Foundation

/// Links from widgets and the Live Activity into the app.
public enum MemoryWidgetURL {
    public static func memory(_ id: UUID) -> URL {
        URL(string: "mindrop://memory/\(id.uuidString)")!
    }

    public static func memoryID(from url: URL) -> UUID? {
        guard url.scheme == "mindrop", url.host() == "memory" else { return nil }
        return UUID(uuidString: url.lastPathComponent)
    }

    /// A folder, from a widget set to show it.
    public static func folder(_ id: UUID) -> URL {
        URL(string: "mindrop://folder/\(id.uuidString)")!
    }

    public static func folderID(from url: URL) -> UUID? {
        guard url.scheme == "mindrop", url.host() == "folder" else { return nil }
        return UUID(uuidString: url.lastPathComponent)
    }
}

#if os(iOS) && canImport(ActivityKit)
import ActivityKit

/// One memory on the Lock Screen and in the Dynamic Island: shared by the app, which starts
/// it (`ActivityKitLiveMemory`), and the widget extension, which draws it.
public struct MemoryActivityAttributes: ActivityAttributes {
    public struct ContentState: Codable, Hashable, Sendable {
        public var keyword: String
        public var value: String
        public var expiresAt: Date?
        public var endsAt: Date

        public init(keyword: String, value: String, expiresAt: Date?, endsAt: Date) {
            self.keyword = keyword
            self.value = value
            self.expiresAt = expiresAt
            self.endsAt = endsAt
        }
    }

    public var memoryID: UUID
    public var startedAt: Date

    public init(memoryID: UUID, startedAt: Date) {
        self.memoryID = memoryID
        self.startedAt = startedAt
    }
}
#endif
