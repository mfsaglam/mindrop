#if !os(watchOS)
import AppIntents
import Foundation
import MindropCore

// The note experiment (Debug only, `SpotlightOptions.associatesNoteEntity`): a memory
// declared with App Intents' `notes.note` schema, new in iOS 27, to see whether Spotlight
// draws it as a richer Top Hit card, the way it draws Notes' own notes. The schema
// requires the folder and account types below; Mindrop fills neither.

/// A memory as a note: the value is its name, the keyword its content, and a memory in
/// the Stack is pinned.
@available(iOS 27.0, macOS 27.0, *)
@AppEntity(schema: .notes.note)
public struct MemoryNoteEntity: IndexedEntity {
    public static let defaultQuery = MemoryNoteEntityQuery()

    public let id: UUID
    public var name: String
    public var content: AttributedString?
    public var creationDate: Date?
    public var modificationDate: Date?
    public var isPinned: Bool
    public var folder: MemoryNoteFolderEntity?
    public var attachments: [IntentFile]

    public init(_ content: SpotlightEntity) {
        id = content.id
        name = content.title
        self.content = content.subtitle.map(AttributedString.init)
        creationDate = content.createdAt
        modificationDate = content.modifiedAt
        isPinned = content.isInStack
        folder = nil
        attachments = []
    }

    public var displayRepresentation: DisplayRepresentation {
        if let content {
            DisplayRepresentation(title: "\(name)", subtitle: "\(String(content.characters))")
        } else {
            DisplayRepresentation(title: "\(name)")
        }
    }
}

@available(iOS 27.0, macOS 27.0, *)
public struct MemoryNoteEntityQuery: EntityQuery {
    public init() {}

    public func entities(for identifiers: [UUID]) async throws -> [MemoryNoteEntity] {
        await MemoryEntityLookup.contents(for: identifiers, kind: .note).map(MemoryNoteEntity.init)
    }

    public func suggestedEntities() async throws -> [MemoryNoteEntity] {
        await MemoryEntityLookup.stack(kind: .note).map(MemoryNoteEntity.init)
    }
}

/// Opens the memory behind a note entity, as `OpenMemoryIntent` does for the plain one.
@available(iOS 27.0, macOS 27.0, *)
public struct OpenMemoryNoteIntent: OpenIntent {
    public static let title: LocalizedStringResource = "Open Memory"
    public static let description = IntentDescription("Open a memory in Mindrop.")
    public static let isDiscoverable = false
    public static var supportedModes: IntentModes { .foreground }

    @Parameter(title: "Memory")
    public var target: MemoryNoteEntity

    public init() {}

    public init(target: MemoryNoteEntity) {
        self.target = target
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        SpotlightEventLog.shared?.add("OpenMemoryNoteIntent ran")
        MemoryOpenRequest.shared.request(.memory(target.id))
        return .result()
    }
}

/// Required by the note schema. Mindrop's folders are not offered as note folders.
@available(iOS 27.0, macOS 27.0, *)
@AppEntity(schema: .notes.folder)
public struct MemoryNoteFolderEntity {
    public static let defaultQuery = MemoryNoteFolderEntityQuery()
    public let id: UUID
    public var name: String
    public var account: MemoryNoteAccountEntity?
    public var parentFolder: MemoryNoteFolderEntity?
    public var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

@available(iOS 27.0, macOS 27.0, *)
public struct MemoryNoteFolderEntityQuery: EntityQuery {
    public init() {}
    public func entities(for identifiers: [UUID]) async throws -> [MemoryNoteFolderEntity] { [] }
}

/// Required by the folder schema. Never filled.
@available(iOS 27.0, macOS 27.0, *)
@AppEntity(schema: .notes.account)
public struct MemoryNoteAccountEntity {
    public static let defaultQuery = MemoryNoteAccountEntityQuery()
    public let id: UUID
    public var name: String
    public var displayRepresentation: DisplayRepresentation { DisplayRepresentation(title: "\(name)") }
}

@available(iOS 27.0, macOS 27.0, *)
public struct MemoryNoteAccountEntityQuery: EntityQuery {
    public init() {}
    public func entities(for identifiers: [UUID]) async throws -> [MemoryNoteAccountEntity] { [] }
}
#endif
