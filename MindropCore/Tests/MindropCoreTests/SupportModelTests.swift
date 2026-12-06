import Foundation
@testable import MindropCore
@testable import MindropFeatures
import MindropTheme
import Testing

@Suite("Mindrop Supporter")
@MainActor
struct SupportModelTests {
    /// A model on a fake store, with throwaway defaults for its status and the theme.
    @available(iOS 26.0, macOS 26.0, *)
    @MainActor
    final class Harness {
        let store: SupportStoreFake
        let settings: UserDefaults
        let themeDefaults: UserDefaults
        private let suites: [String]
        var themeChanges = 0
        var iconsSet: [AppIcon] = []
        var iconFails = false
        private(set) var model: SupportModel!

        init(store: SupportStoreFake = SupportStoreFake(), perksEnabled: Bool = true, wasSupporter: Bool = false, theme: Theme? = nil) {
            self.store = store
            suites = ["SupportModelTests-\(UUID().uuidString)", "SupportModelTests-\(UUID().uuidString)"]
            settings = UserDefaults(suiteName: suites[0])!
            themeDefaults = UserDefaults(suiteName: suites[1])!
            if wasSupporter { settings.set(true, forKey: SupportModel.lastKnownStatusKey) }
            if let theme { ThemeSetting.choose(theme, in: themeDefaults) }
            model = SupportModel(
                store: store,
                perksEnabled: perksEnabled,
                settings: settings,
                themeDefaults: themeDefaults,
                icon: .cobalt,
                setIcon: { [unowned self] icon in
                    if iconFails { throw CocoaError(.featureUnsupported) }
                    iconsSet.append(icon)
                },
                themeChanged: { [unowned self] in themeChanges += 1 }
            )
        }

        var savedTheme: Theme? { ThemeSetting.chosen(in: themeDefaults) }

        /// Delivers what the store reported, by ending its change stream and awaiting the model.
        func settle() async {
            store.finishChanges()
            await model.changesTask?.value
        }

