#if !os(watchOS)
import AppIntents
import Foundation
import MindropCore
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

/// The library the entity query reads. The app connects it once the library is loaded;
/// a query that comes first, as when a tapped result launches the app, waits for it.
@MainActor
public final class MemoryEntityLibrary {
    public static let shared = MemoryEntityLibrary()

    private var repository: MemoryRepository?
    private var waiting: [UUID: CheckedContinuation<MemoryRepository?, Never>] = [:]

    package init() {}

    public func connect(_ repository: MemoryRepository) {
        self.repository = repository
        let waiting = waiting
        self.waiting = [:]
        for continuation in waiting.values { continuation.resume(returning: repository) }
    }

    /// The library, waiting up to `timeout` for the app to load it. Nil if it does not.
    func repository(timeout: Duration = .seconds(5)) async -> MemoryRepository? {
        if let repository { return repository }
        let id = UUID()
        return await withCheckedContinuation { continuation in
            waiting[id] = continuation
            Task { @MainActor in
                try? await Task.sleep(for: timeout)
                self.waiting.removeValue(forKey: id)?.resume(returning: nil)
            }
        }
    }
}

/// Lets the app's App Intents metadata include the entity and intents defined here.
public struct MindropEntitiesPackage: AppIntentsPackage {}
#endif
