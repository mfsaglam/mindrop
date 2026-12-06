#if DEBUG
import SwiftUI

struct TMDBRequestLogView: View {
    let log: TMDBRequestLog = .shared

    var body: some View {
        List(log.entries) { entry in
            NavigationLink {
                TMDBRequestDetailView(log: log, id: entry.id)
                    .settingsBackButton()
            } label: {
                VStack(alignment: .leading, spacing: 4) {
                    Text(verbatim: entry.path)
                        .font(.body.monospaced())
                    HStack {
                        Text(verbatim: entry.summary)
                            .foregroundStyle(entry.response?.error == nil ? Color.secondary : .red)
                        Spacer()
                        Text(entry.date, format: .dateTime.hour().minute().second())
                            .foregroundStyle(.secondary)
                    }
                    .font(.caption)
                }
            }
        }
        .overlay {
            if log.entries.isEmpty {
                ContentUnavailableView {
                    Label { Text(verbatim: "No requests yet") } icon: { Image(systemName: "network") }
                } description: {
                    Text(verbatim: !TMDBClient.isEnabled
                         ? "Film and TV lookup is off: TMDBClient.isEnabled is false."
                         : TMDBClient.configured == nil
                         ? "Set MINDROP_TMDB_READ_TOKEN in your local Xcode Run scheme and relaunch."
                         : "Save a movie or TV title to see requests made during this launch.")
                }
            }
        }
        .navigationTitle(Text(verbatim: "TMDB Requests"))
        .inlineNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                Button(role: .destructive) { log.clear() } label: { Text(verbatim: "Clear Log") }
                    .disabled(log.entries.isEmpty)
            }
        }
    }
}

private struct TMDBRequestDetailView: View {
    let log: TMDBRequestLog
    let id: UUID

    var body: some View {
        if let entry = log.entries.first(where: { $0.id == id }) {
            List {
                Section {
                    block(entry.request)
                    Text(entry.date, format: .dateTime)
                        .foregroundStyle(.secondary)
                } header: {
                    Text(verbatim: "Request")
                }

                Section {
                    Text(verbatim: entry.summary)
                    if let error = entry.response?.error {
                        block(error)
                            .foregroundStyle(.red)
                    }
                    if let body = entry.response?.body, !body.isEmpty {
                        block(body)
                    }
                } header: {
                    Text(verbatim: "Response")
                }
            }
            .navigationTitle(Text(verbatim: entry.path))
            .inlineNavigationTitle()
        } else {
            ContentUnavailableView {
                Label { Text(verbatim: "Request unavailable") } icon: { Image(systemName: "network") }
            }
        }
    }

    private func block(_ text: String) -> some View {
        Text(verbatim: text)
            .font(.callout.monospaced())
            .textSelection(.enabled)
    }
}

private extension TMDBRequestLog.Entry {
    var summary: String {
        guard let response else { return "In progress" }
        let status = response.statusCode.map { "HTTP \($0)" } ?? "No HTTP response"
        let duration = response.duration.formatted(.units(allowed: [.seconds], width: .abbreviated, fractionalPart: .show(length: 2)))
        return "\(status) · \(duration)"
    }
}
#endif
