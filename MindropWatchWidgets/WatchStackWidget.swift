import Foundation
import MindropWidgetData
import SwiftUI
import WidgetKit

@main
struct WatchStackWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: StackWidgetSnapshot.watchKind, provider: WatchStackProvider()) { entry in
            if #available(watchOS 10, *) {
                WatchStackWidgetContent(records: entry.records, date: entry.date)
                    .widgetURL(StackWidgetSnapshot.stackURL)
                    .containerBackground(for: .widget) {
                        LinearGradient(
                            colors: [Color(.stackPreviewTop), Color(.stackPreviewBottom)],
                            startPoint: .topLeading, endPoint: .bottomTrailing
                        )
                    }
            } else {
                WatchStackWidgetContent(records: entry.records, date: entry.date)
                    .widgetURL(StackWidgetSnapshot.stackURL)
            }
        }
        .configurationDisplayName("Stack")
        .description("See memories from your Stack on your Apple Watch.")
        .supportedFamilies([.accessoryRectangular, .accessoryInline, .accessoryCircular, .accessoryCorner])
    }
}

private struct WatchStackEntry: TimelineEntry {
    let date: Date
    let records: [StackWidgetSnapshot.Record]
    /// Raises the widget in a Smart Stack while a memory it shows is about to expire.
    var relevance: TimelineEntryRelevance?
}

private struct WatchStackProvider: TimelineProvider {
    /// Two records in the rectangle, one above the time, and enough for the circle and
    /// the corner to find a short value (`StackWidgetGlance`).
    private func capacity(_ family: WidgetFamily) -> Int {
        switch family {
        case .accessoryInline: 1
        case .accessoryCircular, .accessoryCorner: StackWidgetGlance.circularCapacity
        default: 2
        }
    }

    func placeholder(in context: Context) -> WatchStackEntry {
        WatchStackEntry(date: .now, records: [
            .init(keyword: String(localized: "Departure Gate"), value: "C24"),
            .init(keyword: String(localized: "Seat"), value: "18A"),
        ])
    }

    func getSnapshot(in context: Context, completion: @escaping (WatchStackEntry) -> Void) {
        if context.isPreview {
            completion(placeholder(in: context))
        } else {
            let now = Date.now
            completion(WatchStackEntry(date: now, records: snapshot.visibleRecords(at: now, capacity: capacity(context.family))))
        }
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<WatchStackEntry>) -> Void) {
        let timeline = snapshot.displayTimeline(startingAt: .now, capacity: capacity(context.family))
        completion(Timeline(
            entries: timeline.frames.map { WatchStackEntry(date: $0.date, records: $0.records, relevance: .init(score: $0.relevance)) },
            policy: timeline.refreshAt.map { .after($0) } ?? .never
        ))
    }

    private var snapshot: StackWidgetSnapshot {
        StackWidgetSnapshot.read(from: StackWidgetSnapshot.fileURL) ?? StackWidgetSnapshot(records: [])
    }
}

private struct WatchStackWidgetContent: View {
    let records: [StackWidgetSnapshot.Record]
    /// The moment the entry is drawn for: a record in its last day counts down from it.
    let date: Date

    @Environment(\.showsWidgetContainerBackground) private var showsBackground
    @Environment(\.widgetFamily) private var family

    var body: some View {
        switch family {
        case .accessoryInline:
            if let first = records.first {
                Text(StackWidgetGlance.inline(first)).privacySensitive()
            } else {
                Label("Stack is Empty", systemImage: "square.stack")
            }
        case .accessoryCircular:
            WatchGlanceCircle(circular: StackWidgetGlance.circular(records))
        case .accessoryCorner:
            WatchGlanceCorner(circular: StackWidgetGlance.circular(records))
        default:
            rectangle
        }
    }

    private var showsTwoRecords: Bool {
        if #available(watchOS 10, *) { return showsBackground && records.count > 1 }
        return false
    }

    private var rectangle: some View {
        Group {
            if let first = records.first {
                VStack(alignment: .leading, spacing: 2) {
                    field(first, emphasized: !showsTwoRecords)
                    if showsTwoRecords { field(records[1], emphasized: false) }
                }
                .privacySensitive()
            } else {
                VStack(alignment: .leading, spacing: 2) {
                    Label("Stack", systemImage: "square.stack")
                        .font(.headline)
                    Text("Stack is Empty")
                        .font(.caption2)
                        .foregroundStyle(.secondary)
                }
                .lineLimit(1)
            }
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .leading)
    }

    private func field(_ record: StackWidgetSnapshot.Record, emphasized: Bool) -> some View {
        VStack(alignment: .leading, spacing: 0) {
            let countdown = record.countdown(at: date)
            if !record.keyword.isEmpty || countdown != nil {
                HStack(spacing: 4) {
                    if !record.keyword.isEmpty {
                        Text(record.keyword).layoutPriority(1)
                    }
                    if let countdown {
                        Text(timerInterval: countdown, countsDown: true)
                            .monospacedDigit()
                            .multilineTextAlignment(.trailing)
                            .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                }
                .font(.caption2.weight(.medium))
                .foregroundStyle(.secondary)
                .lineLimit(1)
            }
            Text(record.value)
                .font(emphasized ? .title2.bold() : .headline)
                .monospacedDigit()
                .lineLimit(emphasized ? 2 : 1)
                .minimumScaleFactor(0.75)
        }
        .accessibilityElement(children: .combine)
    }
}

/// One short value in a circle, else the Stack's symbol (`StackWidgetGlance`).
private struct WatchGlanceCircle: View {
    let circular: StackWidgetGlance.Circular

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            if case .value(let record, let text) = circular {
                VStack(spacing: 0) {
                    Text(text)
                        .font(.system(size: 18, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.5)
                        .widgetAccentable()
                    if !record.keyword.isEmpty {
                        Text(record.keyword)
                            .font(.system(size: 8, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                .padding(.horizontal, 4)
                .privacySensitive()
                .accessibilityElement(children: .combine)
            } else {
                Image(systemName: "square.stack")
                    .font(.system(size: 18, weight: .semibold))
                    .widgetAccentable()
                    .accessibilityLabel(Text("Stack"))
            }
        }
    }
}

/// The watch face's corner: a short value, its keyword on the curve.
private struct WatchGlanceCorner: View {
    let circular: StackWidgetGlance.Circular

    var body: some View {
        if case .value(let record, let text) = circular {
            Text(text)
                .font(.system(size: 20, weight: .bold, design: .rounded))
                .monospacedDigit()
                .minimumScaleFactor(0.5)
                .widgetAccentable()
                .privacySensitive()
                .widgetLabel(record.keyword)
        } else {
            Image(systemName: "square.stack")
                .font(.system(size: 20, weight: .semibold))
                .widgetAccentable()
                .widgetLabel { Text("Stack") }
        }
    }
}
