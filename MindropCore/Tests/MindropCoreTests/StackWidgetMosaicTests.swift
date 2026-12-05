import MindropWidgetData
import Testing

@Suite("Stack widget mosaic")
struct StackWidgetMosaicTests {
    typealias Record = StackWidgetSnapshot.Record
    typealias Width = StackWidgetMosaic.Width

    @Test("A value's length decides its width", arguments: [
        ("4", Width.third), ("C24", .third), ("2580", .third), (" 18A\n", .third),
        ("EU 42", .half), ("09:30", .half), ("4F7K-2Q", .half), ("sunflower", .half),
        ("Via Roma 12", .full), ("Level B2 · Blue zone · Bay 147", .full), ("B2\n147", .full),
    ])
    func width(value: String, expected: Width) {
        #expect(Width(value: value) == expected)
    }

    @Test("A gap is filled by the first later record that fits, keeping Stack order otherwise")
    func fillsGaps() {
        let mosaic = StackWidgetMosaic(records: [
            Record(keyword: "gate", value: "C24"),
            Record(keyword: "seat", value: "18A"),
            Record(keyword: "parking", value: "Level B2 · Blue zone · Bay 147"),
            Record(keyword: "hotel room", value: "412"),
            Record(keyword: "printer ink", value: "305XL"),
            Record(keyword: "shoe size", value: "EU 42"),
        ], rowCount: 2)

        #expect(mosaic.rows.map { $0.map(\.record.keyword) } == [
            ["gate", "seat", "hotel room"], ["parking"],
        ])
    }

    @Test("Halves and thirds share a row; records with no room are left out")
    func mixesWidths() {
        let mosaic = StackWidgetMosaic(records: [
            Record(keyword: "hotel address", value: "Via Roma 12, Florence"),
            Record(keyword: "pickup code", value: "4F7K-2Q"),
            Record(keyword: "door", value: "2580"),
            Record(keyword: "note", value: "Ask for the late check-in"),
        ], rowCount: 2)

        #expect(mosaic.rows.map { $0.map(\.width) } == [[.full], [.half, .third]])
        #expect(mosaic.records.map(\.keyword) == ["hotel address", "pickup code", "door"])
    }

    @Test("A row that is not full spreads the rest across its tiles")
    func fractions() throws {
        let mosaic = StackWidgetMosaic(records: [
            Record(keyword: "pickup code", value: "4F7K-2Q"),
            Record(keyword: "door", value: "2580"),
        ], rowCount: 1)
        let row = try #require(mosaic.rows.first)

        #expect(row.map { StackWidgetMosaic.fraction(of: $0, in: row) } == [0.6, 0.4])
    }

    @Test("Capacity is three short records a row, and empty input gives no rows")
    func capacity() {
        #expect(StackWidgetMosaic.capacity(rowCount: 2) == 6)
        #expect(StackWidgetMosaic.capacity(rowCount: 4) == 12)
        #expect(StackWidgetMosaic(records: [], rowCount: 2).rows.isEmpty)
        #expect(StackWidgetMosaic(records: [Record(keyword: "gate", value: "C24")], rowCount: 0).rows.isEmpty)
    }
}
