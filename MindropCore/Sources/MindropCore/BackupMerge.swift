import Foundation
import MindropDomain

/// A copy left behind by an older restore, offered for deletion next to the memory it
/// duplicates.
public struct BackupDuplicate: Hashable, Identifiable, Sendable {
    public let id: UUID
    /// The copy's keyword, or the start of its value (`Memory.name`).
    public let name: String
    public let originalFolderID: UUID
    let originalID: UUID
}

/// The rules for merging a backup into the current library, and for finding the copies
/// earlier restores left behind. Pure: the repository stores what these decide.
@available(watchOS 10.0, *)
enum BackupMerge {
    /// Earlier or missing entries of a backup, as copies that preserve the current
    /// library. With `keepingMissingIDs`, an entry the library lacks keeps its own ID, so
    /// iCloud sync can match its records (iCloud Drive backups).
    static func restoredMemories(
        from snapshot: [Memory], in backup: MemoryBackup, alongside stored: [Memory], now: Date,
        keepingMissingIDs: Bool = false
    ) -> [Memory] {
        let current = Dictionary(stored.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var knownIDs = Set(current.keys)
        var restored: [Memory] = []
        for memory in snapshot where !memory.isDeleted && !memory.isExpired(at: now) {
            let existing = current[memory.id]
            let id = backup.restoredID(for: memory.id)
            if keepingMissingIDs, existing == nil {
                // This file may already have been restored as copies by an older version.
                guard !knownIDs.contains(id), knownIDs.insert(memory.id).inserted else { continue }
                restored.append(memory)
                continue
            }
            if let existing {
                let alreadyRestored = keepingMissingIDs
                    ? matchesDriveBackup(memory, existing: existing)
                    : matchesBackup(memory, existing: existing)
                if alreadyRestored { continue }
            }
            guard knownIDs.insert(id).inserted else { continue }
            restored.append(Memory(
                id: id,
                keyword: memory.keyword,
                value: memory.value,
                createdAt: memory.createdAt,
                updatedAt: now,
                category: memory.category,
                expiresAt: memory.expiresAt,
                isSensitive: memory.isSensitive || (existing?.isSensitive ?? false)
            ))
        }
        return restored
    }

    /// Where each memory of a Drive backup now lives — itself, or the copy a restore made —
    /// so its folder can be restored around it.
    static func driveDestinations(
        of library: DriveBackupLibrary, in backup: MemoryBackup, active: [Memory], now: Date
    ) -> [UUID: UUID] {
        let byID = Dictionary(active.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        var destinations: [UUID: UUID] = [:]
        for memory in library.memories where !memory.isDeleted && !memory.isExpired(at: now) {
            let copyID = backup.restoredID(for: memory.id)
            if let existing = byID[memory.id], matchesDriveBackup(memory, existing: existing) {
                destinations[memory.id] = memory.id
            } else if let copy = byID[copyID], matchesDriveBackup(memory, existing: copy) {
                destinations[memory.id] = copyID
            }
        }
        return destinations
    }

    static func matchesBackup(_ memory: Memory, existing: Memory) -> Bool {
        matchesBackupContent(memory, existing: existing) && existing.category == memory.category
    }

    static func matchesDriveBackup(_ memory: Memory, existing: Memory) -> Bool {
        matchesBackupContent(memory, existing: existing)
            && (memory.category?.source != .manual || existing.category == memory.category)
    }

    private static func matchesBackupContent(_ memory: Memory, existing: Memory) -> Bool {
        !existing.isDeleted && existing.keyword == memory.keyword && existing.value == memory.value
            && existing.expiresAt == memory.expiresAt && (existing.isSensitive || !memory.isSensitive)
    }

    /// Copies an older restore left behind, each next to the memory it duplicates.
    ///
    /// - Parameters:
    ///   - folderID: The folder a memory is filed in.
    ///   - priority: 0 for a memory in a custom folder, 1 for one with an explicit
    ///     placement or in the Stack, 2 for one with neither. Only 2s are offered.
    static func duplicates(
        in stored: [Memory], at date: Date, folderID: (UUID) -> UUID, priority: (UUID) -> Int
    ) -> [BackupDuplicate] {
        let active = stored.filter { !$0.isDeleted && !$0.isExpired(at: date) }
        let groups = Dictionary(grouping: active, by: DuplicateContent.init)
        return groups.values.flatMap { group -> [BackupDuplicate] in
            guard group.count > 1, let original = group.min(by: { lhs, rhs in
                (priority(lhs.id), lhs.updatedAt, lhs.id.uuidString)
                    < (priority(rhs.id), rhs.updatedAt, rhs.id.uuidString)
            }) else { return [] }
            let originalFolderID = folderID(original.id)
            return group.compactMap { copy in
                // Legacy restores kept createdAt but wrote the restore time to updatedAt.
                // Offer only unfiled copies without any explicit placement or Stack membership.
                guard copy.id != original.id, priority(copy.id) == 2,
                      copy.updatedAt.timeIntervalSince(copy.createdAt) >= 1,
                      originalFolderID != MemoryFolders.generalID || copy.updatedAt > original.updatedAt
                else { return nil }
                return BackupDuplicate(
                    id: copy.id, name: copy.name, originalFolderID: originalFolderID, originalID: original.id
                )
            }
        }.sorted { ($0.name, $0.id.uuidString) < ($1.name, $1.id.uuidString) }
    }

    private struct DuplicateContent: Hashable {
        let createdAt: TimeInterval
        let keyword: String
        let value: String
        let expiresAt: Date?
        let isSensitive: Bool
        let manualCategory: MemoryCategory?

        init(_ memory: Memory) {
            // Older local stores persisted creation dates to whole seconds.
            createdAt = memory.createdAt.timeIntervalSinceReferenceDate.rounded(.down)
            keyword = memory.keyword
            value = memory.value
            expiresAt = memory.expiresAt
            isSensitive = memory.isSensitive
            manualCategory = memory.category?.source == .manual ? memory.category?.category : nil
        }
    }
}
