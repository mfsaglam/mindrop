import Foundation
import MindropDomain
import os

/// Keeps the Spotlight index in step with stored memories.
///
/// Every mutation is recorded as pending *before* it is attempted and cleared only
/// once Core Spotlight confirms it, so a failure (or the app being killed mid-write)
/// leaves a breadcrumb that `resume` picks up on the next launch.
@MainActor
public final class SpotlightSynchronizer {
    /// Raise this when the indexed metadata changes, to force one reconciliation pass.
    /// 2: the keyword moved into the title, after metadata-only matching failed on device.
    /// 3: dropped `contentDescription` and `textContent`, which Spotlight was drawing.
    /// 4: the keyword is back in `displayName`, which is the field that actually matches.
    /// 5: keyword moved to `textContent`, to find out whether that field matches too.
    /// 6: it does not — back to the keyword in `displayName`, the only matched field.
    /// 9: sensitive memories show the keyword and a lock instead of the value. (7 and 8
    /// were used by discarded experiments, and may still be stored on test devices.)
    /// 10: ranking signals (created by the user, last used, and how much); no
    /// `alternateNames`, which iOS 27 drew as a second line repeating the keyword; the
    /// category's icon; phone numbers for the Call button.
    /// 11: the keyword back on the drawn line on every device, where a Debug experiment
    /// had moved it to the second line (not found by Spotlight, on iOS 27 too).
    /// 12: category icons redrawn with Iconsax symbols.
    /// 13: category icons redrawn with SF Symbols.
    /// 14: Codes & PINs drawn with a number sign, no longer the lock that marks a sensitive
    /// memory in the app.
    /// 15: the app entity on every item, with a priority from the Stack and from use.
    /// 16: the entity off again (see `SpotlightOptions.associatesEntity`).
    public static let currentIndexFormatVersion = 16

    private let indexer: SpotlightIndexing
    private let stateStore: SpotlightSyncStateStore
    private var state: SpotlightSyncState
    private let options: @Sendable () -> SpotlightOptions
    private let now: @Sendable () -> Date
    private let log = Logger(subsystem: "mfsaglam.Mindrop", category: "spotlight")
    /// Debug's record of what Spotlight was handed. Nil in Release.
    private let eventLog: SpotlightEventLog?

    /// Whether a memory is in the Stack, which raises its entity's priority. Set by the
    /// repository that owns the Stack.
    var isInStack: (UUID) -> Bool = { _ in false }

    public init(
        indexer: SpotlightIndexing,
        stateStore: SpotlightSyncStateStore,
        options: @escaping @Sendable () -> SpotlightOptions = { .current },
        now: @escaping @Sendable () -> Date = { Date() },
        eventLog: SpotlightEventLog? = nil
    ) {
        self.indexer = indexer
        self.stateStore = stateStore
        self.options = options
        self.now = now
        self.eventLog = eventLog
        self.state = (try? stateStore.load()) ?? SpotlightSyncState()
    }

    public var hasPendingWork: Bool { state.hasPendingWork }

    /// Whether a change of category changes what Spotlight is handed: its icon, and
    /// whether a number gets a Call button.
    public var indexesCategory: Bool {
        let options = options()
        return options.showsCategoryIcon || options.offersCall || options.offersDirections
    }

    /// Whether joining or leaving the Stack changes what Spotlight is handed: the entity's
    /// priority.
    public var indexesStack: Bool { options().entityKind != nil }

    /// What Spotlight is handed for a memory, with this device's usage of it.
    func attributes(for memory: Memory, options: SpotlightOptions) -> SpotlightAttributes {
        SpotlightAttributesFactory.make(
            for: memory, options: options, usage: state.usage[memory.id], inStack: isInStack(memory.id)
        )
    }

    /// Memories indexed without the app entity they should carry, waiting for the app.
    public var memoriesWithoutEntity: Set<UUID> { state.withoutEntity }

    public func index(_ memories: [Memory]) async {
        guard !memories.isEmpty else { return }
        let ids = memories.map(\.id)
        mutateState {
            $0.pendingIndex.formUnion(ids)
            $0.pendingDelete.subtract(ids)
        }
        let options = options()
        let items = memories.map { attributes(for: $0, options: options) }
        do {
            try await indexer.index(items)
            mutateState {
                $0.pendingIndex.subtract(ids)
                noteEntities(of: items, in: &$0)
            }
            logIndexed(memories, items: items)
        } catch {
            // Left pending on purpose; `resume` retries it.
            log.error("Indexing failed, \(ids.count, privacy: .public) item(s) left pending")
            eventLog?.add("Indexing \(ids.count) failed; left pending", at: now())
        }
    }

