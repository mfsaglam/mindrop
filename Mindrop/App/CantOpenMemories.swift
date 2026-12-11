import SwiftUI
#if os(macOS)
import AppKit
#endif

/// What every window shows when the library can't be read: the app, its Mac settings window
/// and the menu bar panel. The panel is the whole Mac app, so it also offers Quit.
struct CantOpenMemories: View {
    var offersQuit = false

    var body: some View {
        ContentUnavailableView {
            Label {
                Text("Mindrop can’t open your memories")
            } icon: {
                // The memories drawer of a cabinet is pulled, sticks and stays askew.
                MindropAnimation(name: "cant-open", stillFrame: 143)
            }
        } description: {
            Text("Try closing Mindrop and opening it again.")
        } actions: {
            #if os(macOS)
            if offersQuit {
                // Without this there is no way to close the panel's app.
                Button("Quit Mindrop") { NSApp.terminate(nil) }
                    .keyboardShortcut("q", modifiers: .command)
            }
            #endif
        }
    }
}
