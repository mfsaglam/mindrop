import ActivityKit
import MindropTheme
import MindropWidgetData
import SwiftUI
import WidgetKit

/// One memory on the Lock Screen and in the Dynamic Island, started by the app
/// (`LiveMemoryCoordinator`). The value is the largest thing; the keyword sits above it and
/// a temporary memory counts down in its last day and shows its expiry date before that
/// (`ExpiryCountdown`). Tapping it opens the memory.
struct MemoryLiveActivity: Widget {
    var body: some WidgetConfiguration {
        ActivityConfiguration(for: MemoryActivityAttributes.self) { context in
            LockScreenMemoryView(state: context.state, isStale: context.isStale)
                .widgetURL(MemoryWidgetURL.memory(context.attributes.memoryID))
                .activityBackgroundTint(nil)
                .background { StackWidgetGrid.background(ThemeSetting.current, in: .dark) }
        } dynamicIsland: { context in
            let state = context.state
            return DynamicIsland {
                DynamicIslandExpandedRegion(.leading) {
                    Text(state.keyword)
                        .font(.subheadline.weight(.semibold))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                        .padding(.leading, 4)
                }
                DynamicIslandExpandedRegion(.trailing) {
                    ExpiryText(state: state, isStale: context.isStale)
                        .font(.subheadline.weight(.semibold))
                        .padding(.trailing, 4)
                }
                DynamicIslandExpandedRegion(.bottom) {
                    Text(state.value)
                        .font(.system(.title, design: .rounded).weight(.bold))
                        .lineLimit(2)
                        .minimumScaleFactor(0.5)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .padding(.horizontal, 4)
                }
            } compactLeading: {
                Image("mindrop.mark")
                    .foregroundStyle(.themeAccent)
            } compactTrailing: {
                Text(state.value)
                    .font(.caption.weight(.bold))
                    .lineLimit(1)
                    .frame(maxWidth: 72)
            } minimal: {
                Image("mindrop.mark")
                    .foregroundStyle(.themeAccent)
            }
            .widgetURL(MemoryWidgetURL.memory(context.attributes.memoryID))
        }
    }
}

private struct LockScreenMemoryView: View {
    let state: MemoryActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        HStack(alignment: .center, spacing: 12) {
            VStack(alignment: .leading, spacing: 2) {
                Text(state.keyword)
                    .font(.subheadline.weight(.semibold))
                    .foregroundStyle(.white.opacity(0.7))
                    .lineLimit(1)
                Text(state.value)
                    .font(.system(.title, design: .rounded).weight(.bold))
                    .foregroundStyle(.white)
                    .lineLimit(2)
                    .minimumScaleFactor(0.5)
            }
            Spacer(minLength: 0)
            if let expiry = Expiry(state: state, isStale: isStale) {
                VStack(alignment: .trailing, spacing: 2) {
                    switch expiry {
                    case .countdown:
                        Text("Expires in")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    case .date:
                        Text("Expires")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
                    case .expired:
                        EmptyView()
                    }
                    ExpiryText(state: state, isStale: isStale)
                        .font(.headline)
                        .foregroundStyle(.white)
                }
            }
        }
        .padding(16)
    }
}

/// What the activity says about a temporary memory's expiry when it is drawn.
private enum Expiry {
    /// Its last day: a timer the system keeps running, so it needs no updates.
    case countdown(ClosedRange<Date>)
    /// Further away: the date, as a timer would read "61319:59:59".
    case date(Date)
    case expired

    init?(state: MemoryActivityAttributes.ContentState, isStale: Bool, now: Date = .now) {
        guard let expiresAt = state.expiresAt else { return nil }
        if isStale || expiresAt <= now {
            self = .expired
        } else if let interval = ExpiryCountdown.interval(until: expiresAt, at: now) {
            self = .countdown(interval)
        } else {
            self = .date(expiresAt)
        }
    }
}

/// The countdown in the expiry's last day, the date before it, "Expired" after.
private struct ExpiryText: View {
    let state: MemoryActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        switch Expiry(state: state, isStale: isStale) {
        case .countdown(let interval):
            Text(timerInterval: interval, countsDown: true)
                .monospacedDigit()
                .multilineTextAlignment(.trailing)
                .frame(maxWidth: 80, alignment: .trailing)
        case .date(let expiresAt):
            Text(expiresAt, format: Self.dateFormat(expiresAt))
                .lineLimit(1)
                .minimumScaleFactor(0.8)
        case .expired:
            Text("Expired")
        case nil:
            EmptyView()
        }
    }

    /// "14 Dec" this year, "14 Dec 2033" in another.
    private static func dateFormat(_ date: Date) -> Date.FormatStyle {
        let sameYear = Calendar.current.isDate(date, equalTo: .now, toGranularity: .year)
        return sameYear ? .dateTime.day().month(.abbreviated) : .dateTime.day().month(.abbreviated).year()
    }
}
