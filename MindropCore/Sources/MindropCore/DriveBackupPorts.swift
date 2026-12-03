#if os(iOS) || os(macOS)
import Foundation

/// The newest iCloud Drive backup, as far as this device can tell.
public enum LatestDriveBackup: Sendable {
    case notFound
    /// A backup exists but has not finished downloading to this device.
    case downloading
    case ready(DriveBackupSnapshot)
}

/// Where the latest backup's upload stands.
public struct DriveBackupStatus: Sendable {
    public let lastUploadedAt: Date?
    public let uploadPending: Bool
    public let uploadError: String?

    package init(lastUploadedAt: Date?, uploadPending: Bool, uploadError: String?) {
        self.lastUploadedAt = lastUploadedAt
        self.uploadPending = uploadPending
        self.uploadError = uploadError
    }
}

public enum DriveBackupError: Error {
    case driveUnavailable
    case accountChanged
    case keyUnavailable
    case invalidFile
    case keychain(OSStatus)
}

/// Reading and writing backup files in iCloud Drive. Implemented by `DriveMemoryBackup`
/// in `MindropBackup`.
public protocol DriveBackupStoring: Sendable {
    /// Whether backups can be looked for now. Throws `driveUnavailable` when iCloud Drive
    /// is off or signed out.
    func prepareDiscovery(automaticBackupsEnabled: Bool) async throws -> Bool
    func latestBackup(discovered: [URL]) async throws -> LatestDriveBackup
    /// Writes a backup; an automatic one only when one is due and the library changed.
    @discardableResult
    func create(library: DriveBackupLibrary, automatically: Bool, discovered: [URL]) async throws -> Bool
    /// Keeps the newest uploaded backups and removes older ones.
    func prune(discovered: [URL]) async throws
    func status() async throws -> DriveBackupStatus
}

/// Finding backup files in iCloud Drive, including ones not downloaded yet. Implemented
/// with `NSMetadataQuery` in `MindropBackup`.
@MainActor
public protocol DriveBackupDiscovering: AnyObject {
    /// Started and not stopped.
    var isRunning: Bool { get }
    /// Still collecting its first results.
    var isGathering: Bool { get }
    /// The backup files found so far.
    var files: [URL] { get }
    /// Called when gathering finishes or the results change.
    var onChange: (() -> Void)? { get set }
    /// Returns false if the search could not start.
    func start() -> Bool
    func stop()
}
#endif
