import Foundation

/// The one photo kept with a memory: the parking sign, the receipt. The memory records
/// only which photo and its size; the image itself is a file beside the library
/// (`MemoryPhotoStoring`), so the library stays small to read and write.
public struct MemoryPhoto: Codable, Hashable, Sendable {
    /// Names this version of the photo. A new photo gets a new id, so iCloud and caches
    /// can tell it changed.
    public let id: UUID
    public let width: Int
    public let height: Int
    /// The encoded image's size on disk, for iCloud's per-record limit and for Settings.
    public let byteCount: Int

    public init(id: UUID = UUID(), width: Int, height: Int, byteCount: Int) {
        self.id = id
        self.width = width
        self.height = height
        self.byteCount = byteCount
    }

    /// The longest side a kept photo is shrunk to. Enough to read a sign or a receipt on
    /// any screen Mindrop runs on, at a few hundred kilobytes.
    public static let maxPixelLength = 1600
    /// What a photo may weigh once encoded. Well under iCloud's 1 MB per record, so the
    /// photo travels end-to-end encrypted with the rest of the memory.
    public static let maxByteCount = 700_000
    /// Spotlight's thumbnail of the photo.
    public static let thumbnailPixelLength = 240
}

/// A photo already shrunk and encoded, ready to keep with a memory.
public struct EncodedPhoto: Sendable, Hashable {
    public let data: Data
    public let width: Int
    public let height: Int

    public init(data: Data, width: Int, height: Int) {
        self.data = data
        self.width = width
        self.height = height
    }

    /// Nil when it is empty or too heavy to sync.
    public func photo(id: UUID = UUID()) -> MemoryPhoto? {
        guard !data.isEmpty, data.count <= MemoryPhoto.maxByteCount, width > 0, height > 0 else { return nil }
        return MemoryPhoto(id: id, width: width, height: height, byteCount: data.count)
    }
}
