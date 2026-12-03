import SwiftUI
#if os(macOS)
import AppKit
#else
import UIKit
#endif

enum Clipboard {
    static func copy(_ value: String) {
        #if os(macOS)
        let pasteboard = NSPasteboard.general
        pasteboard.clearContents()
        pasteboard.setString(value, forType: .string)
        #else
        UIPasteboard.general.string = value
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
