import Foundation

/// Shares preview results and in-progress loads across detail views for this app session.
@MainActor
final class LinkPreviewCache<Value: Sendable> {
    private final class Entry {
        let value: Value
        let expiresAt: ContinuousClock.Instant

        init(value: Value, expiresAt: ContinuousClock.Instant) {
            self.value = value
            self.expiresAt = expiresAt
        }
    }

    private let entries = NSCache<NSString, Entry>()
    private var pending: [String: Task<Value, Never>] = [:]
    private let clock = ContinuousClock()
    private let retention: (Value) -> Duration
    private let cost: (Value) -> Int

    init(countLimit: Int, costLimit: Int = 0, retention: @escaping (Value) -> Duration, cost: @escaping (Value) -> Int = { _ in 0 }) {
        entries.countLimit = countLimit
        entries.totalCostLimit = costLimit
        self.retention = retention
        self.cost = cost
    }

    func cachedValue(for key: String) -> Value? {
        let cacheKey = key as NSString
        guard let entry = entries.object(forKey: cacheKey) else { return nil }
        guard entry.expiresAt > clock.now else {
            entries.removeObject(forKey: cacheKey)
            return nil
        }
        return entry.value
    }

    func load(for key: String, using fetch: @escaping @MainActor () async -> Value) async -> Value {
        if let cached = cachedValue(for: key) { return cached }
        if let existing = pending[key] { return await existing.value }

        // Let a request finish if the detail closes while it runs. Reopening can join it.
        let task = Task {
            let value = await fetch()
            let lifetime = retention(value)
            if lifetime > .zero {
                let entry = Entry(value: value, expiresAt: clock.now.advanced(by: lifetime))
                entries.setObject(entry, forKey: key as NSString, cost: cost(value))
            }
            pending[key] = nil
            return value
        }
        pending[key] = task
        return await task.value
    }
}
