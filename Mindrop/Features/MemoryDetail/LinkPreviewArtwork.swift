import CoreGraphics
import CryptoKit
import Foundation
import ImageIO
import MapKit
import MindropCore
import MindropDomain
import SwiftUI
import UniformTypeIdentifiers
#if os(macOS)
import AppKit
#else
import UIKit
#endif

extension EnvironmentValues {
    @Entry var detailArtworkLoader: (@MainActor (LinkPreviewArtwork.Source) async -> CGImage?)? = nil
}

nonisolated struct LinkArtworkImage: Sendable {
    let image: CGImage
    var expiration: Date? = nil

    static func retention(of result: Self?) -> Duration {
        guard let result else { return .seconds(60) }
        return .seconds(max(0, min(3600, result.expiration?.timeIntervalSinceNow ?? 3600)))
    }

    static func cost(of result: Self?) -> Int {
        result.map { $0.image.bytesPerRow * $0.image.height } ?? 0
    }
}

@MainActor
enum LinkPreviewArtwork {
    typealias Source = MemoryLinkPreview.Card.Artwork

    struct StoredArtwork: Hashable, Sendable {
        let primary: Source
        var fallback: Source? = nil
    }

    private static let detailCache = LinkPreviewCache<LinkArtworkImage?>(
        countLimit: 32, costLimit: 32 * 1024 * 1024, retention: LinkArtworkImage.retention, cost: LinkArtworkImage.cost
    )
    private static let thumbnailCache = LinkPreviewCache<LinkArtworkImage?>(
        countLimit: 128, costLimit: 8 * 1024 * 1024, retention: LinkArtworkImage.retention, cost: LinkArtworkImage.cost
    )
    private static let cacheDirectory = FileManager.default.urls(for: .cachesDirectory, in: .userDomainMask).first?
        .appending(path: "Mindrop", directoryHint: .isDirectory)
    private static let detailDisk = ArtworkDiskCache(
        directory: cacheDirectory?.appending(path: "DetailArtwork", directoryHint: .isDirectory),
        maxFiles: 128, maxBytes: 96 * 1024 * 1024
    )
    private static let thumbnailDisk = ArtworkDiskCache(
        directory: cacheDirectory?.appending(path: "FolderThumbnails", directoryHint: .isDirectory),
        maxFiles: 200, maxBytes: 8 * 1024 * 1024
    )

    static func storedArtwork(for memory: Memory) -> StoredArtwork? {
        guard !memory.isSensitive, !memory.isDeleted else { return nil }
        if case .matched(let title, _) = memory.media {
            let poster = title.posterURL.map(Source.thumbnail)
            if let backdrop = title.backdropURL {
                return StoredArtwork(primary: .thumbnail(backdrop), fallback: poster)
            }
            if let poster { return StoredArtwork(primary: poster) }
        }
        guard memory.linkPreview?.card?.artwork != nil,
              let url = ValueDetector.webAddress(in: memory.value),
              let source = LinkPreview.storedPreview(for: memory, url: url)?.card?.artwork else { return nil }
        return StoredArtwork(primary: source)
    }

    static func cachedDetail(for artwork: StoredArtwork) -> CGImage? {
        guard let primary = cachedDetail(for: artwork.primary) else { return nil }
        return primary ?? artwork.fallback.flatMap { cachedDetail(for: $0) ?? nil }
    }

    static func detail(for artwork: StoredArtwork) async -> CGImage? {
        if let image = await detail(for: artwork.primary) { return image }
        guard !Task.isCancelled, let fallback = artwork.fallback else { return nil }
        return await detail(for: fallback)
    }

    static func cachedThumbnail(for artwork: StoredArtwork) -> CGImage? {
        guard let primary = thumbnailCache.cachedValue(for: artwork.primary.cacheKey) else { return nil }
        return primary?.image ?? artwork.fallback.flatMap { cachedThumbnail(for: $0) }
    }

    static func thumbnail(for artwork: StoredArtwork) async -> CGImage? {
        if let image = await thumbnail(for: artwork.primary) { return image }
        guard !Task.isCancelled, let fallback = artwork.fallback else { return nil }
        return await thumbnail(for: fallback)
    }

