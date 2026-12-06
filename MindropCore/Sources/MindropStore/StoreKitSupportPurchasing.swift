import MindropCore
import StoreKit

/// Mindrop Supporter through the App Store: a non-consumable, shared with Family Sharing
/// and bought once for every Apple platform (Universal Purchase).
public struct StoreKitSupportPurchasing: SupportPurchasing {
    /// Set in App Store Connect and `Mindrop.storekit`; never changes once sold.
    public static let productID = "mfsaglam.Mindrop.plus"

    public enum Failure: Error {
        case productUnavailable
    }

    public init() {}

    public func product() async throws -> SupportProduct? {
        try await storeProduct().map {
            SupportProduct(id: $0.id, displayName: $0.displayName, displayPrice: $0.displayPrice)
        }
    }

    public func purchase() async throws -> SupportPurchaseOutcome {
        guard let product = try await storeProduct() else { throw Failure.productUnavailable }
        switch try await product.purchase() {
        case .success(let verification):
            // An unverified transaction is not honoured, and stays unfinished.
            let transaction = try verification.payloadValue
            await transaction.finish()
            return .purchased
        case .pending:
            return .pending
        case .userCancelled:
            return .cancelled
        @unknown default:
            return .cancelled
        }
    }

    public func restore() async throws {
        try await AppStore.sync()
    }

    public func isSupporter() async -> Bool {
        for await result in Transaction.currentEntitlements {
            if case .verified(let transaction) = result, transaction.productID == Self.productID,
               transaction.revocationDate == nil {
                return true
            }
        }
        return false
    }

    /// Each transaction the store sends on its own, including ones left unfinished at the
    /// last launch, is finished and answered with the status it leaves.
    public func supporterChanges() -> AsyncStream<Bool> {
        AsyncStream { continuation in
            let task = Task {
                for await result in Transaction.updates {
                    if case .verified(let transaction) = result {
                        await transaction.finish()
                    }
                    continuation.yield(await isSupporter())
                }
                continuation.finish()
            }
            continuation.onTermination = { _ in task.cancel() }
        }
    }

    private func storeProduct() async throws -> Product? {
        try await Product.products(for: [Self.productID]).first
    }
}
