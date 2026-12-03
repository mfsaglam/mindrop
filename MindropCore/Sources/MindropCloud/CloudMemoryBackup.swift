import CloudKit
import Foundation
import MindropCore
import MindropDomain

private typealias BackupChangesPage = (
    modificationResultsByID: [CKRecord.ID: Result<CKDatabase.RecordZoneChange.Modification, any Error>],
    deletions: [CKDatabase.RecordZoneChange.Deletion],
    changeToken: CKServerChangeToken,
    moreComing: Bool
)

/// An immutable snapshot in the user's private CloudKit database.
@available(watchOS 10.0, *)
public struct CloudMemoryBackup: Sendable {
    private static let zone = CKRecordZone.ID(zoneName: "MemoryBackups")
    private static let recordType = "MemoryBackup"
    private static let recordPrefix = "backup-"

    private let container = CKContainer(identifier: CloudRecord.containerIdentifier)
    private var database: CKDatabase { container.privateCloudDatabase }

    public init() {}

    public func list() async throws -> [MemoryBackup] {
        try await updatedCatalog(from: CloudBackupCatalog(accountID: "")).orderedBackups
    }

    func accountID() async throws -> String {
        try await container.userRecordID().recordName
    }

    func updatedCatalog(from cached: CloudBackupCatalog) async throws -> CloudBackupCatalog {
        do {
            return try await fetchCatalog(from: cached)
        } catch let error as CKError where error.code == .changeTokenExpired {
            return try await fetchCatalog(from: CloudBackupCatalog(accountID: cached.accountID))
        }
    }

    private func fetchCatalog(from cached: CloudBackupCatalog) async throws -> CloudBackupCatalog {
        var token = cached.changeToken.flatMap { data in
            try? NSKeyedUnarchiver.unarchivedObject(ofClass: CKServerChangeToken.self, from: data)
        }
        var catalog = token == nil ? CloudBackupCatalog(accountID: cached.accountID) : cached
        while true {
            let page: BackupChangesPage
            do {
                page = try await database.recordZoneChanges(
                    inZoneWith: Self.zone,
                    since: token,
                    desiredKeys: ["memoryCount"]
                )
            } catch let error as CKError where error.code == .zoneNotFound || error.code == .userDeletedZone {
                return CloudBackupCatalog(accountID: cached.accountID)
            }
            let updates = try page.modificationResultsByID.values.compactMap { Self.summary(for: try $0.get().record) }
            let deletions = page.deletions.compactMap { Self.backupID(for: $0.recordID) }
            catalog.apply(updates: updates, deletions: deletions)
            token = page.changeToken
            guard page.moreComing else { break }
        }
        catalog.changeToken = try token.map { try NSKeyedArchiver.archivedData(withRootObject: $0, requiringSecureCoding: true) }
        return catalog
    }

    public func memories(in backup: MemoryBackup) async throws -> [Memory] {
        let record = try await database.record(for: Self.recordID(for: backup.id))
        guard let summary = Self.summary(for: record),
              let asset = record["snapshot"] as? CKAsset,
              let file = asset.fileURL
        else { throw MemoryBackupError.invalid }

        let snapshot = try JSONDecoder.mindrop.decode(MemoryBackupSnapshot.self, from: Data(contentsOf: file))
        guard snapshot.version == 1,
              snapshot.memories.count == summary.memoryCount,
              Set(snapshot.memories.map(\.id)).count == snapshot.memories.count
        else { throw MemoryBackupError.invalid }
        return snapshot.memories
    }

    public func delete(_ backup: MemoryBackup) async throws {
        do {
            _ = try await database.deleteRecord(withID: Self.recordID(for: backup.id))
        } catch let error as CKError where error.code == .unknownItem || error.code == .zoneNotFound {
            // A different device already removed the copy.
        }
    }

    private static func recordID(for id: UUID) -> CKRecord.ID {
        CKRecord.ID(recordName: recordPrefix + id.uuidString, zoneID: zone)
    }

    private static func backupID(for recordID: CKRecord.ID) -> UUID? {
        guard recordID.zoneID == zone, recordID.recordName.hasPrefix(recordPrefix) else { return nil }
        return UUID(uuidString: String(recordID.recordName.dropFirst(recordPrefix.count)))
    }

    private static func summary(for record: CKRecord) -> MemoryBackup? {
        guard record.recordType == recordType,
              let id = backupID(for: record.recordID),
              let createdAt = record.creationDate,
              let memoryCount = record["memoryCount"] as? Int
        else { return nil }
        return MemoryBackup(id: id, createdAt: createdAt, memoryCount: memoryCount)
    }
}

enum MemoryBackupError: Error {
    case invalid
}

private struct MemoryBackupSnapshot: Decodable {
    let version: Int
    let memories: [Memory]
}
