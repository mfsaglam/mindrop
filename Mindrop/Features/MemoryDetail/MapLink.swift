import Foundation
import MapKit

/// A place, route destination, or viewport explicitly represented by a map share URL.
nonisolated struct MapLink {
    enum Provider { case apple, google, waze, yandex, here, osmAnd, openStreetMap }
    enum Kind { case place, region, route, unspecified }

    let provider: Provider
    let url: URL
    var kind: Kind = .unspecified
    var needsExpansion = false
    var coordinate: CLLocationCoordinate2D?
    var span: MKCoordinateSpan?
    var distance: Double?
    var name: String?
    var address: String?
    var placeID: String?

    private init(provider: Provider, url: URL) {
        self.provider = provider
        self.url = url
    }

    init?(url: URL) {
        guard let link = ShareURL(url) else { return nil }
        let path = link.path.first
        switch link.host {
        case "maps.apple.com":
            self.init(provider: .apple, url: url)
            parseApple(link)
        case "maps.apple":
            self.init(provider: .apple, url: url)
            needsExpansion = true
        case "maps.app.goo.gl", "goo.gl":
            guard link.host == "maps.app.goo.gl" || path == "maps" else { return nil }
            self.init(provider: .google, url: url)
            needsExpansion = true
        case let host where host.wholeMatch(of: /(?:www\.|maps\.)?google\.(?:com|(?:com\.|co\.)?[a-z]{2})/) != nil
            && (path == "maps" || (host.hasPrefix("maps.") && path == nil)):
            self.init(provider: .google, url: url)
            parseGoogle(link)
        case "waze.com", "www.waze.com":
            guard ["ul", "live-map", "livemap"].contains(path) else { return nil }
            self.init(provider: .waze, url: url)
            parseWaze(link)
        case "waze.to":
            self.init(provider: .waze, url: url)
            needsExpansion = true
        case let host where host.wholeMatch(of: /(?:www\.)?yandex\.(?:com(?:\.tr)?|ru|by|kz|uz)/) != nil
            && ["maps", "harita", "navi"].contains(path):
            self.init(provider: .yandex, url: url)
            parseYandex(link)
        case "share.here.com", "wego.here.com", "maps.here.com":
            self.init(provider: .here, url: url)
            parseHERE(link)
        case "osmand.net", "www.osmand.net":
            guard path == "map" else { return nil }
            self.init(provider: .osmAnd, url: url)
            parseOsmAnd(link)
        case "openstreetmap.org", "www.openstreetmap.org", "osm.org":
            guard path == nil || path == "go" || path == "directions" else { return nil }
            self.init(provider: .openStreetMap, url: url)
            parseOpenStreetMap(link)
        default:
            return nil
        }
    }

    func directionsURL() -> URL? {
        if kind == .route { return url }
        guard kind == .place else { return nil }
        let point = coordinate.map { "\($0.latitude),\($0.longitude)" }
        let destination = point ?? address ?? (placeID == nil ? nil : name)
        guard let destination else { return nil }
        var components = URLComponents()
        components.scheme = "https"
        switch provider {
        case .apple:
            components.host = "maps.apple.com"
            components.path = "/directions"
            components.queryItems = [.init(name: "destination", value: destination)]
            if let placeID { components.queryItems?.append(.init(name: "destination-place-id", value: placeID)) }
        case .google:
            components.host = "www.google.com"
            components.path = "/maps/dir/"
            components.queryItems = [.init(name: "api", value: "1"), .init(name: "destination", value: destination)]
            if let placeID { components.queryItems?.append(.init(name: "destination_place_id", value: placeID)) }
        case .waze:
            guard let point else { return nil }
            components.host = "waze.com"
            components.path = "/ul"
            components.queryItems = [.init(name: "ll", value: point), .init(name: "navigate", value: "yes")]
        case .here:
            guard let point else { return nil }
            components.host = "share.here.com"
            components.path = "/r/mylocation/\(point)"
        case .yandex, .osmAnd, .openStreetMap:
            return nil
        }
        return components.url
    }

    private mutating func parseApple(_ link: ShareURL) {
        let path = link.path.first
        let legacy = path == nil || path == "maps"
        let destination = link.query("destination") ?? link.query("daddr")
        if path == "directions" || (legacy && destination != nil) {
            setDestination(destination, id: Self.applePlaceID(link.query("destination-place-id")))
        } else if path == "place" || path == "look-around"
                    || (legacy && (link.query("address") != nil || link.query("place-id") != nil
                                   || (link.query("ll") != nil && link.query("q") != nil))) {
            coordinate = Self.point(link.query("coordinate") ?? link.query("ll"))
            address = link.query("address").flatMap(Self.explicitTarget)
            name = (link.query("name") ?? link.query("q")).flatMap(Self.explicitTarget)
            placeID = Self.applePlaceID(link.query("place-id"))
            if coordinate != nil || address != nil || placeID != nil { kind = .place }
        } else if path == "frame" || (legacy && link.query("q") == nil) {
            setRegion(Self.point(link.query("center") ?? link.query("ll") ?? link.query("coordinate")))
            if let values = Self.pair(link.query("span") ?? link.query("spn")),
               (0...180).contains(values.0), (0...360).contains(values.1), values.0 > 0, values.1 > 0 {
                span = MKCoordinateSpan(latitudeDelta: values.0, longitudeDelta: values.1)
            }
            if let value = link.query("distance").flatMap(Double.init), value.isFinite, value > 0 { distance = value }
        }
    }

    private mutating func parseGoogle(_ link: ShareURL) {
        let parts = link.path.drop(while: { $0 == "maps" })
        let action = parts.first
        let data = parts.first { $0.hasPrefix("data=") } ?? link.query("data") ?? ""
        let camera = parts.first { $0.hasPrefix("@") }?.dropFirst().split(separator: ",", omittingEmptySubsequences: false)
        let cameraPoint = camera.flatMap { $0.count > 1 ? Self.point(String($0[0]), String($0[1])) : nil }

        if action == "dir" || ["daddr", "destination", "saddr", "origin"].contains(where: { link.query($0) != nil }) {
            // The path contains origin and destination, followed by viewport or display data.
            let route = link.fullPath.split(separator: "/", omittingEmptySubsequences: false)
            let routeDestination = route.count > 4 && route[2] == "dir" && !route[4].hasPrefix("@") && !route[4].hasPrefix("data=")
                ? Self.text(String(route[4])) : nil
            setDestination(link.query("destination") ?? link.query("daddr") ?? routeDestination,
                           id: link.query("destination_place_id"))
        } else if action == "place" || action == "search" || link.query("q") != nil || link.query("query") != nil {
            let target = link.query("query") ?? link.query("q")
                ?? parts.dropFirst().first.flatMap { $0.hasPrefix("@") ? nil : Self.text($0) }
            let pin = data.firstMatch(of: /!3d(-?[0-9.]+)!4d(-?[0-9.]+)(?:!|$)/).flatMap {
                Self.point(String($0.1), String($0.2))
            }
            coordinate = pin ?? Self.point(target)
            placeID = link.query("query_place_id")
            if coordinate != nil || action == "place" || placeID != nil {
                kind = .place
                name = target.flatMap { Self.point($0) == nil ? Self.explicitTarget($0) : nil }
            }
        } else if link.query("cid") == nil, link.query("ftid") == nil,
                  link.query("map_action") == nil || link.query("map_action") == "map",
                  action == nil || action?.hasPrefix("@") == true {
            setRegion(Self.point(link.query("center") ?? link.query("ll")) ?? cameraPoint)
            let zoom = link.query("zoom") ?? link.query("z") ?? camera.flatMap { parts in
                guard parts.count > 2, parts[2].hasSuffix("z") else { return nil }
                return String(parts[2].dropLast())
            }
            distance = Self.distance(forZoom: zoom, at: coordinate)
        }
    }

    private mutating func parseWaze(_ link: ShareURL) {
        if let target = link.query("to") {
            if target.hasPrefix("ll.") { setDestination(String(target.dropFirst(3))) }
        } else if let point = Self.point(link.query("ll")) {
            kind = link.query("navigate") == "yes" ? .route : .place
            coordinate = point
        } else if let hash = link.path.dropFirst().first, hash.hasPrefix("h") {
            coordinate = Self.geohash(String(hash.dropFirst()))
            if coordinate != nil { kind = link.query("navigate") == "yes" ? .route : .place }
        } else if let target = link.query("q").flatMap(Self.explicitTarget) {
            kind = link.query("navigate") == "yes" ? .route : .place
            coordinate = Self.point(target)
            if coordinate == nil { name = target }
        }
    }

    private mutating func parseYandex(_ link: ShareURL) {
        let section = link.path.dropFirst().first
        if section == "-" {
            needsExpansion = true
        } else if let route = link.query("rtext") {
            let end = route.split(separator: "~", omittingEmptySubsequences: false).last.map(String.init)
            if let point = Self.point(end) {
                kind = .route
                coordinate = point
            }
        } else if let pin = link.query("whatshere[point]") ?? link.query("pt") {
            let parts = pin.split(separator: ",", omittingEmptySubsequences: false)
            if parts.count >= 2, let point = Self.point(String(parts[1]), String(parts[0])) {
                kind = .place
                coordinate = point
            }
        } else if let org = link.path.firstIndex(of: "org"), let slug = link.path.dropFirst(org + 1).first {
            kind = .place
            name = Self.text(slug.replacingOccurrences(of: "_", with: " "))
        } else if section == nil, link.query("oid") == nil, link.query("text") == nil, link.query("mode") == nil,
                  let pair = Self.pair(link.query("ll")) {
            setRegion(Self.point(latitude: pair.1, longitude: pair.0))
            distance = Self.distance(forZoom: link.query("z"), at: coordinate)
        }
    }

    private mutating func parseHERE(_ link: ShareURL) {
        let route = link.path.first == "r"
        if (link.path.first == "l" || route), let target = link.path.dropFirst().last {
            if route && link.path.count < 3 { return }
            let parts = target.split(separator: ",", maxSplits: route ? 3 : 2, omittingEmptySubsequences: false)
            guard parts.count >= 2, let point = Self.point(String(parts[0]), String(parts[1])) else { return }
            kind = route ? .route : (link.query("p") == "no" ? .region : .place)
            coordinate = point
            if parts.count >= 3 { name = Self.text(String(parts[2])) }
            distance = Self.distance(forZoom: link.query("z"), at: coordinate)
        } else if link.path.isEmpty, let map = link.query("map") {
            let parts = map.split(separator: ",", omittingEmptySubsequences: false)
            guard parts.count >= 2 else { return }
            setRegion(Self.point(String(parts[0]), String(parts[1])))
            if parts.count > 2 { distance = Self.distance(forZoom: String(parts[2]), at: coordinate) }
        }
    }

    private mutating func parseOsmAnd(_ link: ShareURL) {
        if link.path.dropFirst().first == "navigate" {
            if let point = Self.point(link.query("finish")) {
                kind = .route
                coordinate = point
            }
        } else if let point = Self.point(link.query("pin")) {
            kind = .place
            coordinate = point
            name = link.query("name")
        } else if link.path.count == 1 {
            setRegion(fragment: link.fragment)
        }
    }

    private mutating func parseOpenStreetMap(_ link: ShareURL) {
        if link.path.first == "go" {
            needsExpansion = true
        } else if link.path.first == "directions" {
            guard let route = link.query("route"),
                  let point = Self.point(route.split(separator: ";", omittingEmptySubsequences: false).last.map(String.init))
            else { return }
            kind = .route
            coordinate = point
        } else if let lat = link.query("mlat"), let lon = link.query("mlon"), let point = Self.point(lat, lon) {
            kind = .place
            coordinate = point
        } else if link.path.isEmpty {
            setRegion(fragment: link.fragment?.split(separator: "&").first { $0.hasPrefix("map=") }.map { String($0.dropFirst(4)) })
        }
    }

    private mutating func setRegion(_ point: CLLocationCoordinate2D?) {
        guard let point else { return }
        kind = .region
        coordinate = point
    }

    private mutating func setRegion(fragment: String?) {
        guard let parts = fragment?.split(separator: "/"), parts.count >= 3 else { return }
        setRegion(Self.point(String(parts[1]), String(parts[2])))
        distance = Self.distance(forZoom: String(parts[0]), at: coordinate)
    }

    private mutating func setDestination(_ destination: String?, id: String? = nil) {
        let explicitDestination = destination.flatMap(Self.explicitTarget)
        guard explicitDestination != nil || id != nil else { return }
        kind = .route
        placeID = id
        coordinate = Self.point(explicitDestination)
        if coordinate == nil { address = explicitDestination }
    }

    private static func point(_ value: String?) -> CLLocationCoordinate2D? {
        guard let (lat, lon) = pair(value) else { return nil }
        return point(latitude: lat, longitude: lon)
    }

    private static func applePlaceID(_ value: String?) -> String? {
        guard let value, value.wholeMatch(of: /I[0-9A-Fa-f]+/) != nil else { return nil }
        return value
    }

    private static func explicitTarget(_ value: String) -> String? {
        ["my location", "current location", "your location"].contains(value.lowercased()) ? nil : value
    }

    private static func point(_ lat: String, _ lon: String) -> CLLocationCoordinate2D? {
        guard let latitude = Double(lat.trimmingCharacters(in: .whitespaces)),
              let longitude = Double(lon.trimmingCharacters(in: .whitespaces)) else { return nil }
        return point(latitude: latitude, longitude: longitude)
    }

    private static func point(latitude: Double, longitude: Double) -> CLLocationCoordinate2D? {
        let point = CLLocationCoordinate2D(latitude: latitude, longitude: longitude)
        return CLLocationCoordinate2DIsValid(point) ? point : nil
    }

    private static func pair(_ value: String?) -> (Double, Double)? {
        guard let parts = value?.split(separator: ",", omittingEmptySubsequences: false), parts.count == 2,
              let first = Double(parts[0].trimmingCharacters(in: .whitespaces)), first.isFinite,
              let second = Double(parts[1].trimmingCharacters(in: .whitespaces)), second.isFinite else { return nil }
        return (first, second)
    }

    private static func distance(forZoom value: String?, at coordinate: CLLocationCoordinate2D?) -> Double? {
        guard let zoom = value.flatMap(Double.init), (0...23).contains(zoom), let coordinate else { return nil }
        let metersPerPixel = 156_543 * max(0.1, cos(coordinate.latitude * .pi / 180)) / pow(2, zoom)
        return max(150, min(20_000_000, metersPerPixel * 360))
    }

    private static func geohash(_ value: String) -> CLLocationCoordinate2D? {
        let alphabet = Array("0123456789bcdefghjkmnpqrstuvwxyz")
        guard (5...12).contains(value.count) else { return nil }
        var latitude = (-90.0, 90.0)
        var longitude = (-180.0, 180.0)
        var longitudeBit = true
        for character in value.lowercased() {
            guard let number = alphabet.firstIndex(of: character) else { return nil }
            for mask in [16, 8, 4, 2, 1] {
                if longitudeBit {
                    let middle = (longitude.0 + longitude.1) / 2
                    if number & mask == 0 { longitude.1 = middle } else { longitude.0 = middle }
                } else {
                    let middle = (latitude.0 + latitude.1) / 2
                    if number & mask == 0 { latitude.1 = middle } else { latitude.0 = middle }
                }
                longitudeBit.toggle()
            }
        }
        return point(latitude: (latitude.0 + latitude.1) / 2, longitude: (longitude.0 + longitude.1) / 2)
    }

    private static func text(_ value: String) -> String? {
        let value = value.replacingOccurrences(of: "+", with: " ").trimmingCharacters(in: .whitespacesAndNewlines)
        return value.isEmpty ? nil : value
    }

    private struct ShareURL {
        let host: String
        let fullPath: String
        let path: [String]
        let fragment: String?
        let queryItems: [URLQueryItem]

        init?(_ url: URL) {
            guard let host = url.host()?.lowercased(), ["https", "http"].contains(url.scheme?.lowercased()),
                  let components = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return nil }
            self.host = host
            fullPath = components.path
            path = components.path.split(separator: "/").map(String.init)
            fragment = components.fragment
            queryItems = components.percentEncodedQueryItems ?? []
        }

        func query(_ name: String) -> String? {
            guard let value = queryItems.first(where: { $0.name.removingPercentEncoding == name })?.value,
                  let decoded = value.replacingOccurrences(of: "+", with: "%20").removingPercentEncoding else { return nil }
            let trimmed = decoded.trimmingCharacters(in: .whitespacesAndNewlines)
            return trimmed.isEmpty ? nil : trimmed
        }
    }
}
