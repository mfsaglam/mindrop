import CoreFoundation
import Foundation
import ImageIO

/// Reads only the page metadata used by the detail card. It never runs page content.
nonisolated struct LinkPreviewMetadata {
    let title: String?
    let description: String?
    let image: URL?
    let author: String?
    let duration: Int?

    init(html: String, url: URL, youtubeVideoID: String? = nil) {
        let cleaned = html.replacing(/(?is)<!--.*?(?:-->|$)|<(script|style|template)\b[^>]*>.*?(?:<\/\1\s*>|$)/, with: "")
        let headEnd = cleaned.firstMatch(of: /(?i)<(?:\/head|body)\b/)?.range.lowerBound ?? cleaned.endIndex
        // YouTube's mobile page puts the watch video's metadata in the body.
        let markup = cleaned[..<(youtubeVideoID == nil ? headEnd : cleaned.endIndex)]
        var fields: [String: String] = [:]
        for tag in markup.matches(of: /(?is)<(?:meta|link)\b((?:[^"'<>]|"[^"]*"|'[^']*')*)>/) {
            var attributes: [String: String] = [:]
            for attribute in tag.1.matches(of: /([^\s=\/]+)\s*=\s*(?:"([^"]*)"|'([^']*)'|([^\s"'=<>]+))/) {
                attributes[String(attribute.1).lowercased()] = String(attribute.2 ?? attribute.3 ?? attribute.4 ?? "")
            }
            guard let key = attributes["property"] ?? attributes["name"] ?? attributes["itemprop"],
                  let value = attributes["content"].flatMap(Self.clean) else { continue }
            let field = key.lowercased()
            if fields[field] == nil { fields[field] = value }
        }

        if let youtubeVideoID, fields["identifier"] != youtubeVideoID {
            let canonicalVideo = fields["og:url"].flatMap { URL(string: $0) }.flatMap(MemoryLink.YouTube.init(url:))
            if canonicalVideo?.id != youtubeVideoID { fields = [:] }
        }
        title = fields["og:title"] ?? fields["twitter:title"]
            ?? (youtubeVideoID == nil
                ? markup.firstMatch(of: /(?is)<title\b[^>]*>([^<]*)<\/title\s*>/).flatMap { Self.clean(String($0.1)) }
                : fields["name"])
        description = fields["og:description"] ?? fields["twitter:description"] ?? fields["description"]
        image = [fields["og:image:secure_url"], fields["og:image"], fields["og:image:url"], fields["twitter:image"], fields["twitter:image:src"]]
            .compactMap { value in
                guard let value, let image = URL(string: value, relativeTo: url)?.absoluteURL else { return nil as URL? }
                return LinkPreviewHTTP.requestURL(for: image)
            }.first
        author = fields["author"]
        duration = [fields["video:duration"], fields["duration"]].compactMap { $0.flatMap(Self.videoDuration) }.first
    }

    private static func videoDuration(_ value: String) -> Int? {
        if let seconds = Int(value), (1...Int(Int32.max)).contains(seconds) { return seconds }
        guard let match = value.wholeMatch(of: /P(?:(\d{1,4})D)?T(?:(\d{1,5})H)?(?:(\d{1,5})M)?(?:(\d{1,5})S)?/) else { return nil }
        let days = match.1.flatMap { Int($0) } ?? 0
        let hours = match.2.flatMap { Int($0) } ?? 0
        let minutes = match.3.flatMap { Int($0) } ?? 0
        let seconds = match.4.flatMap { Int($0) } ?? 0
        let total = days * 86_400 + hours * 3600 + minutes * 60 + seconds
        return total > 0 ? total : nil
    }

    private static func clean(_ value: String) -> String? {
        let entities = [
            "amp": "&", "apos": "'", "quot": "\"", "lt": "<", "gt": ">", "nbsp": " ",
            "ndash": "–", "mdash": "—", "hellip": "…", "lsquo": "‘", "rsquo": "’", "ldquo": "“", "rdquo": "”",
            "laquo": "«", "raquo": "»", "copy": "©", "reg": "®", "trade": "™", "bull": "•", "middot": "·",
        ]
        let decoded = value.replacing(/&(#(?:[xX][0-9A-Fa-f]+|[0-9]+)|[A-Za-z]+);/) { match in
            let entity = match.1
            if entity.hasPrefix("#") {
                let number = entity.dropFirst()
                let isHex = number.first == "x" || number.first == "X"
                if let code = UInt32(isHex ? number.dropFirst() : number, radix: isHex ? 16 : 10),
                   let scalar = UnicodeScalar(code) { return String(scalar) }
            }
            return entities[String(entity)] ?? String(match.0)
        }
        let cleaned = decoded.split(whereSeparator: \.isWhitespace).joined(separator: " ")
        return cleaned.isEmpty ? nil : String(cleaned.prefix(600))
    }
}

/// Metadata and thumbnails are read directly over HTTPS, with an ephemeral session and
/// bounded response sizes. A document lookup stops once a redirect identifies a known card.
nonisolated enum LinkPreviewHTTP {
    private static let endOfHead = Data("</head>".utf8)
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

    private final class Redirects: NSObject, URLSessionTaskDelegate {
        let stopsAtSpecializedLink: Bool

        init(stopsAtSpecializedLink: Bool) {
            self.stopsAtSpecializedLink = stopsAtSpecializedLink
        }

        func urlSession(
            _ session: URLSession, task: URLSessionTask, willPerformHTTPRedirection response: HTTPURLResponse,
            newRequest request: URLRequest, completionHandler: @escaping @Sendable (URLRequest?) -> Void
        ) {
            guard let url = request.url, url.scheme == "https", LinkPreviewHTTP.requestURL(for: url) != nil,
                  !stopsAtSpecializedLink || MemoryLink(url: url).needsDestinationLookup else {
                completionHandler(nil)
                return
            }
            completionHandler(request)
        }
    }

    static func requestURL(for url: URL) -> URL? {
        guard var components = URLComponents(url: url, resolvingAgainstBaseURL: true),
              let scheme = components.scheme?.lowercased(), ["https", "http"].contains(scheme),
              let host = components.host, !host.isEmpty, components.user == nil, components.password == nil else { return nil }
        components.scheme = "https"
        components.fragment = nil
        return components.url
    }

    @concurrent static func document(at url: URL, youtubeVideoID: String? = nil) async -> (URL, LinkPreviewMetadata?)? {
        let stopsAtSpecializedLink = youtubeVideoID == nil
        guard let requestURL = requestURL(for: url),
              let (bytes, response) = try? await session.bytes(from: requestURL, delegate: Redirects(stopsAtSpecializedLink: stopsAtSpecializedLink)),
              let response = response as? HTTPURLResponse, let finalURL = response.url else { return nil }
        defer { bytes.task.cancel() }

        if stopsAtSpecializedLink {
            if (300..<400).contains(response.statusCode),
               let location = response.value(forHTTPHeaderField: "Location"),
               let target = URL(string: location, relativeTo: finalURL)?.absoluteURL,
               target.scheme == "https", Self.requestURL(for: target) != nil,
               !MemoryLink(url: target).needsDestinationLookup { return (target, nil) }
            if !MemoryLink(url: finalURL).needsDestinationLookup { return (finalURL, nil) }
        }
        guard (200..<300).contains(response.statusCode) else { return nil }
        if let mimeType = response.mimeType, !["text/html", "application/xhtml+xml"].contains(mimeType) {
            return (finalURL, nil)
        }
        let limit = youtubeVideoID == nil ? 256 * 1024 : 2 * 1024 * 1024
        let endMarker = youtubeVideoID == nil ? endOfHead : nil
        guard let data = try? await read(bytes, limit: limit, endMarker: endMarker) else { return nil }
        let encoding = response.textEncodingName.flatMap { name -> String.Encoding? in
            let cfEncoding = CFStringConvertIANACharSetNameToEncoding(name as CFString)
            guard cfEncoding != kCFStringEncodingInvalidId else { return nil }
            return String.Encoding(rawValue: CFStringConvertEncodingToNSStringEncoding(cfEncoding))
        } ?? .utf8
        let html = String(data: data, encoding: encoding) ?? String(decoding: data, as: UTF8.self)
        return (finalURL, LinkPreviewMetadata(html: html, url: finalURL, youtubeVideoID: youtubeVideoID))
    }

    @concurrent static func youtubeDetails(at videoURL: URL) async -> YouTubeDetails? {
        var endpoint = URLComponents()
        endpoint.scheme = "https"
        endpoint.host = "www.youtube.com"
        endpoint.path = "/oembed"
        endpoint.queryItems = [.init(name: "url", value: videoURL.absoluteString), .init(name: "format", value: "json")]
        guard let url = endpoint.url, let (data, _) = await data(at: url, limit: 32 * 1024) else { return nil }
        return try? JSONDecoder().decode(YouTubeDetails.self, from: data)
    }

    struct YouTubeDetails: Decodable {
        let title: String?
        let authorName: String?
        let thumbnailURL: URL?

        enum CodingKeys: String, CodingKey {
            case title
            case authorName = "author_name"
            case thumbnailURL = "thumbnail_url"
        }
    }

    @concurrent static func image(at url: URL) async -> LinkArtworkImage? {
        guard let (data, response) = await data(at: url, limit: 5 * 1024 * 1024),
              let source = CGImageSourceCreateWithData(data as CFData, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 1400,
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else { return nil }
        let directives = response.value(forHTTPHeaderField: "Cache-Control")?.lowercased()
            .split(separator: ",").map { $0.trimmingCharacters(in: .whitespaces) } ?? []
        let now = Date.now
        if directives.contains("no-store") || directives.contains(where: { $0 == "no-cache" || $0.hasPrefix("no-cache=") })
            || response.value(forHTTPHeaderField: "Vary")?.trimmingCharacters(in: .whitespaces) == "*" {
            return LinkArtworkImage(image: image, expiration: now)
        }
        let maxAge = directives.first { $0.hasPrefix("max-age=") }
            .flatMap { TimeInterval($0.dropFirst("max-age=".count).trimmingCharacters(in: CharacterSet(charactersIn: "\" "))) }
        let latest = now.addingTimeInterval(7 * 24 * 3600)
        let defaultExpiration = now.addingTimeInterval(24 * 3600)
        let expiration: Date
        if let maxAge, maxAge.isFinite {
            let age = response.value(forHTTPHeaderField: "Age").flatMap(Int.init) ?? 0
            expiration = min(latest, now.addingTimeInterval(max(0, maxAge - Double(max(0, age)))))
        } else if let expires = response.value(forHTTPHeaderField: "Expires") {
            let formatter = DateFormatter()
            formatter.locale = Locale(identifier: "en_US_POSIX")
            formatter.timeZone = TimeZone(secondsFromGMT: 0)
            formatter.dateFormat = "EEE, dd MMM yyyy HH:mm:ss zzz"
            expiration = formatter.date(from: expires).map { min(latest, $0) } ?? defaultExpiration
        } else {
            expiration = defaultExpiration
        }
        return LinkArtworkImage(image: image, expiration: expiration)
    }

    private static func data(at url: URL, limit: Int) async -> (Data, HTTPURLResponse)? {
        guard let requestURL = requestURL(for: url),
              let (bytes, response) = try? await session.bytes(from: requestURL, delegate: Redirects(stopsAtSpecializedLink: false))
        else { return nil }
        defer { bytes.task.cancel() }
        guard let response = response as? HTTPURLResponse, (200..<300).contains(response.statusCode),
              response.expectedContentLength <= Int64(limit),
              let data = try? await read(bytes, limit: limit + 1), data.count <= limit else { return nil }
        return (data, response)
    }

    private static func read(_ bytes: URLSession.AsyncBytes, limit: Int, endMarker: Data? = nil) async throws -> Data {
        let chunkSize = 8192
        var data = Data()
        for try await byte in bytes {
            data.append(byte)
            if data.count == limit { break }
            if data.count.isMultiple(of: chunkSize) {
                try Task.checkCancellation()
                if let endMarker {
                    let start = max(0, data.count - chunkSize - endMarker.count)
                    if data.range(of: endMarker, in: start..<data.count) != nil { break }
                }
            }
        }
        return data
    }
}
