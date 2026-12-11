import SwiftUI

/// `ContentUnavailableView.search` with Mindrop's magnifier: the system view's words, its own
/// symbol replaced by the animation (the system view takes no other image).
struct NoSearchResults: View {
    let query: String

    var body: some View {
        ContentUnavailableView {
            Label {
                Text("No Results for “\(query)”")
            } icon: {
                // The magnifier looks left and right, then a question mark shows in its lens.
                MindropAnimation(name: "no-results", stillFrame: 131)
            }
        } description: {
            Text("Check the spelling or try a new search.")
        }
    }
}
