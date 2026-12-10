#if os(iOS) || os(macOS)
import Foundation
import os

/// Keeps iCloud Drive backups going: finds the backups in Drive, recovers the newest one
/// on a fresh installation, backs the library up when one is due, and prunes old ones.
///
/// Follows the repository's local changes by itself. The app also calls `refresh` when it
/// comes to the foreground, and `restartDiscovery` when the iCloud account changes.
@MainActor
public final class DriveBackupCoordinator {
    private let repository: MemoryRepository
    /// Puts kept photos into backups and takes them back out. Without it, backups hold
    /// the memories alone.
    private let photos: MemoryPhotos?
    private let store: any DriveBackupStoring
    private let discovery: any DriveBackupDiscovering
    private let isAutomatic: () -> Bool
    private let libraryFileExists: () -> Bool
    private let wait: (Duration) async throws -> Void
    private let log = Logger(subsystem: "mfsaglam.Mindrop", category: "drive-backup")

    /// The check in progress, if any.
    private var task: Task<Void, Never>?
    private var refreshRequested = false

    /// - Parameters:
    ///   - isAutomatic: Whether the user wants automatic backups. Read at every check.
    ///   - libraryFileExists: Whether this installation has ever stored a library. An
    ///     empty file is still a library: deleting every memory must never trigger a
    ///     restore.
    ///   - wait: How to wait between checks while a download or an upload is pending.
    public init(
        repository: MemoryRepository,
        photos: MemoryPhotos? = nil,
        store: any DriveBackupStoring,
        discovery: any DriveBackupDiscovering,
        isAutomatic: @escaping () -> Bool,
        libraryFileExists: @escaping () -> Bool,
        wait: @escaping (Duration) async throws -> Void = { try await Task.sleep(for: $0) }
    ) {
        self.repository = repository
        self.photos = photos
        self.store = store
        self.discovery = discovery
        self.isAutomatic = isAutomatic
        self.libraryFileExists = libraryFileExists
        self.wait = wait
        discovery.onChange = { [weak self] in self?.refresh() }
        repository.observe { [weak self] event in
            guard case .changed(let change) = event, change.isLocal else { return }
            self?.refresh()
        }
    }

    /// Call once the library is loaded: a fresh installation looks for a backup straight away.
    public func start() {
        if canRecover { refresh() }
    }

    /// Checks Drive now, or once more after the check in progress.
    public func refresh() {
        guard task == nil else {
            refreshRequested = true
            return
        }
        task = Task {
            defer {
                task = nil
                if refreshRequested {
                    refreshRequested = false
                    if !Task.isCancelled { refresh() }
                }
            }
            do {
                guard try await store.prepareDiscovery(automaticBackupsEnabled: isAutomatic()),
                      !Task.isCancelled else { return }
                if !discovery.isRunning {
                    if !discovery.start() { log.error("Couldn't start the iCloud Drive backup query") }
                    return
                }
                guard !discovery.isGathering else { return }
                try await check()
            } catch DriveBackupError.driveUnavailable {
                // Drive is disabled or the user is signed out. An identity change or activation retries.
            } catch is CancellationError {
                return
            } catch {
                log.error("Checking iCloud Drive backups failed: \(error.localizedDescription)")
            }
        }
    }

    /// The iCloud account changed: search again from scratch.
    public func restartDiscovery() async {
        discovery.stop()
        let previous = task
        previous?.cancel()
        await previous?.value
        refresh()
    }

    /// Waits until no check is running or queued. For tests.
    package func waitUntilIdle() async {
        while let task { await task.value }
    }

    /// A fresh installation: nothing stored yet, so a backup may be recovered.
    private var canRecover: Bool {
        repository.memories.isEmpty && !libraryFileExists()
    }

    private func check() async throws {
        var checkedForNewBackup = false
        for _ in 0..<12 {
            try Task.checkCancellation()
            let discovered = discovery.files
            if isAutomatic(), !checkedForNewBackup {
                checkedForNewBackup = try await backUpOrRecover(discovered: discovered)
            }
            if checkedForNewBackup || !isAutomatic() {
                try await store.prune(discovered: discovered)
                if try await store.status().uploadPending == false { return }
            }
            try await wait(.seconds(5))
        }
    }

    /// Returns false while a fresh installation is waiting for a download or its key.
    private func backUpOrRecover(discovered: [URL]) async throws -> Bool {
        if canRecover {
            do {
                let result = try await store.latestBackup(discovered: discovered)
                try Task.checkCancellation()
                guard isAutomatic() else { return false }
                if canRecover {
                    switch result {
                    case .ready(let snapshot):
                        photos?.storePhotos(of: snapshot)
                        try repository.recoverDriveBackup(snapshot)
                        return true
                    case .downloading:
                        return false
                    case .notFound:
                        // A library with only custom folders can still be backed up.
                        guard !repository.folders.custom.isEmpty else { return true }
                    }
                }
            } catch DriveBackupError.keyUnavailable {
                // Keychain can catch up after the file has downloaded.
                return false
            }
        }

        let library = try photos?.driveBackupLibrary() ?? repository.driveBackupLibrary()
        try await store.create(library: library, automatically: true, discovered: discovered)
        return true
    }
}
#endif
