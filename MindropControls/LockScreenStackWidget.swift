import AppIntents
import Foundation
import MindropWidgetData
import SwiftUI
import WidgetKit

enum LockScreenStackLayout: String, AppEnum {
    case automatic, focus, stacked, sideBySide, priority, grid

    static let typeDisplayRepresentation = TypeDisplayRepresentation(name: "Layout")

    static let caseDisplayRepresentations: [Self: DisplayRepresentation] = [
        .automatic: "Automatic",
        .focus: "Single Focus",
        .stacked: "Stacked",
        .sideBySide: "Side by Side",
        .priority: "Priority",
        .grid: "Four-Item Grid",
    ]

    var capacity: Int {
        switch self {
        case .automatic: StackWidgetMosaic.capacity(rowCount: StackWidgetMosaic.lockScreenRowCount)
        case .focus: 1
        case .stacked, .sideBySide: 2
        case .priority: 3
        case .grid: 4
        }
    }
}

struct ConfigureLockScreenStack: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Stack"

    @Parameter(title: "Layout", default: .automatic)
    var layout: LockScreenStackLayout
}

struct LockScreenStackWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: StackWidgetSnapshot.lockScreenKind,
            intent: ConfigureLockScreenStack.self,
            provider: LockScreenStackProvider()
        ) { entry in
            LockScreenStackContent(records: entry.records, layout: entry.layout)
                .widgetURL(StackWidgetSnapshot.widgetURL(for: entry.records))
                .environment(\.stackWidgetDate, entry.date)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Stack")
        .description("See memories from your Stack on the Lock Screen.")
        .supportedFamilies([.accessoryRectangular])
        .contentMarginsDisabled()
    }
}

private struct LockScreenStackEntry: TimelineEntry {
    let date: Date
    let layout: LockScreenStackLayout
    let records: [StackWidgetSnapshot.Record]
    /// Raises the widget in a Smart Stack while a memory it shows is about to expire.
    var relevance: TimelineEntryRelevance?
}

private struct LockScreenStackProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LockScreenStackEntry {
        sampleEntry(layout: .automatic)
    }

    func snapshot(for configuration: ConfigureLockScreenStack, in context: Context) async -> LockScreenStackEntry {
        let layout = configuration.layout
        if context.isPreview { return sampleEntry(layout: layout) }
        let now = Date.now
        return LockScreenStackEntry(
            date: now, layout: layout, records: storedSnapshot().visibleRecords(at: now, capacity: layout.capacity)
        )
    }

    func timeline(for configuration: ConfigureLockScreenStack, in context: Context) async -> Timeline<LockScreenStackEntry> {
        let layout = configuration.layout
        let timeline = storedSnapshot().displayTimeline(startingAt: .now, capacity: layout.capacity)
        return Timeline(
            entries: timeline.frames.map { LockScreenStackEntry(date: $0.date, layout: layout, records: $0.records, relevance: .init(score: $0.relevance)) },
            policy: timeline.refreshAt.map { .after($0) } ?? .never
        )
    }

    private func storedSnapshot() -> StackWidgetSnapshot {
        StackWidgetSnapshot.read(from: StackWidgetSnapshot.fileURL) ?? StackWidgetSnapshot(records: [])
    }

    private func sampleEntry(layout: LockScreenStackLayout) -> LockScreenStackEntry {
        let examples: [StackWidgetSnapshot.Record] = [
            .init(keyword: String(localized: "Departure Gate"), value: "C24"),
            .init(keyword: String(localized: "Seat"), value: "18A"),
            .init(keyword: String(localized: "Room"), value: "412"),
            .init(keyword: String(localized: "Locker"), value: "B17"),
        ]
        // Three short values show Automatic at its largest: one row.
        let count = layout == .automatic ? 3 : layout.capacity
        return LockScreenStackEntry(date: .now, layout: layout, records: Array(examples.prefix(count)))
    }
}
