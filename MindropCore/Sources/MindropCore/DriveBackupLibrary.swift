import Foundation
import MindropDomain

/// What an iCloud Drive backup holds: the active memories and the custom folders they are
/// filed in. Written and read by `DriveMemoryBackup` in `MindropBackup`.
public struct DriveBackupLibrary: Codable, Sendable {
    package struct Folder: Codable, Sendable {
        package let id: UUID
        package let name: String
        package let memoryIDs: [UUID]

        package init(id: UUID, name: String, memoryIDs: [UUID]) {
            self.id = id
            self.name = name
            self.memoryIDs = memoryIDs
        }
    }

    package let memories: [Memory]
    package let folders: [Folder]
    /// The kept photos' bytes, by photo id. Keyed by string so the encoding is the same
    /// every time, which is how an unchanged library is recognised.
    package var photos: [String: Data]

    package init(memories: [Memory], folders: [Folder], photos: [String: Data] = [:]) {
        self.memories = memories
        self.folders = folders
        self.photos = photos
    }

    private enum CodingKeys: String, CodingKey { case memories, folders, photos }

    /// Backups written before photos existed have none.
    public init(from decoder: any Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        memories = try container.decode([Memory].self, forKey: .memories)
        folders = try container.decode([Folder].self, forKey: .folders)
        photos = try container.decodeIfPresent([String: Data].self, forKey: .photos) ?? [:]
    }

    public func encode(to encoder: any Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(memories, forKey: .memories)
        try container.encode(folders, forKey: .folders)
        if !photos.isEmpty { try container.encode(photos, forKey: .photos) }
    }

    /// A photo the backup carries.
    package func photoData(for id: UUID) -> Data? { photos[id.uuidString] }

    public var isEmpty: Bool { memories.isEmpty && folders.isEmpty }
}

public struct DriveBackupSnapshot: Sendable {
    package let id: UUID
    package let createdAt: Date
    package let library: DriveBackupLibrary

    package init(id: UUID, createdAt: Date, library: DriveBackupLibrary) {
        self.id = id
        self.createdAt = createdAt
        self.library = library
    }
}