    static func prepare(_ source: Source) async {
        async let detail = Self.detail(for: source)
        async let thumbnail = Self.thumbnail(for: source)
        _ = await (detail, thumbnail)
    }

    static func cachedDetail(for source: Source) -> CGImage?? {
        detailCache.cachedValue(for: source.cacheKey).map { $0?.image }
    }

    static func cachedDiskDetail(for source: Source) async -> CGImage? {
        guard case .thumbnail(let url) = source,
              let saved = await detailDisk.load(for: url) else { return nil }
        return await detailCache.load(for: source.cacheKey) { saved }?.image
    }

    static func detail(for source: Source) async -> CGImage? {
        await detailImage(for: source)?.image
    }

    private static func detailImage(for source: Source) async -> LinkArtworkImage? {
        await detailCache.load(for: source.cacheKey) {
            switch source {
            case .thumbnail(let url):
                if let saved = await detailDisk.load(for: url) { return saved }
                // Film and TV lookup is on hold: no request to TMDB's image servers either.
                guard TMDBClient.isEnabled || !TMDBClient.isArtwork(url) else { return nil }
                guard let downloaded = await LinkPreviewHTTP.image(at: url) else { return nil }
                await detailDisk.save(downloaded, for: url)
                return downloaded
            case .map:
                let image = await snapshot(for: source, size: CGSize(width: 640, height: 360))
                return image.map { LinkArtworkImage(image: $0) }
            }
        }
    }

    static func cachedThumbnail(for source: Source) -> CGImage? {
        (thumbnailCache.cachedValue(for: source.cacheKey) ?? nil)?.image
    }

    static func thumbnail(for source: Source) async -> CGImage? {
        await thumbnailCache.load(for: source.cacheKey) {
            switch source {
            case .thumbnail(let url):
                if let fullSize = detailCache.cachedValue(for: source.cacheKey) ?? nil {
                    return await makeThumbnail(from: fullSize, url: url)
                }
                if let saved = await thumbnailDisk.load(for: url) { return saved }
                guard let fullSize = await detailImage(for: source) else { return nil }
                return await makeThumbnail(from: fullSize, url: url)
            case .map:
                let image = await snapshot(for: source, size: CGSize(width: 44, height: 44), thumbnail: true)
                return image.map { LinkArtworkImage(image: $0) }
            }
        }?.image
    }

    private static func makeThumbnail(from original: LinkArtworkImage, url: URL) async -> LinkArtworkImage? {
        guard let square = await squareThumbnail(original.image) else { return nil }
        let thumbnail = LinkArtworkImage(image: square, expiration: original.expiration)
        await thumbnailDisk.save(thumbnail, for: url)
        return thumbnail
    }

    @concurrent private static func squareThumbnail(_ image: CGImage) async -> CGImage? {
        let side = min(image.width, image.height)
        let rect = CGRect(x: (image.width - side) / 2, y: (image.height - side) / 2, width: side, height: side)
        guard let cropped = image.cropping(to: rect), let context = CGContext(
            data: nil, width: 132, height: 132, bitsPerComponent: 8, bytesPerRow: 0,
            space: CGColorSpaceCreateDeviceRGB(), bitmapInfo: CGImageAlphaInfo.premultipliedLast.rawValue
        ) else { return nil }
        context.interpolationQuality = .high
        context.draw(cropped, in: CGRect(x: 0, y: 0, width: 132, height: 132))
        return context.makeImage()
    }

