import CloudKit
import Foundation
import MindropCore
import MindropDomain

/// Sharing one of this account's folders with other people, through a CloudKit share whose
/// root is the folder's record (`CloudSharedFolder`). Its memories join the share by
/// naming that record as their parent, which the sync engine sends once the folder is
/// marked as shared.
@available(watchOS 10.0, *)
extension CloudSync {
    public enum SharingError: Error {
        /// iCloud sync is off, so there is nothing in iCloud to share.
        case notSyncing
        /// iCloud did not confirm the share.
        case notSaved
    }

    /// Shares the folder, or returns its share if it already is shared, for the system
    /// screen that invites people and sets what they may do.
    public func share(folderID: UUID, named name: String) async throws -> CKShare {
        guard isRunning else { throw SharingError.notSyncing }
        let database = CKContainer(identifier: containerIdentifier).privateCloudDatabase
        let rootID = CloudSharedFolder.recordID(for: folderID)
        let root: CKRecord
        do {
            root = try await database.record(for: rootID)
        } catch let error as CKError where error.code == .unknownItem {
            root = CKRecord(recordType: CloudSharedFolder.recordType, recordID: rootID)
        }
        if let reference = root.share, let existing = try await database.record(for: reference.recordID) as? CKShare {
            try markShared(folderID, root: root)
            return existing
        }

        CloudSharedFolder.fill(root, name: name)
        let share = CKShare(rootRecord: root)
        share[CKShare.SystemFieldKey.title] = name
        // Only the people invited, never anyone with the link.
        share.publicPermission = .none
        let (results, _) = try await database.modifyRecords(saving: [root, share], deleting: [], savePolicy: .changedKeys)
        guard case .success(let saved as CKShare)? = results[share.recordID],
              case .success(let savedRoot)? = results[rootID]
        else {
            if case .failure(let error)? = results[share.recordID] { throw error }
            throw SharingError.notSaved
        }
        try markShared(folderID, root: savedRoot)
        return saved
    }

    /// Stops sharing the folder: the people it was shared with lose it, and its memories
    /// stay here as ordinary memories of an ordinary folder.
    public func stopSharing(folderID: UUID) async throws {
        let database = CKContainer(identifier: containerIdentifier).privateCloudDatabase
        do {
            let root = try await database.record(for: CloudSharedFolder.recordID(for: folderID))
            if let reference = root.share { _ = try await database.deleteRecord(withID: reference.recordID) }
        } catch let error as CKError where error.code == .unknownItem {
            // Already gone.
        }
        try sharingStopped(folderID: folderID)
    }

    /// After the system sharing screen stopped sharing the folder.
    public func sharingStopped(folderID: UUID) throws {
        try library.setSharing(nil, forFolder: folderID)
        sendLocalChanges()
    }

    private func markShared(_ folderID: UUID, root: CKRecord) throws {
        if let folder = CloudSharedFolder.read(root) {
            mutateState { state in
                var sharing = state.sharing ?? CloudSharingSyncState()
                sharing.names[folder.id] = folder.name
                sharing.systemFields[folder.id] = CloudRecord.systemFields(of: root)
                state.sharing = sharing
            }
        }
        try library.setSharing(.owner, forFolder: folderID)
        sendLocalChanges()
    }
}
