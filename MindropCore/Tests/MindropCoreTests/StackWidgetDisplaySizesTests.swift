import Foundation
import MindropWidgetData
import Testing

@Suite("Stack widget display sizes")
struct StackWidgetDisplaySizesTests {
    typealias Sizes = StackWidgetDisplaySizes
    typealias Size = StackWidgetDisplaySizes.Size

    @Test("A recorded size is the preview's frame")
    func recordedIsExact() {
        let sizes = Sizes().recording(.large, width: 366, height: 382)
        #expect(sizes.frame(for: .large, available: 388) == Size(width: 366, height: 382))
    }

    @Test("A recorded size shrinks to fit, keeping its proportions")
    func recordedShrinks() {
        let sizes = Sizes().recording(.medium, width: 360, height: 170)
        #expect(sizes.frame(for: .medium, available: 180) == Size(width: 180, height: 85))
    }

    @Test("With nothing recorded, the preview estimates a 6.3-inch iPhone's sizes")
    func estimatesWithoutRecords() {
        let sizes = Sizes()
        #expect(sizes.frame(for: .small, available: 370) == Size(width: 170, height: 170))
        #expect(sizes.frame(for: .medium, available: 370) == Size(width: 364, height: 170))
        #expect(sizes.frame(for: .large, available: 370) == Size(width: 364, height: 382))
    }

    @Test("An estimate never runs wider than the room")
    func estimateFitsTheRoom() {
        #expect(Sizes().frame(for: .large, available: 338) == Size(width: 338, height: 356))
    }

    @Test("A size not recorded yet takes its width from one that is")
    func estimateFollowsARecordedSize() {
        let sizes = Sizes().recording(.large, width: 338, height: 354)
        #expect(sizes.frame(for: .medium, available: 400) == Size(width: 338, height: 157))
        let fromSmall = Sizes().recording(.small, width: 158, height: 158)
        #expect(fromSmall.frame(for: .large, available: 400).width == 340)
    }

    @Test("The extra-large estimate is two columns and a gap")
    func extraLargeEstimate() {
        let size = Sizes().frame(for: .extraLarge, available: 1000)
        #expect(size == Size(width: 752, height: 382))
    }

    @Test("Large and extra large share a recorded height, as on an iPad's square large widget")
    func tallSizesShareHeight() {
        let iPad = Sizes().recording(.large, width: 342, height: 342)
        #expect(iPad.frame(for: .extraLarge, available: 1000) == Size(width: 708, height: 342))
        let fromExtraLarge = Sizes().recording(.extraLarge, width: 708, height: 342)
        #expect(fromExtraLarge.frame(for: .large, available: 1000) == Size(width: 342, height: 342))
        #expect(iPad.frame(for: .extraLarge, available: 708) == Size(width: 708, height: 342))
    }

    @Test("An empty measure changes nothing")
    func emptyMeasureIgnored() {
        let sizes = Sizes().recording(.small, width: 170, height: 170)
        #expect(sizes.recording(.small, width: 0, height: 0) == sizes)
    }

    @Test("Recorded sizes survive the shared file")
    func roundTrip() throws {
        let sizes = Sizes().recording(.small, width: 170, height: 170).recording(.large, width: 366, height: 382)
        let url = FileManager.default.temporaryDirectory.appending(path: "widget-sizes-\(UUID()).json")
        defer { try? FileManager.default.removeItem(at: url) }
        try JSONEncoder().encode(sizes).write(to: url)
        #expect(Sizes.read(from: url) == sizes)
        #expect(Sizes.read(from: nil) == Sizes())
    }
}
