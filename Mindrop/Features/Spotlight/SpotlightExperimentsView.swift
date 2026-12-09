#if DEBUG
import MindropCore
import MindropDomain
import SwiftUI

/// Settles on a real iPhone what the simulator cannot show, since its Spotlight drops every
/// third-party item. Each choice reindexes everything, then search in Spotlight to see.
/// Debug builds only, so it is in English and not translated.
struct SpotlightExperimentsView: View {
    let repository: MemoryRepository
    let session: MindropSession

    @State private var options = SpotlightOptions.current
    @State private var check: SpotlightCheck?
    @State private var isWorking = false
    @State private var couldNotCheck = false
    @State private var events: [SpotlightEventLog.Entry] = []
    @State private var observedKeyword = ""
    @Environment(\.scenePhase) private var scenePhase

    var body: some View {
        Form {
            Section {
                LabeledContent {
                    if isWorking {
                        ProgressView()
                    } else if couldNotCheck {
                        Text(verbatim: "Couldn’t ask")
                    } else if let check {
                        Text(verbatim: "\(check.expected - check.repaired) of \(check.expected)")
                    } else {
                        Text(verbatim: "–")
                    }
                } label: {
                    Text(verbatim: "Already in Spotlight")
                }
                if let check, check.repaired > 0 || check.removed > 0 {
                    Text(verbatim: "Put back \(check.repaired), removed \(check.removed).")
                        .foregroundStyle(.secondary)
                }
                Button { run { await runCheck() } } label: { Text(verbatim: "Check Now") }
                Button { run { await repository.reindexSpotlight() } } label: { Text(verbatim: "Reindex Everything") }
                Button(role: .destructive) {
                    run { await repository.simulateLostSpotlightIndex() }
                } label: {
                    Text(verbatim: "Empty Spotlight, as After a Restore")
                }
            } header: {
                Text(verbatim: "Index")
            } footer: {
                Text(verbatim: "Asks Spotlight what it holds for Mindrop and puts back whatever is missing or out of date. Runs by itself at every launch. To see it work: empty Spotlight, search a keyword in Spotlight (nothing), then Check Now and search again.")
            }

            Section {
                Toggle(isOn: $options.showsCategoryIcon) { Text(verbatim: "Category Icons (shipped)") }
                    .themeTint()
                Toggle(isOn: $options.offersCall) { Text(verbatim: "Call Button (shipped)") }
                    .themeTint()
                Toggle(isOn: $options.offersDirections) { Text(verbatim: "Directions Button") }
                    .themeTint()
                Toggle(isOn: $options.associatesEntity) { Text(verbatim: "App Entity and Priority") }
                    .themeTint()
                if #available(iOS 27.0, macOS 27.0, *) {
                    Toggle(isOn: $options.associatesNoteEntity) { Text(verbatim: "As a Note (iOS 27 Experiment)") }
                        .themeTint()
                }
            } footer: {
                Text(verbatim: "Icons: each result shows its category's icon, with Mindrop's as a badge. Call: a phone number in a Contacts or Family & People memory. Directions: a place's coordinates, found through Apple Maps, so the address leaves the device. Neither button for sensitive memories. iOS may only draw the buttons after a restart. App Entity: each item carries a memory entity with a priority, Stack 200–300, used 21–101, the rest 1, for Spotlight's Top Hit. Not shipped: on device it did not change the Top Hit, and it took the icon and the tap away. As a Note: the entity declared with App Intents' notes schema, in place of the plain one, to see whether the Top Hit becomes a card like Notes' own. The value is the note's name, the keyword its content, the Stack pinned.")
            }

            Section {
                TextField(text: $observedKeyword) { Text(verbatim: "Keyword you searched") }
                    .autocorrectionDisabled()
                HStack {
                    Button { observe(topHit: true) } label: { Text(verbatim: "Was Top Hit") }
                    Spacer()
                    Button { observe(topHit: false) } label: { Text(verbatim: "Not Top Hit") }
                }
                .buttonStyle(.borderless)
                .disabled(observedKeyword.trimmingCharacters(in: .whitespaces).isEmpty)
            } header: {
                Text(verbatim: "Top Hit Observation")
            } footer: {
                Text(verbatim: "Search a keyword in Spotlight, note whether Mindrop's result was the big card at the top, and record it here. It goes into the log below, between what Mindrop indexed and how the result opened.")
            }

            Section {
                if events.isEmpty {
                    Text(verbatim: "Nothing logged yet.")
                        .foregroundStyle(.secondary)
                } else {
                    ForEach(events) { entry in
                        VStack(alignment: .leading, spacing: 2) {
                            Text(entry.date, format: .dateTime.hour().minute().second())
                                .font(.caption.monospacedDigit())
                                .foregroundStyle(.secondary)
                            Text(verbatim: entry.message)
                                .font(.footnote)
                        }
                    }
                }
            } header: {
                HStack {
                    Text(verbatim: "Spotlight Log")
                    Spacer()
                    Button { reloadEvents() } label: { Text(verbatim: "Refresh") }
                    ShareLink(item: eventsText) { Text(verbatim: "Share") }
                        .disabled(events.isEmpty)
                    Button(role: .destructive) {
                        SpotlightEventLog.shared?.clear()
                        reloadEvents()
                    } label: {
                        Text(verbatim: "Clear")
                    }
                }
                .textCase(nil)
            } footer: {
                Text(verbatim: "Newest first, the last 300. What was indexed, with or without the app entity and at which priority; what the share extension left for the app; uses; and how each Spotlight result opened: through the app entity (OpenMemoryIntent) or the Spotlight item (CSSearchableItemActionType).")
            }

            Section {
                if let activity = session.lastSpotlightActivity {
                    LabeledContent { Text(verbatim: activity.type) } label: { Text(verbatim: "Type") }
                    ForEach(activity.keys, id: \.self) { key in
                        Text(verbatim: key)
                            .font(.footnote.monospaced())
                    }
                } else {
                    Text(verbatim: "Nothing opened from Spotlight since launch.")
                        .foregroundStyle(.secondary)
                }
            } header: {
                Text(verbatim: "Last Opened from Spotlight")
            } footer: {
                Text(verbatim: "Search in Spotlight, tap a Mindrop result, come back here. If kCSSearchQueryString is listed, Spotlight passes what was typed and the memory opens with it marked.")
            }
        }
        .navigationTitle(Text(verbatim: "Spotlight Experiments"))
        .inlineNavigationTitle()
        .disabled(isWorking)
        .onChange(of: options) {
            SpotlightOptions.setCurrent(options)
            run { await repository.reindexSpotlight() }
        }
        .task { await runCheck() }
        .task(id: scenePhase) { reloadEvents() }
    }

    private var eventsText: String {
        events.map { "\($0.date.formatted(.iso8601)) \($0.message)" }.joined(separator: "\n")
    }

    private func reloadEvents() {
        events = SpotlightEventLog.shared?.entries ?? []
    }

    private func observe(topHit: Bool) {
        let keyword = observedKeyword.trimmingCharacters(in: .whitespaces)
        SpotlightEventLog.shared?.add("Observed: “\(keyword)” \(topHit ? "was" : "was not") the Top Hit")
        observedKeyword = ""
        reloadEvents()
    }

    private func runCheck() async {
        let result = await repository.checkSpotlight()
        couldNotCheck = result == nil
        check = result
    }

    private func run(_ work: @escaping @MainActor () async -> Void) {
        isWorking = true
        Task {
            await work()
            isWorking = false
            reloadEvents()
        }
    }
}
#endif
