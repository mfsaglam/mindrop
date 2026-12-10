import CloudKit
import Foundation
import MindropDomain

/// A shared folder in iCloud: one record, the root of a CloudKit share, whose children are
/// the folder's memories. Sharing the root shares every memory that names it as parent, so
/// moving a memory in or out of the folder changes only its parent; it stays in the zone.
///
/// The name is encrypted like a memory's keyword. Its record name, `share-<folder id>`,
/// is not a library metadata id, which older versions read; they leave it alone.
enum CloudSharedFolder {
    static let recordType = "SharedFolder"
    private static let prefix = "share-"
    private static let nameField = "name"

    static func recordID(for folderID: UUID, in zoneID: CKRecordZone.ID = CloudRecord.zoneID) -> CKRecord.ID {
        CKRecord.ID(recordName: prefix + folderID.uuidString, zoneID: zoneID)
    }

    static func folderID(of recordID: CKRecord.ID) -> UUID? {
        guard recordID.zoneID.zoneName == CloudRecord.zoneID.zoneName, recordID.recordName.hasPrefix(prefix) else {
            return nil
        }
        return UUID(uuidString: String(recordID.recordName.dropFirst(prefix.count)))
    }

    static func fill(_ record: CKRecord, name: String) {
        record.encryptedValues[nameField] = name
    }

    static func read(_ record: CKRecord) -> (id: UUID, name: String)? {
        guard record.recordType == recordType, let id = folderID(of: record.recordID),
              let name = record.encryptedValues[nameField] as? String else { return nil }
        return (id, name)
    }

    /// The parent a memory's record names: its shared folder's root, in the same zone.
    static func parent(for folderID: UUID?, in zoneID: CKRecordZone.ID) -> CKRecord.Reference? {
        folderID.map { CKRecord.Reference(recordID: recordID(for: $0, in: zoneID), action: .none) }
    }

    /// The shared folder a memory's record belongs to, if any.
    static func folderID(parentOf record: CKRecord) -> UUID? {
        record.parent.flatMap { folderID(of: $0.recordID) }
    }
}
