import Foundation
import MindropDomain

/// Keeps Spotlight following the repository: indexes what was saved, removes what left.
/// A deleted memory is never indexed, whatever else changed about it.
@available(watchOS 10.0, *)
@MainActor
final class SpotlightUpdater {
    let synchronizer: SpotlightSynchronizer

    /// The most recent background indexing work, for callers and tests that must wait for it.
    private(set) var task: Task<Void, Never>?

    init(synchronizer: SpotlightSynchronizer) {
        self.synchronizer = synchronizer
    }

    func follow(_ change: MemoryChange) {
        var toIndex = change.saved
        if synchronizer.indexesCategory { toIndex += change.recategorized }
        if synchronizer.indexesStack { toIndex += change.restacked }
        toIndex.removeAll(where: \.isDeleted)
        let toRemove = change.removedIDs
        guard !toIndex.isEmpty || !toRemove.isEmpty else { return }
        let synchronizer = synchronizer
        task = Task {
            if !toRemove.isEmpty { await synchronizer.remove(ids: toRemove) }
            if !toIndex.isEmpty { await synchronizer.index(toIndex) }
        }
    }

    func recordUse(of memory: Memory) {
        let synchronizer = synchronizer
        task = Task { await synchronizer.recordUse(of: memory) }
    }
}
