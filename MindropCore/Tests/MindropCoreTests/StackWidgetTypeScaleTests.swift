import MindropWidgetData
import Testing

@Suite("Home Screen widget type scale")
struct StackWidgetTypeScaleTests {
    typealias Record = StackWidgetSnapshot.Record
    typealias Scale = StackWidgetTypeScale

    private func rows(_ values: String..., rowCount: Int = 4) -> [[StackWidgetMosaic.Tile]] {
        StackWidgetMosaic(records: values.map { Record(keyword: "k", value: $0) }, rowCount: rowCount).rows
    }

    // The widgets' columns on a large iPhone, in points.
    let medium = (width: 330.0, height: 150.0)
    let large = (width: 330.0, height: 360.0)

    @Test("Sizes are steps, and the heights fill the column")
    func stepsAndHeights() {
        let plan = Scale.plan(for: rows("C24", "18A", "dentist +90 212 555 01 47", "4471#"), width: large.width, height: large.height)
        #expect(plan.valueSizes.allSatisfy(Scale.steps.contains))
        #expect(abs(plan.heights.reduce(0, +) - large.height) < 0.001)
    }

    @Test("A large widget with two records draws them about twice today's 34 points")
    func fewRecordsDrawLarge() {
        let plan = Scale.plan(for: rows("C24", "+90 212 555 01 47"), width: large.width, height: large.height, trailingReserve: 22)
        #expect(plan.valueSizes[0] >= 56)
        #expect(plan.valueSizes[1] > 20)
    }

    @Test("A row shares one size: the one its widest value allows")
    func rowSharesOneSize() {
        // "B17" alone would be drawn larger than "EU 42.5" beside it.
        let both = Scale.plan(for: rows("B17", "EU 42.5"), width: large.width, height: large.height)
        let alone = Scale.plan(for: rows("B17"), width: large.width * 0.4, height: large.height)
        #expect(both.valueSizes.count == 1)
        #expect(both.valueSizes[0] < alone.valueSizes[0])
    }

    @Test("A long value is never drawn larger than the short ones, nor as a headline")
    func longValuesStaySecond() {
        let plan = Scale.plan(
            for: rows("4471#", "Comandante C40, 22 clicks for V60, 14 for espresso, 30 for French press. Clean burrs every 2 weeks."),
            width: large.width, height: large.height
        )
        #expect(plan.valueSizes[1] <= plan.valueSizes[0])
        #expect(plan.valueSizes[1] <= Scale.largestFullStep)
        // The short value keeps a readable size, rather than giving its height to the text.
        #expect(plan.valueSizes[0] >= 34)
        #expect(plan.heights[1] > plan.heights[0])
        #expect(plan.valueSizes[1] >= plan.valueSizes[0] * Scale.smallestFullShare)
    }

    @Test("The medium widget draws a phone number larger than the old 20 points")
    func mediumRow() {
        let plan = Scale.plan(for: rows("+90 212 555 01 47", "4471#"), width: medium.width, height: medium.height, trailingReserve: 22)
        #expect(plan.valueSizes[0] > 20)
        #expect(plan.valueSizes[1] >= plan.valueSizes[0])
        #expect(plan.valueSizes[0] >= plan.valueSizes[1] * Scale.smallestFullShare)
    }

    @Test("No room falls back to the smallest step, the rows in proportion to their needs")
    func noRoom() {
        let plan = Scale.plan(for: rows("09:30", "C24"), width: 120, height: 40)
        #expect(plan.valueSizes == [Scale.steps[0]])
        #expect(Scale.plan(for: [], width: 300, height: 100).heights.isEmpty)
    }

    @Test("The first row's corner tile leaves the New Memory button its room")
    func cornerReserve() {
        let tiles = rows("+90 212 555 01 47", "4471#")
        let free = Scale.plan(for: tiles, width: medium.width, height: medium.height, trailingReserve: 22)
        let corner = Scale.plan(for: tiles, width: medium.width, height: medium.height, trailingReserve: 22, cornerReserve: 60)
        #expect(corner.valueSizes[0] <= free.valueSizes[0])
        // A reserve smaller than the copy button's changes nothing.
        #expect(Scale.plan(for: tiles, width: medium.width, height: medium.height, trailingReserve: 22, cornerReserve: 10) == free)
    }

    @Test("Records without a keyword give the keyword's line to their values")
    func noKeywordLine() {
        let long = "jhjhgjhgjhgjhgjghg-ghghghghjghgjhgjhgjhgjhgjhgjghgjgjgjhg-ghjj"
        func plan(keyword: String) -> StackWidgetTypeScale.Plan {
            let records: [StackWidgetSnapshot.Record] = [
                .init(keyword: keyword, value: "nnnnnnnn"), .init(keyword: keyword, value: long),
            ]
            let rows = StackWidgetMosaic(records: records, rowCount: 2).rows
            return StackWidgetTypeScale.plan(for: rows, width: 330, height: 150)
        }
        let bare = plan(keyword: ""), keyworded = plan(keyword: "note")
        #expect(bare.valueSizes[0] > keyworded.valueSizes[0])
        // An expiry keeps the line: its countdown is drawn there in the last day.
        let expiring: [StackWidgetSnapshot.Record] = [.init(keyword: "", value: "nnnnnnnn", expiresAt: .distantFuture)]
        let alone: [StackWidgetSnapshot.Record] = [.init(keyword: "", value: "nnnnnnnn")]
        let tall = StackWidgetTypeScale.plan(for: StackWidgetMosaic(records: expiring, rowCount: 1).rows, width: 330, height: 50)
        let roomy = StackWidgetTypeScale.plan(for: StackWidgetMosaic(records: alone, rowCount: 1).rows, width: 330, height: 50)
        #expect(roomy.valueSizes[0] > tall.valueSizes[0])
    }
}
