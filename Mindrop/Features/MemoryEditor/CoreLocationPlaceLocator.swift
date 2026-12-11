#if os(iOS)
import CoreLocation
import MapKit
import MindropCore
import MindropDomain

/// Core Location for the position, Apple Maps for the street address. Runs only when
/// "Add Current Location" is tapped, and asks for While Using access the first time.
/// The position is read on the device; finding its address sends it to Apple Maps.
struct CoreLocationPlaceLocator: CurrentPlaceLocating {
    func currentPlace() async throws(CurrentPlaceError) -> CurrentPlace {
        let location = try await Self.position()
        guard let coordinate = Coordinate(
            latitude: location.coordinate.latitude, longitude: location.coordinate.longitude
        ) else { throw .unavailable }
        return CurrentPlace(coordinate: coordinate, address: await Self.address(of: location))
    }

    /// The most precise position within a few seconds, or sooner once it is within a few
    /// metres. A first permission prompt gets a minute to be answered.
    private static func position() async throws(CurrentPlaceError) -> CLLocation {
        let wait: Duration = await isUndecided() ? .seconds(60) : .seconds(8)
        let result = await withTaskGroup(of: Result<CLLocation, CurrentPlaceError>?.self) { group -> Result<CLLocation, CurrentPlaceError>? in
            group.addTask { await track() }
            group.addTask {
                try? await Task.sleep(for: wait)
                return nil
            }
            let first = await group.next() ?? nil
            group.cancelAll()
            if let first { return first }
            // Time is up: the tracking stops and answers with the best it had.
            return await group.next() ?? nil
        }
        guard let result else { throw .unavailable }
        return try result.get()
    }

    private static func track() async -> Result<CLLocation, CurrentPlaceError> {
        let session = CLServiceSession(authorization: .whenInUse)
        defer { session.invalidate() }
        var best: CLLocation?
        do {
            for try await update in CLLocationUpdate.liveUpdates() {
                if update.authorizationDenied || update.authorizationDeniedGlobally || update.authorizationRestricted {
                    return .failure(.denied)
                }
                guard let location = update.location, location.horizontalAccuracy >= 0 else { continue }
                if best.map({ location.horizontalAccuracy < $0.horizontalAccuracy }) ?? true { best = location }
                if location.horizontalAccuracy <= 20 { break }
            }
        } catch {
            // Cancelled when the time is up; the best position so far still counts.
        }
        return best.map { .success($0) } ?? .failure(.unavailable)
    }

    @MainActor
    private static func isUndecided() -> Bool {
        CLLocationManager().authorizationStatus == .notDetermined
    }

    @MainActor
    private static func address(of location: CLLocation) async -> String? {
        guard let request = MKReverseGeocodingRequest(location: location),
              let item = try? await request.mapItems.first
        else { return nil }
        return item.address?.shortAddress ?? item.address?.fullAddress
    }
}
#endif
