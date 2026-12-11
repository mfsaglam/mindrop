import Foundation
@testable import MindropCore
@testable import MindropDomain

/// Records what the repository asked Core Spotlight to do, and can be made to fail.
final class SpotlightIndexerSpy: SpotlightIndexing, @unchecked Sendable {
    enum Operation: Equatable {
        case index([UUID])
        case remove([UUID])
        case removeAll
    }

    private let lock = NSLock()
    private var _operations: [Operation] = []
    private var _failures = 0
    private var _held: [String: SpotlightAttributes] = [:]
    private var _readBackFails = false

    var operations: [Operation] { lock.withLock { _operations } }

    /// Whether this stands in for the app's indexer, which attaches the app entity, or a
    /// share extension's, which cannot.
    var attachesEntities = false

    /// What Spotlight would hold now, by identifier.
    var held: [String: SpotlightAttributes] { lock.withLock { _held } }

    /// What Spotlight was last handed for a memory.
    func attributes(of id: UUID) -> SpotlightAttributes? { held[id.uuidString] }

    /// Spotlight loses everything without Mindrop doing anything, as after a restore.
    func loseIndex() { lock.withLock { _held = [:] } }

    /// Makes reading the index back fail, as when Spotlight cannot be reached.
    func failReadingBack() { lock.withLock { _readBackFails = true } }

    /// Indexed ids that have not been removed again.
    var indexedIDs: Set<UUID> {
        var result: Set<UUID> = []
        for operation in operations {
            switch operation {
            case .index(let ids): result.formUnion(ids)
            case .remove(let ids): result.subtract(ids)
            case .removeAll: result.removeAll()
            }
        }
        return result
    }

    /// Makes the next `count` calls throw.
    func failNext(_ count: Int) {
        lock.withLock { _failures = count }
    }

    private func record(_ operation: Operation) throws {
        try lock.withLock {
            if _failures > 0 {
                _failures -= 1
                throw IndexingFailure()
            }
            _operations.append(operation)
        }
    }

    struct IndexingFailure: Error {}

    func index(_ items: [SpotlightAttributes]) async throws {
        try record(.index(items.compactMap(\.memoryID)))
        lock.withLock { for item in items { _held[item.identifier] = item } }
    }

    func remove(ids: [UUID]) async throws {
        try record(.remove(ids))
        lock.withLock { for id in ids { _held[id.uuidString] = nil } }
    }

    func removeAll() async throws {
        try record(.removeAll)
        lock.withLock { _held = [:] }
    }

    func indexedItems() async throws -> [String: String] {
        try lock.withLock {
            if _readBackFails { throw IndexingFailure() }
            return _held.mapValues(\.displayName)
        }
    }
}

@MainActor
func makeRepository(
    memories: [Memory] = [],
    store: InMemoryMemoryStore? = nil,
    indexer: SpotlightIndexerSpy = SpotlightIndexerSpy(),
    syncState: InMemorySpotlightSyncStateStore = InMemorySpotlightSyncStateStore(),
    categorizer: (any MemoryCategorizing)? = nil,
    folders: MemoryFolders = MemoryFolders(),
    stack: MemoryStack = MemoryStack(),
    options: SpotlightOptions = .shipping,
    now: @escaping @Sendable () -> Date = { Date(timeIntervalSince1970: 1_000) }
) throws -> (MemoryRepository, InMemoryMemoryStore, SpotlightIndexerSpy) {
    let store = store ?? InMemoryMemoryStore(memories)
    let repository = MemoryRepository(
        store: store,
        synchronizer: SpotlightSynchronizer(indexer: indexer, stateStore: syncState, options: { options }, now: now),
        categorizer: categorizer,
        folders: folders,
        stack: stack,
        now: now
    )
    try repository.load()
    return (repository, store, indexer)
}

