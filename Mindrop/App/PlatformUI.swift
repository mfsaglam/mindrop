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

extension View {
    func memoryScreenBackground(usesGradient: Bool = false) -> some View {
        modifier(MemoryScreenBackground(usesGradient: usesGradient))
    }

    func memoryCellSurface(cornerRadius: CGFloat = 18, opacity: Double = 1) -> some View {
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
