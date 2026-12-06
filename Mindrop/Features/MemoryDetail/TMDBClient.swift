import Foundation
import MindropCore
import MindropDomain

/// The TMDB adapter for `MediaCatalog`: through the Mindrop proxy in release builds, or
/// straight to TMDB with a developer token in Debug.
nonisolated struct TMDBClient: MediaCatalog {
    private let baseURL: URL
    private let token: String?
    private let language: String
    private let session: URLSession

    init(baseURL: URL, token: String? = nil, language: String, session: URLSession = Self.session) {
        self.baseURL = baseURL
        self.token = token
        self.language = language
        self.session = session
    }

    /// Film and TV lookup is on hold: the code stays for a later release, but nothing calls
    /// TMDB or the proxy while this is false, whatever token or proxy URL is configured, and
    /// memories matched earlier show no TMDB artwork that is not already in the disk cache.
    static let isEnabled = false

    private static let imageHost = "image.tmdb.org"

    /// Whether `url` is TMDB artwork, which is not downloaded while lookup is off.
    static func isArtwork(_ url: URL) -> Bool {
        url.host() == imageHost
    }

    static let configured: Self? = {
        guard isEnabled else { return nil }
        let language = Locale.preferredLanguages.first ?? "en-US"
        #if DEBUG
        if let token = ProcessInfo.processInfo.environment["MINDROP_TMDB_READ_TOKEN"]?.trimmingCharacters(in: .whitespacesAndNewlines),
           !token.isEmpty {
            return Self(baseURL: URL(string: "https://api.themoviedb.org/3")!, token: token, language: language)
        }
        #endif
        guard let proxy = Bundle.main.object(forInfoDictionaryKey: "MindropTMDBProxyURL") as? String,
              let url = URL(string: proxy), url.scheme == "https", url.host() != nil,
              url.user == nil, url.password == nil, url.query == nil, url.fragment == nil else { return nil }
        return Self(baseURL: url, language: language)
    }()

    private static let session: URLSession = {
        let configuration = URLSessionConfiguration.ephemeral
        configuration.httpShouldSetCookies = false
        configuration.httpCookieStorage = nil
        configuration.urlCredentialStorage = nil
        configuration.urlCache = nil
        configuration.timeoutIntervalForRequest = 6
        configuration.timeoutIntervalForResource = 10
        return URLSession(configuration: configuration)
    }()

    func matches(for input: MediaInput) async throws -> [MemoryMedia.Title] {
        let matches: [Candidate]
        switch input {
        case .imdb(let id):
            let response: FindResponse = try await get("find/\(id)", query: [URLQueryItem(name: "external_source", value: "imdb_id")])
            matches = response.movieResults.map { Candidate(kind: .movie, result: $0) }
                + response.tvResults.map { Candidate(kind: .series, result: $0) }
        case .title(let title, let year, let kind, _):
            let initial = try await search(title, query: title, year: year, kind: kind)
            let words = MediaInput.normalized(title).split(separator: " ")
            if initial.isEmpty, words.count >= 6 {
                try Task.checkCancellation()
                let prefix = words.dropLast(2).joined(separator: " ")
                matches = try await search(title, query: prefix, year: year, kind: kind)
            } else {
                matches = initial
            }
        }

        var seen: Set<MemoryMedia.Title.ID> = []
        return Array(matches.sorted { $0.result.popularity ?? 0 > $1.result.popularity ?? 0 }
            .compactMap(\.title)
            .filter { seen.insert($0.id).inserted }
            .prefix(3))
    }

    func details(for title: MemoryMedia.Title) async throws -> (title: MemoryMedia.Title, details: MemoryMedia.Details) {
        let preferred = Locale(identifier: language).language.languageCode?.identifier ?? "en"
        let logoLanguages = preferred == "en" ? ["en", "null"] : [preferred, "en", "null"]
        let details: TitleDetails = try await get("\(title.id.kind.path)/\(title.id.tmdbID)", query: [
            URLQueryItem(name: "append_to_response", value: title.id.kind == .movie ? "images,credits,videos" : "images,videos"),
            URLQueryItem(name: "include_image_language", value: logoLanguages.joined(separator: ","))
        ])
        let logos = details.images?.logos ?? []
        let logo = logoLanguages.lazy.compactMap { language in
            logos.filter { ($0.iso6391 ?? "null") == language }
                .sorted { ($0.voteAverage ?? 0) > ($1.voteAverage ?? 0) }
                .lazy.compactMap { logo -> URL? in
                    guard let path = logo.filePath, path.hasSuffix(".png") else { return nil }
                    return Self.imageURL(path: path, size: "w500")
                }
                .first
        }.first
        let videos = details.videos?.results ?? []
        let trailer = videos.first { $0.official == true && $0.trailerURL != nil }?.trailerURL
            ?? videos.lazy.compactMap(\.trailerURL).first
        let credits = title.id.kind == .movie
            ? details.credits?.crew.filter { $0.job == "Director" } ?? []
            : details.createdBy ?? []
        let updatedTitle = MemoryMedia.Title(
            kind: title.id.kind, tmdbID: title.id.tmdbID, name: title.name, year: title.year,
            posterURL: title.posterURL ?? Self.imageURL(path: details.posterPath, size: "w342"),
            backdropURL: Self.imageURL(path: details.backdropPath, size: "w1280") ?? title.backdropURL,
            logoURL: logo,
            artworkLookupComplete: true,
            presentation: .init(
                genres: (details.genres ?? []).compactMap { Self.nonempty($0.name) },
                credits: credits.compactMap { Self.nonempty($0.name) },
                overview: Self.nonempty(details.overview),
                trailerURL: trailer
            )
        )
        let metadata: MemoryMedia.Details = switch title.id.kind {
        case .movie: .movie(minutes: details.runtime.flatMap { $0 > 0 ? $0 : nil })
        case .series: .series(episodes: details.numberOfEpisodes.flatMap { $0 >= 0 ? $0 : nil })
        }
        return (updatedTitle, metadata)
    }

    static func pageURL(for title: MemoryMedia.Title) -> URL {
        URL(string: "https://www.themoviedb.org/\(title.id.kind.path)/\(title.id.tmdbID)")!
    }

    private static func nonempty(_ value: String?) -> String? {
        guard let text = value?.trimmingCharacters(in: .whitespacesAndNewlines), !text.isEmpty else { return nil }
        return text
    }

    private static func imageURL(path: String?, size: String) -> URL? {
        guard let path, path.wholeMatch(of: /\/[0-9A-Za-z_-]+\.(?:jpg|jpeg|png|webp)/) != nil else { return nil }
        return URL(string: "https://\(imageHost)/t/p/\(size)\(path)")
    }

    private func search(_ title: String, query: String, year: Int?, kind: MemoryMedia.Kind?) async throws -> [Candidate] {
        if let kind {
            return try await search(title, query: query, year: year, kind: kind)
        }
        async let movies = search(title, query: query, year: year, kind: .movie)
        async let series = search(title, query: query, year: year, kind: .series)
        return try await movies + series
    }

    private func search(_ title: String, query: String, year: Int?, kind: MemoryMedia.Kind) async throws -> [Candidate] {
        var parameters = [URLQueryItem(name: "query", value: query), URLQueryItem(name: "include_adult", value: "false")]
        if let year {
            parameters.append(URLQueryItem(name: kind == .movie ? "primary_release_year" : "first_air_date_year", value: String(year)))
        }
        let response: SearchResponse = try await get("search/\(kind.path)", query: parameters)
        return response.results.filter { result in
            (year == nil || result.year == year) &&
                [result.title, result.originalTitle, result.name, result.originalName]
                .compactMap { $0 }.contains { MediaInput.titleMatches($0, query: title) }
        }.map { Candidate(kind: kind, result: $0) }
    }

    private func get<T: Decodable>(_ path: String, query: [URLQueryItem] = []) async throws -> T {
        var components = URLComponents(url: baseURL.appending(path: path), resolvingAgainstBaseURL: false)
        components?.queryItems = query + [URLQueryItem(name: "language", value: language)]
        guard let url = components?.url else { throw URLError(.badURL) }
        var request = URLRequest(url: url)
        request.setValue("application/json", forHTTPHeaderField: "Accept")
        if let token { request.setValue("Bearer \(token)", forHTTPHeaderField: "Authorization") }
        #if DEBUG
        let log = await TMDBRequestLog.shared
        let entry = await log.begin(url, redacting: token)
        var received: (data: Data, response: URLResponse)?
        #endif
        do {
            let (data, response) = try await session.data(for: request)
            #if DEBUG
            received = (data, response)
            #endif
            guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode) else {
                throw URLError(.badServerResponse)
            }
            let decoder = JSONDecoder()
            decoder.keyDecodingStrategy = .convertFromSnakeCase
            let decoded = try decoder.decode(T.self, from: data)
            #if DEBUG
            await log.finish(entry, response: response, data: data, redacting: token)
            #endif
            return decoded
        } catch {
            #if DEBUG
            await log.finish(entry, response: received?.response, data: received?.data, error: error, redacting: token)
            #endif
            throw error
        }
    }

    private struct SearchResponse: Decodable { let results: [Result] }

    private struct FindResponse: Decodable {
        let movieResults: [Result]
        let tvResults: [Result]
    }

    private struct TitleDetails: Decodable {
        let runtime: Int?
        let numberOfEpisodes: Int?
        let posterPath: String?
        let backdropPath: String?
        let images: TitleImages?
        let overview: String?
        let genres: [NamedValue]?
        let createdBy: [NamedValue]?
        let credits: Credits?
        let videos: Videos?
    }

    private struct NamedValue: Decodable {
        let name: String?
        let job: String?
    }

    private struct Credits: Decodable {
        let crew: [NamedValue]
    }

    private struct Videos: Decodable {
        let results: [Video]
    }

    private struct Video: Decodable {
        let type: String?
        let site: String?
        let key: String?
        let official: Bool?

        var trailerURL: URL? {
            guard type == "Trailer", let key else { return nil }
            switch site {
            case "YouTube" where key.wholeMatch(of: /[A-Za-z0-9_-]{11}/) != nil:
                return URL(string: "https://www.youtube.com/watch?v=\(key)")
            case "Vimeo" where key.wholeMatch(of: /[0-9]{1,20}/) != nil:
                return URL(string: "https://vimeo.com/\(key)")
            default:
                return nil
            }
        }
    }

    private struct TitleImages: Decodable {
        let logos: [Logo]?
    }

    private struct Logo: Decodable {
        let filePath: String?
        let iso6391: String?
        let voteAverage: Double?
    }

    private struct Result: Decodable {
        let id: Int
        let title: String?
        let originalTitle: String?
        let name: String?
        let originalName: String?
        let releaseDate: String?
        let firstAirDate: String?
        let posterPath: String?
        let backdropPath: String?
        let popularity: Double?
        let adult: Bool?

        var year: Int? { (releaseDate ?? firstAirDate).flatMap { Int($0.prefix(4)) } }
    }

    private struct Candidate {
        let kind: MemoryMedia.Kind
        let result: Result

        var title: MemoryMedia.Title? {
            guard result.id > 0, result.adult != true,
                  let name = [result.title, result.name, result.originalTitle, result.originalName]
                    .compactMap({ $0?.trimmingCharacters(in: .whitespacesAndNewlines) }).first(where: { !$0.isEmpty }) else { return nil }
            return MemoryMedia.Title(
                kind: kind, tmdbID: result.id, name: name, year: result.year,
                posterURL: TMDBClient.imageURL(path: result.posterPath, size: "w342"),
                backdropURL: TMDBClient.imageURL(path: result.backdropPath, size: "w1280")
            )
        }
    }
}

private extension MemoryMedia.Kind {
    nonisolated var path: String { self == .movie ? "movie" : "tv" }
}
