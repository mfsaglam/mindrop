import MindropCore
import MindropDomain
import SwiftUI

/// The photo kept with a memory, under its value: the parking sign, the receipt. Tapping
/// it shows it full screen, where it can be zoomed to read the small print.
struct MemoryPhotoView: View {
    let memory: Memory
    let photo: MemoryPhoto

    @Environment(\.memoryPhotos) private var photos
    @State private var image: Image?
    @State private var isShowingFullScreen = false

    var body: some View {
        Button { isShowingFullScreen = true } label: {
            ZStack {
                if let image {
                    image
                        .resizable()
                        .scaledToFill()
                } else {
                    Rectangle().fill(.quaternary)
                }
            }
            .frame(maxWidth: .infinity)
            .frame(height: Self.height(for: photo))
            .clipShape(.rect(cornerRadius: 24))
            .contentShape(.rect(cornerRadius: 24))
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("Photo"))
        .accessibilityHint(Text("Shows the photo full screen."))
        .task(id: photo.id) { image = await load() }
        #if os(iOS)
        .fullScreenCover(isPresented: $isShowingFullScreen) {
            if let image { FullScreenPhoto(image: image) }
        }
        #endif
    }

    /// Tall photos are cut to a strip; the full screen shows all of it.
    private static func height(for photo: MemoryPhoto) -> CGFloat {
        let ratio = CGFloat(photo.height) / CGFloat(max(photo.width, 1))
        return min(max(ratio * 340, 160), 300)
    }

    private func load() async -> Image? {
        guard let data = photos?.data(for: memory) else { return nil }
        #if os(iOS)
        let decoded = await Task.detached(priority: .userInitiated) { UIImage(data: data)?.preparingForDisplay() }.value
        return decoded.map(Image.init(uiImage:))
        #else
        return NSImage(data: data).map(Image.init(nsImage:))
        #endif
    }
}

#if os(iOS)
/// The photo on black, pinched or double-tapped to zoom.
private struct FullScreenPhoto: View {
    let image: Image
    @Environment(\.dismiss) private var dismiss
    @State private var scale: CGFloat = 1
    @GestureState private var pinch: CGFloat = 1

    var body: some View {
        ZStack(alignment: .topTrailing) {
            Color.black.ignoresSafeArea()
            image
                .resizable()
                .scaledToFit()
                .scaleEffect(scale * pinch)
                .gesture(
                    MagnifyGesture()
                        .updating($pinch) { value, state, _ in state = value.magnification }
                        .onEnded { value in scale = min(max(scale * value.magnification, 1), 5) }
                )
                .onTapGesture(count: 2) { withAnimation(.smooth) { scale = scale > 1 ? 1 : 2.5 } }
                .frame(maxWidth: .infinity, maxHeight: .infinity)
                .accessibilityLabel(Text("Photo"))
            Button(role: .close) { dismiss() }
                .buttonStyle(.glass)
                .buttonBorderShape(.circle)
                .controlSize(.large)
                .padding()
        }
        .preferredColorScheme(.dark)
    }
}
#endif