    private static func snapshot(for source: Source, size: CGSize, thumbnail: Bool = false) async -> CGImage? {
        guard case .map(let url, let latitude, let longitude) = source,
              let map = MapLink(url: url), map.kind != .unspecified else { return nil }
        let coordinate = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        guard CLLocationCoordinate2DIsValid(coordinate) else { return nil }
        let options = MKMapSnapshotter.Options()
        options.preferredConfiguration = MKImageryMapConfiguration(elevationStyle: .flat)
        options.size = size
        #if os(iOS)
        if thumbnail { options.traitCollection = UITraitCollection(displayScale: 3) }
        #endif
        if map.kind == .region, let distance = map.distance {
            options.camera = MKMapCamera(lookingAtCenter: coordinate, fromDistance: distance, pitch: 0, heading: 0)
        } else if map.kind == .region, let span = map.span {
            options.region = MKCoordinateRegion(center: coordinate, span: span)
        } else {
            let height: CLLocationDistance = map.kind == .region ? 2400 : 600
            options.region = MKCoordinateRegion(center: coordinate, latitudinalMeters: height,
                                                longitudinalMeters: height * size.width / size.height)
        }
        let snapshotter = MKMapSnapshotter(options: options)
        guard let snapshot = try? await snapshotter.start() else { return nil }
        #if os(macOS)
        return snapshot.image.cgImage(forProposedRect: nil, context: nil, hints: nil)
        #else
        return snapshot.image.cgImage
        #endif
    }
}

private actor ArtworkDiskCache {
    private let directory: URL?
    private let maxFiles: Int
    private let maxBytes: Int

    init(directory: URL?, maxFiles: Int, maxBytes: Int) {
        self.directory = directory
        self.maxFiles = maxFiles
        self.maxBytes = maxBytes
    }

    func load(for url: URL) -> LinkArtworkImage? {
        guard let file = cacheFile(for: url),
              let expiry = try? file.resourceValues(forKeys: [.contentModificationDateKey]).contentModificationDate else { return nil }
        guard expiry > .now, let source = CGImageSourceCreateWithURL(file as CFURL, nil),
              let image = CGImageSourceCreateImageAtIndex(source, 0, nil) else {
            try? FileManager.default.removeItem(at: file)
            return nil
        }
        return LinkArtworkImage(image: image, expiration: expiry)
    }

    func save(_ artwork: LinkArtworkImage, for url: URL) {
        guard let expiry = artwork.expiration, expiry > .now,
              let directory, let file = cacheFile(for: url) else { return }
        let data = NSMutableData()
        guard let encoder = CGImageDestinationCreateWithData(data, UTType.png.identifier as CFString, 1, nil) else { return }
        CGImageDestinationAddImage(encoder, artwork.image, nil)
        guard CGImageDestinationFinalize(encoder), data.length <= maxBytes else { return }
        let files = FileManager.default
        do {
            try files.createDirectory(at: directory, withIntermediateDirectories: true)
            try (data as Data).write(to: file, options: .atomic)
            // The file's modification date records the server's freshness deadline.
            try files.setAttributes([.modificationDate: expiry], ofItemAtPath: file.path)
            prune(in: directory)
        } catch {
            // The downloaded artwork is still usable when the disk cache is unavailable.
        }
    }

    private func cacheFile(for url: URL) -> URL? {
        let digest = SHA256.hash(data: Data(url.absoluteString.utf8))
        let name = digest.map { String(format: "%02x", $0) }.joined()
        return directory?.appending(path: "\(name).png")
    }

    private func prune(in directory: URL) {
        let files = FileManager.default
        let keys: [URLResourceKey] = [.contentModificationDateKey, .fileSizeKey]
        guard let entries = try? files.contentsOfDirectory(at: directory, includingPropertiesForKeys: keys) else { return }
        let dated = entries.compactMap { file -> (file: URL, expiry: Date, size: Int)? in
            guard let values = try? file.resourceValues(forKeys: Set(keys)),
                  let expiry = values.contentModificationDate, let size = values.fileSize else { return nil }
            return (file, expiry, size)
        }.sorted { $0.expiry > $1.expiry }
        let now = Date.now
        var count = 0
        var bytes = 0
        for entry in dated {
            if entry.expiry <= now || count >= maxFiles || entry.size > maxBytes - bytes {
                try? files.removeItem(at: entry.file)
            } else {
                count += 1
                bytes += entry.size
            }
        }
    }
}

extension MemoryLinkPreview.Card.Artwork {
    var cacheKey: String {
        switch self {
        case .thumbnail(let url):
            return url.absoluteString
        case .map(let url, let latitude, let longitude):
            return "\(url.absoluteString)\n\(latitude),\(longitude)"
        }
    }

    var showsMapPin: Bool {
        guard case .map(let url, _, _) = self, let kind = MapLink(url: url)?.kind else { return false }
        return kind == .place || kind == .route
    }
}
