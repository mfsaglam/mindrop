import Foundation
import MindropDomain

/// One change the repository made, described once for everything that follows it:
/// Spotlight, the categorizer, iCloud sync, Drive backups.
public struct MemoryChange: Sendable {
    /// Made on this device, rather than taken in from iCloud or the Apple Watch. iCloud
    /// sync and Drive backups follow local changes only.
    public let isLocal: Bool
    /// Memories whose content was stored: created, edited, restored, recovered or
    /// received. Spotlight indexes the live ones; the categorizer looks at them.
    package let saved: [Memory]
    /// Memories whose category alone changed. Reindexed only when Spotlight shows it.
    package let recategorized: [Memory]
    /// Memories that must leave Spotlight: moved to Recently Deleted or deleted for good.
    package let removedIDs: [UUID]
    /// Memories that joined or left the Stack. Their content is unchanged; Spotlight
    /// reindexes them because the Stack raises an item's priority.
    package let restacked: [Memory]

    package init(
        isLocal: Bool = true,
        saved: [Memory] = [],
        recategorized: [Memory] = [],
        removedIDs: [UUID] = [],
        restacked: [Memory] = []
    ) {
        self.isLocal = isLocal
        self.saved = saved
        self.recategorized = recategorized
        self.removedIDs = removedIDs
        self.restacked = restacked
    }

    /// Only folders, placements or the Stack changed.
    package static let library = MemoryChange()
}

/// What `MemoryRepository.observe` reports.
public enum MemoryRepositoryEvent: Sendable {
    /// Memories or the library's organisation changed.
    case changed(MemoryChange)
    /// What the Stack shows may have changed: its order, its members, or their content.
    case stackContentChanged
}

/// A registration with `MemoryRepository.observe`. Kept until cancelled, so callers that
/// live as long as the repository can discard it.
@MainActor
public final class MemoryRepositoryObservation {
    private var cancellation: (() -> Void)?

    init(cancellation: @escaping () -> Void) {
        self.cancellation = cancellation
    }

    public func cancel() {
        cancellation?()
        cancellation = nil
    }
}

/// Handlers called in registration order, synchronously, on the main actor.
@MainActor
final class MemoryRepositoryObservers {
    private var handlers: [(id: UUID, handle: (MemoryRepositoryEvent) -> Void)] = []

    func add(_ handle: @escaping (MemoryRepositoryEvent) -> Void) -> MemoryRepositoryObservation {
        let id = UUID()
        handlers.append((id, handle))
        return MemoryRepositoryObservation { [weak self] in
            self?.handlers.removeAll { $0.id == id }
        }
    }

    func send(_ event: MemoryRepositoryEvent) {
        for handler in handlers { handler.handle(event) }
    }
}
