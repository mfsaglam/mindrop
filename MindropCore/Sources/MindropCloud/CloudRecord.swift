import CloudKit
import Foundation
import MindropCore
import MindropDomain

/// How a memory is stored in the user's private iCloud database: one record per memory,
/// in one zone, named by the memory's UUID.
///
/// The keyword, the value and the category are encrypted fields: end-to-end encrypted
/// with keys in the user's iCloud Keychain, so not even Apple can read them. Dates and
/// flags are plain, since they say nothing on their own.
public enum CloudRecord {
    public static let containerIdentifier = AppGroup.iCloudContainerIdentifier
    static let recordType = "Memory"
    public static let zoneID = CKRecordZone.ID(zoneName: "Memories")

    static func recordID(for id: UUID, in zoneID: CKRecordZone.ID = zoneID) -> CKRecord.ID {
        CKRecord.ID(recordName: id.uuidString, zoneID: zoneID)
    }

    /// The memory a record stands for, in this account's zone or in someone else's zone
    /// shared with it, which has the same name and another owner.
    static func memoryID(of recordID: CKRecord.ID) -> UUID? {
        guard recordID.zoneID.zoneName == zoneID.zoneName else { return nil }
        return UUID(uuidString: recordID.recordName)
    }

    private enum Field {
        static let keyword = "keyword"
        static let value = "value"
        static let category = "category"
        static let categorySource = "categorySource"
        static let categoryVersion = "categoryVersion"
        static let createdAt = "createdAt"
        static let updatedAt = "updatedAt"
        static let modifiedAt = "modifiedAt"
        static let expiresAt = "expiresAt"
        static let deletedAt = "deletedAt"
        static let isSensitive = "isSensitive"
        /// JSON of `[PreviousValue]`, encrypted like the value itself.
        static let previousValues = "previousValues"
        /// JSON of `[MemoryEdit]`: keyword and expiry changes. Encrypted: old keywords
        /// are as private as the keyword.
        static let edits = "edits"
        /// The memory's aliases, encrypted like the keyword.
        static let aliases = "aliases"
        /// JSON of `MemoryPhoto`: which photo, and its size. Encrypted.
        static let photo = "photo"
        /// The photo's bytes, encrypted like the value. Under 1 MB with the rest, so the
        /// photo needs no asset, which CloudKit would not encrypt end to end.
        static let photoData = "photoData"
    }

    /// Writes every field of the memory into the record, clearing the ones it lacks.
    ///
    /// `photoData` is the kept photo's file. Nil while it is missing here: the record then
    /// names the photo without its bytes, and devices keep the file they have.
    static func fill(_ record: CKRecord, from memory: Memory, photoData: Data? = nil) {
        record.encryptedValues[Field.keyword] = memory.keyword
        record.encryptedValues[Field.value] = memory.value
        record.encryptedValues[Field.category] = memory.category?.category.rawValue
        record.encryptedValues[Field.categorySource] = memory.category?.source.rawValue
        record[Field.categoryVersion] = memory.category?.version
        record[Field.createdAt] = memory.createdAt
        record[Field.updatedAt] = memory.updatedAt
        record[Field.modifiedAt] = memory.modifiedAt
        record[Field.expiresAt] = memory.expiresAt
        record[Field.deletedAt] = memory.deletedAt
        record[Field.isSensitive] = memory.isSensitive
        record.encryptedValues[Field.previousValues] = memory.previousValues.isEmpty
            ? nil
            : try? JSONEncoder.mindrop.encode(memory.previousValues)
        record.encryptedValues[Field.edits] = memory.edits.isEmpty
            ? nil
            : try? JSONEncoder.mindrop.encode(memory.edits)
        record.encryptedValues[Field.aliases] = memory.aliases.isEmpty ? nil : memory.aliases
        let photoInfo: Data? = memory.photo.flatMap { try? JSONEncoder.mindrop.encode($0) }
        record.encryptedValues[Field.photo] = photoInfo
        record.encryptedValues[Field.photoData] = memory.photo == nil ? nil : photoData
    }

    /// The kept photo's bytes, when the record carries them.
    static func photoData(from record: CKRecord) -> Data? {
        record.encryptedValues[Field.photoData] as? Data
    }

    /// Nil for a record that is not a complete memory, such as one written by a newer
    /// version that this one cannot read.
    static func memory(from record: CKRecord) -> Memory? {
        guard record.recordType == recordType,
              let id = memoryID(of: record.recordID),
              let keyword = record.encryptedValues[Field.keyword] as? String,
              let value = record.encryptedValues[Field.value] as? String,
              let createdAt = record[Field.createdAt] as? Date,
              let updatedAt = record[Field.updatedAt] as? Date
        else { return nil }

        var category: CategoryAssignment?
        if let rawCategory = record.encryptedValues[Field.category] as? String,
           let rawSource = record.encryptedValues[Field.categorySource] as? String,
           let memoryCategory = MemoryCategory(rawValue: rawCategory),
           let source = CategoryAssignment.Source(rawValue: rawSource) {
            category = CategoryAssignment(
                category: memoryCategory,
                source: source,
                version: record[Field.categoryVersion] as? Int
            )
        }
        var memory = Memory(
            id: id,
            keyword: keyword,
            value: value,
            createdAt: createdAt,
            updatedAt: updatedAt,
            category: category,
            expiresAt: record[Field.expiresAt] as? Date,
            isSensitive: record[Field.isSensitive] as? Bool ?? false,
            modifiedAt: record[Field.modifiedAt] as? Date ?? updatedAt,
            deletedAt: record[Field.deletedAt] as? Date
        )
        // Older versions write none. Unreadable history is dropped, never the memory.
        memory.aliases = record.encryptedValues[Field.aliases] as? [String] ?? []
        if let data = record.encryptedValues[Field.photo] as? Data {
            memory.photo = try? JSONDecoder.mindrop.decode(MemoryPhoto.self, from: data)
        }
        if let data = record.encryptedValues[Field.previousValues] as? Data {
            memory.previousValues = (try? JSONDecoder.mindrop.decode([PreviousValue].self, from: data)) ?? []
        }
        if let data = record.encryptedValues[Field.edits] as? Data {
            memory.edits = (try? JSONDecoder.mindrop.decode([MemoryEdit].self, from: data)) ?? []
        }
        return memory
    }

    /// The record's identity and change tag, without its contents. Kept per memory so the
    /// next save is an update of the server's version rather than a conflict.
    static func systemFields(of record: CKRecord) -> Data {
        let coder = NSKeyedArchiver(requiringSecureCoding: true)
        record.encodeSystemFields(with: coder)
        coder.finishEncoding()
        return coder.encodedData
    }

    static func record(fromSystemFields data: Data) -> CKRecord? {
        guard let coder = try? NSKeyedUnarchiver(forReadingFrom: data) else { return nil }
        coder.requiresSecureCoding = true
        defer { coder.finishDecoding() }
        return CKRecord(coder: coder)
    }
}
