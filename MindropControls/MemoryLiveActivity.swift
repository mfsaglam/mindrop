import ActivityKit
import MindropTheme
import MindropWidgetData
import SwiftUI
import WidgetKit

/// One memory on the Lock Screen and in the Dynamic Island, started by the app
/// (`LiveMemoryCoordinator`). The value is the largest thing; the keyword sits above it and
/// a temporary memory counts down to its expiry. Tapping it opens the memory.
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
            if state.expiresAt != nil {
                VStack(alignment: .trailing, spacing: 2) {
                    if !isStale {
                        Text("Expires in")
                            .font(.caption)
                            .foregroundStyle(.white.opacity(0.7))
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

/// A countdown to the expiry, drawn by the system so it needs no updates; "Expired" after.
private struct ExpiryText: View {
    let state: MemoryActivityAttributes.ContentState
    let isStale: Bool

    var body: some View {
        if let expiresAt = state.expiresAt {
            if isStale || expiresAt <= .now {
                Text("Expired")
            } else {
                Text(timerInterval: Date.now...expiresAt, countsDown: true)
                    .monospacedDigit()
                    .multilineTextAlignment(.trailing)
                    .frame(maxWidth: 80, alignment: .trailing)
            }
        }
    }
}
