import Foundation
import MindropDomain

/// Reading the library: what the list, a folder, Recently Deleted and the Stack show.
/// Plain data in, plain data out, so every rule here is testable on its own.
struct LibraryQuery {
    /// Most recently touched first.
    let memories: [Memory]
    let now: Date
    /// The folder a memory is filed in, `MemoryFolders.generalID` when none.
    let folderID: (UUID) -> UUID
    /// The Stack's members, in order.
    let stackIDs: [UUID]

    /// In-app filtering, newest first. An empty query and no category return every memory
    /// that has not expired or been deleted.
    func results(for query: String, in category: MemoryCategory? = nil, folderID: UUID? = nil) -> [Memory] {
        memories.filter { memory in
            !memory.isExpired(at: now) && !memory.isDeleted
                && (category == nil || memory.category?.category == category)
                && (folderID == nil || self.folderID(memory.id) == folderID)
                && memory.matches(query: query)
        }
    }

    /// The memory saving `keyword` again would replace: the most recently touched one under
    /// that keyword, ignoring case. An expired one counts (it is the one to bring back up to
    /// date); one in Recently Deleted does not.
    func memory(withKeyword keyword: String) -> Memory? {
        memories.first { !$0.isDeleted && $0.hasKeyword(matching: keyword) }
    }

    /// Expired memories matching the query, most recently expired first.
    func expiredResults(for query: String, folderID: UUID? = nil) -> [Memory] {
        memories
            .filter { memory in
                memory.isExpired(at: now) && !memory.isDeleted
                    && (folderID == nil || self.folderID(memory.id) == folderID)
                    && memory.matches(query: query)
            }
            .sorted { ($0.expiresAt ?? .distantPast) > ($1.expiresAt ?? .distantPast) }
    }

    /// Recently Deleted, most recently deleted first.
    var deletedMemories: [Memory] {
        memories
            .filter(\.isDeleted)
            .sorted { ($0.deletedAt ?? .distantPast) > ($1.deletedAt ?? .distantPast) }
    }

    /// The categories at least one live memory in the folder is in, in declaration order.
    func categories(in folderID: UUID?) -> [MemoryCategory] {
        let used = Set(results(for: "", folderID: folderID).compactMap(\.category?.category))
        return MemoryCategory.allCases.filter(used.contains)
    }

    /// Sensitive, deleted and expired memories never show in the Stack.
    func isEligibleForStack(_ memory: Memory) -> Bool {
        !memory.isSensitive && !memory.isDeleted && !memory.isExpired(at: now)
    }

    /// What the Stack shows, in the Stack's order.
    var stackMemories: [Memory] {
        guard !stackIDs.isEmpty else { return [] }
        let selected = Set(stackIDs)
        let visible = memories.lazy.filter { selected.contains($0.id) && isEligibleForStack($0) }
        let byID = Dictionary(visible.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return stackIDs.compactMap { byID[$0] }
    }

    /// Memories that could be added to the Stack.
    func stackCandidates(matching query: String) -> [Memory] {
        let selected = Set(stackIDs)
        return results(for: query).filter { !$0.isSensitive && !selected.contains($0.id) }
    }
}
