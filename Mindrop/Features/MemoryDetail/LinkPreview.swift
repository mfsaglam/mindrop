import MapKit
import MindropCore
import Observation
import SwiftUI

@MainActor
enum LinkPreview {
    typealias Card = MemoryLinkPreview.Card

    struct Request: Hashable {
        let id: UUID
        let value: String
        let url: URL

        init(memory: Memory, url: URL) {
            id = memory.id
            value = memory.value
            self.url = url
        }

        var cacheKey: String { "\(id)\n\(value)" }

        func matches(_ memory: Memory) -> Bool {
            value == memory.value && !memory.isSensitive && memory.deletedAt == nil
        }
    }

    struct OpenAction: Sendable {
        let url: URL
        let title: LocalizedStringResource
        let symbol: String

        init(originalURL: URL, kind: MemoryLink, directions: URL? = nil) {
            switch kind {
            case .web:
                (url, title, symbol) = (originalURL, "Open Page", "arrow.up.right.square")
            case .youtube(let video):
                url = video.playbackURL
                if let start = video.start {
                    title = "Watch from \(MemoryLink.clockTime(start))"
                } else {
                    title = "Watch on YouTube"
                }
                symbol = "play.fill"
            case .map(let map):
                if let directions = directions ?? map.directionsURL() {
                    (url, title, symbol) = (directions, "Get Directions", "location")
                } else {
                    (url, title, symbol) = (map.url, "Open in Maps", "map")
                }
            }
        }
    }

    private static let cache = LinkPreviewCache<MemoryLinkPreview?>(countLimit: 128, retention: {
        .seconds($0 == nil ? 60 : 0)
    })

    static func storedPreview(for memory: Memory, url: URL) -> MemoryLinkPreview? {
        guard let preview = memory.linkPreview else { return nil }
        if MapLink(url: url) != nil || MapLink(url: preview.destination) != nil {
            // Earlier versions saved other providers' map pages as generic web cards.
            guard preview.card?.layout == .map else { return nil }
            if case .map(let url, _, _) = preview.card?.artwork, MapLink(url: url)?.kind == .unspecified {
                return nil
            }
        }
        return preview
    }

    static func storedArtwork(for memory: Memory) -> MemoryLinkPreview.Card.Artwork? {
        guard !memory.isSensitive, memory.linkPreview?.card?.artwork != nil,
              let url = MemoryAction.webAddress(in: memory.value) else { return nil }
        return storedPreview(for: memory, url: url)?.card?.artwork
    }

    /// Runs independently of navigation. A foreground pass tries each unresolved value once.
    static func prepareMissing(in repository: MemoryRepository) async {
        var attempted: Set<Request> = []
        for await memories in Observations({ repository.memories }) {
            let now = Date.now
            let pending = memories.compactMap { memory -> Request? in
                guard !memory.isSensitive, !memory.isDeleted, (memory.expiresAt ?? .distantFuture) > now,
                      let url = MemoryAction.webAddress(in: memory.value),
                      storedPreview(for: memory, url: url) == nil else { return nil }
                return Request(memory: memory, url: url)
            }
            attempted.formIntersection(pending)
            for request in pending where attempted.insert(request).inserted {
                guard !Task.isCancelled else { return }
                await prepare(request, in: repository)
            }
        }
    }

    private static func prepare(_ request: Request, in repository: MemoryRepository) async {
        guard let memory = repository.memory(id: request.id), request.matches(memory),
              (memory.expiresAt ?? .distantFuture) > .now,
              let preview = await load(request, in: repository),
              let artwork = preview.card?.artwork,
              let current = repository.memory(id: request.id), request.matches(current),
              (current.expiresAt ?? .distantFuture) > .now,
              storedPreview(for: current, url: request.url)?.card?.artwork == artwork else { return }

        async let detail = LinkPreviewArtwork.detail(for: artwork)
        async let thumbnail = LinkPreviewArtwork.thumbnail(for: artwork)
        _ = await (detail, thumbnail)
    }

    static func load(_ request: Request, in repository: MemoryRepository) async -> MemoryLinkPreview? {
        await cache.load(for: request.cacheKey) {
            guard let original = repository.memory(id: request.id), request.matches(original) else { return nil }
            if let preview = storedPreview(for: original, url: request.url) { return preview }
            guard let preview = await fetch(for: request.url),
                  let current = repository.memory(id: request.id), request.matches(current) else { return nil }
            try? repository.saveLinkPreview(preview, for: original)
            return preview
        }
    }

