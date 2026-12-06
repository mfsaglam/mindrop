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

@Suite("Stack widget size")
struct StackWidgetSizeTests {
    typealias Record = StackWidgetSnapshot.Record
    typealias Size = StackWidgetSize

    private func records(_ values: [String]) -> [Record] {
        values.enumerated().map { Record(keyword: "record \($0.offset)", value: $0.element) }
    }

    private let coffee = "Comandante C40 — 22 clicks for V60, 14 for espresso, 30 for French press. Clean burrs every 2 weeks."

    @Test("The small size shows the first record only")
    func smallShowsFirst() {
        #expect(Size.small.shownIndices(of: records(["C24", "18A"])) == [0])
        #expect(Size.small.shownIndices(of: []) == [])
    }

    @Test("A larger size reads its capacity, then the mosaic leaves out what finds no room")
    func shownIndices() {
        let values = ["Via Roma 12, Florence", "Level B2 · Blue zone · Bay 147", "C24"]
        // Two whole rows fill the medium size; the short code after them is left out.
        #expect(Size.medium.shownIndices(of: records(values)) == [0, 1])
        // A short record further down fills the gap a long one could not.
        #expect(Size.medium.shownIndices(of: records(["C24", "Via Roma 12", "18A", "412"])) == [0, 2, 3, 1])
        #expect(Size.large.shownIndices(of: records(values)) == [0, 1, 2])
        // Only the first twelve are read, however short.
        let thirteen = records((1...13).map(String.init))
        #expect(Size.large.shownIndices(of: thirteen) == Array(0..<12))
        #expect(Size.extraLarge.shownIndices(of: thirteen) == Array(0..<13))
    }

    @Test("A short lone record suits the small size; a long one a larger size")
    func suggestsForOne() {
        #expect(Size.suggested(for: records(["C24"])) == .small)
        #expect(Size.suggested(for: records(["Level B2 · Blue zone · Bay 147"])) == .small)
        #expect(Size.suggested(for: records([coffee])) == .medium)
        #expect(Size.suggested(for: records([String(repeating: "word ", count: 40)])) == .large)
    }

    @Test("The medium size suits the Stack while two rows show every record uncut")
    func suggestsMedium() {
        #expect(Size.suggested(for: records(["C24", "18A"])) == .medium)
        #expect(Size.suggested(for: records(["C24", "18A", "412", "B17", "4", "6"])) == .medium)
        #expect(Size.suggested(for: records(["Via Roma 12, Florence", "4F7K-2Q", "2580"])) == .medium)
    }

    @Test("The large size takes over once two rows leave a record out or cut one short")
    func suggestsLarge() {
        #expect(Size.suggested(for: records(["C24", "18A", "412", "B17", "4", "6", "9"])) == .large)
        #expect(Size.suggested(for: records(["Via Roma 12, Florence", "Level B2 · Blue zone · Bay 147", "C24"])) == .large)
        // Everything fits in two rows, but the long value needs more lines than they have.
        #expect(Size.medium.shownIndices(of: records(["C24", coffee])).count == 2)
        #expect(Size.suggested(for: records(["C24", coffee])) == .large)
    }

    @Test("When nothing shows the Stack uncut, the suggestion stays at the largest iPhone size")
    func suggestsAtMostLarge() {
        #expect(Size.suggested(for: records((1...20).map(String.init))) == .large)
        #expect(!Size.large.showsUncut(records((1...20).map(String.init))))
    }

    @Test("The picked size wins; otherwise the largest on the Home Screen; otherwise the suggestion")
    func preview() {
        let two = records(["C24", "18A"])
        #expect(Size.preview(chosen: .small, installed: [.large], records: two) == .small)
        #expect(Size.preview(chosen: nil, installed: [.small, .large], records: two) == .large)
        #expect(Size.preview(chosen: nil, installed: [], records: two) == .medium)
    }

    @Test("Picking the automatic size forgets the choice, so the preview keeps following")
    func choice() {
        let two = records(["C24", "18A"])
        #expect(Size.choice(picking: .medium, installed: [], records: two) == nil)
        #expect(Size.choice(picking: .large, installed: [], records: two) == .large)
        #expect(Size.choice(picking: .small, installed: [.small], records: two) == nil)
    }

    @Test("The note says when the size is on the Home Screen, suggested, or what is suggested instead")
    func note() {
        let two = records(["C24", "18A"])
        #expect(Size.note(for: .large, installed: [.large], records: two) == .onHomeScreen)
        #expect(Size.note(for: .medium, installed: [], records: two) == .suggested)
        #expect(Size.note(for: .small, installed: [], records: two) == .suggests(.medium))
    }
}
