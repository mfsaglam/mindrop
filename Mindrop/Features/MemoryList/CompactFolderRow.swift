import MindropCore
import SwiftUI

struct CompactFolderRow: View {
    let title: Text
    let count: Int
    let artwork: [LinkPreviewArtwork.StoredArtwork]
    var localThumbnails: [MemoryLinkPreview.Card.Artwork: CGImage]? = nil

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize

    var body: some View {
        HStack(spacing: 12) {
            VStack(alignment: .leading, spacing: 8) {
                Image(systemName: "folder")
                    .font(.title3)
                    .foregroundStyle(Color(.folderAccent))
                    .accessibilityHidden(true)
                HStack(alignment: .firstTextBaseline, spacing: 6) {
                    title
                        .font(.headline)
                        .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)

                    FolderRowCount(count: count, inline: true)
                        .font(.subheadline)
                        .fixedSize(horizontal: true, vertical: false)
                }
            }
            .layoutPriority(1)

            FolderThumbnailStrip(sources: artwork, localThumbnails: localThumbnails)
        }
        .padding(.leading, 18)
        .padding(.trailing, 8)
        .padding(.vertical, 8)
        .frame(minHeight: 68)
        .contentShape(.rect(cornerRadius: 18))
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }
}

struct FolderRowCount: View {
    let count: Int
    var inline = false

    var body: some View {
        HStack(spacing: inline ? 4 : 12) {
            Text(count, format: .number)
                .monospacedDigit()
                .foregroundStyle(Color.primary.opacity(inline ? 1 : 0.78))
                .accessibilityLabel(Text("Memory Count"))
                .accessibilityValue(Text(count, format: .number))
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(inline ? HierarchicalShapeStyle.primary : .tertiary)
                .accessibilityHidden(true)
        }
        .opacity(inline ? 0.5 : 1)
    }
}

private struct FolderThumbnailStrip: View {
    typealias Source = LinkPreviewArtwork.StoredArtwork
    let sources: [Source]
    let localThumbnails: [LinkPreviewArtwork.Source: CGImage]?

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loadedImages: [Source: CGImage] = [:]
    @State private var unavailable: Set<Source> = []

    private let side: CGFloat = 38
    private let overlap: CGFloat = 11
    private let overhang: CGFloat = 3
    private let fadeWidth: CGFloat = 12

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let fitting = max(0, 1 + Int(((width - side - 2 * overhang) / (side - overlap)).rounded(.down)))
            let limit = dynamicTypeSize.isAccessibilitySize ? 1 : 4
            let visible = Array(sources.prefix(min(fitting, limit)))
            let slots = visible.filter { !unavailable.contains($0) }
            let occupied = side + CGFloat(max(0, slots.count - 1)) * (side - overlap) + 2 * overhang

            HStack(spacing: -overlap) {
                ForEach(Array(slots.enumerated().reversed()), id: \.element) { index, source in
                    Color.clear
                        .frame(width: side, height: side)
                        .overlay {
                            if let image = loadedImages[source] {
                                tile(image, source: source)
                                    .rotationEffect(.degrees(index.isMultiple(of: 2) ? -8 : 8))
                                    .shadow(color: .black.opacity(0.24), radius: 2, x: 0, y: 1)
                                    .transition(.asymmetric(
                                        insertion: .scale(scale: 1.35).combined(with: .opacity),
                                        removal: .identity
                                    ))
                            }
                        }
                }
            }
            .padding(.horizontal, overhang)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .trailing)
            .animation(reduceMotion ? nil : .easeOut(duration: 0.2), value: slots.filter { loadedImages[$0] != nil })
            .mask {
                if !slots.isEmpty && width - occupied < fadeWidth {
                    HStack(spacing: 0) {
                        LinearGradient(colors: [.clear, .black], startPoint: .leading, endPoint: .trailing)
                            .frame(width: fadeWidth)
                        Rectangle()
                    }
                } else {
                    Rectangle()
                }
            }
            .task(id: visible) { await load(visible) }
        }
        .frame(height: 44)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func tile(_ image: CGImage, source: Source) -> some View {
        Color.clear
            .overlay {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFill()
            }
            .frame(width: side, height: side)
            .overlay {
                if source.primary.showsMapPin {
                    Image(systemName: "mappin")
                        .font(.system(size: 13, weight: .bold))
                        .foregroundStyle(.red)
                        .shadow(color: .black.opacity(0.5), radius: 1)
                        .offset(y: -4)
                }
            }
            .clipShape(.rect(cornerRadius: 7))
    }

    private func load(_ visible: [Source]) async {
        guard !Task.isCancelled else { return }
        loadedImages = loadedImages.filter { visible.contains($0.key) }
        let pending = visible.filter { loadedImages[$0] == nil }
        var ready = Dictionary(uniqueKeysWithValues: pending.compactMap { source in
            if let localThumbnails {
                return localThumbnails[source.primary].map { (source, $0) }
            }
            return LinkPreviewArtwork.cachedThumbnail(for: source).map { (source, $0) }
        })

        await withTaskGroup(of: (Source, CGImage?).self) { group in
            if localThumbnails == nil {
                for source in pending where ready[source] == nil {
                    group.addTask { (source, await LinkPreviewArtwork.thumbnail(for: source)) }
                }
            }

            for await (source, image) in group {
                ready[source] = image
            }
        }

        guard !Task.isCancelled else { return }
        unavailable = Set(pending.filter { ready[$0] == nil })
        let entering = pending.reversed().compactMap { source in
            ready[source].map { (source, $0) }
        }

        for (index, entry) in entering.enumerated() {
            if !reduceMotion, index > 0 {
                try? await Task.sleep(for: .milliseconds(200))
            }
            guard !Task.isCancelled else { return }
            loadedImages[entry.0] = entry.1
        }
    }
}
