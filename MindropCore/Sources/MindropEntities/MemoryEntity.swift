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

    /// What the app hands `SpotlightExtras.associateEntity`: the note entity for the note
    /// experiment where the system has its schema (iOS 27), the plain one otherwise.
    public static func associate(_ content: SpotlightEntity, with attributeSet: CSSearchableItemAttributeSet) {
        if content.kind == .note, #available(iOS 27.0, macOS 27.0, *) {
            attributeSet.associateAppEntity(MemoryNoteEntity(content), priority: content.priority)
        } else {
            attributeSet.associateAppEntity(MemoryEntity(content), priority: content.priority)
        }
    }
}

/// Finds memories for App Intents: the one a Spotlight result names, or the Stack as
/// suggestions.
public struct MemoryEntityQuery: EntityQuery {
    public init() {}

    public func entities(for identifiers: [UUID]) async throws -> [MemoryEntity] {
        await MemoryEntityLookup.contents(for: identifiers, kind: .memory).map(MemoryEntity.init)
    }

    public func suggestedEntities() async throws -> [MemoryEntity] {
        await MemoryEntityLookup.stack(kind: .memory).map(MemoryEntity.init)
    }
}

/// How both entity queries find memories.
///
/// A tapped result is resolved before its open intent runs, often with the app launched in
/// the background and no screen, so no library loaded. Then the memories file is read
/// directly rather than waiting for one: waiting is what made tapped results open nothing.
enum MemoryEntityLookup {
    static func contents(for identifiers: [UUID], kind: SpotlightEntity.Kind) async -> [SpotlightEntity] {
        let found: [SpotlightEntity]
        let source: String
        if let repository = await MemoryEntityLibrary.shared.repository {
            found = await MainActor.run {
                contents(for: identifiers, in: repository.memories, isInStack: repository.isInStack, now: Date(), kind: kind)
            }
            source = "library"
        } else {
            let memories = (try? FileMemoryStore.shared().load()) ?? []
            found = contents(for: identifiers, in: memories, isInStack: { _ in false }, now: Date(), kind: kind)
            source = "memories file, app not loaded yet"
        }
        SpotlightEventLog.shared?.add(
            "\(kind == .note ? "Note entity" : "Entity") query: \(found.count) of \(identifiers.count) found (\(source))"
        )
        return found
    }

    static func stack(kind: SpotlightEntity.Kind) async -> [SpotlightEntity] {
        guard let repository = await MemoryEntityLibrary.shared.repository else { return [] }
        return await MainActor.run {
            repository.stackMemories.map { SpotlightEntity.make(for: $0, inStack: true, usage: nil, kind: kind) }
        }
    }

    /// The live memories among `identifiers`, in the order asked. One in Recently Deleted
    /// or expired is not offered.
    static func contents(
        for identifiers: [UUID], in memories: [Memory], isInStack: (UUID) -> Bool, now: Date, kind: SpotlightEntity.Kind
    ) -> [SpotlightEntity] {
        let byID = Dictionary(memories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return identifiers.compactMap { id in
            guard let memory = byID[id], !memory.isDeleted, !memory.isExpired(at: now) else { return nil }
            return SpotlightEntity.make(for: memory, inStack: isInStack(id), usage: nil, kind: kind)
        }
    }
}
#endif
