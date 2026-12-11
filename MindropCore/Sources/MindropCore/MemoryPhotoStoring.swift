import Foundation
import MindropDomain

/// Where kept photos live: one file per photo, beside the library. The app, the share
/// extension and iCloud sync read and write the same files.
public protocol MemoryPhotoStoring: Sendable {
    func data(for photoID: UUID) -> Data?
    func write(_ data: Data, for photoID: UUID) throws
    func remove(_ photoIDs: [UUID])
    /// Every photo on disk, with when it was written.
    func storedPhotos() -> [UUID: Date]
}

/// One file per photo in the App Group's `Photos` folder, named by the photo's id and
/// protected like the library itself.
public struct FileMemoryPhotoStore: MemoryPhotoStoring {
    private let folder: URL

    public init(folder: URL) {
        self.folder = folder
    }

    /// The shared folder used by the app and the share extension.
    public static func shared() throws -> FileMemoryPhotoStore {
        guard let container = AppGroup.containerURL else { throw MemoryStoreError.appGroupUnavailable }
        return FileMemoryPhotoStore(folder: container.appending(path: AppGroup.photosFolderName, directoryHint: .isDirectory))
    }

    public func data(for photoID: UUID) -> Data? {
        try? Data(contentsOf: url(for: photoID))
    }

    public func write(_ data: Data, for photoID: UUID) throws {
        try FileManager.default.createDirectory(at: folder, withIntermediateDirectories: true)
        #if os(iOS)
        try data.write(to: url(for: photoID), options: [.atomic, .completeFileProtectionUnlessOpen])
        #else
        try data.write(to: url(for: photoID), options: .atomic)
        #endif
    }

    public func remove(_ photoIDs: [UUID]) {
        for id in photoIDs { try? FileManager.default.removeItem(at: url(for: id)) }
    }

    public func storedPhotos() -> [UUID: Date] {
        let files = (try? FileManager.default.contentsOfDirectory(
            at: folder, includingPropertiesForKeys: [.contentModificationDateKey]
        )) ?? []
        var photos: [UUID: Date] = [:]
        for file in files {
            guard let id = UUID(uuidString: file.deletingPathExtension().lastPathComponent) else { continue }
            photos[id] = (try? file.resourceValues(forKeys: [.contentModificationDateKey]))?.contentModificationDate ?? .distantPast
        }
        return photos
    }

    private func url(for photoID: UUID) -> URL {
        folder.appending(path: photoID.uuidString + ".photo")
    }
}
