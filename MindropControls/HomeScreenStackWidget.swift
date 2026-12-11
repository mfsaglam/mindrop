import AppIntents
import Foundation
import MindropIntents
import MindropTheme
import MindropWidgetData
import SwiftUI
import WidgetKit

struct HomeScreenStackWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: StackWidgetSnapshot.homeScreenKind, provider: HomeScreenStackProvider()) { entry in
            HomeScreenStackContent(records: entry.records)
                .widgetURL(StackWidgetSnapshot.widgetURL(for: entry.records))
                .containerBackground(for: .widget) { HomeScreenStackBackground(theme: entry.theme) }
                .environment(\.mindropTheme, entry.theme)
                .environment(\.stackWidgetDate, entry.date)
                .environment(\.stackWidgetCopiedID, entry.copiedID)
        }
        .configurationDisplayName("Stack")
        .description("Keep memories from your Stack on the Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
    }
}

private struct HomeScreenStackEntry: TimelineEntry {
    let date: Date
    let records: [StackWidgetSnapshot.Record]
    /// Raises the widget in a Smart Stack while a memory it shows is about to expire.
    var relevance: TimelineEntryRelevance?
    /// The memory just copied from this widget (`StackWidgetCopyMark`).
    var copiedID: UUID?
    /// Read with the records, so a theme chosen in Mindrop shows at the next reload.
    var theme = ThemeSetting.current
}

private struct HomeScreenStackProvider: TimelineProvider {
    func placeholder(in context: Context) -> HomeScreenStackEntry {
        HomeScreenStackEntry(date: .now, records: examples(for: StackWidgetSize(context.family)))
    }

    func getSnapshot(in context: Context, completion: @escaping (HomeScreenStackEntry) -> Void) {
        recordDisplaySize(context)
        let now = Date.now
        let layout = StackWidgetSize(context.family)
        let records = context.isPreview
            ? examples(for: layout)
            : storedSnapshot().visibleRecords(at: now, capacity: layout.capacity)
        completion(HomeScreenStackEntry(date: now, records: records))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HomeScreenStackEntry>) -> Void) {
        recordDisplaySize(context)
        let layout = StackWidgetSize(context.family)
        let timeline = storedSnapshot().displayTimeline(
            startingAt: .now, capacity: layout.capacity,
            copied: StackWidgetCopyMark.read(from: StackWidgetCopyMark.fileURL)
        )
        completion(Timeline(
            entries: timeline.frames.map {
                HomeScreenStackEntry(
                    date: $0.date, records: $0.records,
                    relevance: .init(score: $0.relevance), copiedID: $0.copiedID
                )
            },
            policy: timeline.refreshAt.map { .after($0) } ?? .never
        ))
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

    private func storedSnapshot() -> StackWidgetSnapshot {
        StackWidgetSnapshot.read(from: StackWidgetSnapshot.fileURL) ?? StackWidgetSnapshot(records: [])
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

    @Environment(\.widgetFamily) private var family
    @Environment(\.widgetContentMargins) private var contentMargins

    var body: some View {
        if let first = records.first {
            populatedLayout(StackWidgetSize(family), first: first)
                .privacySensitive()
                .overlay(alignment: .topTrailing) { NewMemoryButton() }
        } else {
            VStack(alignment: .leading, spacing: 5) {
                Label("Stack is Empty", systemImage: "square.stack")
                    .font(.headline)
                Text("Choose Memories")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            .lineLimit(2)
            .accessibilityElement(children: .combine)
            .padding(contentMargins)
            .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
        }
    }

    @ViewBuilder
    private func populatedLayout(_ layout: StackWidgetSize, first: StackWidgetSnapshot.Record) -> some View {
        if layout == .small {
            StackWidgetSingleRecord(
                record: first, reservesTopTrailingCorner: true, reservesCopyButton: first.id != nil
            )
            .padding(contentMargins)
            .overlay(alignment: .bottomTrailing) {
                if let id = first.id { StackWidgetCopyButton(id: id).padding(4) }
            }
        } else {
            StackWidgetGrid(
                records: records,
                fillsAvailableHeight: true,
                rowCount: layout.rowCount,
                columnCount: layout.columnCount,
                reservesTopTrailingCorner: true,
                linksRecords: true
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
/// in Stack on (`NewStackMemoryIntent`), while the rest of the widget opens the Stack. It
/// sits over the corner of the first row, whose keyword stops short of it
/// (`reservesTopTrailingCorner`).
private struct NewMemoryButton: View {
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        Button(intent: NewStackMemoryIntent()) {
            Image(systemName: "plus")
                .font(.system(size: 14, weight: .bold))
                .foregroundStyle(renderingMode == .fullColor ? Color.white : Color.primary)
                .widgetAccentable()
                .frame(width: 30, height: 30)
                .background {
                    Circle().fill(renderingMode == .fullColor
                        ? AnyShapeStyle(.themeAccent)
                        : AnyShapeStyle(.primary.opacity(0.2)))
                }
                .frame(width: 44, height: 44)
                .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .padding(3)
        .accessibilityLabel(Text("New Memory"))
    }
}
