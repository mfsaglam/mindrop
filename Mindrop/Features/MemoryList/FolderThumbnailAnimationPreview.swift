#if DEBUG
import MindropCore
import SwiftUI

#Preview("Folder Thumbnail Animations") {
    FolderThumbnailAnimationPreview()
        .preferredColorScheme(.dark)
}

private struct FolderThumbnailAnimationPreview: View {
    private typealias Artwork = MemoryLinkPreview.Card.Artwork

    @State private var order = [0, 1, 2, 3]
    @State private var count = 4
    @State private var replay = 0
    @State private var rowWidth = 300.0

    private static let sources: [Artwork] = (0..<4).map { index in
        .thumbnail(URL(fileURLWithPath: "/folder-thumbnail-preview/\(index).png"))
    }

    private static let thumbnails: [Artwork: CGImage] = {
        let samples: [(Color, String)] = [
            (.red, "play.rectangle.fill"),
            (.indigo, "film.fill"),
            (.teal, "photo.fill"),
            (.orange, "music.note")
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
            Slider(value: $rowWidth, in: 150...320, step: 1) {
                Text("Row width")
            }
        }
        .frame(maxWidth: 340)
        .padding()
    }
}
#endif
