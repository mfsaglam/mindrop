import Foundation
@testable import MindropCore
@testable import MindropDomain
import MindropFeatures
@testable import MindropSpotlight
import Testing

@Suite("Current location in a value")
struct CurrentPlaceTests {
    private let point = Coordinate(latitude: 41.023456, longitude: 29.025614)!

    @Test("The address goes over the coordinates, below what is already written")
    func appendsBelowTheValue() {
        let place = CurrentPlace(coordinate: point, address: "Moda Cd. 12\nKadıköy")
        #expect(place.appended(to: "B2, pillar 14\n") == "B2, pillar 14\nModa Cd. 12, Kadıköy\n41.02346, 29.02561")
        #expect(place.appended(to: "  ") == "Moda Cd. 12, Kadıköy\n41.02346, 29.02561")
        #expect(CurrentPlace(coordinate: point, address: " ").appended(to: "") == "41.02346, 29.02561")
    }

    @Test("Coordinates are written with a point in every language")
    func pointInEveryLanguage() {
        #expect(Coordinate(latitude: -33.8568, longitude: 151.2153)!.text == "-33.85680, 151.21530")
        #expect(Coordinate(latitude: 91, longitude: 0) == nil)
        #expect(Coordinate(latitude: 0, longitude: -181) == nil)
    }

    @Test("A line of coordinates is read back; plain numbers and other text are not")
    func readsCoordinatesBack() {
        #expect(ValueDetector.coordinate(in: "B2\nModa Cd. 12\n41.02346, 29.02561") == Coordinate(latitude: 41.02346, longitude: 29.02561))
        #expect(ValueDetector.coordinate(in: " -33.8568 ,151.2153 ") == Coordinate(latitude: -33.8568, longitude: 151.2153))
        #expect(ValueDetector.coordinate(in: "12, 40") == nil)
        #expect(ValueDetector.coordinate(in: "Table 4.5, 6.5 kg") == nil)
        #expect(ValueDetector.coordinate(in: "95.0, 29.0") == nil)
        #expect(ValueDetector.coordinate(in: "1,5") == nil)
    }

    @Test("Spotlight gets the written point for Directions, with no lookup and never for a sensitive memory")
    func spotlightDirections() {
        var parking = makeMemory(keyword: "parking", value: "B2\n41.02346, 29.02561")
        let attributes = SpotlightAttributesFactory.make(for: parking)
        #expect(attributes.coordinate == Coordinate(latitude: 41.02346, longitude: 29.02561))
        #expect(attributes.address == nil)

        parking.isSensitive = true
        #expect(SpotlightAttributesFactory.make(for: parking).coordinate == nil)
    }

    @Test("The written point is used as it is; the address is not looked up")
    func indexerSkipsLookup() async {
        let lookups = LookupCounter()
        let locate: @Sendable (String) async -> SpotlightLocation? = { _ in
            await lookups.add()
            return SpotlightLocation(latitude: 0, longitude: 0)
        }
        var home = makeMemory(keyword: "parking", value: "Moda Cd. 12, Kadıköy, İstanbul\n41.02346, 29.02561")
        home.category = CategoryAssignment(category: .address, source: .manual)
        let attributes = SpotlightAttributesFactory.make(for: home, options: SpotlightOptions(offersDirections: true))
        let location = await CoreSpotlightIndexer.location(for: attributes, locate: locate)
        #expect(location == SpotlightLocation(latitude: 41.02346, longitude: 29.02561))
        #expect(await lookups.value == 0)
    }
}

private actor LookupCounter {
    private(set) var value = 0
    func add() { value += 1 }
}

@Suite("Add Current Location")
@MainActor
struct CurrentPlaceModelTests {
    @available(iOS 26.0, macOS 26.0, *)
    @Test("The place is added to the value")
    func adds() async {
        let place = CurrentPlace(coordinate: Coordinate(latitude: 41, longitude: 29)!, address: "Moda Cd. 12")
        let model = CurrentPlaceModel(locator: CurrentPlaceLocatorFake(result: .success(place)))
        #expect(await model.add(to: "B2") == .added("B2\nModa Cd. 12\n41.00000, 29.00000"))
        #expect(!model.isLocating)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Access turned off and no position are told apart")
    func failures() async {
        #expect(await CurrentPlaceModel(locator: CurrentPlaceLocatorFake(result: .failure(.denied))).add(to: "") == .denied)
        #expect(await CurrentPlaceModel(locator: CurrentPlaceLocatorFake(result: .failure(.unavailable))).add(to: "") == .unavailable)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A second tap while looking does nothing")
    func secondTap() async {
        let locator = CurrentPlaceLocatorFake(result: .failure(.unavailable), waits: true)
        let model = CurrentPlaceModel(locator: locator)
        async let first = model.add(to: "")
        await locator.started()
        #expect(model.isLocating)
        #expect(await model.add(to: "") == nil)
        await locator.finish()
        #expect(await first == .unavailable)
    }
}
