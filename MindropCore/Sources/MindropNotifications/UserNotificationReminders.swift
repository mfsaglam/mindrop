import Foundation
import MindropCore
import UserNotifications

/// Expiry reminders as local notifications, with 1 More Day and Keep Forever buttons.
///
/// The notification centre's delegate from launch (`activate`), so a tapped reminder or
/// button that launched the app is not lost: a response waits until the app `connect`s,
/// once the library is loaded, and the system keeps the app awake until it is handled.
@MainActor
public final class UserNotificationReminders: NSObject, ExpiryReminderScheduling {
    public static let shared = UserNotificationReminders()

    private nonisolated static let category = "expiry"
    private nonisolated static let prefix = "expiry."
    private nonisolated static let memoryKey = "memoryID"
    private nonisolated static let oneMoreDay = "oneMoreDay"
    private nonisolated static let keepForever = "keepForever"

    private let center = UNUserNotificationCenter.current()
    private var handler: ((ExpiryReminder.Response, UUID) -> Void)?
    private var waiting: [(ExpiryReminder.Response, UUID, CheckedContinuation<Void, Never>)] = []

    /// Call at launch, before it finishes.
    public func activate() {
        center.delegate = self
        // In the background: the expiry changes without opening Mindrop.
        let actions = [
            UNNotificationAction(
                identifier: Self.oneMoreDay,
                title: String(localized: "1 More Day", bundle: .module, comment: "Button on an expiry reminder."),
                options: []
            ),
            UNNotificationAction(
                identifier: Self.keepForever,
                title: String(localized: "Keep Forever", bundle: .module, comment: "Button on an expiry reminder."),
                options: []
            ),
        ]
        center.setNotificationCategories([
            UNNotificationCategory(identifier: Self.category, actions: actions, intentIdentifiers: []),
        ])
    }

    /// Hands responses to the app once it can act on them, the waiting ones first.
    public func connect(_ handler: @escaping (ExpiryReminder.Response, UUID) -> Void) {
        self.handler = handler
        let pending = waiting
        waiting = []
        for (response, id, done) in pending {
            handler(response, id)
            done.resume()
        }
    }

    public func requestPermission() async {
        _ = try? await center.requestAuthorization(options: [.alert, .sound])
    }

    public func replace(with reminders: [ExpiryReminder]) async {
        let wanted = Set(reminders.map { Self.prefix + $0.memoryID.uuidString })
        let stale = await center.pendingNotificationRequests()
            .map(\.identifier)
            .filter { $0.hasPrefix(Self.prefix) && !wanted.contains($0) }
        center.removePendingNotificationRequests(withIdentifiers: stale)
        for reminder in reminders {
            try? await center.add(Self.request(for: reminder))
        }
    }

    static func request(for reminder: ExpiryReminder) -> UNNotificationRequest {
        let content = UNMutableNotificationContent()
        let expires = String(localized: "Expires in 1 hour", bundle: .module, comment: "Expiry reminder, under the memory's keyword.")
        content.title = reminder.title
        if let value = reminder.value {
            content.subtitle = expires
            content.body = value
        } else {
            content.body = expires
        }
        content.sound = .default
        content.categoryIdentifier = category
        content.threadIdentifier = category
        content.userInfo = [memoryKey: reminder.memoryID.uuidString]
        let components = Calendar.current.dateComponents(
            [.year, .month, .day, .hour, .minute, .second], from: reminder.fireDate
        )
        return UNNotificationRequest(
            identifier: prefix + reminder.memoryID.uuidString,
            content: content,
            trigger: UNCalendarNotificationTrigger(dateMatching: components, repeats: false)
        )
    }

    private func deliver(_ response: ExpiryReminder.Response, _ id: UUID) async {
        if let handler {
            handler(response, id)
        } else {
            await withCheckedContinuation { waiting.append((response, id, $0)) }
        }
    }
}

extension UserNotificationReminders: UNUserNotificationCenterDelegate {
    /// Shown while Mindrop is open, too.
    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, willPresent notification: UNNotification
    ) async -> UNNotificationPresentationOptions {
        [.banner, .list, .sound]
    }

    public nonisolated func userNotificationCenter(
        _ center: UNUserNotificationCenter, didReceive response: UNNotificationResponse
    ) async {
        let info = response.notification.request.content.userInfo
        guard let text = info[Self.memoryKey] as? String, let id = UUID(uuidString: text) else { return }
        let reply: ExpiryReminder.Response? = switch response.actionIdentifier {
        case Self.oneMoreDay: .oneMoreDay
        case Self.keepForever: .keepForever
        case UNNotificationDefaultActionIdentifier: .open
        default: nil
        }
        guard let reply else { return }
        await deliver(reply, id)
    }
}
