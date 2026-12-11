import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Expiry reminders")
@MainActor
struct ExpiryReminderTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)
    private let hour: TimeInterval = 60 * 60

    private func memory(
        _ keyword: String, _ value: String, expiresIn: TimeInterval?, sensitive: Bool = false
    ) throws -> Memory {
        try Memory.make(
            keyword: keyword, value: value, now: now,
            expiresAt: expiresIn.map { now.addingTimeInterval($0) }, isSensitive: sensitive
        )
    }

    @Test func anHourBeforeEachTemporaryMemorySoonestFirst() throws {
        let parking = try memory("parking", "B2", expiresIn: 3 * hour)
        let room = try memory("room", "512", expiresIn: 2 * hour)
        let wifi = try memory("wifi", "pass", expiresIn: nil)
        let soon = try memory("gate", "C24", expiresIn: hour / 2)
        var deleted = try memory("older", "A1", expiresIn: 5 * hour)
        deleted.deletedAt = now

        let reminders = ExpiryReminder.reminders(for: [parking, room, wifi, soon, deleted], now: now)
        #expect(reminders.map(\.title) == ["room", "parking"])
        #expect(reminders.first?.fireDate == now.addingTimeInterval(hour))
        #expect(reminders.first?.value == "512")
        #expect(ExpiryReminder.reminders(for: [parking, room], now: now, limit: 1).map(\.title) == ["room"])
    }

    @Test func aSensitiveMemoryShowsNoValue() throws {
        let code = try memory("door code", "4417", expiresIn: 3 * hour, sensitive: true)
        let reminders = ExpiryReminder.reminders(for: [code], now: now)
        #expect(reminders.map(\.title) == ["door code"])
        #expect(reminders.first?.value == nil)
    }

    @Test func remindersFollowTheLibraryAndTheSetting() async throws {
        var enabled = true
        let (repository, _, _) = try makeRepository(now: { [now] in now })
        let scheduler = ExpiryReminderSchedulerSpy()
        let coordinator = ExpiryReminderCoordinator(
            repository: repository, scheduler: scheduler, isEnabled: { enabled }, now: { [now] in now }
        )
        coordinator.start()
        await coordinator.task?.value
        #expect(scheduler.pending.isEmpty)
        #expect(scheduler.permissionRequests == 0)

        // Saving a temporary memory asks for permission and schedules it.
        let parking = try repository.create(keyword: "parking", value: "B2", expiresAt: now.addingTimeInterval(3 * hour))
        await coordinator.task?.value
        #expect(scheduler.permissionRequests == 1)
        #expect(scheduler.pending.map(\.memoryID) == [parking.id])

        // Kept forever: no reminder. Deleted likewise.
        try repository.setExpiry(nil, for: parking)
        await coordinator.task?.value
        #expect(scheduler.pending.isEmpty)

        try repository.setExpiry(now.addingTimeInterval(3 * hour), for: parking)
        await coordinator.task?.value
        #expect(scheduler.pending.count == 1)

        // Turned off in Settings: everything pending goes.
        enabled = false
        coordinator.refresh()
        await coordinator.task?.value
        #expect(scheduler.pending.isEmpty)
    }

    @Test func theReminderButtonsChangeTheExpiry() async throws {
        let (repository, _, _) = try makeRepository(now: { [now] in now })
        let coordinator = ExpiryReminderCoordinator(
            repository: repository, scheduler: ExpiryReminderSchedulerSpy(), isEnabled: { true }, now: { [now] in now }
        )
        let expiry = now.addingTimeInterval(hour)
        let parking = try repository.create(keyword: "parking", value: "B2", expiresAt: expiry)

        try coordinator.handle(.oneMoreDay, memoryID: parking.id)
        let extended = try #require(repository.memory(id: parking.id)?.expiresAt)
        #expect(extended == Calendar.current.date(byAdding: .day, value: 1, to: expiry))

        try coordinator.handle(.open, memoryID: parking.id)
        #expect(repository.memory(id: parking.id)?.expiresAt == extended)

        try coordinator.handle(.keepForever, memoryID: parking.id)
        #expect(repository.memory(id: parking.id)?.expiresAt == nil)
    }
}
