import MindropDomain
import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
import UniformTypeIdentifiers
#endif

/// Copies a memory's value exactly as saved, by the rules in `ClipboardItem`: a sensitive
/// value is kept to this device and leaves the clipboard again.
enum Clipboard {
    static func copy(_ memory: Memory) {
        copy(ClipboardItem(memory: memory, now: .now))
    }

    /// Part of the value, such as a Wi-Fi password, under the memory's rules.
    static func copy(_ text: String, from memory: Memory) {
        copy(ClipboardItem(text, from: memory, now: .now))
    }

    static func copy(_ item: ClipboardItem) {
        #if os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(item.text, forType: .string)
        if item.isConcealed {
            // The nspasteboard.org marker that clipboard managers honour by not keeping it.
            // The Mac has no way to keep one item from Universal Clipboard.
            pasteboard.setString("", forType: NSPasteboard.PasteboardType("org.nspasteboard.ConcealedType"))
        }
        if let expiresAt = item.expiresAt {
            // AppKit has no expiry: clear it then, unless something else was copied since.
            let change = pasteboard.changeCount
            Task {
                try? await Task.sleep(for: .seconds(max(0, expiresAt.timeIntervalSinceNow)))
                if pasteboard.changeCount == change { pasteboard.clearContents() }
            }
        }
        #else
        var options: [UIPasteboard.OptionsKey: Any] = [:]
        if item.isConcealed { options[.localOnly] = true }
        if let expiresAt = item.expiresAt { options[.expirationDate] = expiresAt }
        UIPasteboard.general.setItems([[UTType.utf8PlainText.identifier: item.text]], options: options)
        #endif
    }
}

extension View {
    func inlineNavigationTitle() -> some View {
        #if os(iOS)
        navigationBarTitleDisplayMode(.inline)
        #else
        self
        #endif
    }
}

private struct MemoryScreenBackground: ViewModifier {
    let usesGradient: Bool

    func body(content: Content) -> some View {
        content
            .scrollContentBackground(.hidden)
            .background { screenBackground.ignoresSafeArea() }
    }

    @ViewBuilder
    private var screenBackground: some View {
        if usesGradient {
            LinearGradient(
                stops: [
                    .init(color: Color(.memoryScreenDarkGradientStart), location: 0),
                    .init(color: Color(.memoryScreenDarkBackground), location: 0.78)
                ],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            )
        } else {
            Color(.memoryScreenDarkBackground)
        }
    }
}

/// The app's corner radii, one scale for every screen. Shapes that follow the system
/// (form rows, text fields) or are drawn as icons keep their own.
enum CornerRadius {
    /// Thumbnails and small badges.
    static let small: CGFloat = 6
    /// Images and panels inside a card.
    static let inset: CGFloat = 12
    /// Cards and rows: memories, folders, the Stack preview, Recently Deleted.
    static let card: CGFloat = 22
    /// The detail screen's value panel and the panels beside it.
    static let panel: CGFloat = 32
}

/// The widest the detail screen's text runs. On iPad and Mac a long value would otherwise
/// set lines of 90 characters and more; around 70 is comfortable to read. iPhone, including
/// iPhone Duo's open display, uses its full width.
enum ReadableWidth {
    @MainActor static var detail: CGFloat? {
        #if os(iOS)
        UIDevice.current.userInterfaceIdiom == .pad ? 680 : nil
        #else
        680
        #endif
    }
}

extension View {
    func memoryScreenBackground(usesGradient: Bool = false) -> some View {
        modifier(MemoryScreenBackground(usesGradient: usesGradient))
    }

    func memoryCellSurface(cornerRadius: CGFloat = CornerRadius.card, opacity: Double = 1) -> some View {
        let shape = RoundedRectangle(cornerRadius: cornerRadius, style: .continuous)
        return background(Color(.memorySheetDarkRowBackground).opacity(opacity), in: shape)
            .clipShape(shape)
            .contentShape(shape)
    }
}

struct MemorySheetForm<Content: View>: View {
    @ViewBuilder var content: Content

    var body: some View {
        Form {
            ForEach(sections: content) { section in
                Section {
                    ForEach(section.content) { row in
                        row.listRowBackground(Color(.memorySheetDarkRowBackground))
                    }
                } header: {
                    section.header
                } footer: {
                    section.footer
                }
            }
        }
        .memoryScreenBackground()
    }
}

extension ToolbarItemPlacement {
    static var memoryLeading: Self {
        #if os(iOS)
        .topBarLeading
        #else
        .navigation
        #endif
    }
}
