import Foundation
import MindropCore

nonisolated struct TMDBClient: Sendable {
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

    static let configured: Self? = {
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
        case .title(let title, let year, let kind):
            if let kind {
                matches = try await search(title, year: year, kind: kind)
            } else {
                async let movies = search(title, year: year, kind: .movie)
                async let series = search(title, year: year, kind: .series)
                matches = try await movies + series
            }
        }

        var seen: Set<MemoryMedia.Title.ID> = []
        return Array(matches.sorted { $0.result.popularity ?? 0 > $1.result.popularity ?? 0 }
            .compactMap(\.title)
            .filter { seen.insert($0.id).inserted }
            .prefix(3))
    }

    func details(for title: MemoryMedia.Title) async throws -> MemoryMedia.Details {
        let details: TitleDetails = try await get("\(title.id.kind.path)/\(title.id.tmdbID)")
        switch title.id.kind {
        case .movie: return .movie(minutes: details.runtime.flatMap { $0 > 0 ? $0 : nil })
        case .series: return .series(episodes: details.numberOfEpisodes.flatMap { $0 >= 0 ? $0 : nil })
        }
    }

    private func search(_ title: String, year: Int?, kind: MemoryMedia.Kind) async throws -> [Candidate] {
        var query = [URLQueryItem(name: "query", value: title), URLQueryItem(name: "include_adult", value: "false")]
        if let year {
            query.append(URLQueryItem(name: kind == .movie ? "primary_release_year" : "first_air_date_year", value: String(year)))
        }
        let response: SearchResponse = try await get("search/\(kind.path)", query: query)
        let normalized = MediaInput.normalized(title)
        return response.results.filter { result in
            (year == nil || result.year == year) &&
                [result.title, result.originalTitle, result.name, result.originalName]
                .compactMap { $0 }.contains { MediaInput.normalized($0) == normalized }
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
            let poster = result.posterPath.flatMap { path -> URL? in
                guard path.wholeMatch(of: /\/[0-9A-Za-z_-]+\.(?:jpg|jpeg|png|webp)/) != nil else { return nil }
                return URL(string: "https://image.tmdb.org/t/p/w342\(path)")
            }
            return MemoryMedia.Title(kind: kind, tmdbID: result.id, name: name, year: result.year, posterURL: poster)
        }
    }
}

private extension MemoryMedia.Kind {
    nonisolated var path: String { self == .movie ? "movie" : "tv" }
}
