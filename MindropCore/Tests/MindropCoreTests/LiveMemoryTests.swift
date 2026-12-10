import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Live Activity")
@MainActor
struct LiveMemoryTests {
    private let now = Date(timeIntervalSince1970: 1_000_000)
    private let hour: TimeInterval = 60 * 60

    private func defaults() -> UserDefaults {
        let name = "LiveMemoryTests.\(UUID().uuidString)"
        let defaults = UserDefaults(suiteName: name)!
        defaults.removePersistentDomain(forName: name)
        return defaults
    }

    private func memory(_ keyword: String, expiresIn: TimeInterval?, sensitive: Bool = false) throws -> Memory {
        try Memory.make(
            keyword: keyword, value: "\(keyword) value", now: now,
            expiresAt: expiresIn.map { now.addingTimeInterval($0) }, isSensitive: sensitive
        )
    }

    @Test func theSoonestTemporaryMemoryInItsLast8HoursStartsByItself() throws {
        let parking = try memory("parking", expiresIn: 3 * hour)
        let gate = try memory("gate", expiresIn: 2 * hour)
        let hotel = try memory("hotel", expiresIn: 20 * hour)
        let wifi = try memory("wifi", expiresIn: nil)
        let code = try memory("door code", expiresIn: hour, sensitive: true)
        let all = [parking, gate, hotel, wifi, code]

        #expect(LiveMemory.automatic(in: all, now: now, excluding: [])?.id == gate.id)
        #expect(LiveMemory.automatic(in: all, now: now, excluding: [gate.id])?.id == parking.id)
        #expect(LiveMemory.automatic(in: [hotel, wifi, code], now: now, excluding: []) == nil)
    }

    @Test func itEndsAtTheExpiryOrAfter8Hours() throws {
        let gate = LiveMemory.content(for: try memory("gate", expiresIn: 2 * hour), startedAt: now)
        #expect(gate.endsAt == now.addingTimeInterval(2 * hour))
        let wifi = LiveMemory.content(for: try memory("wifi", expiresIn: nil), startedAt: now)
        #expect(wifi.endsAt == now.addingTimeInterval(8 * hour))
        #expect(wifi.expiresAt == nil)
        #expect(!LiveMemory.canShow(try memory("door code", expiresIn: nil, sensitive: true), now: now))
    }

    @Test func startsOnceByItselfAndStaysClosedOnceClosed() async throws {
        let (repository, _, _) = try makeRepository(now: { [now] in now })
        let gate = try repository.create(keyword: "gate", value: "C24", expiresAt: now.addingTimeInterval(2 * hour))
        let presenter = LiveMemoryPresenterSpy()
        let coordinator = LiveMemoryCoordinator(
            repository: repository, presenter: presenter, defaults: defaults(), now: { [now] in now }
        )
        coordinator.start()
        await coordinator.task?.value
        #expect(presenter.shown?.memoryID == gate.id)
        #expect(coordinator.isShown(gate))

        // Closed from the Lock Screen: coming back to Mindrop does not start it again.
        presenter.shown = nil
        coordinator.appBecameActive()
        await coordinator.task?.value
        #expect(presenter.shown == nil)
        #expect(presenter.started.count == 1)
        #expect(coordinator.shownMemoryID == nil)
    }

    @Test func showingByHandReplacesAndFollowsEdits() async throws {
        let (repository, _, _) = try makeRepository(now: { [now] in now })
        let wifi = try repository.create(keyword: "wifi", value: "pass1234")
        let room = try repository.create(keyword: "room", value: "512")
        let presenter = LiveMemoryPresenterSpy()
        let coordinator = LiveMemoryCoordinator(
            repository: repository, presenter: presenter, defaults: defaults(), now: { [now] in now }
        )
        coordinator.start()
        await coordinator.task?.value
        #expect(presenter.shown == nil)

        coordinator.show(wifi)
        coordinator.show(room)
        await coordinator.task?.value
        #expect(presenter.shown?.memoryID == room.id)

        // Edited: the same activity, the new value, the same 8 hours.
        _ = try repository.update(room, keyword: "room", value: "514")
        await coordinator.task?.value
        #expect(presenter.shown?.value == "514")
        #expect(presenter.started.count == 2)

        // Made sensitive: off the Lock Screen.
        try repository.setSensitive(true, for: room)
        await coordinator.task?.value
        #expect(presenter.shown == nil)
        #expect(!coordinator.canShow(try #require(repository.memory(id: room.id))))

        coordinator.show(wifi)
        await coordinator.task?.value
        coordinator.hide()
        await coordinator.task?.value
        #expect(presenter.shown == nil)

        presenter.isAvailable = false
        #expect(!coordinator.canShow(wifi))
    }
}
