import Foundation
import MindropDomain

/// What syncing the folders other people share with this account needs from the library.
/// Implemented by `MemoryRepository`; `SharedFolderSync` depends on this.
@available(watchOS 10.0, *)
@MainActor
package protocol SharedFolderLibrary: AnyObject {
    var memories: [Memory] { get }
    func memory(id: UUID) -> Memory?
    func sharedFolder(holding memoryID: UUID) -> (id: UUID, sharing: FolderSharing)?

    /// Adds a folder shared with this account, or takes its new name.
    func joinFolder(_ id: UUID, named name: String) throws
    /// Takes in memories of joined folders, merged with this device's version and placed
    /// in their folder, and removes the ones gone from it. Returns what is now stored.
    @discardableResult
    func applyShared(_ remote: [(memory: Memory, folderID: UUID)], removedIDs: [UUID]) throws -> [UUID: Memory]
    /// Takes a joined folder and its memories off this device, without deleting anything
    /// from the owner's iCloud: the ones placed in it, and `memberIDs`, which the sync
    /// knows came from it even if the folder itself is already gone here. Returns the
    /// memories removed.
    @discardableResult
    func leaveFolder(_ id: UUID, memberIDs: [UUID]) throws -> [UUID]
}
