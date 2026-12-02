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
                    .frame(width: 44, height: 66)
                    .clipShape(.rect(cornerRadius: 6))
                    .id(url)
                    .accessibilityHidden(true)
            }
            MediaCaption(title: title, details: details, highlight: highlight)
        }
        .multilineTextAlignment(.leading)
        .accessibilityElement(children: .combine)
    }
}

struct MediaPosterCard: View {
    let title: MemoryMedia.Title
    let details: MemoryMedia.Details?
    let posterURL: URL
    let highlight: String?

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24)
        Color.clear
            .aspectRatio(2.0 / 3, contentMode: .fit)
            .overlay {
                MediaPoster(source: .thumbnail(posterURL), kind: title.id.kind)
                    .id(posterURL)
                    .accessibilityHidden(true)
            }
            .overlay(alignment: .bottomLeading) {
                MediaCaption(title: title, details: details, highlight: highlight, overArtwork: true)
                    .padding(20)
                    .background {
                        let edge = Color.black.opacity(0.82)
                        LinearGradient(colors: [edge, .black.opacity(0.93)], startPoint: .top, endPoint: .bottom)
                            .overlay(alignment: .top) {
                                LinearGradient(colors: [.clear, edge], startPoint: .top, endPoint: .bottom)
                                    .frame(height: 44)
                                    .offset(y: -44)
                            }
                    }
            }
            .clipShape(shape)
            .contentShape(shape)
            .frame(maxWidth: 360)
            .multilineTextAlignment(.leading)
            .accessibilityElement(children: .combine)
    }
}

private struct MediaCaption: View {
    let title: MemoryMedia.Title
    let details: MemoryMedia.Details?
    let highlight: String?
    var overArtwork = false

    var body: some View {
        VStack(alignment: .leading, spacing: overArtwork ? 6 : 4) {
            HighlightedText(title.formattedName, query: highlight, highlightsBackground: !overArtwork)
                .font(overArtwork ? .title2.weight(.semibold) : .headline)
                .lineLimit(overArtwork ? 3 : nil)
            summary
                .font(.subheadline)
                .foregroundStyle(overArtwork ? Color.white.opacity(0.9) : .secondary)
                .fixedSize(horizontal: false, vertical: overArtwork)
        }
        .foregroundStyle(overArtwork ? Color.white : .primary)
        .frame(maxWidth: .infinity, alignment: .leading)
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
        Rectangle()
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
            .task {
                guard image == nil else { return }
                let loaded = await LinkPreviewArtwork.detail(for: source)
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.25)) { image = loaded }
            }
    }
}