func makeMemory(
    keyword: String = "wifi",
    value: String = "SuperFast2026!",
    at seconds: TimeInterval = 0,
    id: UUID = UUID()
) -> Memory {
    Memory(
        id: id,
        keyword: keyword,
        value: value,
        createdAt: Date(timeIntervalSince1970: seconds),
        updatedAt: Date(timeIntervalSince1970: seconds)
    )
}

/// A clock the test can move forward, usable from the repository's `@Sendable` closure.
final class TestClock: @unchecked Sendable {
    private let lock = NSLock()
    private var instant: Date

    init(_ instant: Date = Date(timeIntervalSince1970: 1_000)) {
        self.instant = instant
    }

    var now: Date {
        get { lock.withLock { instant } }
        set { lock.withLock { instant = newValue } }
    }

    var reading: @Sendable () -> Date {
        { [self] in now }
    }
}

/// Answers from a keyword → category table, and records what it was asked.
final class CategorizerStub: MemoryCategorizing, @unchecked Sendable {
    private let lock = NSLock()
    private var answers: [String: MemoryCategory]
    private var _requests: [String] = []

    let version: Int

    init(_ answers: [String: MemoryCategory] = [:], version: Int = 1) {
        self.answers = answers
        self.version = version
    }

    /// Keywords asked about, in order.
    var requests: [String] { lock.withLock { _requests } }

    func answer(_ keyword: String, with category: MemoryCategory?) {
        lock.withLock { answers[keyword] = category }
    }

    func category(for memory: Memory) async -> MemoryCategory? {
        lock.withLock {
            _requests.append(memory.keyword)
            return answers[memory.keyword]
        }
    }
}

extension MemoryRepository {
    /// Calls `handler` after each change made on this device: what iCloud sync follows.
    func onLocalChange(_ handler: @escaping () -> Void) {
        observe { event in
            if case .changed(let change) = event, change.isLocal { handler() }
        }
    }

    /// Calls `handler` whenever what the Stack shows may have changed.
    func onStackContentChange(_ handler: @escaping () -> Void) {
        observe { event in
            if case .stackContentChanged = event { handler() }
        }
    }
}

/// A store the test controls: what it sells, how a purchase ends, and changes it reports.
final class SupportStoreFake: SupportPurchasing, @unchecked Sendable {
    private let lock = NSLock()
    private var _product: SupportProduct?
    private var _productFails = false
    private var _outcome: SupportPurchaseOutcome = .purchased
    private var _purchaseFails = false
    private var _restoreFails = false
    private var _restoredStatus: Bool?
    private var _status: Bool
    private var _purchases = 0
    private let changes: AsyncStream<Bool>
    private let changesContinuation: AsyncStream<Bool>.Continuation

    static let supporter = SupportProduct(id: "mfsaglam.Mindrop.plus", displayName: "Mindrop Supporter", displayPrice: "$4.99")

    init(product: SupportProduct? = SupportStoreFake.supporter, isSupporter: Bool = false) {
        _product = product
        _status = isSupporter
        (changes, changesContinuation) = AsyncStream.makeStream(of: Bool.self)
    }

    var purchases: Int { lock.withLock { _purchases } }

    func offer(_ product: SupportProduct?, fails: Bool = false) {
        lock.withLock { _product = product; _productFails = fails }
    }

    func endPurchases(with outcome: SupportPurchaseOutcome, fails: Bool = false) {
        lock.withLock { _outcome = outcome; _purchaseFails = fails }
    }

    /// What a restore finds: the status it leaves, or a failure.
    func restoreFinds(_ status: Bool, fails: Bool = false) {
        lock.withLock { _restoredStatus = status; _restoreFails = fails }
    }

    /// A change reported by the store, as `Transaction.updates` would.
    func report(_ status: Bool) {
        lock.withLock { _status = status }
        changesContinuation.yield(status)
    }

    /// Ends the change stream, so a test can await everything reported so far.
    func finishChanges() {
        changesContinuation.finish()
    }

    func product() async throws -> SupportProduct? {
        try lock.withLock {
            if _productFails { throw CocoaError(.featureUnsupported) }
            return _product
        }
    }

