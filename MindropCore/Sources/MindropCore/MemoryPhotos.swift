import Foundation
import MindropDomain

/// Keeps a photo with a memory: writes the file, then records it on the memory, so a
/// memory never names a photo that is not there. Removes the files of photos no memory
/// names any more: replaced, taken off, or deleted for good.
///
/// The repository records only which photo; this owns the files, through
/// `MemoryPhotoStoring`.
@available(watchOS 10.0, *)
@MainActor
public final class MemoryPhotos {
    private let repository: MemoryRepository
    private let store: any MemoryPhotoStoring
    private let now: @Sendable () -> Date
    private var observation: MemoryRepositoryObservation?

    /// How long a file no memory names is left alone. Another process (the share
    /// extension) writes the file first and the memory a moment later; this side may
    /// not have read that memory yet.
    static let orphanGrace: TimeInterval = 60 * 60

    public init(
        repository: MemoryRepository, store: any MemoryPhotoStoring, now: @escaping @Sendable () -> Date = { Date() }
    ) {
        self.repository = repository
        self.store = store
        self.now = now
    }

    /// The photo's bytes, or nil when the memory has none or its file is missing.
    public func data(for memory: Memory) -> Data? {
        memory.photo.flatMap { store.data(for: $0.id) }
    }

    /// Keeps `photo` with the memory, in place of any it had. Throws, and keeps the old
    /// one, when the photo is too heavy or cannot be written.
    @discardableResult
    public func attach(_ photo: EncodedPhoto, to memory: Memory) throws -> Memory? {
        guard let record = photo.photo() else { throw MemoryPhotoError.tooLarge }
        try store.write(photo.data, for: record.id)
        let old = repository.memory(id: memory.id)?.photo
        do {
            let saved = try repository.setPhoto(record, for: memory)
            if let old, old != record { removeIfUnnamed(old.id) }
            return saved
        } catch {
            store.remove([record.id])
            throw error
        }
    }

    /// Writes an imported photo's file, for a memory not saved yet. Nil when it is too
    /// heavy or cannot be written; the memory is then imported without it.
    package func store(_ photo: EncodedPhoto) -> MemoryPhoto? {
        guard let record = photo.photo(), (try? store.write(photo.data, for: record.id)) != nil else { return nil }
        return record
    }

    /// Takes the photo off the memory and deletes its file.
    public func remove(from memory: Memory) throws {
        guard let old = repository.memory(id: memory.id)?.photo else { return }
        try repository.setPhoto(nil, for: memory)
        removeIfUnnamed(old.id)
    }

    /// A memory restored from a backup as a copy names the same photo as the original, so
    /// a file goes only when no memory names it any more.
    private func removeIfUnnamed(_ photoID: UUID) {
        guard !repository.memories.contains(where: { $0.photo?.id == photoID }) else { return }
        store.remove([photoID])
    }

    // MARK: - Backups

    #if os(iOS) || os(macOS)
    /// The library for an iCloud Drive backup, with the bytes of every photo it names.
    public func driveBackupLibrary() throws -> DriveBackupLibrary {
        var library = try repository.driveBackupLibrary()
        for photo in library.memories.compactMap(\.photo) {
            library.photos[photo.id.uuidString] = store.data(for: photo.id)
        }
        return library
    }

    /// Writes the photos a backup carries, before its memories are restored, so none of
    /// them names a photo that is not on disk. One already here is left as it is.
    public func storePhotos(of snapshot: DriveBackupSnapshot) {
        let library = snapshot.library
        for photo in library.memories.compactMap(\.photo) where store.data(for: photo.id) == nil {
            guard let data = library.photoData(for: photo.id) else { continue }
            try? store.write(data, for: photo.id)
        }
    }
    #endif

    /// Deletes files no memory names, Recently Deleted included, once they are older
    /// than `orphanGrace`.
    public func removeOrphans() {
        let named = Set(repository.memories.compactMap(\.photo?.id))
        let cutoff = now().addingTimeInterval(-Self.orphanGrace)
        let orphans = store.storedPhotos().filter { !named.contains($0.key) && $0.value < cutoff }.map(\.key)
        if !orphans.isEmpty { store.remove(orphans) }
    }

    /// Clears out orphans after memories leave the library, and after changes from iCloud,
    /// which can bring a new photo in place of an old one.
    public func follow() {
        guard observation == nil else { return }
        observation = repository.observe { [weak self] event in
            guard case .changed(let change) = event, !change.removedIDs.isEmpty || !change.isLocal else { return }
            self?.removeOrphans()
        }
        removeOrphans()
    }
}

public enum MemoryPhotoError: Error, Sendable {
    /// Over `MemoryPhoto.maxByteCount` even after shrinking.
    case tooLarge
}
