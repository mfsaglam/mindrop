import AppIntents
import Foundation
import MindropIntents
import MindropTheme
import MindropWidgetData
import SwiftUI
import WidgetKit

struct HomeScreenStackWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: StackWidgetSnapshot.homeScreenKind,
            intent: ConfigureHomeScreenWidget.self,
            provider: HomeScreenStackProvider()
        ) { entry in
            HomeScreenStackContent(records: entry.records, folder: entry.folder, liveCount: entry.liveCount)
                .widgetURL(entry.widgetURL)
                .containerBackground(for: .widget) { HomeScreenStackBackground(theme: entry.theme) }
                .environment(\.mindropTheme, entry.theme)
                .environment(\.stackWidgetDate, entry.date)
                .environment(\.stackWidgetCopiedID, entry.copiedID)
        }
        .configurationDisplayName("Stack")
        .description("Keep memories from your Stack or a folder on the Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
    }
}

/// What a folder widget shows besides its records.
private enum ShownFolder {
    case folder(FolderWidgetSnapshot.Folder)
    /// The folder chosen was deleted, or Mindrop has not written the folders yet.
    case missing
}

extension Optional<ShownFolder> {
    /// Memories of the folder past the snapshot's limit; none for the Stack.
    var moreCount: Int {
        if case .folder(let folder) = self { folder.moreCount } else { 0 }
    }
}

private struct HomeScreenStackEntry: TimelineEntry {
    let date: Date
    let records: [StackWidgetSnapshot.Record]
    /// Nil when the widget shows the Stack.
    var folder: ShownFolder? = nil
    /// Memories alive in all, to mark those left out; nil in the gallery's examples.
    var liveCount: Int?
    /// Raises the widget in a Smart Stack while a memory it shows is about to expire.
    var relevance: TimelineEntryRelevance?
    /// The memory just copied from this widget (`StackWidgetCopyMark`).
    var copiedID: UUID?
    /// Read with the records, so a theme chosen in Mindrop shows at the next reload.
    var theme = ThemeSetting.current

    var widgetURL: URL {
        switch folder {
        case nil: StackWidgetSnapshot.widgetURL(for: records)
        case .folder(let folder): folder.widgetURL(for: records)
        case .missing: StackWidgetSnapshot.stackURL
        }
    }
}

private struct HomeScreenStackProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> HomeScreenStackEntry {
        HomeScreenStackEntry(date: .now, records: examples(for: StackWidgetSize(context.family)))
    }

    func snapshot(for configuration: ConfigureHomeScreenWidget, in context: Context) async -> HomeScreenStackEntry {
        recordDisplaySize(context)
        let now = Date.now
        let layout = StackWidgetSize(context.family)
        if context.isPreview { return HomeScreenStackEntry(date: now, records: examples(for: layout)) }
        let (stack, folder) = shown(configuration)
        return HomeScreenStackEntry(
            date: now, records: stack.visibleRecords(at: now, capacity: layout.capacity), folder: folder,
            liveCount: stack.liveCount(at: now) + folder.moreCount
        )
    }

    func timeline(for configuration: ConfigureHomeScreenWidget, in context: Context) async -> Timeline<HomeScreenStackEntry> {
        recordDisplaySize(context)
        let layout = StackWidgetSize(context.family)
        let (stack, folder) = shown(configuration)
        let timeline = stack.displayTimeline(
            startingAt: .now, capacity: layout.capacity,
            copied: StackWidgetCopyMark.read(from: StackWidgetCopyMark.fileURL),
            uncounted: folder.moreCount
        )
        return Timeline(
            entries: timeline.frames.map {
                HomeScreenStackEntry(
                    date: $0.date, records: $0.records, folder: folder, liveCount: $0.liveCount,
                    relevance: .init(score: $0.relevance), copiedID: $0.copiedID
                )
            },
            policy: timeline.refreshAt.map { .after($0) } ?? .never
        )
    }

    /// The records the configuration asks for, laid out as a Stack, and the folder they
    /// come from, if any.
    private func shown(_ configuration: ConfigureHomeScreenWidget) -> (StackWidgetSnapshot, ShownFolder?) {
        guard let folderID = configuration.source?.folderID else { return (StackWidgetSnapshot.stored(), nil) }
        guard let folder = FolderWidgetSnapshot.read(from: FolderWidgetSnapshot.fileURL)?.folder(folderID) else {
            return (StackWidgetSnapshot(records: []), .missing)
        }
        return (folder.stack, .folder(folder))
    }

    /// Tells Mindrop this device's real size for the family, so the Stack's preview is drawn
    /// at it. The gallery's previews count: opening it once teaches every size.
    private func recordDisplaySize(_ context: Context) {
        let url = StackWidgetDisplaySizes.fileURL
        let sizes = StackWidgetDisplaySizes.read(from: url)
        let updated = sizes.recording(
            StackWidgetSize(context.family),
            width: context.displaySize.width, height: context.displaySize.height
        )
        if updated != sizes { try? updated.write(to: url) }
    }


    private func examples(for layout: StackWidgetSize) -> [StackWidgetSnapshot.Record] {
        typealias Record = StackWidgetSnapshot.Record
        let parking = Record(keyword: String(localized: "Parking"), value: "B2 · 147")
        if layout == .small { return [parking] }

        let gate = Record(keyword: String(localized: "Departure Gate"), value: "C24")
        let seat = Record(keyword: String(localized: "Seat"), value: "18A")
        let room = Record(keyword: String(localized: "Room"), value: "412")
        let ink = Record(keyword: String(localized: "Printer Ink"), value: "305XL")
        let shoes = Record(keyword: String(localized: "Shoe Size"), value: "EU 42")
        if layout == .medium { return [gate, seat, parking, room, ink, shoes] }

        let records: [Record] = [
            .init(keyword: parking.keyword, value: String(localized: "B2 · Blue zone\nBy the elevator · 147")),
            gate, seat, room,
            .init(keyword: String(localized: "Locker"), value: "B17"),
            .init(keyword: String(localized: "Meeting"), value: "09:30"),
            ink, shoes,
            .init(keyword: String(localized: "Train Platform"), value: "4"),
            .init(keyword: String(localized: "Baggage Belt"), value: "6"),
            .init(keyword: String(localized: "Reserved Table"), value: "12"),
            .init(keyword: String(localized: "Adapter"), value: "USB-C"),
        ]
        return Array(records.prefix(layout.capacity))
    }
}

