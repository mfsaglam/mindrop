import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

/// Answers like iCloud Drive would, and records what it was asked.
private final class DriveStoreFake: DriveBackupStoring, @unchecked Sendable {
    private let lock = NSLock()
    private var _latest: [LatestDriveBackup]
    private var _latestRequests = 0
    private var _created: [DriveBackupLibrary] = []
    private var _prunes = 0

    init(latest: [LatestDriveBackup] = [.notFound]) {
        _latest = latest
    }

    var latestRequests: Int { lock.withLock { _latestRequests } }
    var created: [DriveBackupLibrary] { lock.withLock { _created } }
    var prunes: Int { lock.withLock { _prunes } }

    func prepareDiscovery(automaticBackupsEnabled: Bool) async throws -> Bool { true }

    /// Each call takes the next answer; the last one repeats.
    func latestBackup(discovered: [URL]) async throws -> LatestDriveBackup {
        lock.withLock {
            _latestRequests += 1
            return _latest.count > 1 ? _latest.removeFirst() : _latest[0]
        }
    }

    func create(library: DriveBackupLibrary, automatically: Bool, discovered: [URL]) async throws -> Bool {
        lock.withLock { _created.append(library) }
        return true
    }

    func prune(discovered: [URL]) async throws {
        lock.withLock { _prunes += 1 }
    }

    func status() async throws -> DriveBackupStatus {
        DriveBackupStatus(lastUploadedAt: nil, uploadPending: false, uploadError: nil)
    }
}

/// A metadata query that finishes gathering when the test says so.
@MainActor
private final class DiscoveryFake: DriveBackupDiscovering {
    var isRunning = false
    var isGathering = false
    var files: [URL] = []
    var onChange: (() -> Void)?

    func start() -> Bool {
        isRunning = true
        isGathering = true
        return true
    }

    func stop() { isRunning = false }

    func finishGathering() {
        isGathering = false
        onChange?()
    }
}

@Suite("iCloud Drive backup coordination")
@MainActor
struct DriveBackupCoordinatorTests {
    private struct Setup {
        let repository: MemoryRepository
        let coordinator: DriveBackupCoordinator
        let discovery: DiscoveryFake
    }

    private func setUp(
        memories: [Memory] = [],
        store: DriveStoreFake,
        automatic: Bool = true,
        libraryFileExists: Bool = true,
        waits: @escaping () -> Void = {}
    ) throws -> Setup {
        let (repository, _, _) = try makeRepository(memories: memories)
        let discovery = DiscoveryFake()
        let coordinator = DriveBackupCoordinator(
            repository: repository,
            store: store,
            discovery: discovery,
            isAutomatic: { automatic },
            libraryFileExists: { libraryFileExists },
            wait: { _ in waits() }
        )
        return Setup(repository: repository, coordinator: coordinator, discovery: discovery)
    }

    /// Starts the search, then lets it finish gathering and the check run.
    private func run(_ setup: Setup) async {
        setup.coordinator.refresh()
        await setup.coordinator.waitUntilIdle()
        #expect(setup.discovery.isRunning)
        setup.discovery.finishGathering()
        await setup.coordinator.waitUntilIdle()
    }

    @Test("A fresh installation recovers the newest backup")
    func freshInstallRecovers() async throws {
        let memory = makeMemory(keyword: "wifi", value: "SuperFast2026!")
        let snapshot = DriveBackupSnapshot(
            id: UUID(), createdAt: .now, library: DriveBackupLibrary(memories: [memory], folders: [])
        )
        let store = DriveStoreFake(latest: [.ready(snapshot)])
        let setup = try setUp(store: store, libraryFileExists: false)

        await run(setup)

        #expect(setup.repository.memories.map(\.id) == [memory.id])
        #expect(store.latestRequests == 1)
    }

    @Test("A fresh installation waits for a backup that is still downloading")
    func waitsForDownload() async throws {
        let memory = makeMemory()
        let snapshot = DriveBackupSnapshot(
            id: UUID(), createdAt: .now, library: DriveBackupLibrary(memories: [memory], folders: [])
        )
        let store = DriveStoreFake(latest: [.downloading, .ready(snapshot)])
        var waits = 0
        let setup = try setUp(store: store, libraryFileExists: false, waits: { waits += 1 })

        await run(setup)

        #expect(waits == 1)
        #expect(setup.repository.memories.map(\.id) == [memory.id])
    }

    @Test("An installation that ever stored a library is backed up, never restored over")
    func existingLibraryIsBackedUp() async throws {
        let store = DriveStoreFake(latest: [.notFound])
        // Empty, but the file exists: every memory was deleted, which must not bring a backup back.
        let setup = try setUp(store: store, libraryFileExists: true)

        await run(setup)

        #expect(store.latestRequests == 0)
        #expect(store.created.count == 1)
        #expect(store.prunes == 1)
    }

    @Test("With automatic backups off, old backups are still pruned but none is made")
    func automaticOff() async throws {
        let store = DriveStoreFake()
        let setup = try setUp(memories: [makeMemory()], store: store, automatic: false)

        await run(setup)

        #expect(store.created.isEmpty)
        #expect(store.prunes == 1)
    }

    @Test("Changes while a check runs are folded into one more check, not lost")
    func changeDuringCheckRunsAgain() async throws {
        let store = DriveStoreFake()
        let setup = try setUp(store: store)
        await run(setup)
        #expect(store.created.count == 1)

        try setup.repository.create(keyword: "wifi", value: "SuperFast2026!")
        try setup.repository.create(keyword: "office door", value: "4821#")
        await setup.coordinator.waitUntilIdle()

        // The first change starts a check; the second, arriving while it runs, queues exactly one more.
        #expect(store.created.count == 3)
        #expect(store.created.last?.memories.count == 2)
    }
}
