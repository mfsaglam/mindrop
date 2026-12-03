import Foundation
import MindropDomain

/// Where categorisation reads memories from and stores what the categorizer decided.
@available(watchOS 10.0, *)
@MainActor
protocol CategorizationTarget: AnyObject {
    var memories: [Memory] { get }
    /// Stores an automatic category, unless the memory changed in the meantime.
    func applyAutomaticCategory(_ category: MemoryCategory, version: Int, to original: Memory) throws
}

/// Files memories under a category by asking the categorizer, one pass at a time.
///
/// Cheap to ask often: passes coalesce, and text the categorizer already declined this
/// run is not sent again until it is edited.
@available(watchOS 10.0, *)
@MainActor
final class MemoryCategorization {
    let categorizer: any MemoryCategorizing
    weak var target: CategorizationTarget?

    /// The pass in progress, if any. Exposed so tests can wait for it.
    private(set) var task: Task<Void, Never>?

    /// Text the categorizer already declined this run, so a memory it cannot place is
    /// not sent again on every foregrounding. Keyed by content: an edit earns a retry.
    private var declined: Set<Key> = []
    private var needsAnotherPass = false

    init(categorizer: any MemoryCategorizing) {
        self.categorizer = categorizer
    }

    /// Saved content may need a category.
    func follow(_ change: MemoryChange) {
        if !change.saved.isEmpty { categorizePending() }
    }

    /// Categorises every memory that has no category yet, or one from an older categorizer.
    func categorizePending() {
        guard task == nil else {
            needsAnotherPass = true
            return
        }
        task = Task {
            await categorizeUntilSettled()
            task = nil
        }
    }

    /// The user handed a memory back to the categorizer: ask again even if it declined.
    func retry(_ memory: Memory) {
        declined.remove(Key(memory))
        categorizePending()
    }

    /// Every automatic category was dropped: ask about everything again.
    func retryAll() {
        declined.removeAll()
        categorizePending()
    }

    private func categorizeUntilSettled() async {
        let categorizer = categorizer
        repeat {
            needsAnotherPass = false
            guard let target else { return }
            let pending = target.memories.filter {
                !$0.isDeleted
                    && $0.needsCategory(categorizerVersion: categorizer.version)
                    && !declined.contains(Key($0))
            }
            for memory in pending {
                if let category = await categorizer.category(for: memory) {
                    // Nothing to do if this fails: the memory stays uncategorised and the
                    // next pass tries again.
                    try? self.target?.applyAutomaticCategory(category, version: categorizer.version, to: memory)
                } else {
                    declined.insert(Key(memory))
                }
            }
        } while needsAnotherPass
    }

    private struct Key: Hashable {
        let id: UUID
        let keyword: String
        let value: String

        init(_ memory: Memory) {
            id = memory.id
            keyword = memory.keyword
            value = memory.value
        }
    }
}
