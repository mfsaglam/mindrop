import Foundation

/// How a card names a web address before or without a page title: the site, without
/// `www.`, and the last part of the path in words, so a card shows
/// `example.com` · `summer road trip` instead of a cut-off `https://www.example.com/…`.
public struct LinkLabel: Equatable, Sendable {
    public let site: String
    /// Nil for a site's front page.
    public let page: String?

    public init?(url: URL) {
        guard var host = url.host()?.lowercased(), !host.isEmpty else { return nil }
        if host.hasPrefix("www.") { host.removeFirst(4) }
        site = host
        page = url.pathComponents.last(where: { $0 != "/" }).flatMap(Self.words)
    }

    /// `summer-road-trip.html` → `summer road trip`.
    private static func words(_ component: String) -> String? {
        var name = component.removingPercentEncoding ?? component
        if let dot = name.lastIndex(of: "."), dot != name.startIndex, name.distance(from: dot, to: name.endIndex) <= 5 {
            name = String(name[..<dot])
        }
        let words = name
            .split(whereSeparator: { $0 == "-" || $0 == "_" || $0 == "+" })
            .joined(separator: " ")
            .trimmingCharacters(in: .whitespaces)
        return words.isEmpty ? nil : words
    }
}
