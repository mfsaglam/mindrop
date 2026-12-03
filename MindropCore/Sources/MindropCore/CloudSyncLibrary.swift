import Foundation
import MindropDomain

/// What iCloud sync needs from the library: what to send, and where to put what arrives.
/// Implemented by `MemoryRepository`; `CloudSync` depends on this, not on the repository.
@available(watchOS 10.0, *)
@MainActor
package protocol CloudSyncLibrary: AnyObject {
    var memories: [Memory] { get }
    func memory(id: UUID) -> Memory?

    /// Takes in changed memories, merged with this device's version, and memories deleted
    /// for good elsewhere. Returns what is now stored for each changed id.
    @discardableResult
    func applyRemote(_ remote: [Memory], deletedIDs: [UUID]) throws -> [UUID: Memory]

    /// The current revision of every folder, placement and Stack position.
    var libraryRevisions: [LibraryRecordID: LibraryRecordRevision] { get }
    func libraryRecord(for id: LibraryRecordID) -> LibraryRecord?
    func applyRemoteLibrary(_ records: [LibraryRecordID: LibraryRecord]) throws
}
