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

    package init(memories: [Memory], folders: [Folder]) {
        self.memories = memories
        self.folders = folders
    }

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
