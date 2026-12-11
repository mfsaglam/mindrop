import CloudKit
import Foundation
@testable import MindropCloud
@testable import MindropCore
@testable import MindropDomain
@testable import MindropSpotlight
import Testing

private let jpeg = EncodedPhoto(data: Data(repeating: 7, count: 2_000), width: 1600, height: 1200)

@Suite("Photos kept with a memory")
@MainActor
struct MemoryPhotoTests {
    @Test("Keeping a photo writes the file and records it on the memory, without moving it in the list")
    func attach() throws {
        let memory = makeMemory(keyword: "parking", value: "B2")
        let (repository, store, _) = try makeRepository(memories: [memory])
        let files = InMemoryPhotoStore()
        let photos = MemoryPhotos(repository: repository, store: files)

        let saved = try #require(try photos.attach(jpeg, to: memory))
        let photo = try #require(saved.photo)
        #expect(photo.width == 1600 && photo.height == 1200 && photo.byteCount == 2_000)
        #expect(files.data(for: photo.id) == jpeg.data)
        #expect(photos.data(for: saved) == jpeg.data)
        #expect(try store.load().first?.photo == photo)
        #expect(saved.updatedAt == memory.updatedAt)
        #expect(saved.modifiedAt > memory.modifiedAt)
    }

    @Test("A new photo replaces the old one and its file")
    func replace() throws {
        let memory = makeMemory()
        let (repository, _, _) = try makeRepository(memories: [memory])
        let files = InMemoryPhotoStore()
        let photos = MemoryPhotos(repository: repository, store: files)
        let first = try #require(try photos.attach(jpeg, to: memory)?.photo)
        let second = try #require(try photos.attach(jpeg, to: memory)?.photo)
        #expect(first.id != second.id)
        #expect(files.ids == [second.id])
    }

    @Test("Removing takes the photo off and deletes the file")
    func remove() throws {
        let memory = makeMemory()
        let (repository, _, _) = try makeRepository(memories: [memory])
        let files = InMemoryPhotoStore()
        let photos = MemoryPhotos(repository: repository, store: files)
        try photos.attach(jpeg, to: memory)
        try photos.remove(from: memory)
        #expect(repository.memory(id: memory.id)?.photo == nil)
        #expect(files.ids.isEmpty)
    }

    @Test("A photo too heavy to sync, or a file that cannot be written, leaves the memory as it was")
    func failures() throws {
        let memory = makeMemory()
        let (repository, _, _) = try makeRepository(memories: [memory])
        let files = InMemoryPhotoStore()
        let photos = MemoryPhotos(repository: repository, store: files)
        let heavy = EncodedPhoto(data: Data(count: MemoryPhoto.maxByteCount + 1), width: 10, height: 10)
        #expect(throws: MemoryPhotoError.self) { try photos.attach(heavy, to: memory) }
        files.failsWrites = true
        #expect(throws: InMemoryPhotoStore.WriteFailure.self) { try photos.attach(jpeg, to: memory) }
        #expect(repository.memory(id: memory.id)?.photo == nil)
    }

    @Test("Files no memory names are cleared once old enough; Recently Deleted keeps its photos")
    func orphans() throws {
        let clock = TestClock()
        let kept = makeMemory(keyword: "kept")
        let binned = makeMemory(keyword: "binned")
        let (repository, _, _) = try makeRepository(memories: [kept, binned], now: clock.reading)
        let files = InMemoryPhotoStore(now: clock.reading)
        let photos = MemoryPhotos(repository: repository, store: files, now: clock.reading)
        let keptPhoto = try #require(try photos.attach(jpeg, to: kept)?.photo)
        let binnedPhoto = try #require(try photos.attach(jpeg, to: binned)?.photo)
        let stray = UUID()
        try files.write(jpeg.data, for: stray)
        photos.follow()

        try repository.delete(ids: [binned.id])
        #expect(files.ids == [keptPhoto.id, binnedPhoto.id, stray], "a file just written may belong to a memory not read yet")

        clock.now = clock.now.addingTimeInterval(MemoryPhotos.orphanGrace + 1)
        try repository.deletePermanently(ids: [binned.id])
        #expect(files.ids == [keptPhoto.id])
    }

    @Test("A backup carries the photos' bytes, and restoring writes the missing ones first")
    func backups() throws {
        let memory = makeMemory()
        let (repository, _, _) = try makeRepository(memories: [memory])
        let files = InMemoryPhotoStore()
        let photos = MemoryPhotos(repository: repository, store: files)
        let photo = try #require(try photos.attach(jpeg, to: memory)?.photo)

        let library = try photos.driveBackupLibrary()
        #expect(library.photoData(for: photo.id) == jpeg.data)

        let freshFiles = InMemoryPhotoStore()
        let (fresh, _, _) = try makeRepository()
        MemoryPhotos(repository: fresh, store: freshFiles).storePhotos(of: DriveBackupSnapshot(id: UUID(), createdAt: .now, library: library))
        #expect(freshFiles.data(for: photo.id) == jpeg.data)
    }

