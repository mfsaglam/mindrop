#if !os(watchOS)
import AppIntents
import CoreSpotlight
import Foundation
import MindropCore
import MindropDomain

/// A memory as App Intents and Spotlight see it. Attached to each memory's Spotlight item
/// with a priority (`associate`), and opened through `OpenMemoryIntent`.
///
/// Not schematized: Apple says an `IndexedEntity` alone does not change how Spotlight draws
/// the result, so the line stays the one `SpotlightAttributes` sets. What the entity adds is
/// the priority, and the open path.
public struct MemoryEntity: IndexedEntity {
    public static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Memory")
    public static let defaultQuery = MemoryEntityQuery()

    public let id: UUID
    public let title: String
    public let subtitle: String?

    public init(_ content: SpotlightEntity) {
        id = content.id
        title = content.title
        subtitle = content.subtitle
    }

    public var displayRepresentation: DisplayRepresentation {
        if let subtitle {
            DisplayRepresentation(title: "\(title)", subtitle: "\(subtitle)")
        } else {
            DisplayRepresentation(title: "\(title)")
        }
    }

    /// What the app hands `SpotlightExtras.associateEntity`.
    public static func associate(_ content: SpotlightEntity, with attributeSet: CSSearchableItemAttributeSet) {
        attributeSet.associateAppEntity(MemoryEntity(content), priority: content.priority)
    }
}

/// Finds memories for App Intents: the one a Spotlight result names, or the Stack as
/// suggestions. Waits for the app's library, since a tapped result can launch the app.
public struct MemoryEntityQuery: EntityQuery {
    public init() {}

    public func entities(for identifiers: [UUID]) async throws -> [MemoryEntity] {
        guard let repository = await MemoryEntityLibrary.shared.repository() else { return [] }
        return await MainActor.run { Self.entities(for: identifiers, in: repository, now: Date()) }
    }

    public func suggestedEntities() async throws -> [MemoryEntity] {
        guard let repository = await MemoryEntityLibrary.shared.repository() else { return [] }
        return await MainActor.run { repository.stackMemories.map { Self.entity(for: $0, in: repository) } }
    }

    /// The live memories among `identifiers`, in the order asked. One in Recently Deleted
    /// or expired is not offered.
    @MainActor
    static func entities(for identifiers: [UUID], in repository: MemoryRepository, now: Date) -> [MemoryEntity] {
        identifiers.compactMap { id in
            guard let memory = repository.memory(id: id), !memory.isDeleted, !memory.isExpired(at: now) else { return nil }
            return entity(for: memory, in: repository)
        }
    }

    @MainActor
    static func entity(for memory: Memory, in repository: MemoryRepository) -> MemoryEntity {
        MemoryEntity(SpotlightEntity.make(for: memory, inStack: repository.isInStack(memory.id), usage: nil))
    }
}
#endif
