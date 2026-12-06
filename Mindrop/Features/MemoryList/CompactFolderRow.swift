import MindropCore
import MindropDomain
import SwiftUI

/// A folder in the iPhone's folder list: icon, name, the folder's newest pictures and its
/// count on one line. The rows sit together as one group, each drawing its own part of the
/// group's shape, so a folder picked up to reorder carries its background with it.
struct CompactFolderRow: View {
    static let maximumThumbnailCount = 10

    /// Where the row sits in its group: the group's corners are rounded at its ends.
    enum Position {
        case alone, first, middle, last

        init(index: Int, count: Int) {
            switch index {
            case _ where count <= 1: self = .alone
            case 0: self = .first
            case count - 1: self = .last
            default: self = .middle
            }
        }

        var roundsTop: Bool { self == .alone || self == .first }
        var roundsBottom: Bool { self == .alone || self == .last }
    }

    let title: Text
    var systemImage = "folder"
    let count: Int
    let artwork: [LinkPreviewArtwork.StoredArtwork]
    var position = Position.alone
    var localThumbnails: [MemoryLinkPreview.Card.Artwork: CGImage]? = nil

    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @ScaledMetric(relativeTo: .title3) private var iconWidth: CGFloat = 24

    private static let leadingPadding: CGFloat = 16
    private static let iconSpacing: CGFloat = 12

    var body: some View {
        let shape = UnevenRoundedRectangle(
            topLeadingRadius: position.roundsTop ? CornerRadius.card : 0,
            bottomLeadingRadius: position.roundsBottom ? CornerRadius.card : 0,
            bottomTrailingRadius: position.roundsBottom ? CornerRadius.card : 0,
            topTrailingRadius: position.roundsTop ? CornerRadius.card : 0,
            style: .continuous
        )
        HStack(spacing: Self.iconSpacing) {
            Image(systemName: systemImage)
                .font(.title3)
                .foregroundStyle(Color(.folderAccent))
                .frame(width: iconWidth)
                .accessibilityHidden(true)
            title
                .font(.headline)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
                .layoutPriority(1)
            // Fills the room between the name and the count, so it stands in for a spacer
            // when the folder has no pictures.
            FolderThumbnailStrip(sources: artwork, localThumbnails: localThumbnails)
            FolderRowCount(count: count, inline: true)
                .fixedSize()
        }
        .padding(.leading, Self.leadingPadding)
        .padding(.trailing, 14)
        .padding(.vertical, 8)
        .frame(minHeight: 52)
        .background(Color(.memorySheetDarkRowBackground), in: shape)
        .overlay(alignment: .top) {
            if !position.roundsTop {
                // From the name on, as a system list insets its separators.
                Rectangle()
                    .fill(.primary.opacity(0.08))
                    .frame(height: 1)
                    .padding(.leading, Self.leadingPadding + iconWidth + Self.iconSpacing)
                    .accessibilityHidden(true)
            }
        }
        .clipShape(shape)
        .contentShape(shape)
        .contentShape(.dragPreview, shape)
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
                .foregroundStyle(inline ? AnyShapeStyle(.secondary) : AnyShapeStyle(Color.primary.opacity(0.78)))
                .accessibilityLabel(Text("Memory Count"))
                .accessibilityValue(Text(count, format: .number))
            Image(systemName: "chevron.forward")
                .font(.footnote.weight(.semibold))
                .foregroundStyle(inline ? HierarchicalShapeStyle.secondary : .tertiary)
                .accessibilityHidden(true)
        }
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
    @State private var firstRevealDeadline: ContinuousClock.Instant?

    /// Squares small enough for a 52 pt row.
    private let side: CGFloat = 30
    private let overlap: CGFloat = 9
    private let overhang: CGFloat = 3
    private let fadeWidth: CGFloat = 12

    var body: some View {
        GeometryReader { geometry in
            let width = geometry.size.width
            let fitting = max(0, 1 + Int(((width - side - 2 * overhang) / (side - overlap)).rounded(.down)))
            let limit = dynamicTypeSize.isAccessibilitySize ? 1 : CompactFolderRow.maximumThumbnailCount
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
        .frame(height: side + 6)
        .accessibilityHidden(true)
        .allowsHitTesting(false)
    }

    private func tile(_ image: CGImage, source: Source) -> some View {
        let shape = RoundedRectangle(cornerRadius: CornerRadius.small)
        return Color.clear
            .overlay {
                Image(decorative: image, scale: 1)
                    .resizable()
                    .scaledToFill()
            }
            .frame(width: side, height: side)
            .overlay {
                if source.primary.showsMapPin {
                    Image(systemName: "mappin")
                        .font(.system(size: 11, weight: .bold))
                        .foregroundStyle(.red)
                        .shadow(color: .black.opacity(0.5), radius: 1)
                        .offset(y: -3)
                }
            }
            .clipShape(shape)
            .overlay {
                shape.strokeBorder(.white.opacity(0.24), lineWidth: 1)
            }
    }

    private func load(_ visible: [Source]) async {
        guard !Task.isCancelled else { return }
        let clock = ContinuousClock()
        let deadline = firstRevealDeadline ?? clock.now.advanced(by: .seconds(1))
        firstRevealDeadline = deadline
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

        if !reduceMotion, !entering.isEmpty, clock.now < deadline {
            try? await clock.sleep(until: deadline)
        }

        for (index, entry) in entering.enumerated() {
            if !reduceMotion, index > 0 {
                let interval = max(45, 100 - (index - 1) * 8)
                try? await Task.sleep(for: .milliseconds(interval))
            }
            guard !Task.isCancelled else { return }
            loadedImages[entry.0] = entry.1
        }
    }
}