    /// Records which items went out without the entity they should carry, and which have it now.
    private func noteEntities(of items: [SpotlightAttributes], in state: inout SpotlightSyncState) {
        let ids = items.compactMap(\.memoryID)
        if indexer.attachesEntities {
            state.withoutEntity.subtract(ids)
        } else {
            state.withoutEntity.formUnion(items.filter { $0.entity != nil }.compactMap(\.memoryID))
            state.withoutEntity.subtract(items.filter { $0.entity == nil }.compactMap(\.memoryID))
        }
    }

    private func logIndexed(_ memories: [Memory], items: [SpotlightAttributes]) {
        guard let eventLog else { return }
        let how = { (item: SpotlightAttributes) -> String in
            guard let entity = item.entity else { return "no entity" }
            let name = entity.kind == .note ? "note entity" : "entity"
            return self.indexer.attachesEntities
                ? "\(name), priority \(entity.priority)"
                : "no \(name) yet, app adds it (priority \(entity.priority))"
        }
        if memories.count <= 5 {
            for (memory, item) in zip(memories, items) {
                eventLog.add("Indexed \(SpotlightEventLog.label(for: memory)): \(how(item))", at: now())
            }
        } else {
            let withEntity = items.filter { $0.entity != nil }.count
            eventLog.add("Indexed \(items.count) memories, \(withEntity) with an entity\(indexer.attachesEntities ? "" : " to add later")", at: now())
        }
    }

    public func remove(ids: [UUID]) async {
        guard !ids.isEmpty else { return }
        mutateState {
            $0.pendingDelete.formUnion(ids)
            $0.pendingIndex.subtract(ids)
        }
        do {
            try await indexer.remove(ids: ids)
            mutateState { $0.pendingDelete.subtract(ids) }
        } catch {
            log.error("Index removal failed, \(ids.count, privacy: .public) item(s) left pending")
        }
    }

    /// Call once at launch. Reindexes everything only when the metadata format or the
    /// options changed; otherwise it retries whatever was left unfinished, then checks
    /// that Spotlight still holds what it should (`verify`).
    public func resume(allMemories: [Memory]) async {
        reloadState()
        if state.indexFormatVersion != Self.currentIndexFormatVersion
            || (state.indexedOptions ?? .shipping) != options() {
            await reindexAll(allMemories)
            return
        }
        if state.hasPendingWork {
            let byID = Dictionary(uniqueKeysWithValues: allMemories.map { ($0.id, $0) })
            let retryIndex = state.pendingIndex.compactMap { byID[$0] }
            // A pending id with no memory behind it was deleted before indexing succeeded.
            let vanished = state.pendingIndex.filter { byID[$0] == nil }
            let retryDelete = state.pendingDelete.union(vanished)

            await remove(ids: Array(retryDelete))
            await index(retryIndex)
        }
        await attachMissingEntities(allMemories: allMemories)
        await verify(allMemories: allMemories)
    }

    /// On returning to the foreground: what a share extension saved in the meantime gets
    /// the app entity it could not attach. Lighter than `resume`, which reads the index back.
    public func catchUp(allMemories: [Memory]) async {
        reloadState()
        await attachMissingEntities(allMemories: allMemories)
    }

    /// Takes in what a share extension wrote to the shared state file since this process
    /// last read it, so its notes are acted on and not overwritten by the next save.
    private func reloadState() {
        guard let stored = try? stateStore.load() else { return }
        state = stored
    }

    /// Indexes again, with the app entity, what a share extension indexed without it.
    /// Only an indexer that attaches entities can; elsewhere this does nothing.
    func attachMissingEntities(allMemories: [Memory]) async {
        guard indexer.attachesEntities, !state.withoutEntity.isEmpty else { return }
        let now = now()
        let byID = Dictionary(uniqueKeysWithValues: allMemories.map { ($0.id, $0) })
        let waiting = state.withoutEntity.compactMap { byID[$0] }.filter { !$0.isDeleted && !$0.isExpired(at: now) }
        // Gone, deleted or expired: no longer waiting for anything.
        let settled = state.withoutEntity.subtracting(waiting.map(\.id))
        if !settled.isEmpty { mutateState { $0.withoutEntity.subtract(settled) } }
        guard !waiting.isEmpty else { return }
        eventLog?.add("Adding the app entity to \(waiting.count) saved without it", at: now)
        await index(waiting)
    }

