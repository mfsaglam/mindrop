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

    @Test("Short rows stay compact; long whole-row values get height by their likely lines")
    func rowWeights() {
        let mosaic = StackWidgetMosaic(records: [
            Record(keyword: "gate", value: "C24"),
            Record(keyword: "parking", value: "Level B2 · Blue zone · Bay 147"),
            Record(keyword: "spot", value: "Level B2 · Blue zone · Bay 147, next to the lifts"),
            Record(keyword: "codes", value: "B2\n147"),
            Record(keyword: "descale", value: String(repeating: "Rinse twice. ", count: 20)),
        ], rowCount: 5)

        let expected = [1, 1, 1.6, 1.6, 3.4]
        #expect(zip(mosaic.rowWeights, expected).allSatisfy { abs($0 - $1) < 0.0001 })
        #expect(mosaic.rowWeights.count == expected.count)
    }

    @Test("Capacity is three short records a row, and empty input gives no rows")
    func capacity() {
        #expect(StackWidgetMosaic.capacity(rowCount: 2) == 6)
        #expect(StackWidgetMosaic.capacity(rowCount: 4) == 12)
        #expect(StackWidgetMosaic(records: [], rowCount: 2).rows.isEmpty)
        #expect(StackWidgetMosaic(records: [Record(keyword: "gate", value: "C24")], rowCount: 0).rows.isEmpty)
    }
}

@Suite("Stack Lock Screen mosaic")
struct StackWidgetLockScreenMosaicTests {
    typealias Record = StackWidgetSnapshot.Record

    private func mosaic(_ values: [String]) -> StackWidgetMosaic {
        StackWidgetMosaic(
            records: values.enumerated().map { Record(keyword: "record \($0.offset)", value: $0.element) },
            rowCount: StackWidgetMosaic.lockScreenRowCount
        )
    }

    @Test("Short values that fit one row stay in one row")
    func oneRow() {
        #expect(mosaic(["C24"]).rows.map(\.count) == [1])
        #expect(mosaic(["C24", "18A"]).rows.map(\.count) == [2])
        #expect(mosaic(["C24", "18A", "412"]).rows.map(\.count) == [3])
    }

    @Test("A long value or a fourth short one takes a second row, never a third")
    func twoRows() {
        #expect(mosaic(["C24", "18A", "Level B2 · Bay 147", "412"]).rows.map { $0.map(\.record.value) } == [
            ["C24", "18A", "412"], ["Level B2 · Bay 147"],
        ])
        #expect(mosaic(["C24", "18A", "412", "B17"]).rows.map(\.count) == [3, 1])
        #expect(mosaic(["Via Roma 12", "Level B2 · Bay 147", "C24"]).records.map(\.value) == [
            "Via Roma 12", "Level B2 · Bay 147",
        ])
    }
}

@Suite("Stack preview size")
struct StackWidgetPreviewSizeTests {
    typealias Record = StackWidgetSnapshot.Record

    private func records(_ values: [String]) -> [Record] {
        values.enumerated().map { Record(keyword: "record \($0.offset)", value: $0.element) }
    }

    @Test("One record shows as the small widget")
    func small() {
        #expect(StackWidgetPreviewSize(records: records(["C24"])) == .small)
        #expect(StackWidgetPreviewSize(records: records(["Level B2 · Blue zone · Bay 147"])) == .small)
        #expect(StackWidgetPreviewSize.small.rowCount == 0)
    }

    @Test("The medium size holds the Stack while two rows show every record")
    func medium() {
        #expect(StackWidgetPreviewSize(records: records(["C24", "18A"])) == .medium)
        #expect(StackWidgetPreviewSize(records: records(["C24", "18A", "412", "B17", "4", "6"])) == .medium)
        #expect(StackWidgetPreviewSize(records: records(["Via Roma 12, Florence", "4F7K-2Q", "2580"])) == .medium)
        #expect(StackWidgetPreviewSize.medium.rowCount == 2)
    }

    @Test("The large size takes over once two rows leave a record out")
    func large() {
        #expect(StackWidgetPreviewSize(records: records(["C24", "18A", "412", "B17", "4", "6", "9"])) == .large)
        #expect(StackWidgetPreviewSize(records: records([
            "Via Roma 12, Florence", "Level B2 · Blue zone · Bay 147", "C24",
        ])) == .large)
        #expect(StackWidgetPreviewSize.large.rowCount == 4)
    }
}