private struct HomeScreenStackContent: View {
    let records: [StackWidgetSnapshot.Record]
    /// Nil for the Stack. A folder widget has no New Memory button: it would add to the
    /// Stack, not to the folder.
    let folder: ShownFolder?
    let liveCount: Int?

    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetContentMargins) private var contentMargins

    var body: some View {
        if let first = records.first {
            let layout = StackWidgetSize(family)
            let hidden = liveCount.map { layout.hiddenCount(reading: records, liveCount: $0) } ?? 0
            populatedLayout(layout, first: first, hiddenCount: hidden)
                .privacySensitive()
                .overlay(alignment: .topTrailing) {
                    if folder == nil { NewMemoryButton() }
                }
                .overlay(alignment: .bottomTrailing) {
                    // Left of the last memory's copy button, on its centre line.
                    if hidden > 0 {
                        StackWidgetHiddenMark(count: hidden, font: .system(size: 12, weight: .semibold))
                            .frame(height: StackWidgetCopyButton.size)
                            .padding(.trailing, StackWidgetGrid.inset + StackWidgetCopyButton.size)
                            .padding(.bottom, StackWidgetGrid.inset)
                    }
                }
        } else {
            VStack(alignment: .leading, spacing: 5) {
                switch folder {
                case nil:
                    Label("Stack is Empty", systemImage: "square.stack")
                        .font(.headline)
                    Text("Choose Memories")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                case .folder(let folder):
                    Label(folder.name, systemImage: "folder")
                        .font(.headline)
                    Text("No Memories")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                case .missing:
                    Label("Folder Not Found", systemImage: "folder")
                        .font(.headline)
                    Text("Edit the widget to choose another.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
            }
            .lineLimit(2)
            .accessibilityElement(children: .combine)
            .padding(contentMargins)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func populatedLayout(_ layout: StackWidgetSize, first: StackWidgetSnapshot.Record, hiddenCount: Int) -> some View {
        if layout == .small {
            StackWidgetSingleRecord(
                record: first, reservesTopTrailingCorner: folder == nil, reservesCopyButton: first.id != nil,
                reservesHiddenMark: hiddenCount > 0
            )
            .padding(contentMargins)
            .overlay(alignment: .bottomTrailing) {
                if let id = first.id { StackWidgetCopyButton(id: id).padding(StackWidgetGrid.inset) }
            }
        } else {
            StackWidgetGrid(
                records: records,
                fillsAvailableHeight: true,
                rowCount: layout.rowCount,
                columnCount: layout.columnCount,
                reservesTopTrailingCorner: folder == nil,
                linksRecords: true,
                reservesHiddenMark: hiddenCount > 0
            )
        }
    }
}

/// The theme's gradient, in its light or dark colours as the Home Screen is.
private struct HomeScreenStackBackground: View {
    let theme: Theme
    @Environment(\.colorScheme) private var colorScheme

    var body: some View {
        StackWidgetGrid.background(theme, in: colorScheme)
    }
}

/// The plus in the widget's top-right corner: it opens Mindrop on a blank editor with Show
/// in Stack on (`NewStackMemoryIntent`), while the rest of the widget opens the Stack. Small,
/// so the values are seen first, but bright enough not to read as disabled: the keywords'
/// colour (light cobalt on the dark widget, cobalt on the light one) on a faint disc of
/// it. The first row's corner tile keeps clear of it (`reservesTopTrailingCorner`).
private struct NewMemoryButton: View {
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        Button(intent: NewStackMemoryIntent()) {
            Image(systemName: "plus")
                .font(.system(size: 13, weight: .bold))
                .foregroundStyle(renderingMode == .fullColor ? AnyShapeStyle(.themeKeyword) : AnyShapeStyle(.primary))
                .widgetAccentable()
                .frame(width: 26, height: 26)
                .background {
                    Circle().fill(renderingMode == .fullColor
                        ? AnyShapeStyle(.themeKeyword.opacity(0.2))
                        : AnyShapeStyle(.primary.opacity(0.14)))
                }
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(3)
        .accessibilityLabel(Text("New Memory"))
    }
}
