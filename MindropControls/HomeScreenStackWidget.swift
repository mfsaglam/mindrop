import Foundation
import MindropWidgetData
import SwiftUI
import WidgetKit

struct HomeScreenStackWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: StackWidgetSnapshot.homeScreenKind, provider: HomeScreenStackProvider()) { entry in
            HomeScreenStackContent(records: entry.records)
                .widgetURL(StackWidgetSnapshot.stackURL)
                .containerBackground(for: .widget) { StackWidgetGrid.background }
        }
        .configurationDisplayName("Stack")
        .description("Keep memories from your Stack on the Home Screen.")
        .supportedFamilies([.systemSmall, .systemMedium, .systemLarge, .systemExtraLarge])
        .contentMarginsDisabled()
    }
}

private enum HomeScreenStackLayout {
    case small, medium, large, extraLarge

    init(_ family: WidgetFamily) {
        switch family {
        case .systemSmall: self = .small
        case .systemLarge: self = .large
        case .systemExtraLarge: self = .extraLarge
        default: self = .medium
        }
    }

    /// Rows in each column of the mosaic.
    var rowCount: Int {
        switch self {
        case .small: 0
        case .medium: StackWidgetGrid.mediumRowCount
        case .large, .extraLarge: 4
        }
    }

    var columnCount: Int { self == .extraLarge ? 2 : 1 }

    /// The records the layout can show, all of them short; longer values take more room
    /// and leave the rest out.
    var capacity: Int {
        self == .small ? 1 : StackWidgetGrid.capacity(rowCount: rowCount, columnCount: columnCount)
    }
}

private struct HomeScreenStackEntry: TimelineEntry {
    let date: Date
    let records: [StackWidgetSnapshot.Record]
}

private struct HomeScreenStackProvider: TimelineProvider {
    func placeholder(in context: Context) -> HomeScreenStackEntry {
        HomeScreenStackEntry(date: .now, records: examples(for: HomeScreenStackLayout(context.family)))
    }

    func getSnapshot(in context: Context, completion: @escaping (HomeScreenStackEntry) -> Void) {
        let now = Date.now
        let layout = HomeScreenStackLayout(context.family)
        let records = context.isPreview
            ? examples(for: layout)
            : storedSnapshot().visibleRecords(at: now, capacity: layout.capacity)
        completion(HomeScreenStackEntry(date: now, records: records))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<HomeScreenStackEntry>) -> Void) {
        let layout = HomeScreenStackLayout(context.family)
        let timeline = storedSnapshot().displayTimeline(startingAt: .now, capacity: layout.capacity)
        completion(Timeline(
            entries: timeline.frames.map { HomeScreenStackEntry(date: $0.date, records: $0.records) },
            policy: timeline.refreshAt.map { .after($0) } ?? .never
        ))
    }

    private func storedSnapshot() -> StackWidgetSnapshot {
        StackWidgetSnapshot.read(from: StackWidgetSnapshot.fileURL) ?? StackWidgetSnapshot(records: [])
    }

    private func examples(for layout: HomeScreenStackLayout) -> [StackWidgetSnapshot.Record] {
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
    @Environment(\.widgetRenderingMode) private var renderingMode

    var body: some View {
        if let first = records.first {
            populatedLayout(HomeScreenStackLayout(family), first: first)
                .privacySensitive()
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
    private func populatedLayout(_ layout: HomeScreenStackLayout, first: StackWidgetSnapshot.Record) -> some View {
        if layout == .small {
            singleRecord(first)
                .padding(contentMargins)
                .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .topLeading)
        } else {
            StackWidgetGrid(
                records: records,
                fillsAvailableHeight: true,
                rowCount: layout.rowCount,
                columnCount: layout.columnCount
            )
        }
    }

    /// The Stack's first record alone: a short value as large as the widget allows, the
    /// first line of a long one large and the rest below it.
    private func singleRecord(_ record: StackWidgetSnapshot.Record) -> some View {
        let lines = record.value.split(maxSplits: 1, whereSeparator: \.isNewline)
        let firstLine = lines.first.map(String.init) ?? record.value
        let width = StackWidgetMosaic.Width(value: firstLine)
        return VStack(alignment: .leading, spacing: 4) {
            Text(record.keyword)
                .font(.subheadline.weight(.medium))
                .foregroundStyle(renderingMode == .fullColor ? Color(.stackWidgetAccent) : .secondary)
                .lineLimit(2)
            Spacer(minLength: 0)
            Text(firstLine)
                .font(singleValueFont(width))
                .monospacedDigit()
                .lineLimit(width == .full ? 4 : 1)
                .minimumScaleFactor(0.5)
            if lines.count > 1 {
                Text(String(lines[1]))
                    .font(.subheadline.weight(.semibold))
                    .monospacedDigit()
                    .lineLimit(3)
                    .minimumScaleFactor(0.85)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func singleValueFont(_ width: StackWidgetMosaic.Width) -> Font {
        switch width {
        case .third: .system(size: 60, weight: .bold)
        case .half: .system(size: 40, weight: .bold)
        case .full: .title2.bold()
        }
    }
}
