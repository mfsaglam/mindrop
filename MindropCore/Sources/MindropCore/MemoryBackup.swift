import CryptoKit
import Foundation

/// A saved copy of the library, wherever it is kept (CloudKit or iCloud Drive). Restoring
/// one adds what is missing as copies whose identities come from `restoredID(for:)`.
public struct MemoryBackup: Codable, Identifiable, Equatable, Sendable {
    public let id: UUID
    public let createdAt: Date
    public let memoryCount: Int

    package init(id: UUID, createdAt: Date, memoryCount: Int) {
        self.id = id
        self.createdAt = createdAt
        self.memoryCount = memoryCount
    }
}

extension MemoryBackup {
    /// Gives every restored copy a stable identity across devices and repeated restores.
    package func restoredID(for id: UUID) -> UUID {
        var hash = SHA256()
        hash.update(data: Data(self.id.uuidString.utf8))
        hash.update(data: Data(id.uuidString.utf8))
        let bytes = Array(hash.finalize().prefix(16))
        return UUID(uuid: (
            bytes[0], bytes[1], bytes[2], bytes[3], bytes[4], bytes[5], bytes[6], bytes[7],
            bytes[8], bytes[9], bytes[10], bytes[11], bytes[12], bytes[13], bytes[14], bytes[15]
        ))
    }
}
