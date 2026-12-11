#if os(iOS) || os(macOS)
import MindropCore
import MindropDomain
import Observation

/// "Add Current Location" in the editor: finds the place and writes it below the value.
@available(iOS 26.0, macOS 26.0, *)
@MainActor
@Observable
public final class CurrentPlaceModel {
    public enum Outcome: Equatable, Sendable {
        /// The value with the place added.
        case added(String)
        case denied
        case unavailable
    }

    /// While looking, the button shows progress and a second tap does nothing.
    public private(set) var isLocating = false

    private let locator: any CurrentPlaceLocating

    public init(locator: any CurrentPlaceLocating) {
        self.locator = locator
    }

    /// Nil when a look is already under way.
    public func add(to value: String) async -> Outcome? {
        guard !isLocating else { return nil }
        isLocating = true
        defer { isLocating = false }
        do {
            return .added(try await locator.currentPlace().appended(to: value))
        } catch .denied {
            return .denied
        } catch {
            return .unavailable
        }
    }
}
#endif
