import Foundation

/// The memory just copied from a widget, so the widget can show a checkmark on it for a
/// moment. Written by `CopyStackMemoryIntent` in the widget's extension; WidgetKit draws
/// the widget again right after the intent runs.
public struct StackWidgetCopyMark: Codable, Equatable, Sendable {
    /// How long the checkmark stays.
    public static let duration: TimeInterval = 2

    public let id: UUID
    public let copiedAt: Date

    public init(id: UUID, copiedAt: Date) {
        self.id = id
        self.copiedAt = copiedAt
    }

    public var endsAt: Date { copiedAt.addingTimeInterval(Self.duration) }

    public func isShown(at date: Date) -> Bool {
        date >= copiedAt && date < endsAt
    }

    public static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.mfsaglam.Mindrop.widget")
            .map { $0.appending(path: "widget-copied.json") }
    }

    public static func read(from url: URL?) -> Self? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    public func write(to url: URL?) throws {
        guard let url else { return }
        try JSONEncoder().encode(self).write(to: url, options: .atomic)
    }
}
