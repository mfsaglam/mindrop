import Foundation
import MindropDomain
import Observation

/// What a Live Activity shows: one memory on the Lock Screen and in the Dynamic Island.
public struct LiveMemoryContent: Equatable, Sendable {
    public let memoryID: UUID
    public let keyword: String
    public let value: String
    /// The memory's expiry, counted down on screen; nil for one kept forever.
    public let expiresAt: Date?
    public let startedAt: Date
    /// When it stops being current: the expiry, or the system's 8 hours, whichever is first.
    public let endsAt: Date

    public init(memoryID: UUID, keyword: String, value: String, expiresAt: Date?, startedAt: Date, endsAt: Date) {
        self.memoryID = memoryID
        self.keyword = keyword
        self.value = value
        self.expiresAt = expiresAt
        self.startedAt = startedAt
        self.endsAt = endsAt
    }
}

/// Which memory a Live Activity may show, and when Mindrop starts one by itself.
public enum LiveMemory {
    /// The system ends a Live Activity after 8 hours.
    public static let maxDuration: TimeInterval = 8 * 60 * 60

    /// A live memory, not sensitive: the Lock Screen is for anyone holding the phone.
    public static func canShow(_ memory: Memory, now: Date) -> Bool {
        !memory.isDeleted && !memory.isExpired(at: now) && !memory.isSensitive
    }

    /// The temporary memory to show by itself: in its last 8 hours, soonest expiry first,
    /// and not one already shown automatically, so closing it keeps it closed.
    public static func automatic(in memories: [Memory], now: Date, excluding shownBefore: Set<UUID>) -> Memory? {
        memories
            .filter { memory in
                guard let expiresAt = memory.expiresAt, canShow(memory, now: now) else { return false }
                return expiresAt.timeIntervalSince(now) <= maxDuration && !shownBefore.contains(memory.id)
            }
            .min { ($0.expiresAt ?? .distantFuture) < ($1.expiresAt ?? .distantFuture) }
    }

    public static func content(for memory: Memory, startedAt: Date) -> LiveMemoryContent {
        let limit = startedAt.addingTimeInterval(maxDuration)
        return LiveMemoryContent(
            memoryID: memory.id,
            keyword: memory.name,
            value: memory.value,
            expiresAt: memory.expiresAt,
            startedAt: startedAt,
            endsAt: min(memory.expiresAt ?? limit, limit)
        )
    }
}

/// The system's Live Activities (`ActivityKitLiveMemory` in `MindropLiveActivity`). One at a
/// time: showing a memory ends the one before.
@MainActor
public protocol LiveMemoryPresenting: AnyObject {
    /// Whether this device shows Live Activities and the person allows them.
    var isAvailable: Bool { get }
    /// What is on show now, as the system has it: nil once the person closed it.
    var shown: LiveMemoryContent? { get }
    func show(_ content: LiveMemoryContent) async
    func update(_ content: LiveMemoryContent) async
    func end() async
}

/// Keeps the Live Activity in step with the library: starts one by itself when Mindrop
/// comes forward and a temporary memory is in its last 8 hours, shows any memory on
/// request, updates it when the memory is edited, and ends it once the memory is deleted,
/// made sensitive or expired.
@available(watchOS 10.0, *)
@MainActor
@Observable
public final class LiveMemoryCoordinator {
    @ObservationIgnored private let repository: MemoryRepository
    @ObservationIgnored private let presenter: any LiveMemoryPresenting
    @ObservationIgnored private let defaults: UserDefaults
    @ObservationIgnored private let now: () -> Date
    @ObservationIgnored private var observation: MemoryRepositoryObservation?

    /// The memory on show, for the detail screen's Show/Remove button.
    public private(set) var shownMemoryID: UUID?
    /// The latest work, for tests to await.
    @ObservationIgnored public private(set) var task: Task<Void, Never>?

    static let automaticKey = "liveMemoryShownAutomatically"

    public init(
        repository: MemoryRepository,
        presenter: any LiveMemoryPresenting,
        defaults: UserDefaults = .standard,
        now: @escaping () -> Date = Date.init
    ) {
        self.repository = repository
        self.presenter = presenter
        self.defaults = defaults
        self.now = now
    }

    public func start() {
        observation = repository.observe { [weak self] event in
            guard case .changed = event else { return }
            self?.follow()
        }
        appBecameActive()
    }

    public var isAvailable: Bool { presenter.isAvailable }

    public func canShow(_ memory: Memory) -> Bool {
        presenter.isAvailable && LiveMemory.canShow(memory, now: now())
    }

    public func isShown(_ memory: Memory) -> Bool { shownMemoryID == memory.id }

    /// The detail screen's Show on Lock Screen: replaces whatever is on show.
    public func show(_ memory: Memory) {
        guard canShow(memory) else { return }
        let content = LiveMemory.content(for: memory, startedAt: now())
        shownMemoryID = memory.id
        enqueue { presenter in await presenter.show(content) }
    }

    public func hide() {
        shownMemoryID = nil
        enqueue { presenter in await presenter.end() }
    }

    /// Mindrop came forward: the only moment the system lets an app start a Live Activity.
    public func appBecameActive() {
        enqueue { [weak self] presenter in
            guard let self else { return }
            await self.refresh()
            guard presenter.shown == nil, presenter.isAvailable else { return }
            var shownBefore = Set((self.defaults.stringArray(forKey: Self.automaticKey) ?? []).compactMap(UUID.init))
            let memories = self.repository.memories
            guard let memory = LiveMemory.automatic(in: memories, now: self.now(), excluding: shownBefore) else { return }
            let ids = Set(memories.map(\.id))
            shownBefore = shownBefore.filter(ids.contains)
            shownBefore.insert(memory.id)
            self.defaults.set(shownBefore.map(\.uuidString), forKey: Self.automaticKey)
            self.shownMemoryID = memory.id
            await presenter.show(LiveMemory.content(for: memory, startedAt: self.now()))
        }
    }

    private func follow() {
        enqueue { [weak self] _ in await self?.refresh() }
    }

    /// Updates or ends what is on show after a change.
    private func refresh() async {
        guard let shown = presenter.shown else {
            shownMemoryID = nil
            return
        }
        shownMemoryID = shown.memoryID
        guard let memory = repository.memory(id: shown.memoryID), LiveMemory.canShow(memory, now: now()) else {
            shownMemoryID = nil
            await presenter.end()
            return
        }
        let content = LiveMemory.content(for: memory, startedAt: shown.startedAt)
        if content != shown { await presenter.update(content) }
    }

    private func enqueue(_ work: @escaping @MainActor (any LiveMemoryPresenting) async -> Void) {
        let previous = task
        let presenter = presenter
        task = Task {
            await previous?.value
            await work(presenter)
        }
    }
}
