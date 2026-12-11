#if os(iOS) || os(macOS)
import MindropCore
import MindropDomain
import SwiftUI

public extension View {
    /// Asks Replace or Keep Both while `saving` waits on a keyword already in use. Shared by
    /// the app's editor and Save to Mindrop, so both ask in the same words.
    func replaceKeywordDialog(
        for saving: NewMemorySaving,
        onAnswer: @escaping (NewMemorySaving.Answer) -> Void
    ) -> some View {
        modifier(ReplaceKeywordDialog(saving: saving, onAnswer: onAnswer))
    }
}

private struct ReplaceKeywordDialog: ViewModifier {
    let saving: NewMemorySaving
    let onAnswer: (NewMemorySaving.Answer) -> Void

    func body(content: Content) -> some View {
        content.confirmationDialog(
            Text("“\(saving.match?.keyword ?? "")” is already saved", bundle: .module),
            // Each button ends the question itself: the binding is set to false as the dialog
            // closes, which can come before a button's action, so it must not cancel.
            isPresented: Binding(get: { saving.match != nil }, set: { _ in }),
            titleVisibility: .visible
        ) {
            Button { answer(.replace) } label: { Text("Replace", bundle: .module) }
            Button { answer(.keepBoth) } label: { Text("Keep Both", bundle: .module) }
            // The system's own Cancel, translated everywhere. The package also builds for
            // macOS 15, where no app of ours runs: the fallback is never shown.
            if #available(macOS 26.0, *) {
                Button(role: .cancel) { saving.cancel() }
            } else {
                Button(role: .cancel) { saving.cancel() } label: { Text(verbatim: "Cancel") }
            }
        } message: {
            Text("Replace updates the saved memory and keeps its current details under Previous.", bundle: .module)
        }
    }

    private func answer(_ choice: NewMemorySaving.Choice) {
        if let answer = saving.answer(choice) { onAnswer(answer) }
    }
}
#endif