    /// Compares what Spotlight holds with what it should, and puts right the difference:
    /// a memory missing or out of date there is indexed again, an item with no memory
    /// behind it is removed.
    ///
    /// Spotlight's index is not part of a backup, but Mindrop's own record that everything
    /// was indexed is, so after restoring an iPhone or moving to a new one that record
    /// says all is well over an empty index. iOS can also rebuild the index by itself.
    /// Nil if Spotlight could not be asked.
    @discardableResult
    public func verify(allMemories: [Memory]) async -> SpotlightCheck? {
        let indexed: [String: String]
        do {
            indexed = try await indexer.indexedItems()
        } catch {
            log.error("Could not read back the Spotlight index")
            return nil
        }
        let now = now()
        let options = options()
        let kept = allMemories.filter { !$0.isDeleted }
        // Spotlight drops an expired memory by itself, at its expiry.
        let expected = kept.filter { !$0.isExpired(at: now) }
        let outOfStep = expected.filter { indexed[$0.id.uuidString] != attributes(for: $0, options: options).displayName }
        let keptIDs = Set(kept.map(\.id.uuidString))
        let strays = indexed.keys.filter { !keptIDs.contains($0) }.compactMap(UUID.init(uuidString:))

        mutateState { state in
            let keptIDs = Set(kept.map(\.id))
            state.usage = state.usage.filter { keptIDs.contains($0.key) }
            state.withoutEntity = state.withoutEntity.filter { keptIDs.contains($0) }
        }
        await remove(ids: strays)
        await index(outOfStep)

        let check = SpotlightCheck(expected: expected.count, repaired: outOfStep.count, removed: strays.count)
        if check.repaired > 0 || check.removed > 0 {
            log.notice("Spotlight check: \(check.repaired, privacy: .public) of \(check.expected, privacy: .public) put back, \(check.removed, privacy: .public) removed")
            eventLog?.add("Check: put back \(check.repaired) of \(check.expected), removed \(check.removed)", at: now)
        }
        return check
    }

    /// Records that the user opened or copied a memory, and tells Spotlight, whose ranking
    /// reads it. A memory out of Spotlight only has its usage recorded.
    public func recordUse(of memory: Memory) async {
        mutateState { state in
            let count = (state.usage[memory.id]?.count ?? 0) + 1
            state.usage[memory.id] = SpotlightUsage(lastUsedAt: now(), count: count)
        }
        eventLog?.add("Used \(SpotlightEventLog.label(for: memory)), \(state.usage[memory.id]?.count ?? 0) time(s) on this device", at: now())
        guard !memory.isDeleted, !memory.isExpired(at: now()) else { return }
        await index([memory])
    }

    #if DEBUG
    /// Empties Spotlight behind the synchronizer's back, the way a restore leaves it, so
    /// the launch check can be seen putting it right.
    public func simulateLostIndex() async {
        try? await indexer.removeAll()
    }
    #endif

    /// Removes everything Mindrop indexed and indexes it again with the current options.
    public func reindexAll(_ memories: [Memory]) async {
        let options = options()
        let items = memories.map { attributes(for: $0, options: options) }
        do {
            try await indexer.removeAll()
            try await indexer.index(items)
            mutateState {
                $0.pendingIndex = []
                $0.pendingDelete = []
                $0.withoutEntity = []
                noteEntities(of: items, in: &$0)
                $0.indexFormatVersion = Self.currentIndexFormatVersion
                $0.indexedOptions = options
            }
            let notes = items.filter { $0.entity?.kind == .note }.count
            let plain = items.filter { $0.entity?.kind == .memory }.count
            let carried = notes > 0 ? "\(notes) with a note entity" : "\(plain) with an entity"
            eventLog?.add("Reindexed everything: \(items.count) memories, \(carried)", at: now())
        } catch {
            // Version is deliberately not bumped, so the next launch tries again.
            log.error("Full reindex failed; will retry on next launch")
            eventLog?.add("Full reindex failed; retried at next launch", at: now())
        }
    }

    private func mutateState(_ change: (inout SpotlightSyncState) -> Void) {
        change(&state)
        do {
            try stateStore.save(state)
        } catch {
            log.error("Could not persist Spotlight sync state")
        }
    }
}

/// What a check of the index found.
public struct SpotlightCheck: Equatable, Sendable {
    /// Memories that should be in Spotlight.
    public let expected: Int
    /// Of those, how many were missing or out of date and were indexed again.
    public let repaired: Int
    /// Items in Spotlight with no memory behind them, removed.
    public let removed: Int
}
