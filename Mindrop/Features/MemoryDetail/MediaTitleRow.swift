import MindropCore
import SwiftUI

struct MediaTitleRow: View {
    let title: MemoryMedia.Title
    var details: MemoryMedia.Details?
    var highlight: String?

    var body: some View {
        HStack(spacing: 12) {
            if let url = title.posterURL {
                MediaPoster(source: .thumbnail(url), kind: title.id.kind)
                    .id(url)
                    .accessibilityHidden(true)
            }
            VStack(alignment: .leading, spacing: 4) {
                HighlightedText(title.formattedName, query: highlight ?? "")
                    .font(.headline)
                summary
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
    }

    private var summary: some View {
        switch details {
        case .movie(minutes: let minutes?): Text("\(minutes) min")
        case .series(episodes: 1): Text("1 episode")
        case .series(episodes: let episodes?): Text("\(episodes) episodes")
        default: title.id.kind == .movie ? Text("Movie") : Text("TV Series")
        }
    }
}

private struct MediaPoster: View {
    let source: LinkPreviewArtwork.Source
    let kind: MemoryMedia.Kind
    @State private var image: CGImage?
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    init(source: LinkPreviewArtwork.Source, kind: MemoryMedia.Kind) {
        self.source = source
        self.kind = kind
        _image = State(initialValue: LinkPreviewArtwork.cachedDetail(for: source) ?? nil)
    }

    var body: some View {
        RoundedRectangle(cornerRadius: 6)
            .fill(.quaternary)
            .overlay {
                if let image {
                    Image(decorative: image, scale: 1)
                        .resizable()
                        .scaledToFill()
                        .transition(.opacity)
                } else {
                    Image(systemName: kind == .movie ? "film" : "tv")
                        .foregroundStyle(.secondary)
                }
            }
            .frame(width: 44, height: 66)
            .clipShape(.rect(cornerRadius: 6))
            .task {
                guard image == nil else { return }
                let loaded = await LinkPreviewArtwork.detail(for: source)
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { image = loaded }
            }
    }
}
