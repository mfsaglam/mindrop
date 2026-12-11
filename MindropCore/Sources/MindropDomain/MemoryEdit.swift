import Foundation

/// A change to a memory other than its value, shown with its previous values on the detail
/// screen: a new keyword, a new expiry. A changed value stays a `PreviousValue`, which can
/// be copied and restored; these only say what happened. Folder moves are left out: a
/// memory moved into a shared folder would carry its old folder's name to everyone in it.
public struct MemoryEdit: Codable, Hashable, Sendable, Identifiable {
    public enum Kind: Codable, Hashable, Sendable {
        /// From "" for a quick memory that got a keyword; to "" for one that lost it.
        case keyword(from: String, to: String)
        /// Nil is kept forever.
        case expiry(from: Date?, to: Date?)
    }

    /// Two devices merging their histories keep one copy of each edit.
    public let id: UUID
    public let kind: Kind
    public let changedAt: Date

    public init(id: UUID = UUID(), kind: Kind, changedAt: Date) {
        self.id = id
        self.kind = kind
        self.changedAt = changedAt
    }
}

public extension Memory {
    /// How many edits a memory keeps, newest first.
    static let editLimit = 20

    /// `added` on top of `history`, at most `editLimit`.
    static func edits(_ history: [MemoryEdit], adding added: [MemoryEdit]) -> [MemoryEdit] {
        Array((added + history).prefix(editLimit))
    }

    /// Both devices' edits, each once, newest first, at most `editLimit`.
    static func mergedEdits(_ local: [MemoryEdit], _ remote: [MemoryEdit]) -> [MemoryEdit] {
        var seen = Set<UUID>()
        let all = (local + remote).filter { seen.insert($0.id).inserted }
        return Array(all.sorted { $0.changedAt > $1.changedAt }.prefix(editLimit))
    }
}
