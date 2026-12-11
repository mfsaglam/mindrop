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
            #expect(sizes(plan) == [[52]])
        }
    }

    @Test("Alone, a long value takes two smaller lines; one in its last day shrinks for the time left")
    func focus() {
        let long = LockScreenStackPlan(records: [parking], layout: .focus, at: now)
        #expect(long.rows.first?.cells.first.map { [$0.valueSize, Double($0.lines)] } == [20, 2])

        let expiry = now.addingTimeInterval(3600)
        let soon = Record(keyword: "gate", value: "C24", expiresAt: expiry)
        let plan = LockScreenStackPlan(records: [soon], layout: .focus, at: now)
        #expect(sizes(plan) == [[44]])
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

    @Test("A long value in a fixed layout falls back to Automatic, which gives it a whole row")
    func longValueFallsBack() {
        let automatic = LockScreenStackPlan(records: [parking, gate, seat], layout: .automatic, at: now)
        for layout in [LockScreenLayout.stacked, .sideBySide, .priority, .grid] {
            let records = Array([parking, gate, seat, room].prefix(layout.capacity))
            let plan = LockScreenStackPlan(records: records, layout: layout, at: now)
            #expect(plan == LockScreenStackPlan(records: records, layout: .automatic, at: now))
            #expect(plan.style == .fill)
        }
        #expect(shape(automatic).first == [parking.value])
        // Single Focus keeps it, on two lines.
        let focus = LockScreenStackPlan(records: [parking], layout: .focus, at: now)
        #expect(focus.rows[0].cells[0].lines == 2)
    }

    @Test("Side by Side draws both values at one size, the one the wider fits")
    func sideBySideShares() {
        let time = Record(keyword: "boarding", value: "09:30")
        let plan = LockScreenStackPlan(records: [gate, time], layout: .sideBySide, at: now)
        let sizes = sizes(plan)[0]
        #expect(sizes[0] == sizes[1])
        #expect(sizes[0] < 30)
        // Short codes keep the layout's own size.
        #expect(self.sizes(LockScreenStackPlan(records: [gate, seat], layout: .sideBySide, at: now)) == [[30, 30]])
    }

    @Test("With keywords a row also leaves the keyword room, so neither is cut to nothing")
    func keywordsFit() {
        let long = Record(keyword: "departure gate", value: "C24")
        let time = Record(keyword: "boarding", value: "09:30")
        let plan = LockScreenStackPlan(records: [long, time], layout: .sideBySide, showsKeywords: true, at: now)
        #expect(sizes(plan)[0][0] == sizes(plan)[0][1])
        #expect(sizes(plan)[0][0] < 18)
        #expect(sizes(plan)[0][0] >= 12)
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

    private func keywords(_ plan: LockScreenStackPlan) -> [[Double?]] {
        plan.rows.map { $0.cells.map(\.keywordSize) }
    }

    @Test("Values only unless keywords are asked for; with them Automatic reads three records")
    func keywordsAreOptIn() {
        #expect(keywords(LockScreenStackPlan(records: [gate, seat], layout: .stacked, at: now)) == [[nil], [nil]])
        #expect(LockScreenLayout.automatic.capacity(showingKeywords: true) == 3)
        #expect(LockScreenLayout.automatic.capacity(showingKeywords: false) == LockScreenLayout.automatic.capacity)
        for layout in LockScreenLayout.allCases where layout != .automatic {
            #expect(layout.capacity(showingKeywords: true) == layout.capacity)
        }
    }

    @Test("With keywords every value has its keyword beside it, half its size, a step smaller")
    func keywordsBesideValues() {
        let stacked = LockScreenStackPlan(records: [gate, seat], layout: .stacked, showsKeywords: true, at: now)
        #expect(sizes(stacked) == [[20], [20]])
        #expect(keywords(stacked) == [[11], [11]])

        let side = LockScreenStackPlan(records: [gate, seat], layout: .sideBySide, showsKeywords: true, at: now)
        #expect(shape(side) == [["C24", "18A"]])
        #expect(side.separatesColumns)
        #expect(sizes(side) == [[18, 18]])

        let priority = LockScreenStackPlan(records: [gate, seat, room], layout: .priority, showsKeywords: true, at: now)
        #expect(sizes(priority) == [[22], [15, 15]])
        #expect(priority.rows.map(\.separated) == [false, true])

        let alone = LockScreenStackPlan(records: [gate], layout: .automatic, showsKeywords: true, at: now)
        #expect(sizes(alone) == [[40]])
        #expect(keywords(alone) == [[LockScreenStackPlan.aboveKeywordSize]])
        #expect(alone.rows[0].cells[0].keywordAbove)
    }

    @Test("With keywords Automatic gives each record a line; the Grid keeps values only")
    func automaticAndGrid() {
        let automatic = LockScreenStackPlan(records: [gate, seat, room], layout: .automatic, showsKeywords: true, at: now)
        #expect(shape(automatic) == [["C24"], ["18A"], ["412"]])
        #expect(sizes(automatic) == [[16], [16], [16]])

        let grid = LockScreenStackPlan(records: [gate, seat, room, locker], layout: .grid, showsKeywords: true, at: now)
        #expect(keywords(grid).joined().allSatisfy { $0 == nil })
        #expect(grid == LockScreenStackPlan(records: [gate, seat, room, locker], layout: .grid, at: now))
    }

    @Test("A memory without a keyword shows its value alone")
    func noKeyword() {
        let bare = Record(keyword: "", value: "C24")
        let plan = LockScreenStackPlan(records: [bare, seat], layout: .stacked, showsKeywords: true, at: now)
        #expect(keywords(plan) == [[nil], [11]])
    }

    @Test("A long value is fitted to its row whole; without room its keyword gives way, not the value")
    func longValueStaysWhole() {
        let plan = LockScreenStackPlan(records: [gate, seat, parking], layout: .automatic, at: now)
        let long = plan.rows[1].cells[0]
        #expect(long.record == parking)
        #expect(long.valueSize < 15)
        #expect(long.valueSize >= 12)

        let keyworded = LockScreenStackPlan(records: [gate, seat, parking], layout: .automatic, showsKeywords: true, at: now)
        #expect(keyworded.rows[2].cells[0].keywordSize == nil)
        #expect(keyworded.rows[0].cells[0].keepsKeywordWhole)

        // A short value keeps its keyword, cut short, when the pair is too wide.
        let boarding = Record(keyword: "boarding", value: "09:30")
        let side = LockScreenStackPlan(records: [gate, boarding], layout: .sideBySide, showsKeywords: true, at: now)
        #expect(side.rows[0].cells[1].keywordSize != nil)
        #expect(!side.rows[0].cells[1].keepsKeywordWhole)
    }

    @Test("Single Focus fills the widget: as large as the width allows, the time left beside it")
    func focusFills() {
        // A short value is drawn larger than a longer one, up to the height's limit.
        let short = LockScreenStackPlan(records: [gate], layout: .focus, at: now)
        let half = LockScreenStackPlan(records: [Record(keyword: "boarding", value: "EU 42.5")], layout: .focus, at: now)
        #expect(sizes(short)[0][0] > sizes(half)[0][0])
        #expect(sizes(half)[0][0] >= 30)
        #expect(!short.rows[0].cells[0].keywordAbove)

        // In its last day the time left takes the right of it, and the value keeps clear.
        let expiry = now.addingTimeInterval(3600)
        let timed = LockScreenStackPlan(
            records: [Record(keyword: "boarding", value: "EU 42.5", expiresAt: expiry)], layout: .focus, at: now
        )
        #expect(timed.countdown != nil)
        #expect(sizes(timed)[0][0] < sizes(half)[0][0])

        // A keyword is a line of its own above the value; a long value keeps two lines.
        let long = LockScreenStackPlan(records: [parking], layout: .focus, showsKeywords: true, at: now)
        #expect(long.rows[0].cells[0].lines == 2)
        #expect(long.rows[0].cells[0].keywordAbove)
    }
}