        isolated deinit {
            for suite in suites { UserDefaults.standard.removePersistentDomain(forName: suite) }
        }
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Starting reads the status and the product with its price")
    func start() async {
        let harness = Harness(store: SupportStoreFake(isSupporter: true))
        await harness.model.start()

        #expect(harness.model.isSupporter)
        #expect(harness.model.perksUnlocked)
        #expect(harness.model.product?.displayPrice == "$4.99")
        #expect(!harness.model.productUnavailable)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A missing or unreachable product is unavailable until a retry finds it")
    func productUnavailable() async {
        let store = SupportStoreFake(product: nil)
        let harness = Harness(store: store)
        await harness.model.start()
        #expect(harness.model.productUnavailable)

        store.offer(SupportStoreFake.supporter, fails: true)
        await harness.model.loadProduct()
        #expect(harness.model.productUnavailable)

        store.offer(SupportStoreFake.supporter)
        await harness.model.loadProduct()
        #expect(harness.model.product == SupportStoreFake.supporter)
        #expect(!harness.model.productUnavailable)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Perks stay locked while they are switched off, even for a supporter")
    func perksSwitchedOff() async {
        let harness = Harness(store: SupportStoreFake(isSupporter: true), perksEnabled: false)
        await harness.model.start()

        #expect(harness.model.isSupporter)
        #expect(!harness.model.perksUnlocked)
        harness.model.chooseTheme(.ocean)
        await harness.model.chooseIcon(.ocean)
        #expect(harness.savedTheme == nil)
        #expect(harness.iconsSet.isEmpty)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A purchase makes a supporter and says thank you")
    func purchase() async {
        let harness = Harness()
        await harness.model.start()
        #expect(!harness.model.perksUnlocked)

        await harness.model.purchase()
        #expect(harness.model.isSupporter)
        #expect(harness.model.didPurchase)
        #expect(harness.model.perksUnlocked)
        #expect(harness.model.activity == .idle)
        #expect(harness.settings.bool(forKey: SupportModel.lastKnownStatusKey))
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Cancelling changes nothing; a failure raises the flag")
    func cancelAndFail() async {
        let harness = Harness()
        await harness.model.start()

        harness.store.endPurchases(with: .cancelled)
        await harness.model.purchase()
        #expect(!harness.model.isSupporter)
        #expect(!harness.model.actionFailed)

        harness.store.endPurchases(with: .purchased, fails: true)
        await harness.model.purchase()
        #expect(!harness.model.isSupporter)
        #expect(harness.model.actionFailed)
        #expect(harness.model.activity == .idle)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Ask to Buy waits, and the approval arrives through the store")
    func askToBuy() async {
        let harness = Harness()
        await harness.model.start()

        harness.store.endPurchases(with: .pending)
        await harness.model.purchase()
        #expect(harness.model.isPending)
        #expect(!harness.model.isSupporter)

        harness.store.report(true)
        await harness.settle()
        #expect(harness.model.isSupporter)
        #expect(!harness.model.isPending)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Restoring finds a purchase, or says it found none")
    func restore() async {
        let harness = Harness()
        await harness.model.start()

        harness.store.restoreFinds(false)
        await harness.model.restore()
        #expect(harness.model.restoreFoundNothing)
        #expect(!harness.model.isSupporter)
        harness.model.dismissRestoreResult()
        #expect(!harness.model.restoreFoundNothing)

        harness.store.restoreFinds(true)
        await harness.model.restore()
        #expect(!harness.model.restoreFoundNothing)
        #expect(harness.model.isSupporter)

        harness.store.restoreFinds(true, fails: true)
        await harness.model.restore()
        #expect(harness.model.actionFailed)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A supporter chooses a theme and an icon")
    func choosePerks() async {
        let harness = Harness(store: SupportStoreFake(isSupporter: true))
        await harness.model.start()

        harness.model.chooseTheme(.amber)
        #expect(harness.model.theme == .amber)
        #expect(harness.savedTheme == .amber)
        #expect(harness.themeChanges == 1)

        await harness.model.chooseIcon(.ivory)
        #expect(harness.model.icon == .ivory)
        #expect(harness.iconsSet == [.ivory])

        harness.iconFails = true
        await harness.model.chooseIcon(.plum)
        #expect(harness.model.icon == .ivory)
        #expect(harness.model.actionFailed)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A non-supporter cannot choose")
    func lockedForNonSupporters() async {
        let harness = Harness()
        await harness.model.start()

        harness.model.chooseTheme(.amber)
        await harness.model.chooseIcon(.amber)
        #expect(harness.savedTheme == nil)
        #expect(harness.iconsSet.isEmpty)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A refund puts the theme back to Cobalt and leaves the icon")
    func refund() async {
        let harness = Harness(store: SupportStoreFake(isSupporter: true), wasSupporter: true, theme: .plum)
        await harness.model.start()
        await harness.model.chooseIcon(.ocean)

        harness.store.report(false)
        await harness.settle()
        #expect(!harness.model.isSupporter)
        #expect(!harness.model.perksUnlocked)
        #expect(harness.model.theme == .cobalt)
        #expect(harness.savedTheme == nil)
        #expect(harness.themeChanges == 1)
        #expect(harness.model.icon == .ocean)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("A refund while the app was closed is caught at the next start")
    func refundWhileClosed() async {
        let harness = Harness(store: SupportStoreFake(isSupporter: false), wasSupporter: true, theme: .graphite)
        await harness.model.start()

        #expect(harness.savedTheme == nil)
        #expect(harness.model.theme == .cobalt)
    }

    @available(iOS 26.0, macOS 26.0, *)
    @Test("Someone who never bought keeps a theme set another way, as by the Debug picker")
    func neverSupporterKeepsTheme() async {
        let harness = Harness(theme: .amber)
        await harness.model.start()
        harness.store.report(false)
        await harness.settle()

        #expect(harness.savedTheme == .amber)
        #expect(harness.themeChanges == 0)
    }
}
