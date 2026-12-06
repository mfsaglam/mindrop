import Foundation
import MindropFeatures
import Testing

@Suite("Memory grid mosaic")
struct MemoryMosaicTests {
    typealias Width = MemoryMosaic.Width

    /// An iPhone's row: 358 points, 12 between cards, short cards at least 100 wide.
    private func mosaic(_ widths: [Width], rowWidth: CGFloat = 358) -> MemoryMosaic {
        MemoryMosaic(widths: widths, rowWidth: rowWidth, spacing: 12, minimumShortWidth: 100)
    }

    @Test("A value's length decides its width", arguments: [
        ("C24", Width.short), ("EU 42", .short), (" 4471#\n", .short),
        ("Q7M4LX", .medium), ("305XL black", .medium), ("+90 212 555 0147", .medium),
        ("Level B2 blue zone 147", .long), ("B2\n147", .long),
    ])
    func width(value: String, expected: Width) {
        #expect(Width(value: value) == expected)
    }

    @Test("A hidden value takes the middle width, and artwork at least that")
    func hiddenAndArtwork() {
        #expect(Width(value: "1234", isHidden: true) == .medium)
        #expect(Width(value: "Comandante C40, 22 clicks for V60", isHidden: true) == .medium)
        #expect(Width(value: "Dune", hasArtwork: true) == .medium)
        #expect(Width(value: "The Lord of the Rings: The Two Towers", hasArtwork: true) == .long)
    }

    @Test("Units: two per short card that fits, never fewer than two")
    func units() {
        #expect(MemoryMosaic.units(rowWidth: 358, spacing: 12, minimumShortWidth: 100) == 6)
        #expect(MemoryMosaic.units(rowWidth: 800, spacing: 12, minimumShortWidth: 120) == 12)
        #expect(MemoryMosaic.units(rowWidth: 358, spacing: 12, minimumShortWidth: 400) == 2)
        #expect(MemoryMosaic.units(rowWidth: 0, spacing: 12, minimumShortWidth: 100) == 2)
    }

    @Test("A gap is filled by a later card that fits, as in the widget")
    func fillsGaps() {
        let rows = mosaic([.short, .long, .short, .short, .medium, .medium]).rows

        #expect(rows.map(\.items) == [[0, 2, 3], [1], [4, 5]])
    }

    @Test("A gap only takes from the next row's worth of cards")
    func boundedLookahead() {
        let rows = mosaic([.medium, .long, .long, .long, .short]).rows

        #expect(rows.map(\.items) == [[0], [1], [2], [3], [4]])
    }

    @Test("Full rows line up: three shorts, two mediums and a long are the same width")
    func fullRowWidths() throws {
        let rows = mosaic([.short, .short, .short, .medium, .medium, .long]).rows
        let total = rows.map { $0.widths.reduce(0, +) + CGFloat($0.widths.count - 1) * 12 }

        #expect(rows.map(\.items) == [[0, 1, 2], [3, 4], [5]])
        #expect(total.allSatisfy { abs($0 - 358) < 0.001 })
        let short = try #require(rows.first?.widths.first)
        #expect(abs(short - (358 - 24) / 3) < 0.001)
    }

    @Test("A row with room left stretches its cards; the last row keeps their own widths")
    func stretching() {
        let rows = mosaic([.medium, .long, .long, .long, .short, .short]).rows

        #expect(rows.map(\.items) == [[0], [1], [2], [3], [4, 5]])
        #expect(rows[0].widths == [358])
        #expect(rows[4].widths.allSatisfy { abs($0 - (358 - 24) / 3) < 0.001 })
    }

    @Test("A card wider than the row takes the whole row")
    func narrowRow() {
        let rows = mosaic([.long, .medium, .short], rowWidth: 200).rows

        #expect(rows.map(\.items) == [[0], [1], [2]])
        #expect(rows.flatMap(\.widths).allSatisfy { abs($0 - 200) < 0.001 })
    }

    @Test("Rows take their widths in turn, each packed for its own page")
    func alternatingWidths() {
        // iPhone Duo: a 419-point leading page holds three shorts, a 220-point trailing one two.
        let mosaic = MemoryMosaic(
            widths: [.short, .short, .short, .short, .short, .short, .short, .short],
            rowWidths: [419, 220], spacing: 12, minimumShortWidth: 100
        )
        #expect(mosaic.rows.map(\.items) == [[0, 1, 2], [3, 4], [5, 6, 7]])
        #expect(mosaic.rows[0].widths.allSatisfy { abs($0 - (419 - 24) / 3) < 0.001 })
        #expect(mosaic.rows[1].widths.allSatisfy { abs($0 - (220 - 12) / 2) < 0.001 })
    }

    @Test("A long card fills whichever page its row is on")
    func longOnEachPage() {
        let mosaic = MemoryMosaic(widths: [.long, .long], rowWidths: [419, 337], spacing: 12, minimumShortWidth: 100)
        #expect(mosaic.rows.map(\.widths) == [[419], [337]])
    }

    @Test("One width is the single-column mosaic")
    func oneWidth() {
        let widths: [Width] = [.short, .medium, .long, .short, .short]
        #expect(MemoryMosaic(widths: widths, rowWidths: [358], spacing: 12, minimumShortWidth: 100) == mosaic(widths))
        #expect(MemoryMosaic(widths: widths, rowWidths: [], spacing: 12, minimumShortWidth: 100).rows.isEmpty)
    }

    @Test("No cards, no rows")
    func empty() {
        #expect(mosaic([]).rows.isEmpty)
    }
}