    private static func fetch(for originalURL: URL) async -> MemoryLinkPreview? {
        var destination = originalURL
        var kind = MemoryLink(url: originalURL)
        var webMetadata: LinkPreviewMetadata?
        if kind.needsDestinationLookup {
            guard let (target, metadata) = await LinkPreviewHTTP.document(at: originalURL) else { return nil }
            let resolved = MemoryLink(url: target)
            if case .map = kind {
                guard case .map(let map) = resolved, !map.needsExpansion else { return nil }
            }
            (destination, webMetadata) = (target, metadata)
            kind = resolved
        }
        switch kind {
        case .web:
            var card: Card?
            if let metadata = webMetadata, let domain = destination.host(),
               metadata.title != nil || metadata.description != nil || metadata.image != nil {
                card = Card(layout: .web, domain: domain, title: metadata.title, subtitle: metadata.description,
                            artwork: metadata.image.map(Card.Artwork.thumbnail))
            }
            return MemoryLinkPreview(destination: destination, card: card)
        case .youtube(let video):
            guard let card = await youtubeCard(for: video) else { return nil }
            return MemoryLinkPreview(destination: destination, card: card)
        case .map(let map):
            return await mapPreview(for: map)
        }
    }

    private static func youtubeCard(for video: MemoryLink.YouTube) async -> Card? {
        guard !Task.isCancelled else { return nil }
        async let pageResult = LinkPreviewHTTP.document(at: video.videoURL, youtubeVideoID: video.id)
        async let detailsResult = LinkPreviewHTTP.youtubeDetails(at: video.videoURL)
        let (page, details) = await (pageResult, detailsResult)
        let metadata = page.flatMap { url, metadata in
            MemoryLink.YouTube(url: url)?.id == video.id ? metadata : nil
        }
        let title = details?.title ?? metadata?.title
        let subtitle = details?.authorName ?? metadata?.author
        let image = metadata?.image ?? details?.thumbnailURL
        guard title != nil || subtitle != nil || image != nil else { return nil }
        return Card(layout: .video, domain: "youtube.com", title: title, subtitle: subtitle,
                    artwork: image.map(Card.Artwork.thumbnail), duration: metadata?.duration)
    }

    private static func mapPreview(for map: MapLink) async -> MemoryLinkPreview? {
        var map = map
        let item = await mapItem(for: map)
        map.coordinate = map.coordinate ?? item?.location.coordinate
        guard map.kind == .unspecified || map.coordinate != nil else { return nil }
        let title = map.name ?? item?.name ?? map.address
        let subtitle = item?.address?.shortAddress ?? map.address ?? item?.addressRepresentations?.cityWithContext
        let card = Card(layout: .map, domain: map.url.host() ?? "", title: title,
                        subtitle: subtitle == title ? nil : subtitle,
                        artwork: map.coordinate.map { .map(url: map.url, latitude: $0.latitude, longitude: $0.longitude) })
        return MemoryLinkPreview(destination: map.url, directions: map.directionsURL(), card: card)
    }

    private static func mapItem(for map: MapLink) async -> MKMapItem? {
        guard !Task.isCancelled, map.kind != .unspecified else { return nil }
        if map.provider == .apple, let placeID = map.placeID, let identifier = MKMapItem.Identifier(rawValue: placeID),
           let item = try? await MKMapItemRequest(mapItemIdentifier: identifier).mapItem {
            return item
        }
        guard !Task.isCancelled else { return nil }
        if map.coordinate == nil {
            if let address = map.address, let request = MKGeocodingRequest(addressString: address),
               let items = try? await request.mapItems, items.count == 1 {
                return items.first
            }
            if let name = map.name ?? map.address, !Task.isCancelled {
                return await namedMapItem(name)
            }
        }
        if map.kind == .place, (map.provider == .apple || map.name == nil),
           let coordinate = map.coordinate, let request = MKReverseGeocodingRequest(
            location: CLLocation(latitude: coordinate.latitude, longitude: coordinate.longitude)
        ) {
            return try? await request.mapItems.first
        }
        return nil
    }

    private static func namedMapItem(_ name: String) async -> MKMapItem? {
        let request = MKLocalSearch.Request()
        request.naturalLanguageQuery = name
        request.region = MKCoordinateRegion(MKMapRect.world)
        guard let results = try? await MKLocalSearch(request: request).start().mapItems else { return nil }
        let matches = results.filter {
            $0.name?.compare(name, options: [.caseInsensitive, .diacriticInsensitive]) == .orderedSame
        }
        return matches.count == 1 ? matches.first : nil
    }
}
