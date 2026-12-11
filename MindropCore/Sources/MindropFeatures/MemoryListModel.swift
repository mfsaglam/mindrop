#if os(iOS) || os(macOS)
import Foundation
import MindropCore
import MindropDomain
import Observation

/// What a library list shows and does: the library's folders, or one folder's memories,
/// filtered by search and category; and moving, deleting, recovering and adding to the Stack.
@MainActor
@Observable
public final class MemoryListModel {
    public let repository: MemoryRepository
    /// The folder shown, or nil for the whole library.
    public let folderID: UUID?
    /// The category the user filtered by, which may since have emptied.
    public var categoryFilter: MemoryCategory?
    /// A change could not be saved. The screen shows an alert and resets it.
    public var changeFailed = false

    public init(repository: MemoryRepository, folderID: UUID? = nil) {
        self.repository = repository
        self.folderID = folderID
    }

    // MARK: - What is shown

    /// The categories the shown memories are in, what the filter offers.
    public var categories: [MemoryCategory] {
        repository.categories(in: folderID)
    }

    /// The filter, unless its last memory has since left that category, or only one
    /// category is left: then there are no chips to show it or clear it.
    public var activeCategory: MemoryCategory? {
        let categories = categories
        guard categories.count > 1 else { return nil }
        return categoryFilter.flatMap { categories.contains($0) ? $0 : nil }
    }

    public func results(for query: String) -> [Memory] {
        repository.results(for: query, in: activeCategory, folderID: folderID)
    }

    /// A chip above the grid that filters by category: All (a nil category) or one the
    /// shown memories are in, with how many of them the search finds there.
    public struct CategoryChip: Identifiable, Equatable, Sendable {
        public let category: MemoryCategory?
        public let count: Int
        public var id: String { category?.rawValue ?? "all" }
    }

    /// All, then each category in menu order. None until there are two categories: with
    /// one, its chip repeats All, or nearly, and only takes room.
    public func categoryChips(for query: String) -> [CategoryChip] {
        let categories = categories
        guard categories.count > 1 else { return [] }
        let found = repository.results(for: query, folderID: folderID)
        let counts = Dictionary(grouping: found.compactMap(\.category?.category), by: { $0 }).mapValues(\.count)
        return [CategoryChip(category: nil, count: found.count)]
            + categories.map { CategoryChip(category: $0, count: counts[$0, default: 0]) }
    }

    /// Hidden while filtering by category: an expired memory is no longer really in one.
    public func expiredResults(for query: String) -> [Memory] {
        activeCategory == nil ? repository.expiredResults(for: query, folderID: folderID) : []
    }

    /// Nothing saved here at all, not even expired.
    public var isEmpty: Bool {
        repository.results(for: "", folderID: folderID).isEmpty
            && repository.expiredResults(for: "", folderID: folderID).isEmpty
    }

    /// Nothing saved anywhere in the library, not even expired.
    public var libraryIsEmpty: Bool {
        repository.results(for: "").isEmpty && repository.expiredResults(for: "").isEmpty
    }

    /// The chosen memories still in this folder; none outside a folder.
    public func selectedMemories(_ ids: Set<UUID>?) -> [Memory] {
        guard let folderID, let ids, !ids.isEmpty else { return [] }
        return repository.memories.filter {
            ids.contains($0.id) && !$0.isDeleted && repository.folders.folderID(for: $0.id) == folderID
        }
    }

    /// The live memories in each folder, in list order. A folder with none is absent.
    public var memoriesByFolder: [UUID: [Memory]] {
        Dictionary(grouping: repository.results(for: ""), by: { repository.folders.folderID(for: $0.id) })
    }

    /// The library's newest live memories, most recently saved first: what the iPhone's
    /// first screen shows under Recently Saved. Saving orders them, not editing, so fixing a
    /// typo in an old memory doesn't bring it back to the top.
    public func recentMemories(limit: Int) -> [Memory] {
        Array(
            repository.results(for: "")
                .sorted { ($0.createdAt, $0.id.uuidString) > ($1.createdAt, $1.id.uuidString) }
                .prefix(max(limit, 0))
        )
    }

    /// Live memories in the whole library, which Recently Saved shows a few of.
    public var liveMemoryCount: Int {
        repository.results(for: "").count
    }

    public var deletedCount: Int {
        repository.deletedMemories.count
    }

    public func canAddToStack(_ memory: Memory) -> Bool {
        repository.isEligibleForStack(memory) && !repository.isInStack(memory.id)
    }

    // MARK: - Changes

    @discardableResult
    public func addToStack(_ memory: Memory) -> Bool {
        perform { try repository.setStackMembership([memory.id], included: true) }
    }

    @discardableResult
    public func move(_ memory: Memory, to folderID: UUID) -> Bool {
        perform { try repository.move(memory, to: folderID) }
    }

    /// Brings an expired memory back for good, not on a new timer.
    @discardableResult
    public func recover(_ memory: Memory) -> Bool {
        perform { try repository.setExpiry(nil, for: memory) }
    }

    /// Moves memories to Recently Deleted. Returns whether it worked.
    @discardableResult
    public func delete(ids: [UUID]) -> Bool {
        perform { try repository.delete(ids: ids) }
    }

    /// Deletes a custom folder, its memories going to Recently Deleted.
    @discardableResult
    public func deleteFolder(_ folder: MemoryFolder) -> Bool {
        perform { try repository.deleteFolder(folder.id) }
    }

    /// Any other change made from this screen, failing the same way.
    @discardableResult
    public func perform(_ change: () throws -> Void) -> Bool {
        do {
            try change()
            return true
        } catch {
            changeFailed = true
            return false
        }
    }
}
#endif
