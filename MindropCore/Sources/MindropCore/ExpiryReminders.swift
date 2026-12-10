import Foundation
import MindropDomain

/// A notification an hour before a temporary memory expires: "parking · B2, expires in
/// 1 hour". A sensitive memory's value is never in it.
public struct ExpiryReminder: Equatable, Sendable {
    public let memoryID: UUID
    public let fireDate: Date
    /// The keyword, or a quick memory's first line. A sensitive memory always has a keyword.
    public let title: String
    /// The value, or nil for a sensitive memory.
    public let value: String?

    /// How long before the expiry the notification comes.
    public static let leadTime: TimeInterval = 60 * 60
    /// The system keeps at most 64 pending notifications per app: the soonest are kept.
    public static let limit = 60

    /// What the person did with a delivered reminder.
    public enum Response: Equatable, Sendable {
        case open
        case oneMoreDay
        case keepForever
    }

    /// The reminders the library calls for, soonest first: one per live memory that expires
    /// more than an hour from `now`. A memory expiring sooner gets none, rather than one
    /// whose "1 hour" would be wrong.
    public static func reminders(for memories: [Memory], now: Date, limit: Int = limit) -> [ExpiryReminder] {
        let due = memories.compactMap { memory -> ExpiryReminder? in
            guard !memory.isDeleted, let expiresAt = memory.expiresAt else { return nil }
            let fireDate = expiresAt.addingTimeInterval(-leadTime)
            guard fireDate > now else { return nil }
            return ExpiryReminder(
                memoryID: memory.id,
                fireDate: fireDate,
                title: memory.name,
                value: memory.isSensitive ? nil : memory.value
            )
        }
        return Array(due.sorted { $0.fireDate < $1.fireDate }.prefix(limit))
    }

    /// The expiry a response sets, or nil for none to set. One more day counts from the
    /// expiry, or from now once it has passed.
    static func expiry(after response: Response, for memory: Memory, now: Date, calendar: Calendar = .current) -> Date?? {
        switch response {
        case .open:
            return nil
        case .keepForever:
            return .some(nil)
        case .oneMoreDay:
            let from = max(memory.expiresAt ?? now, now)
            return .some(calendar.date(byAdding: .day, value: 1, to: from))
        }
    }
}

/// The system's notifications (`UserNotificationReminders` in `MindropNotifications`).
@MainActor
public protocol ExpiryReminderScheduling: AnyObject {
    /// Asks once whether Mindrop may notify; the system remembers the answer.
    func requestPermission() async
    /// Makes `reminders` the pending ones, removing the rest.
    func replace(with reminders: [ExpiryReminder]) async
}

/// Keeps the pending reminders in step with the library: after loading, after every change
/// (on this device, from iCloud or the watch), and when the setting changes. Asks for
/// permission the first time a temporary memory is saved here, not at launch.
@available(watchOS 10.0, *)
@MainActor
public final class ExpiryReminderCoordinator {
    private let repository: MemoryRepository
    private let scheduler: any ExpiryReminderScheduling
    private let isEnabled: () -> Bool
    private let now: () -> Date
    private var observation: MemoryRepositoryObservation?

    /// The latest scheduling work, for tests to await.
    public private(set) var task: Task<Void, Never>?

    public init(
        repository: MemoryRepository,
        scheduler: any ExpiryReminderScheduling,
        isEnabled: @escaping () -> Bool,
        now: @escaping () -> Date = Date.init
    ) {
        self.repository = repository
        self.scheduler = scheduler
        self.isEnabled = isEnabled
        self.now = now
    }

    public func start() {
        observation = repository.observe { [weak self] event in
            guard let self, case .changed(let change) = event else { return }
            let savedTemporary = change.isLocal && change.saved.contains { $0.expiresAt != nil && !$0.isDeleted }
            self.refresh(askingPermission: savedTemporary)
        }
        refresh()
    }

    /// Reschedules everything. With `askingPermission`, asks first if reminders are on.
    public func refresh(askingPermission: Bool = false) {
        let enabled = isEnabled()
        let reminders = enabled ? ExpiryReminder.reminders(for: repository.memories, now: now()) : []
        let previous = task
        let scheduler = scheduler
        task = Task {
            await previous?.value
            if enabled && askingPermission { await scheduler.requestPermission() }
            await scheduler.replace(with: reminders)
        }
    }

    /// A button on a delivered reminder: one more day, or keep it forever.
    public func handle(_ response: ExpiryReminder.Response, memoryID: UUID) throws {
        guard let memory = repository.memory(id: memoryID), !memory.isDeleted,
              let expiresAt = ExpiryReminder.expiry(after: response, for: memory, now: now())
        else { return }
        try repository.setExpiry(expiresAt, for: memory)
    }
}
