import MindropCore
import MindropDomain
import SwiftUI

/// "Expires tomorrow" for a temporary memory, "Deleted for good in 6 days" for an expired
/// one, nothing for a memory kept forever. Shared by the list and the detail screen.
///
/// Compact, for a narrow card: the symbol and the time alone ("in 3 hr"), with the full
/// sentence for VoiceOver.
struct ExpiryText: View {
    private let memory: Memory
    private let isExpired: Bool
    private let isCompact: Bool

    init?(memory: Memory, now: Date = .now, isCompact: Bool = false) {
        guard memory.expiresAt != nil else { return nil }
        self.memory = memory
        self.isCompact = isCompact
        isExpired = memory.isExpired(at: now)
    }

    var body: some View {
        if isCompact {
            HStack(spacing: 3) {
                Image(systemName: isExpired ? "trash" : "timer")
                if let date = isExpired ? memory.deletionDate : memory.expiresAt {
                    Text(date, format: .relative(presentation: .numeric, unitsStyle: .abbreviated))
                }
            }
            .lineLimit(1)
            .accessibilityElement(children: .ignore)
            .accessibilityLabel(sentence)
        } else {
            HStack(spacing: 4) {
                Image(systemName: isExpired ? "trash" : "timer")
                sentence
            }
        }
    }

    private var sentence: Text {
        if isExpired, let deletion = memory.deletionDate {
            Text("Deleted for good \(deletion, format: .relative(presentation: .named))")
        } else if let expiry = memory.expiresAt {
            Text("Expires \(expiry, format: .relative(presentation: .named))")
        } else {
            Text(verbatim: "")
        }
    }
}
