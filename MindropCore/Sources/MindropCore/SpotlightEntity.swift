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
    /// The memory's id, which is also the Spotlight item's identifier.
    public let id: UUID
    public let title: String
    public let subtitle: String?
    public let category: MemoryCategory?
    public let priority: Int

    public init(id: UUID, title: String, subtitle: String?, category: MemoryCategory?, priority: Int) {
        self.id = id
        self.title = title
        self.subtitle = subtitle
        self.category = category
        self.priority = priority
    }

    /// The value leads with the keyword under it, as on the Spotlight line. A sensitive
    /// memory gives its keyword and a lock, never its value; a quick memory its value alone.
    public static func make(for memory: Memory, inStack: Bool, usage: SpotlightUsage?) -> SpotlightEntity {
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
            title: title,
            subtitle: subtitle,
            category: memory.category?.category,
            priority: priority(inStack: inStack, usage: usage)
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
