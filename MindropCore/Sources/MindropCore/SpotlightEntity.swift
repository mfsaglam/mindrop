import Foundation
import MindropDomain

/// What the app entity attached to a memory's Spotlight item says, and how strongly
/// Spotlight should favour it, as plain data. `MemoryEntity` in `MindropEntities` is
/// made from it, so the rules are testable without App Intents.
///
/// The priority goes to `associateAppEntity(_:priority:)`. Apple writes that Spotlight
/// favours items with a higher one in suggestions and results; whether that is enough to
/// reach the Top Hit card is measured on a physical iPhone (README, device checklist).
public struct SpotlightEntity: Equatable, Sendable {
    /// Which entity type the app attaches.
    public enum Kind: String, Codable, Sendable {
        /// `MemoryEntity`, without a schema.
        case memory
        /// `MemoryNoteEntity`, declared with App Intents' `notes.note` schema (iOS 27): a
        /// Debug experiment, to see whether Spotlight draws such a result as a richer card.
        case note
    }

    /// The memory's id, which is also the Spotlight item's identifier.
    public let id: UUID
    public let kind: Kind
    public let title: String
    public let subtitle: String?
    public let category: MemoryCategory?
    public let priority: Int
    /// In the Stack: a note entity reports it as pinned.
    public let isInStack: Bool
    public let createdAt: Date
    public let modifiedAt: Date

    public init(
        id: UUID, kind: Kind = .memory, title: String, subtitle: String?, category: MemoryCategory?,
        priority: Int, isInStack: Bool = false, createdAt: Date = .distantPast, modifiedAt: Date = .distantPast
    ) {
        self.id = id
        self.kind = kind
        self.title = title
        self.subtitle = subtitle
        self.category = category
        self.priority = priority
        self.isInStack = isInStack
        self.createdAt = createdAt
        self.modifiedAt = modifiedAt
    }

    /// The value leads with the keyword under it, as on the Spotlight line. A sensitive
    /// memory gives its keyword and a lock, never its value; a quick memory its value alone.
    public static func make(
        for memory: Memory, inStack: Bool, usage: SpotlightUsage?, kind: Kind = .memory
    ) -> SpotlightEntity {
        let title: String
        let subtitle: String?
        if memory.isSensitive {
            title = memory.keyword
            subtitle = SpotlightAttributesFactory.sensitivePlaceholder
        } else {
            title = memory.value
            subtitle = memory.hasKeyword ? memory.keyword : nil
        }
        return SpotlightEntity(
            id: memory.id,
            kind: kind,
            title: title,
            subtitle: subtitle,
            category: memory.category?.category,
            priority: priority(inStack: inStack, usage: usage),
            isInStack: inStack,
            createdAt: memory.createdAt,
            modifiedAt: memory.modifiedAt
        )
    }

    /// The lowest priority, for a memory neither in the Stack nor used on this device.
    public static let basePriority = 1
    /// Every memory in the Stack is above every memory outside it.
    public static let stackPriority = 200

    /// The Stack first, then how much the memory is used, then the rest at 1. Within each
    /// tier, more use ranks higher, by `SpotlightUsage.rankingHint` (0 to 100): outside the
    /// Stack a used memory is 21 to 101, in the Stack 200 to 300.
    public static func priority(inStack: Bool, usage: SpotlightUsage?) -> Int {
        let hint = usage?.rankingHint ?? 0
        if inStack { return stackPriority + hint }
        return basePriority + hint
    }
}
