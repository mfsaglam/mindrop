import AppIntents
import Foundation
import MindropIntents
import MindropWidgetData
import SwiftUI
import WidgetKit

/// The Stack in the Lock Screen's smallest places: the line above the clock ("C24 · gate")
/// and a circle with one short value. Rules in `StackWidgetGlance`.
struct LockScreenGlanceWidget: Widget {
    var body: some WidgetConfiguration {
        StaticConfiguration(kind: StackWidgetSnapshot.glanceKind, provider: GlanceProvider()) { entry in
            GlanceContent(records: entry.records)
                .containerBackground(.clear, for: .widget)
        }
        .configurationDisplayName("Stack at a Glance")
        .description("The top of your Stack above the clock, or one short value in a circle.")
        .supportedFamilies([.accessoryInline, .accessoryCircular])
    }
}

private struct GlanceEntry: TimelineEntry {
    let date: Date
    let records: [StackWidgetSnapshot.Record]
    /// Raises the widget in a Smart Stack while a memory it shows is about to expire.
    var relevance: TimelineEntryRelevance?
}

private struct GlanceProvider: TimelineProvider {
    func placeholder(in context: Context) -> GlanceEntry {
        GlanceEntry(date: .now, records: [.init(keyword: String(localized: "Departure Gate"), value: "C24")])
    }

    func getSnapshot(in context: Context, completion: @escaping (GlanceEntry) -> Void) {
        if context.isPreview { return completion(placeholder(in: context)) }
        let now = Date.now
        completion(GlanceEntry(date: now, records: snapshot.visibleRecords(at: now, capacity: capacity(context.family))))
    }

    func getTimeline(in context: Context, completion: @escaping (Timeline<GlanceEntry>) -> Void) {
        let timeline = snapshot.displayTimeline(startingAt: .now, capacity: capacity(context.family))
        completion(Timeline(
            entries: timeline.frames.map { GlanceEntry(date: $0.date, records: $0.records, relevance: .init(score: $0.relevance)) },
            policy: timeline.refreshAt.map { .after($0) } ?? .never
        ))
    }

    private func capacity(_ family: WidgetFamily) -> Int {
        family == .accessoryInline ? 1 : StackWidgetGlance.circularCapacity
    }

    private var snapshot: StackWidgetSnapshot {
        StackWidgetSnapshot.read(from: StackWidgetSnapshot.fileURL) ?? StackWidgetSnapshot(records: [])
    }
}

private struct GlanceContent: View {
    let records: [StackWidgetSnapshot.Record]

    @Environment(\.widgetFamily) private var family

    var body: some View {
        if family == .accessoryInline {
            if let first = records.first {
                Text(StackWidgetGlance.inline(first))
                    .privacySensitive()
                    .widgetURL(first.url)
            } else {
                Label("Stack is Empty", systemImage: "square.stack")
                    .widgetURL(StackWidgetSnapshot.stackURL)
            }
        } else {
            let circular = StackWidgetGlance.circular(records)
            GlanceCircle(circular: circular)
                .widgetURL(StackWidgetGlance.url(for: circular))
        }
    }
}

private struct GlanceCircle: View {
    let circular: StackWidgetGlance.Circular

    var body: some View {
        ZStack {
            AccessoryWidgetBackground()
            switch circular {
            case .value(let record, let text):
                VStack(spacing: 0) {
                    Text(text)
                        .font(.system(size: 20, weight: .bold, design: .rounded))
                        .monospacedDigit()
                        .minimumScaleFactor(0.5)
                        .widgetAccentable()
                    if !record.keyword.isEmpty {
                        Text(record.keyword)
                            .font(.system(size: 9, weight: .medium))
                            .foregroundStyle(.secondary)
                    }
                }
                .lineLimit(1)
                .padding(.horizontal, 5)
                .privacySensitive()
                .accessibilityElement(children: .combine)
            case .stack(let count):
                VStack(spacing: 1) {
                    Image(systemName: "square.stack")
                        .font(.system(size: 18, weight: .semibold))
                        .widgetAccentable()
                    Text(count, format: .number)
                        .font(.system(size: 11, weight: .semibold, design: .rounded))
                }
                .accessibilityElement(children: .ignore)
                .accessibilityLabel(Text("Stack"))
            case .empty:
                Button(intent: NewStackMemoryIntent()) {
                    Image(systemName: "plus")
                        .font(.system(size: 22, weight: .bold))
                        .widgetAccentable()
                        .frame(maxWidth: .infinity, maxHeight: .infinity)
                        .contentShape(.circle)
                }
                .buttonStyle(.plain)
                .accessibilityLabel(Text("New Memory"))
            }
        }
    }
}
