import Foundation

/// Mindrop Supporter as the store sells it: a one-time purchase, shown with its local price.
public struct SupportProduct: Equatable, Sendable {
    public let id: String
    public let displayName: String
    /// Formatted for the user's storefront, "$4.99" or "4,99 €".
    public let displayPrice: String

    public init(id: String, displayName: String, displayPrice: String) {
        self.id = id
        self.displayName = displayName
        self.displayPrice = displayPrice
    }
}

/// How a purchase ended, when it did not fail.
public enum SupportPurchaseOutcome: Equatable, Sendable {
    case purchased
    /// Waiting for someone else, as with Ask to Buy; `supporterChanges` reports the answer.
    case pending
    case cancelled
}

/// Buying Mindrop Supporter and knowing whether this person has. Implemented with StoreKit
/// by `StoreKitSupportPurchasing` in `MindropStore`.
public protocol SupportPurchasing: Sendable {
    /// The product, or nil when the store does not offer it here.
    func product() async throws -> SupportProduct?
    func purchase() async throws -> SupportPurchaseOutcome
    /// Asks the store for purchases this device does not know about yet.
    func restore() async throws
    /// Whether this person owns it now, bought themselves or shared by their family.
    func isSupporter() async -> Bool
    /// Supporter status after each change made outside a `purchase()` call: an approved
    /// Ask to Buy, a purchase on another device, a refund, a family member leaving.
    func supporterChanges() -> AsyncStream<Bool>
}
