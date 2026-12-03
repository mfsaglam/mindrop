import Foundation

/// Device-local details derived from a memory's saved URL. Artwork stores only what
/// the detail screen needs to fetch or render it.
public struct MemoryLinkPreview: Codable, Hashable, Sendable {
    public struct Card: Codable, Hashable, Sendable {
        public enum Layout: String, Codable, Sendable {
            case web, video, map
        }

        public enum Artwork: Codable, Hashable, Sendable {
            case thumbnail(URL)
            case map(url: URL, latitude: Double, longitude: Double)
        }

        public let layout: Layout
        public let domain: String
        public let title: String?
        public let subtitle: String?
        public let artwork: Artwork?
        public let duration: Int?

        public init(
            layout: Layout, domain: String, title: String? = nil, subtitle: String? = nil,
            artwork: Artwork? = nil, duration: Int? = nil
        ) {
            self.layout = layout
            self.domain = domain
            self.title = title
            self.subtitle = subtitle
            self.artwork = artwork
            self.duration = duration
        }
    }

    public let destination: URL
    public let directions: URL?
    public let card: Card?

    public init(destination: URL, directions: URL? = nil, card: Card?) {
        self.destination = destination
        self.directions = directions
        self.card = card
    }
}
