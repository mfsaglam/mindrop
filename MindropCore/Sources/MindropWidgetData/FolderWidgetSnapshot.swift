import Foundation

/// The display-only copy of the folders, for the Home Screen widget set to show one. The
/// app writes it beside the Stack's (`StackWidgetSnapshot`); the widget reads only this.
public struct FolderWidgetSnapshot: Codable, Equatable, Sendable {
    public struct Folder: Codable, Equatable, Sendable, Identifiable {
        public let id: UUID
        public let name: String
        public let records: [StackWidgetSnapshot.Record]
        /// Memories past the snapshot's limit, so the widget counts them among those it
        /// leaves out. Zero in a file written before it was kept.
        public let moreCount: Int

        public init(id: UUID, name: String, records: [StackWidgetSnapshot.Record], moreCount: Int = 0) {
            self.id = id
            self.name = name
            self.records = records
            self.moreCount = moreCount
        }

        enum CodingKeys: String, CodingKey { case id, name, records, moreCount }

        public init(from decoder: any Decoder) throws {
            let container = try decoder.container(keyedBy: CodingKeys.self)
            id = try container.decode(UUID.self, forKey: .id)
            name = try container.decode(String.self, forKey: .name)
            records = try container.decode([StackWidgetSnapshot.Record].self, forKey: .records)
            moreCount = try container.decodeIfPresent(Int.self, forKey: .moreCount) ?? 0
        }

        /// Its records as a Stack, so the folder widget lays out, counts down and copies
        /// like the Stack's.
        public var stack: StackWidgetSnapshot { StackWidgetSnapshot(records: records) }

        /// Where tapping the widget goes outside a memory's own tile: the memory when it
        /// shows one, the folder otherwise.
        public func widgetURL(for shown: [StackWidgetSnapshot.Record]) -> URL {
            shown.count == 1 ? shown[0].url : MemoryWidgetURL.folder(id)
        }
    }

    public let folders: [Folder]

    public init(folders: [Folder]) {
        self.folders = folders
    }

    public static var fileURL: URL? {
        FileManager.default
            .containerURL(forSecurityApplicationGroupIdentifier: "group.mfsaglam.Mindrop.widget")
            .map { $0.appending(path: "widget-folders.json") }
    }

    public static func read(from url: URL?) -> Self? {
        guard let url, let data = try? Data(contentsOf: url) else { return nil }
        return try? JSONDecoder().decode(Self.self, from: data)
    }

    public func folder(_ id: UUID) -> Folder? {
        folders.first { $0.id == id }
    }
}
