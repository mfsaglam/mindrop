#if DEBUG
import MindropCore
import MindropDomain
import SwiftUI

#Preview("Folder Rows") {
    FolderRowsPreview()
        .preferredColorScheme(.dark)
}

#Preview("Folder Thumbnail Animations") {
    FolderThumbnailAnimationPreview()
        .preferredColorScheme(.dark)
}

private struct FolderThumbnailAnimationPreview: View {
    typealias Artwork = MemoryLinkPreview.Card.Artwork

    @State private var order = Array(0..<CompactFolderRow.maximumThumbnailCount)
    @State private var count = 4
    @State private var replay = 0
    @State private var rowWidth = 300.0

    static let sources: [Artwork] = (0..<CompactFolderRow.maximumThumbnailCount).map { index in
        .thumbnail(URL(fileURLWithPath: "/folder-thumbnail-preview/\(index).png"))
    }

    static let thumbnails: [Artwork: CGImage] = {
        let samples: [(Color, String)] = [
            (.red, "play.rectangle.fill"),
            (.indigo, "film.fill"),
            (.teal, "photo.fill"),
            (.orange, "music.note"),
            (.purple, "book.fill"),
            (.blue, "tv.fill"),
            (.pink, "camera.fill"),
            (.green, "map.fill"),
            (.brown, "headphones"),
            (.cyan, "globe")
        ]

        return Dictionary(uniqueKeysWithValues: zip(sources, samples).compactMap { source, sample in
            let (color, symbol) = sample
            let renderer = ImageRenderer(content:
                ZStack {
                    Rectangle().fill(color.gradient)
                    Image(systemName: symbol)
                        .font(.system(size: 18, weight: .semibold))
                        .foregroundStyle(.white)
                }
                .frame(width: 44, height: 44)
            )
            renderer.scale = 3
            return renderer.cgImage.map { (source, $0) }
        })
    }()

    var body: some View {
        VStack(spacing: 20) {
            CompactFolderRow(
                title: Text("Media"),
                count: count,
                artwork: order.prefix(count).map { .init(primary: Self.sources[$0]) },
                localThumbnails: Self.thumbnails
            )
            .frame(width: rowWidth)
            .id(replay)
            .frame(maxWidth: .infinity, minHeight: 68)

            HStack {
                Button("Replay") { replay += 1 }
                Button("Add") { count += 1 }
                    .disabled(count == order.count)
                Button("Remove") { count -= 1 }
                    .disabled(count == 0)
                Button("Reverse") { order.reverse() }
            }
            .buttonStyle(.bordered)

            LabeledContent("Row width", value: "\(Int(rowWidth)) pt")
            Slider(value: $rowWidth, in: 150...440, step: 1) {
                Text("Row width")
            }
        }
        .frame(maxWidth: 440)
        .padding()
    }
}

private struct FolderRowsPreview: View {
    @State private var replay = 0
    @State private var fixtures = Result { try FolderCardFixtures() }

    var body: some View {
        ScrollView {
            VStack(spacing: 12) {
                switch fixtures {
                case .success(let fixtures):
                    let media = fixtures.records.filter { $0.media != nil }
                    let links = fixtures.records.filter {
                        $0.linkPreview?.card.map { $0.layout != .map } == true
                    }
                    let places = fixtures.records.filter { $0.linkPreview?.card?.layout == .map }
                    VStack(spacing: 10) {
                        CompactFolderRow(title: Text("General"), count: 12, artwork: [])
                        folder(Text(verbatim: "Film & TV"), records: media)
                        folder(Text(verbatim: "Saved links"), records: links)
                        folder(Text(verbatim: "Sunday walks"), records: places)
                        CompactFolderRow(title: Text(verbatim: "Work notes"), count: 6, artwork: [])
                        folder(Text(verbatim: "Weekend watchlist and research"), records: media + links)
                    }
                    .id(replay)
                case .failure(let error):
                    ContentUnavailableView("Preview setup failed", systemImage: "exclamationmark.triangle",
                                           description: Text(error.localizedDescription))
                }

                Button("Replay") { replay += 1 }
                    .buttonStyle(.bordered)
            }
            .frame(maxWidth: 390)
            .frame(maxWidth: .infinity)
            .padding()
        }
        .memoryScreenBackground(usesGradient: true)
    }

    private func folder(_ title: Text, records: [Memory]) -> some View {
        CompactFolderRow(title: title, count: records.count,
                         artwork: records.compactMap { LinkPreviewArtwork.storedArtwork(for: $0) })
    }
}
#endif
