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

    /// The same layout in the package, where its rules live (`LockScreenStackPlan`).
    var planLayout: LockScreenLayout { LockScreenLayout(rawValue: rawValue) ?? .automatic }

}

struct ConfigureLockScreenStack: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Stack"

    @Parameter(title: "Layout", default: .automatic)
    var layout: LockScreenStackLayout

    /// Off by default: values alone, as large as they fit. On, each value has its keyword
    /// beside it, except in the Grid.
    @Parameter(title: "Show Keywords", default: false)
    var showsKeywords: Bool
}

struct LockScreenStackWidget: Widget {
    var body: some WidgetConfiguration {
        AppIntentConfiguration(
            kind: StackWidgetSnapshot.lockScreenKind,
            intent: ConfigureLockScreenStack.self,
            provider: LockScreenStackProvider()
        ) { entry in
            LockScreenStackContent(
                records: entry.records, layout: entry.layout,
                showsKeywords: entry.showsKeywords, liveCount: entry.liveCount
            )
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
    var showsKeywords = false
    let records: [StackWidgetSnapshot.Record]
    /// Memories alive in all, to mark those left out; nil in the gallery's examples.
    var liveCount: Int?
    /// Raises the widget in a Smart Stack while a memory it shows is about to expire.
    var relevance: TimelineEntryRelevance?
}

private struct LockScreenStackProvider: AppIntentTimelineProvider {
    func placeholder(in context: Context) -> LockScreenStackEntry {
        sampleEntry(layout: .automatic)
    }

    func snapshot(for configuration: ConfigureLockScreenStack, in context: Context) async -> LockScreenStackEntry {
        let layout = configuration.layout
        let keywords = configuration.showsKeywords
        if context.isPreview { return sampleEntry(layout: layout, showsKeywords: keywords) }
        let now = Date.now
        let capacity = layout.planLayout.capacity(showingKeywords: keywords)
        let stack = StackWidgetSnapshot.stored()
        return LockScreenStackEntry(
            date: now, layout: layout, showsKeywords: keywords,
            records: stack.visibleRecords(at: now, capacity: capacity), liveCount: stack.liveCount(at: now)
        )
    }

    func timeline(for configuration: ConfigureLockScreenStack, in context: Context) async -> Timeline<LockScreenStackEntry> {
        let layout = configuration.layout
        let keywords = configuration.showsKeywords
        let capacity = layout.planLayout.capacity(showingKeywords: keywords)
        let timeline = StackWidgetSnapshot.stored().displayTimeline(startingAt: .now, capacity: capacity)
        return Timeline(
            entries: timeline.frames.map {
                LockScreenStackEntry(
                    date: $0.date, layout: layout, showsKeywords: keywords, records: $0.records,
                    liveCount: $0.liveCount, relevance: .init(score: $0.relevance)
                )
            },
            policy: timeline.refreshAt.map { .after($0) } ?? .never
        )
    }

    private func sampleEntry(layout: LockScreenStackLayout, showsKeywords: Bool = false) -> LockScreenStackEntry {
        let examples: [StackWidgetSnapshot.Record] = [
            .init(keyword: String(localized: "Departure Gate"), value: "C24"),
            .init(keyword: String(localized: "Seat"), value: "18A"),
            .init(keyword: String(localized: "Room"), value: "412"),
            .init(keyword: String(localized: "Locker"), value: "B17"),
        ]
        // Three short values show Automatic at its largest: one row.
        let count = layout == .automatic ? 3 : layout.planLayout.capacity
        return LockScreenStackEntry(
            date: .now, layout: layout, showsKeywords: showsKeywords, records: Array(examples.prefix(count))
        )
    }
}
