import MindropDomain
import SwiftUI

/// A change in a memory's history other than its value: "Keyword: gate → my gate",
/// "Expiry: Forever → 18 Dec 2026". It only tells; it has nothing to copy or restore.
struct HistoryEditRow: View {
    let edit: MemoryEdit

    var body: some View {
        VStack(alignment: .leading, spacing: 2) {
            description
                .lineLimit(2)
                .foregroundStyle(.primary)
            Text("Changed \(edit.changedAt, format: .relative(presentation: .named))")
                .font(.caption)
                .foregroundStyle(.secondary)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    private var description: Text {
        switch edit.kind {
        case .keyword(let from, let to):
            if from.isEmpty { return Text("Keyword added: \(to)") }
            if to.isEmpty { return Text("Keyword removed: \(from)") }
            return Text("Keyword: \(from) → \(to)")
        case .expiry(let from, let to):
            return Text("Expiry: \(Self.expiry(from)) → \(Self.expiry(to))")
        }
    }

    private static func expiry(_ date: Date?) -> String {
        guard let date else { return String(localized: "Forever") }
        return date.formatted(date: .abbreviated, time: .omitted)
    }
}