    @Test("A photo two memories name stays until neither does")
    func sharedPhoto() throws {
        var original = makeMemory(keyword: "original")
        let photo = try #require(jpeg.photo())
        original.photo = photo
        var copy = makeMemory(keyword: "copy")
        copy.photo = photo
        let (repository, _, _) = try makeRepository(memories: [original, copy])
        let files = InMemoryPhotoStore()
        try files.write(jpeg.data, for: photo.id)
        let photos = MemoryPhotos(repository: repository, store: files)

        try photos.remove(from: copy)
        #expect(files.ids == [photo.id])
        try photos.remove(from: original)
        #expect(files.ids.isEmpty)
    }

    @Test("A saved draft keeps its photo, new or replacing")
    func savingADraft() async throws {
        let existing = makeMemory(keyword: "parking", value: "B2")
        let (repository, _, _) = try makeRepository(memories: [existing])
        let photos = MemoryPhotos(repository: repository, store: InMemoryPhotoStore())
        let saving = NewMemorySaving(repository: repository, photos: photos)

        guard case .created(let created) = try await saving.save(NewMemoryDraft(keyword: "receipt", value: "Order 4411", photo: jpeg)) else {
            Issue.record("expected created"); return
        }
        #expect(created.photo != nil)

        _ = try await saving.save(NewMemoryDraft(keyword: "parking", value: "C4", photo: jpeg))
        guard case .replaced(let replaced) = try await saving.resolve(.replace) else { Issue.record("expected replaced"); return }
        #expect(replaced.photo != nil)
    }

    @Test("Files written before photos existed still load")
    func oldFiles() throws {
        let data = try JSONEncoder.mindrop.encode([makeMemory()])
        #expect(try JSONDecoder.mindrop.decode([Memory].self, from: data).first?.photo == nil)
    }

    @Test("Spotlight shows the photo as the thumbnail, never for a sensitive memory")
    func spotlight() async throws {
        var memory = makeMemory()
        memory.photo = try #require(jpeg.photo())
        let attributes = SpotlightAttributesFactory.make(for: memory)
        #expect(attributes.photo == memory.photo)
        let extras = SpotlightExtras(categoryIcons: [.network: Data([1])], photoThumbnail: { _ in Data([9]) })
        #expect(await CoreSpotlightIndexer.icon(for: attributes, extras: extras) == Data([9]))

        memory.isSensitive = true
        #expect(SpotlightAttributesFactory.make(for: memory).photo == nil)
    }
}

@Suite("Photos through iCloud")
@MainActor
struct MemoryPhotoCloudTests {
    @Test("The photo travels encrypted in the memory's record, and taking it off clears it")
    func recordRoundTrip() throws {
        var memory = makeMemory(keyword: "parking", value: "B2")
        let photo = try #require(jpeg.photo())
        memory.photo = photo
        let record = CKRecord(recordType: CloudRecord.recordType, recordID: CloudRecord.recordID(for: memory.id))
        CloudRecord.fill(record, from: memory, photoData: jpeg.data)
        #expect(record["photo"] == nil && record["photoData"] == nil, "only in encrypted fields")
        #expect(CloudRecord.memory(from: record)?.photo == photo)
        #expect(CloudRecord.photoData(from: record) == jpeg.data)

        memory.photo = nil
        CloudRecord.fill(record, from: memory, photoData: jpeg.data)
        #expect(CloudRecord.memory(from: record)?.photo == nil)
        #expect(CloudRecord.photoData(from: record) == nil)
    }

    @Test("A photo replaced on another device leaves no file behind here")
    func replacedElsewhere() throws {
        let clock = TestClock()
        let memory = makeMemory()
        let (repository, _, _) = try makeRepository(memories: [memory], now: clock.reading)
        let files = InMemoryPhotoStore(now: clock.reading)
        let photos = MemoryPhotos(repository: repository, store: files, now: clock.reading)
        let old = try #require(try photos.attach(jpeg, to: memory)?.photo)
        photos.follow()

        clock.now = clock.now.addingTimeInterval(MemoryPhotos.orphanGrace + 1)
        let newPhoto = try #require(jpeg.photo())
        try files.write(jpeg.data, for: newPhoto.id)
        var remote = try #require(repository.memory(id: memory.id))
        remote.photo = newPhoto
        remote.modifiedAt = clock.now
        try repository.applyRemote([remote], deletedIDs: [])
        #expect(files.ids == [newPhoto.id])
        #expect(!files.ids.contains(old.id))
    }
}
