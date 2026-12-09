#if canImport(CoreSpotlight)
import MindropCore
import MindropDomain

@available(watchOS 10.0, *)
public extension MemoryRepository {
    /// The real configuration, shared by the app and the share extension. The extension
    /// passes no categorizer: it is torn down too quickly, and the app catches up on
    /// whatever it saved the next time it comes to the foreground.
    static func live(
        categorizer: (any MemoryCategorizing)? = nil,
        spotlightExtras: SpotlightExtras = .none,
        folders: MemoryFolders = MemoryFolders(),
        stack: MemoryStack = MemoryStack()
    ) throws -> MemoryRepository {
        MemoryRepository(
            store: try FileMemoryStore.shared(),
            synchronizer: SpotlightSynchronizer(
                indexer: CoreSpotlightIndexer(extras: spotlightExtras),
                stateStore: try FileSpotlightSyncStateStore.shared(),
                eventLog: .shared
            ),
            categorizer: categorizer,
            folders: folders,
            stack: stack
        )
    }
}
#endif
