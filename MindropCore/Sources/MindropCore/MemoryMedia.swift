import Foundation

/// TMDB enrichment kept with the local record. An empty suggestion list records a completed search.
public enum MemoryMedia: Codable, Hashable, Sendable {
    case suggestions([Title])
    case matched(Title, details: Details?)

    public enum Kind: String, Codable, Hashable, Sendable {
        case movie
        case series
    }

    public struct Title: Codable, Hashable, Identifiable, Sendable {
        public struct ID: Codable, Hashable, Sendable {
            public let kind: Kind
            public let tmdbID: Int
        }

        public let id: ID
        public let name: String
        public let year: Int?
        public let posterURL: URL?
        public let backdropURL: URL?
        public let logoURL: URL?
        public let artworkLookupComplete: Bool?

        public init(kind: Kind, tmdbID: Int, name: String, year: Int?, posterURL: URL? = nil,
                    backdropURL: URL? = nil, logoURL: URL? = nil, artworkLookupComplete: Bool? = nil) {
            self.id = ID(kind: kind, tmdbID: tmdbID)
            self.name = name
            self.year = year
            self.posterURL = posterURL
            self.backdropURL = backdropURL
            self.logoURL = logoURL
            self.artworkLookupComplete = artworkLookupComplete
        }

        public var formattedName: String {
            year.map { "\(name) (\($0))" } ?? name
        }
    }

    /// A nil associated value means the provider has no value. A nil Details means it still needs a lookup.
    public enum Details: Codable, Hashable, Sendable {
        case movie(minutes: Int?)
        case series(episodes: Int?)
    }
}
