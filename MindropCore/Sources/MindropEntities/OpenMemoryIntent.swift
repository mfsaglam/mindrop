#if !os(watchOS)
import AppIntents
import Foundation
import MindropCore
import MindropDomain
import Observation

/// Opens a memory: the entity path for a tapped Spotlight result, beside the
/// `CSSearchableItemActionType` activity the app already handles.
public struct OpenMemoryIntent: OpenIntent {
    public static let title: LocalizedStringResource = "Open Memory"
    public static let description = IntentDescription("Open a memory in Mindrop.")

    @Parameter(title: "Memory")
    public var target: MemoryEntity

    public init() {}

    public init(target: MemoryEntity) {
        self.target = target
    }

    /// Always in the app: a tapped result has to land on the memory.
    @available(iOS 26.0, macOS 26.0, *)
    public static var supportedModes: IntentModes { .foreground }

    @MainActor
    public func perform() async throws -> some IntentResult {
        MemoryOpenRequest.shared.request(.memory(target.id))
        return .result()
    }
}

/// Spotlight's "Search in Mindrop" through App Intents: the entity counterpart of the
/// `CoreSpotlightContinuation` activity.
public struct SearchMindropIntent: ShowInAppSearchResultsIntent {
    public static let title: LocalizedStringResource = "Search Mindrop"
    public static let description = IntentDescription("Search your memories in Mindrop.")
    public static let searchScopes: [StringSearchScope] = [.general]

    @Parameter(title: "Search")
    public var criteria: StringSearchCriteria

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        MemoryOpenRequest.shared.request(.search(criteria.term))
        return .result()
    }
}

/// Carries what an intent asked to open to the UI, which may not be on screen yet: the
/// request waits until the app takes it, like `NewMemoryRequest`.
@MainActor
@Observable
public final class MemoryOpenRequest {
    public enum Destination: Equatable, Sendable {
        case memory(UUID)
        case search(String)
    }

    public static let shared = MemoryOpenRequest()

    public private(set) var pending: Destination?
    @ObservationIgnored private var handler: ((Destination) -> Void)?

    package init() {}

    public func request(_ destination: Destination) {
        SpotlightEventLog.shared?.add(Self.logLine(for: destination))
        if let handler {
            handler(destination)
        } else {
            pending = destination
        }
    }

    /// What is waiting, now taken: for a view that follows `pending`.
    public func take() -> Destination? {
        defer { pending = nil }
        return pending
    }

    /// Hands what is pending, and everything after, to `handler`. For the Mac, whose
    /// panel can take a request at any time.
    public func handle(with handler: @escaping (Destination) -> Void) {
        self.handler = handler
        if let pending {
            self.pending = nil
            handler(pending)
        }
    }

    static func logLine(for destination: Destination) -> String {
        switch destination {
        case .memory(let id): "Opened through the app entity (OpenMemoryIntent): \(id.uuidString.prefix(8))"
        case .search(let query): "Search in Mindrop through App Intents: “\(query)”"
        }
    }
}

/// The library the entity query reads, once the app has loaded it. Before that, as when a
/// tapped result launches the app in the background, the query reads the file itself.
@MainActor
public final class MemoryEntityLibrary {
    public static let shared = MemoryEntityLibrary()

    public private(set) var repository: MemoryRepository?

    package init() {}

    public func connect(_ repository: MemoryRepository) {
        self.repository = repository
    }

    /// The memories, from the library if the app has loaded it, otherwise from the file,
    /// and which it was, for the log.
    nonisolated func memories() async -> (memories: [Memory], source: String) {
        if let memories = await MainActor.run(body: { repository?.memories }) {
            return (memories, "library")
        }
        return ((try? FileMemoryStore.shared().load()) ?? [], "memories file, app not loaded yet")
    }

    /// One memory as it is now.
    nonisolated func memory(id: UUID) async -> Memory? {
        await memories().memories.first { $0.id == id }
    }
}

/// Lets the app's App Intents metadata include the entity and intents defined here.
public struct MindropEntitiesPackage: AppIntentsPackage {}
#endif
