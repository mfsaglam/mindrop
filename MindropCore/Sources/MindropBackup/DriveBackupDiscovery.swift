#if os(iOS) || os(macOS)
import Foundation
import MindropCore

/// Finds Mindrop's backup files in iCloud Drive with a metadata query, which also sees
/// files not downloaded to this device yet.
@MainActor
public final class MetadataQueryDriveDiscovery: DriveBackupDiscovering {
    private let query = NSMetadataQuery()
    private var observers: [NSObjectProtocol] = []
    public var onChange: (() -> Void)?

    public init() {
        query.searchScopes = [NSMetadataQueryUbiquitousDocumentsScope]
        query.predicate = NSPredicate(format: "%K LIKE %@", NSMetadataItemFSNameKey, "Mindrop-*.mindropbackup")
        let events: [Notification.Name] = [.NSMetadataQueryDidFinishGathering, .NSMetadataQueryDidUpdate]
        observers = events.map { name in
            NotificationCenter.default.addObserver(forName: name, object: query, queue: .main) { [weak self] _ in
                Task { @MainActor in self?.onChange?() }
            }
        }
    }

    isolated deinit {
        for observer in observers {
            NotificationCenter.default.removeObserver(observer)
        }
        query.stop()
    }

    public var isRunning: Bool { query.isStarted && !query.isStopped }
    public var isGathering: Bool { query.isGathering }

    public var files: [URL] {
        query.disableUpdates()
        defer { query.enableUpdates() }
        return query.results.compactMap { result in
            (result as? NSMetadataItem)?.value(forAttribute: NSMetadataItemURLKey) as? URL
        }
    }

    public func start() -> Bool { query.start() }
    public func stop() { query.stop() }
}
#endif
