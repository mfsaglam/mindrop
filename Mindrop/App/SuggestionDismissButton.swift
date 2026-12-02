import SwiftUI

/// Shared trailing control for dismissing a suggestion and briefly offering undo.
struct SuggestionDismissButton: View {
    let undoDeadline: ContinuousClock.Instant?
    let onDismiss: () -> Void
    let onUndo: () -> Void
    let onExpire: () -> Void

    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    static func makeUndoDeadline() -> ContinuousClock.Instant {
        ContinuousClock().now.advanced(by: .seconds(5))
    }

    var body: some View {
        let canUndo = undoDeadline != nil
        let label: LocalizedStringKey = canUndo ? "Undo Dismissal" : "Dismiss Suggestions"
        Button {
            if let undoDeadline {
                if ContinuousClock().now < undoDeadline { onUndo() }
            } else {
                onDismiss()
            }
        } label: {
            Image(systemName: canUndo ? "arrow.uturn.backward" : "xmark")
                .font(.footnote.weight(.semibold))
                .contentTransition(.symbolEffect(.replace))
                .frame(width: 36, height: 36)
        }
        .buttonStyle(.glass)
        .buttonBorderShape(.circle)
        .accessibilityLabel(Text(label))
        .animation(reduceMotion ? nil : .easeInOut(duration: 0.22), value: canUndo)
        .task(id: undoDeadline) {
            guard let undoDeadline else { return }
            do {
                try await ContinuousClock().sleep(until: undoDeadline)
                try Task.checkCancellation()
            } catch {
                return
            }
            onExpire()
        }
    }
}
