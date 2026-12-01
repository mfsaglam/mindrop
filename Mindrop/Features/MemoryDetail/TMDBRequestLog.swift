#if DEBUG
import Foundation
import Observation

@MainActor
@Observable
final class TMDBRequestLog {
    static let shared = TMDBRequestLog()

    struct Entry: Identifiable {
        let id = UUID()
        let date = Date.now
        let startedAt = ContinuousClock.now
        let path: String
        let request: String
        var response: Response?
    }

    struct Response {
        let statusCode: Int?
        let duration: Duration
        let body: String?
        let error: String?
    }

    private(set) var entries: [Entry] = []
    private let limit = 50
    private let bodyLimit = 32 * 1024

    func begin(_ url: URL, redacting token: String?) -> UUID {
        let entry = Entry(path: redact(url.path, token: token), request: redact("GET \(url.absoluteString)", token: token))
        entries.insert(entry, at: 0)
        if entries.count > limit { entries.removeLast(entries.count - limit) }
        return entry.id
    }

    func finish(_ id: UUID, response: URLResponse?, data: Data?, error: (any Error)? = nil, redacting token: String?) {
        guard let index = entries.firstIndex(where: { $0.id == id }) else { return }
        let message = error.map { error in
            redact(error is DecodingError ? String(describing: error) : error.localizedDescription, token: token)
        }
        entries[index].response = Response(
            statusCode: (response as? HTTPURLResponse)?.statusCode,
            duration: entries[index].startedAt.duration(to: .now),
            body: data.map { bodyPreview($0, redacting: token) },
            error: message
        )
    }

    func clear() {
        entries.removeAll()
    }

    private func bodyPreview(_ data: Data, redacting token: String?) -> String {
        let sample = data.prefix(bodyLimit + (token?.utf8.count ?? 0))
        let displayData: Data
        if data.count <= bodyLimit,
           let json = try? JSONSerialization.jsonObject(with: data),
           let formatted = try? JSONSerialization.data(withJSONObject: json, options: [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]) {
            displayData = formatted
        } else {
            displayData = Data(sample)
        }
        let visible = redact(String(decoding: displayData, as: UTF8.self), token: token)
        let excerpt = visible.utf8.prefix(bodyLimit)
        let suffix = data.count > bodyLimit || visible.utf8.count > bodyLimit ? "\n…" : ""
        return String(decoding: excerpt, as: UTF8.self) + suffix
    }

    private func redact(_ text: String, token: String?) -> String {
        guard let token, !token.isEmpty else { return text }
        return text.replacingOccurrences(of: token, with: "[redacted]")
    }
}
#endif
