import Foundation

/// The kind of content a URL identifies. This never changes the saved URL or category.
nonisolated enum MemoryLink {
    case web
    case youtube(YouTube)
    case map(MapLink)

    init(url: URL) {
        if let video = YouTube(url: url) {
            self = .youtube(video)
        } else if let map = MapLink(url: url) {
            self = .map(map)
        } else {
            self = .web
        }
    }

    var needsDestinationLookup: Bool {
        switch self {
        case .web: true
        case .youtube: false
        case .map(let map): map.needsExpansion
        }
    }

    static func clockTime(_ seconds: Int) -> String {
        let hours = seconds / 3600
        let minutes = seconds / 60 % 60
        let remainder = seconds % 60
        let minutesAndSeconds = String(format: "%02d:%02d", minutes, remainder)
        return hours > 0 ? "\(hours):\(minutesAndSeconds)" : minutesAndSeconds
    }

    struct YouTube {
        let id: String
        let start: Int?
        let videoURL: URL
        let playbackURL: URL

        init?(url: URL) {
            guard let components = URLComponents(url: url, resolvingAgainstBaseURL: true) else { return nil }
            let path = url.path.split(separator: "/")
            func query(_ name: String) -> String? { components.queryItems?.first { $0.name == name }?.value }

            let videoID: String?
            switch url.host()?.lowercased() {
            case "youtu.be", "www.youtu.be":
                videoID = path.count == 1 ? String(path[0]) : nil
            case "youtube.com", "www.youtube.com", "m.youtube.com", "music.youtube.com", "youtube-nocookie.com", "www.youtube-nocookie.com":
                if path == ["watch"] {
                    videoID = query("v")
                } else if path.count == 2, ["shorts", "embed", "live", "v"].contains(path[0]) {
                    videoID = String(path[1])
                } else {
                    videoID = nil
                }
            default:
                return nil
            }
            guard let videoID, videoID.wholeMatch(of: /[A-Za-z0-9_-]{11}/) != nil else { return nil }
            id = videoID

            var watch = URLComponents()
            watch.scheme = "https"
            watch.host = "www.youtube.com"
            watch.path = "/watch"
            watch.queryItems = [.init(name: "v", value: videoID)]
            guard let videoURL = watch.url else { return nil }
            self.videoURL = videoURL

            let fragment = components.fragment.flatMap { URLComponents(string: "?\($0)") }
            start = [query("t"), query("start"), fragment?.queryItems?.first { $0.name == "t" }?.value]
                .compactMap { $0.flatMap(Self.startTime) }.first
            if let start {
                let otherItems = (components.queryItems ?? []).filter { !["v", "t", "start"].contains($0.name) }
                watch.queryItems?.append(contentsOf: otherItems + [.init(name: "t", value: "\(start)s")])
                playbackURL = watch.url ?? url
            } else {
                playbackURL = url
            }
        }

        private static func startTime(_ value: String) -> Int? {
            if let seconds = Int(value), (0...Int(Int32.max)).contains(seconds) { return seconds }
            guard let match = value.wholeMatch(of: /(?:(\d{1,6})h)?(?:(\d{1,6})m)?(?:(\d{1,9})s)?/),
                  !value.isEmpty else { return nil }
            let hours = match.1.flatMap { Int($0) } ?? 0
            let minutes = match.2.flatMap { Int($0) } ?? 0
            let seconds = match.3.flatMap { Int($0) } ?? 0
            let total = hours * 3600 + minutes * 60 + seconds
            return total <= Int(Int32.max) ? total : nil
        }
    }
}