    func purchase() async throws -> SupportPurchaseOutcome {
        try lock.withLock {
            _purchases += 1
            if _purchaseFails { throw CocoaError(.featureUnsupported) }
            if _outcome == .purchased { _status = true }
            return _outcome
        }
    }

    func restore() async throws {
        try lock.withLock {
            if _restoreFails { throw CocoaError(.featureUnsupported) }
            if let restored = _restoredStatus { _status = restored }
        }
    }

    func isSupporter() async -> Bool { lock.withLock { _status } }

    func supporterChanges() -> AsyncStream<Bool> { changes }
}

/// Records what the expiry reminder coordinator asks of the system's notifications.
@MainActor
final class ExpiryReminderSchedulerSpy: ExpiryReminderScheduling {
    private(set) var pending: [ExpiryReminder] = []
    private(set) var permissionRequests = 0

    func requestPermission() async { permissionRequests += 1 }
    func replace(with reminders: [ExpiryReminder]) async { pending = reminders }
}

/// Stands in for ActivityKit: one Live Activity at a time, closable "by the person".
@MainActor
final class LiveMemoryPresenterSpy: LiveMemoryPresenting {
    var isAvailable = true
    var shown: LiveMemoryContent?
    var scheduled: LiveMemoryContent?
    private(set) var started: [LiveMemoryContent] = []
    private(set) var scheduleCalls = 0

    func show(_ content: LiveMemoryContent) async {
        shown = content
        started.append(content)
    }
    func update(_ content: LiveMemoryContent) async { shown = content }
    func end() async { shown = nil }
    func schedule(_ content: LiveMemoryContent?) async {
        scheduled = content
        scheduleCalls += 1
    }

    /// The system starting the scheduled one while Mindrop is closed.
    func startScheduled() {
        shown = scheduled
        scheduled = nil
    }
}

/// Stands in for Core Location: answers with `result`, or holds the answer until `finish`.
actor CurrentPlaceLocatorFake: CurrentPlaceLocating {
    private let result: Result<CurrentPlace, CurrentPlaceError>
    private let waits: Bool
    private var hasStarted = false
    private var startWaiters: [CheckedContinuation<Void, Never>] = []
    private var gate: CheckedContinuation<Void, Never>?

    init(result: Result<CurrentPlace, CurrentPlaceError>, waits: Bool = false) {
        self.result = result
        self.waits = waits
    }

    func currentPlace() async throws(CurrentPlaceError) -> CurrentPlace {
        hasStarted = true
        startWaiters.forEach { $0.resume() }
        startWaiters = []
        if waits { await withCheckedContinuation { gate = $0 } }
        return try result.get()
    }

    /// Returns once a look has begun.
    func started() async {
        guard !hasStarted else { return }
        await withCheckedContinuation { startWaiters.append($0) }
    }

    func finish() {
        gate?.resume()
        gate = nil
    }
}

/// Kept photos in memory, with a clock for when each was written.
final class InMemoryPhotoStore: MemoryPhotoStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var files: [UUID: (data: Data, writtenAt: Date)] = [:]
    var failsWrites = false
    let now: @Sendable () -> Date

    init(now: @escaping @Sendable () -> Date = { Date(timeIntervalSince1970: 1_000) }) {
        self.now = now
    }

    struct WriteFailure: Error {}

    var ids: Set<UUID> { lock.withLock { Set(files.keys) } }

    func data(for photoID: UUID) -> Data? { lock.withLock { files[photoID]?.data } }

    func write(_ data: Data, for photoID: UUID) throws {
        if failsWrites { throw WriteFailure() }
        let date = now()
        lock.withLock { files[photoID] = (data, date) }
    }

    func remove(_ photoIDs: [UUID]) {
        lock.withLock { for id in photoIDs { files[id] = nil } }
    }

    func storedPhotos() -> [UUID: Date] { lock.withLock { files.mapValues(\.writtenAt) } }
}
