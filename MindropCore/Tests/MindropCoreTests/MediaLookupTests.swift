import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Reading a memory as a film or TV title")
struct MediaInputTests {
    @Test("A year in brackets is read as the release year, a film keyword as the kind")
    func titleWithYear() {
        let input = MediaInput.fromTitle("Inception (2010)", keyword: "film önerisi", category: nil)
        #expect(input == .title("Inception", year: 2010, kind: .movie, hasContext: true))
    }

    @Test("Turkish and English keywords both tell a series from a film")
    func seriesKeyword() {
        let input = MediaInput.fromTitle("Kurtlar Vadisi", keyword: "izlenecek dizi", category: nil)
        #expect(input == .title("Kurtlar Vadisi", year: nil, kind: .series, hasContext: true))
    }

    @Test("A short value with no film or TV hint is not looked up")
    func shortValueWithoutHint() {
        #expect(MediaInput.fromTitle("Dune", keyword: "wifi", category: nil) == nil)
        #expect(MediaInput.fromTitle("SuperFast 2026", keyword: "wifi", category: .network) == nil)
    }

    @Test("An IMDb title link is read by its ID; other links are not")
    func imdbLinks() throws {
        let imdb = try #require(URL(string: "https://www.imdb.com/title/tt1375666/"))
        let other = try #require(URL(string: "https://example.com/title/tt1375666/"))
        #expect(MediaInput.fromIMDb(imdb) == .imdb("tt1375666"))
        #expect(MediaInput.fromIMDb(other) == nil)
    }

    @Test("Titles match ignoring case, accents and a leading article")
    func titleMatching() {
        #expect(MediaInput.titleMatches("AMÉLIE", query: "amelie"))
        #expect(MediaInput.titleMatches("The Lord of the Rings Fellowship", query: "Lord of the Rings Fellowship"))
        #expect(!MediaInput.titleMatches("The Matrix Reloaded", query: "Matrix"))
    }

    @Test("Only a title with the same name and year is an exact match")
    func exactMatch() {
        let input = MediaInput.title("Inception", year: 2010, kind: .movie, hasContext: true)
        #expect(input.isExactMatch(for: .init(kind: .movie, tmdbID: 1, name: "Inception", year: 2010)))
        #expect(!input.isExactMatch(for: .init(kind: .movie, tmdbID: 1, name: "Inception", year: 2011)))
        #expect(!MediaInput.title("Inception", year: nil, kind: nil, hasContext: false)
            .isExactMatch(for: .init(kind: .movie, tmdbID: 1, name: "Inception", year: 2010)))
    }

    @Test("A correction is used only when it keeps most of the original's words")
    func refinement() {
        let input = MediaInput.title("Lord of Rngs Fellowship", year: nil, kind: .movie, hasContext: true)
        #expect(input.refined(with: " The Lord of the Rings: The Fellowship of the Ring\n")
            == .title("The Lord of the Rings: The Fellowship of the Ring", year: nil, kind: .movie, hasContext: true))
        #expect(input.refined(with: "UNKNOWN") == nil)
        #expect(input.refined(with: "Lord of Rngs Fellowship") == nil)
        #expect(MediaInput.imdb("tt1375666").refined(with: "Inception") == nil)
    }
}

/// Answers searches from a table, and records what it was asked.
private final class CatalogFake: MediaCatalog, @unchecked Sendable {
    private let lock = NSLock()
    private let answers: [String: [MemoryMedia.Title]]
    private let enriched: MemoryMedia.Title?
    private var _searches: [String] = []

    init(_ answers: [String: [MemoryMedia.Title]] = [:], enriched: MemoryMedia.Title? = nil) {
        self.answers = answers
        self.enriched = enriched
    }

    var searches: [String] { lock.withLock { _searches } }

    func matches(for input: MediaInput) async throws -> [MemoryMedia.Title] {
        let key = switch input {
        case .imdb(let id): id
        case .title(let title, _, _, _): title
        }
        return lock.withLock {
            _searches.append(key)
            return answers[key] ?? []
        }
    }

    func details(for title: MemoryMedia.Title) async throws -> (title: MemoryMedia.Title, details: MemoryMedia.Details) {
        (enriched ?? title, .movie(minutes: 148))
    }
}

private struct RefinerFake: MediaTitleRefining {
    let correction: String?
    func correctedTitle(for title: String) async -> String? { correction }
}

@Suite("Looking up film and TV titles")
@MainActor
struct MediaLookupTests {
    private let inception = MemoryMedia.Title(kind: .movie, tmdbID: 27205, name: "Inception", year: 2010)

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A single exact match is stored as the memory's title")
    func exactMatchIsStored() async throws {
        let (repository, _, _) = try makeRepository()
        let memory = try repository.create(keyword: "film", value: "Inception (2010)")
        let lookup = MediaLookup(repository: repository, catalog: CatalogFake(["Inception": [inception]]))

        #expect(await lookup.lookUpPending())

        #expect(repository.memory(id: memory.id)?.media == .matched(inception, details: nil))
        #expect(repository.memory(id: memory.id)?.category?.category == .media)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("When nothing matches, a corrected title is searched and its results suggested")
    func correctionIsSearched() async throws {
        let (repository, _, _) = try makeRepository()
        let memory = try repository.create(keyword: "film", value: "Lord of Rngs Fellowship")
        let corrected = "The Lord of the Rings: The Fellowship of the Ring"
        let titles = [
            MemoryMedia.Title(kind: .movie, tmdbID: 120, name: corrected, year: 2001),
            MemoryMedia.Title(kind: .movie, tmdbID: 121, name: "The Lord of the Rings", year: 1978),
        ]
        let catalog = CatalogFake([corrected: titles])
        let lookup = MediaLookup(repository: repository, catalog: catalog, refiner: RefinerFake(correction: corrected))

        await lookup.lookUpPending()

        #expect(catalog.searches == ["Lord of Rngs Fellowship", corrected])
        #expect(repository.memory(id: memory.id)?.media == .suggestions(titles))
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Sensitive memories are never sent to the catalog")
    func sensitiveIsSkipped() async throws {
        let (repository, _, _) = try makeRepository()
        try repository.create(keyword: "film", value: "Inception (2010)", isSensitive: true)
        let catalog = CatalogFake(["Inception": [inception]])

        await MediaLookup(repository: repository, catalog: catalog).lookUpPending()

        #expect(catalog.searches.isEmpty)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A matched title gets its details, and its artwork is fetched ahead")
    func detailsAndArtwork() async throws {
        let (repository, _, _) = try makeRepository()
        let created = try repository.create(keyword: "film", value: "Inception (2010)")
        let matched = try #require(try repository.saveMedia(.matched(inception, details: nil), for: created))
        let backdrop = try #require(URL(string: "https://image.tmdb.org/t/p/w1280/backdrop.jpg"))
        let enriched = MemoryMedia.Title(
            kind: .movie, tmdbID: inception.id.tmdbID, name: inception.name, year: inception.year,
            backdropURL: backdrop, artworkLookupComplete: true,
            presentation: .init(genres: ["Science Fiction"], credits: ["Christopher Nolan"], overview: nil, trailerURL: nil)
        )
        var prefetched: [URL] = []
        let lookup = MediaLookup(
            repository: repository, catalog: CatalogFake(enriched: enriched),
            prefetchArtwork: { prefetched.append($0) }
        )

        await lookup.lookUpPending()

        #expect(repository.memory(id: matched.id)?.media == .matched(enriched, details: .movie(minutes: 148)))
        #expect(prefetched == [backdrop])
    }
}
