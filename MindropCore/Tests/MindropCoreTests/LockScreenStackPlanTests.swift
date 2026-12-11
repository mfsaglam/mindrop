import Foundation
import MindropWidgetData
import Testing

@Suite("Lock Screen widget plan")
struct LockScreenStackPlanTests {
    typealias Record = StackWidgetSnapshot.Record
    let now = Date(timeIntervalSinceReferenceDate: 10_000)
    let gate = Record(keyword: "gate", value: "C24")
    let seat = Record(keyword: "seat", value: "18A")
    let room = Record(keyword: "room", value: "412")
    let locker = Record(keyword: "locker", value: "B17")
    let parking = Record(keyword: "parking", value: "Level B2 blue zone 147")

    private func shape(_ plan: LockScreenStackPlan) -> [[String]] {
        plan.rows.map { $0.cells.map(\.record.value) }
    }

    private func sizes(_ plan: LockScreenStackPlan) -> [[Double]] {
        plan.rows.map { $0.cells.map(\.valueSize) }
    }

    @Test("Placed widgets store these raw values; each layout reads its own number of records")
    func layouts() {
        #expect(LockScreenLayout.allCases.map(\.rawValue) == ["automatic", "focus", "stacked", "sideBySide", "priority", "grid"])
        #expect(LockScreenLayout.allCases.map(\.capacity) == [
            StackWidgetMosaic.capacity(rowCount: StackWidgetMosaic.lockScreenRowCount), 1, 2, 2, 3, 4,
        ])
    }

    @Test("Nothing to show is empty; one record is shown alone whatever the layout")
    func emptyAndAlone() {
        #expect(LockScreenStackPlan(records: [], layout: .grid, at: now).isEmpty)
        for layout in LockScreenLayout.allCases {
            let plan = LockScreenStackPlan(records: [gate], layout: layout, at: now)
            #expect(shape(plan) == [["C24"]])
            #expect(sizes(plan) == [[40]])
        }
    }

    @Test("Alone, a long value takes two smaller lines; one in its last day shrinks for the time left")
    func focus() {
        let long = LockScreenStackPlan(records: [parking], layout: .focus, at: now)
        #expect(long.rows.first?.cells.first.map { [$0.valueSize, Double($0.lines)] } == [20, 2])

        let expiry = now.addingTimeInterval(3600)
        let soon = Record(keyword: "gate", value: "C24", expiresAt: expiry)
        let plan = LockScreenStackPlan(records: [soon], layout: .focus, at: now)
        #expect(sizes(plan) == [[34]])
        #expect(plan.countdown == now...expiry)
        #expect(LockScreenStackPlan(records: [gate, seat], layout: .stacked, at: now).countdown == nil)
    }

    @Test("Stacked, Side by Side, Priority and Grid lay the records out as their names say")
    func fixedLayouts() {
        let stacked = LockScreenStackPlan(records: [gate, seat], layout: .stacked, at: now)
        #expect(shape(stacked) == [["C24"], ["18A"]])
        #expect(sizes(stacked) == [[24], [24]])

        let side = LockScreenStackPlan(records: [gate, seat], layout: .sideBySide, at: now)
        #expect(shape(side) == [["C24", "18A"]])
        #expect(side.separatesColumns)

        let priority = LockScreenStackPlan(records: [gate, seat, room], layout: .priority, at: now)
        #expect(shape(priority) == [["C24"], ["18A", "412"]])
        #expect(sizes(priority) == [[26], [18, 18]])
        #expect(priority.rows.map(\.separated) == [false, true])

        let grid = LockScreenStackPlan(records: [gate, seat, room], layout: .grid, at: now)
        #expect(shape(grid) == [["C24", "18A"], ["412"]])
        #expect(grid.rows.map(\.columns) == [2, 2])
        #expect(grid.style == .compact(spacing: 4))
    }

    @Test("A Grid led by a long value shows it on its own line above two others")
    func gridLedByLongValue() {
        let plan = LockScreenStackPlan(records: [parking, gate, seat, room], layout: .grid, at: now)
        #expect(shape(plan) == [[parking.value], ["C24", "18A"]])
    }

    @Test("Automatic fills the height: one row of short values large, two rows smaller")
    func automatic() {
        let one = LockScreenStackPlan(records: [gate, seat, room], layout: .automatic, at: now)
        #expect(one.style == .fill)
        #expect(shape(one) == [["C24", "18A", "412"]])
        #expect(sizes(one) == [[28, 28, 28]])

        let two = LockScreenStackPlan(records: [gate, seat, room, locker], layout: .automatic, at: now)
        #expect(two.rows.count == 2)
        #expect(two.rows.map(\.separated) == [false, true])
        #expect(two.rows.allSatisfy { row in row.cells.allSatisfy { $0.valueSize <= 24 } })
    }
}
