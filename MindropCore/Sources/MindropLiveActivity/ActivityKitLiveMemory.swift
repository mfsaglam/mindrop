#if os(iOS)
import ActivityKit
import Foundation
import MindropCore
import MindropWidgetData

/// Live Activities through ActivityKit, behind `LiveMemoryPresenting`. The widget extension
/// draws them (`MemoryLiveActivity`).
@MainActor
public final class ActivityKitLiveMemory: LiveMemoryPresenting {
    public init() {}

    private var activities: [Activity<MemoryActivityAttributes>] {
        Activity<MemoryActivityAttributes>.activities.filter { $0.activityState == .active || $0.activityState == .stale }
    }

    public var isAvailable: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    public var shown: LiveMemoryContent? {
        guard let activity = activities.first else { return nil }
        let state = activity.content.state
        return LiveMemoryContent(
            memoryID: activity.attributes.memoryID,
            keyword: state.keyword,
            value: state.value,
            expiresAt: state.expiresAt,
            startedAt: activity.attributes.startedAt,
            endsAt: state.endsAt
        )
    }

    public func show(_ content: LiveMemoryContent) async {
        await end()
        _ = try? Activity.request(
            attributes: MemoryActivityAttributes(memoryID: content.memoryID, startedAt: content.startedAt),
            content: Self.activityContent(content),
            pushType: nil
        )
    }

    public func update(_ content: LiveMemoryContent) async {
        await Self.updateCurrent(Self.activityContent(content))
    }

    public func end() async {
        await Self.endAll()
    }

    // `Activity` is not Sendable: it is looked up and used off the main actor.
    private nonisolated static func updateCurrent(_ content: ActivityContent<MemoryActivityAttributes.ContentState>) async {
        let current = Activity<MemoryActivityAttributes>.activities.first {
            $0.activityState == .active || $0.activityState == .stale
        }
        await current?.update(content)
    }

    private nonisolated static func endAll() async {
        for activity in Activity<MemoryActivityAttributes>.activities {
            await activity.end(nil, dismissalPolicy: .immediate)
        }
    }

    /// Stale at its end, when the widget says "Expired" instead of counting down.
    private static func activityContent(_ content: LiveMemoryContent) -> ActivityContent<MemoryActivityAttributes.ContentState> {
        ActivityContent(
            state: .init(keyword: content.keyword, value: content.value, expiresAt: content.expiresAt, endsAt: content.endsAt),
            staleDate: content.endsAt
        )
    }
}
#endif
