#if os(iOS) || os(macOS)
import Foundation
import MindropCore
import MindropTheme
import Observation

/// Mindrop Supporter: the product and its price, buying and restoring it, whether this
/// person is a supporter, and the themes and icons that thank them.
///
/// A refund or a family member leaving takes supporter status away. The theme then goes
/// back to Cobalt; the icon stays, since changing it would put up a system alert for
/// something the user did not do.
@available(iOS 26.0, macOS 26.0, *)
@MainActor
@Observable
public final class SupportModel {
    public enum Activity: Equatable, Sendable {
        case idle
        case purchasing
        case restoring
    }

    public private(set) var product: SupportProduct?
    /// The store could not be reached or does not sell it here; `loadProduct` tries again.
    public private(set) var productUnavailable = false
    public private(set) var activity: Activity = .idle
    /// Waiting for Ask to Buy. The answer arrives later through the store.
    public private(set) var isPending = false
    public private(set) var isSupporter = false
    /// A purchase just went through, so the screen can say thank you.
    public private(set) var didPurchase = false
    /// The last restore finished without finding a purchase.
    public private(set) var restoreFoundNothing = false
    /// A purchase, restore or icon change failed. The screen shows an alert and resets it.
    public var actionFailed = false
    public private(set) var theme: Theme
    public private(set) var icon: AppIcon

    /// Supporter perks ship switched off (`SupporterPerks.isEnabled`); until then nothing unlocks.
    public var perksUnlocked: Bool { perksEnabled && isSupporter }

    /// Follows the store's changes once `start` ran; exposed so tests can await it.
    @ObservationIgnored public private(set) var changesTask: Task<Void, Never>?

    private let store: any SupportPurchasing
    private let perksEnabled: Bool
    private let settings: UserDefaults
    private let themeDefaults: UserDefaults?
    private let setIcon: @MainActor (AppIcon) async throws -> Void
    private let themeChanged: @MainActor () -> Void

    nonisolated static let lastKnownStatusKey = "supporter.lastKnownStatus"

    /// - Parameters:
    ///   - settings: where the last known status is kept, to tell a refund from someone
    ///     who never bought.
    ///   - themeDefaults: where the chosen theme lives, read by the app and the widget.
    ///   - setIcon: changes the Home Screen icon.
    ///   - themeChanged: called after the theme changes, to reload the widget.
    public init(
        store: any SupportPurchasing,
        perksEnabled: Bool = SupporterPerks.isEnabled,
        settings: UserDefaults = .standard,
        themeDefaults: UserDefaults? = ThemeSetting.defaults,
        icon: AppIcon,
        setIcon: @escaping @MainActor (AppIcon) async throws -> Void,
        themeChanged: @escaping @MainActor () -> Void
    ) {
        self.store = store
        self.perksEnabled = perksEnabled
        self.settings = settings
        self.themeDefaults = themeDefaults
        self.icon = icon
        self.setIcon = setIcon
        self.themeChanged = themeChanged
        theme = ThemeSetting.chosen(in: themeDefaults) ?? .cobalt
    }

    isolated deinit {
        changesTask?.cancel()
    }

    /// Reads the status, starts following changes and loads the product. Once per launch;
    /// later calls do nothing.
    public func start() async {
        guard changesTask == nil else { return }
        let changes = store.supporterChanges()
        changesTask = Task { [weak self] in
            for await status in changes {
                self?.apply(status)
            }
        }
        apply(await store.isSupporter())
        await loadProduct()
    }

    public func loadProduct() async {
        do {
            product = try await store.product()
        } catch {
            product = nil
        }
        productUnavailable = product == nil
    }

    public func purchase() async {
        guard activity == .idle else { return }
        activity = .purchasing
        defer { activity = .idle }
        do {
            switch try await store.purchase() {
            case .purchased:
                isPending = false
                didPurchase = true
                apply(true)
            case .pending:
                isPending = true
            case .cancelled:
                break
            }
        } catch {
            actionFailed = true
        }
    }

    public func restore() async {
        guard activity == .idle else { return }
        activity = .restoring
        defer { activity = .idle }
        restoreFoundNothing = false
        do {
            try await store.restore()
            apply(await store.isSupporter())
            restoreFoundNothing = !isSupporter
        } catch {
            actionFailed = true
        }
    }

    /// The screen has told the user a restore found nothing.
    public func dismissRestoreResult() {
        restoreFoundNothing = false
    }

    // MARK: - Perks

    public func chooseTheme(_ theme: Theme) {
        guard perksUnlocked, theme != self.theme else { return }
        save(theme)
    }

    public func chooseIcon(_ icon: AppIcon) async {
        guard perksUnlocked, icon != self.icon else { return }
        do {
            try await setIcon(icon)
            self.icon = icon
        } catch {
            actionFailed = true
        }
    }

    // MARK: -

    /// Takes in the store's answer. Perks are taken back only when the status falls from
    /// supporter to not, so someone who never bought keeps what a Debug build set.
    private func apply(_ status: Bool) {
        let wasSupporter = settings.bool(forKey: Self.lastKnownStatusKey)
        isSupporter = status
        settings.set(status, forKey: Self.lastKnownStatusKey)
        if status { isPending = false }
        // Read from the defaults, not `theme`: the Debug picker writes there directly.
        if wasSupporter, !status, ThemeSetting.chosen(in: themeDefaults) ?? .cobalt != .cobalt {
            save(.cobalt)
        }
    }

    private func save(_ theme: Theme) {
        self.theme = theme
        ThemeSetting.choose(theme, in: themeDefaults)
        themeChanged()
    }
}
#endif
