#if !os(watchOS)
import AppIntents
import CoreSpotlight
import Foundation
import MindropCore
import MindropDomain

/// A memory as App Intents, Siri and Spotlight see it: named by its keyword, with its
/// aliases as synonyms, so "What's my gate in Mindrop" finds it. Read aloud through
/// `ReadMemoryIntent`, opened through `OpenMemoryIntent`.
///
/// Not schematized: an `IndexedEntity` alone does not change how Spotlight draws a result.
/// Attaching it to Spotlight items is a Debug experiment (`associate`), off when shipped.
public struct MemoryEntity: IndexedEntity {
    public static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Memory")
    public static let defaultQuery = MemoryEntityQuery()

    public let id: UUID
    public let title: String
    public let subtitle: String?
    public let synonyms: [String]

    /// For Siri and Shortcuts: the keyword, or a quick memory's first line, never the value.
    public init(_ memory: Memory) {
        id = memory.id
        title = memory.name
        subtitle = nil
        synonyms = memory.aliases
    }

    /// For the Spotlight experiment: the line as `SpotlightEntity` draws it.
    public init(_ content: SpotlightEntity) {
        id = content.id
        title = content.title
        subtitle = content.subtitle
        synonyms = []
    }

    public var displayRepresentation: DisplayRepresentation {
        DisplayRepresentation(
            title: "\(title)",
            subtitle: subtitle.map { "\($0)" },
            synonyms: synonyms.map { "\($0)" }
        )
    }

    /// What the app hands `SpotlightExtras.associateEntity`.
    public static func associate(_ content: SpotlightEntity, with attributeSet: CSSearchableItemAttributeSet) {
        attributeSet.associateAppEntity(MemoryEntity(content), priority: content.priority)
    }
}

/// Finds memories for App Intents: by identifier (a Spotlight result, a saved shortcut), by
/// a spoken or typed name, and the named ones Siri's phrases are built from.
///
/// Often run with the app launched in the background and no screen, so no library loaded.
/// Then it reads the memories file itself rather than wait for one: waiting is what made
/// tapped results open nothing on device.
public struct MemoryEntityQuery: EntityStringQuery {
    public init() {}

    public func entities(for identifiers: [UUID]) async throws -> [MemoryEntity] {
        let (memories, source) = await MemoryEntityLibrary.shared.memories()
        let found = Self.entities(for: identifiers, in: memories, now: Date())
        SpotlightEventLog.shared?.add("Entity query: \(found.count) of \(identifiers.count) found (\(source))")
        return found
    }

    public func entities(matching string: String) async throws -> [MemoryEntity] {
        let (memories, _) = await MemoryEntityLibrary.shared.memories()
        return SiriMemoryLookup.memories(named: string, in: memories, now: Date()).map(MemoryEntity.init)
    }

    /// Siri's phrases and the Shortcuts picker: the named memories, newest first.
    public func suggestedEntities() async throws -> [MemoryEntity] {
        let (memories, _) = await MemoryEntityLibrary.shared.memories()
        return SiriMemoryLookup.named(in: memories, now: Date()).map(MemoryEntity.init)
    }

    /// The live memories among `identifiers`, in the order asked. One in Recently Deleted
    /// or expired is not offered.
    static func entities(for identifiers: [UUID], in memories: [Memory], now: Date) -> [MemoryEntity] {
        let byID = Dictionary(memories.map { ($0.id, $0) }, uniquingKeysWith: { first, _ in first })
        return identifiers.compactMap { id in
            guard let memory = byID[id], SiriMemoryLookup.isAvailable(memory, now: now) else { return nil }
            return MemoryEntity(memory)
        }
    }
}
#endif
