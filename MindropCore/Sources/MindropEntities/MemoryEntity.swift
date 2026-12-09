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
/// suggestions.
///
/// A tapped result is resolved here before `OpenMemoryIntent` runs, often with the app
/// launched in the background and no screen, so no library loaded. Then the query reads
/// the memories file itself rather than wait for one: waiting is what made tapped results
/// open nothing on device.
public struct MemoryEntityQuery: EntityQuery {
    public init() {}

    public func entities(for identifiers: [UUID]) async throws -> [MemoryEntity] {
        let found: [MemoryEntity]
        let source: String
        if let repository = await MemoryEntityLibrary.shared.repository {
            found = await MainActor.run { Self.entities(for: identifiers, in: repository.memories, now: Date()) }
            source = "library"
        } else {
            found = Self.entities(for: identifiers, in: (try? FileMemoryStore.shared().load()) ?? [], now: Date())
            source = "memories file, app not loaded yet"
        }
        SpotlightEventLog.shared?.add("Entity query: \(found.count) of \(identifiers.count) found (\(source))")
        return found
    }

    public func suggestedEntities() async throws -> [MemoryEntity] {
        guard let repository = await MemoryEntityLibrary.shared.repository else { return [] }
        return await MainActor.run { repository.stackMemories.map { MemoryEntity(SpotlightEntity.make(for: $0, inStack: true, usage: nil)) } }
    }

    /// The live memories among `identifiers`, in the order asked. One in Recently Deleted
    /// or expired is not offered.
    static func entities(for identifiers: [UUID], in memories: [Memory], now: Date) -> [MemoryEntity] {
        let byID = Dictionary(memories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return identifiers.compactMap { id in
            guard let memory = byID[id], !memory.isDeleted, !memory.isExpired(at: now) else { return nil }
            return MemoryEntity(SpotlightEntity.make(for: memory, inStack: false, usage: nil))
        }
    }
}
#endif
