import MindropDomain

/// Finds where the device is, asking for permission the first time. Core Location and
/// Apple Maps in the app; a fake in tests.
public protocol CurrentPlaceLocating: Sendable {
    /// The device's position and, when it could be found, its street address.
    func currentPlace() async throws(CurrentPlaceError) -> CurrentPlace
}

public enum CurrentPlaceError: Error, Sendable, Equatable {
    /// Location access is off for Mindrop, or for the whole device.
    case denied
    /// No position in time: indoors, underground, or no signal.
    case unavailable
}
