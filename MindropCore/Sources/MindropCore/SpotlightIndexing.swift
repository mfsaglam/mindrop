import Foundation

/// Indexing boundary, so synchronisation logic can be tested against a spy. Implemented
/// with Core Spotlight in `MindropSpotlight`.
public protocol SpotlightIndexing: Sendable {
    func index(_ items: [SpotlightAttributes]) async throws
    func remove(ids: [UUID]) async throws
    /// Removes every memory Mindrop has indexed, used before a full reindex.
    func removeAll() async throws
    /// What Spotlight holds for Mindrop right now: each item's identifier and the line it
    /// draws. How the launch check finds items Spotlight lost.
    func indexedItems() async throws -> [String: String]
    /// Whether this indexer attaches the app entity an item carries. Only the app's does:
    /// the share extensions index without it, and the app catches up (`resume`).
    var attachesEntities: Bool { get }
}

public extension SpotlightIndexing {
    var attachesEntities: Bool { false }
}
