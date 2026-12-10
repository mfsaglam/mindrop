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

    /// On show, newest first: a scheduled one may have started beside one shown by hand.
    private var activities: [Activity<MemoryActivityAttributes>] {
        Activity<MemoryActivityAttributes>.activities
            .filter { Self.isOnShow($0.activityState) }
            .sorted { $0.attributes.startedAt > $1.attributes.startedAt }
    }

    private nonisolated static func isOnShow(_ state: ActivityState) -> Bool {
        state == .active || state == .stale
    }

    public var isAvailable: Bool { ActivityAuthorizationInfo().areActivitiesEnabled }

    public var shown: LiveMemoryContent? {
        activities.first.map(Self.content(of:))
    }

    public var scheduled: LiveMemoryContent? {
        Activity<MemoryActivityAttributes>.activities.first { $0.activityState == .pending }.map(Self.content(of:))
    }

    private static func content(of activity: Activity<MemoryActivityAttributes>) -> LiveMemoryContent {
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
        await Self.updateCurrent(Self.activityContent(content), startedAt: content.startedAt)
    }

    public func end() async {
        await Self.end { Self.isOnShow($0) }
    }

    /// Starts by itself at `startedAt`, even with Mindrop closed (iOS 26), with an alert:
    /// the keyword and its value.
    public func schedule(_ content: LiveMemoryContent?) async {
        await Self.end { $0 == .pending }
        guard let content else { return }
        _ = try? Activity.request(
            attributes: MemoryActivityAttributes(memoryID: content.memoryID, startedAt: content.startedAt),
            content: Self.activityContent(content),
            pushType: nil,
            style: .standard,
            alertConfiguration: AlertConfiguration(
                title: LocalizedStringResource(stringLiteral: content.keyword),
                body: LocalizedStringResource(stringLiteral: content.value),
                sound: .default
            ),
            start: content.startedAt
        )
    }

    // `Activity` is not Sendable: it is looked up and used off the main actor.
    /// Updates the one started at `startedAt` and ends any other on show.
    private nonisolated static func updateCurrent(
        _ content: ActivityContent<MemoryActivityAttributes.ContentState>, startedAt: Date
    ) async {
        for activity in Activity<MemoryActivityAttributes>.activities where isOnShow(activity.activityState) {
            if activity.attributes.startedAt == startedAt {
                await activity.update(content)
            } else {
                await activity.end(nil, dismissalPolicy: .immediate)
            }
        }
    }

    private nonisolated static func end(where matches: @Sendable (ActivityState) -> Bool) async {
        for activity in Activity<MemoryActivityAttributes>.activities where matches(activity.activityState) {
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
