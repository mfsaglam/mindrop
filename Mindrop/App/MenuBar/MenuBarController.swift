#if os(macOS)
import AppKit
import MindropCore
import MindropDomain
import MindropFeatures
import Observation
import SwiftUI

/// On the Mac, Mindrop lives only in the menu bar: this owns its icon, the panel it opens,
/// and the global shortcut that opens the panel from anywhere.
@MainActor
final class MenuBarController: NSObject, NSWindowDelegate {
    static let shared = MenuBarController()

    enum Origin {
        /// Under the menu bar icon.
        case statusItem
        /// Near the top of the screen with the pointer, as Spotlight opens.
        case shortcut
    }

    let presentation = MenuBarPresentation()
    private var statusItem: NSStatusItem?
    private lazy var panel = makePanel()

    override private init() {
        super.init()
    }

    /// Puts the icon in the menu bar and registers the shortcut. The first time, opens the
    /// panel on its introduction.
    func install() {
        let item = NSStatusBar.system.statusItem(withLength: NSStatusItem.squareLength)
        if let button = item.button {
            let image = NSImage(named: "MindropMenuBarMark")
            image?.isTemplate = true
            button.image = image
            button.setAccessibilityLabel("Mindrop")
            button.target = self
            button.action = #selector(statusItemClicked)
        }
        statusItem = item
        presentation.close = { [weak self] in self?.close() }
        presentation.resize = { [weak self] height in self?.resize(toHeight: height) }
        HotKeyCenter.shared.onPress = { [weak self] in self?.toggle(from: .shortcut) }
        presentation.shortcutIsRegistered = HotKeyCenter.shared.register(presentation.shortcut)
        if presentation.isFirstRun { show(from: .statusItem) }
    }

    func toggle(from origin: Origin) {
        panel.isVisible ? close() : show(from: origin)
    }

    func show(from origin: Origin) {
        // Everything else Mindrop does on returning to the foreground: the share
        // extension's saves, expiry, and what iCloud has.
        MindropSession.shared.refresh()
        presentation.panelWillOpen(clipboard: NSPasteboard.general.string(forType: .string))
        place(from: origin)
        panel.makeKeyAndOrderFront(nil)
        panel.invalidateShadow()
    }

    /// New Memory from Services, Shortcuts or Control Center, with details to start from.
    func showCapture(value: String = "") {
        if !value.isEmpty { presentation.fill(value: value) }
        show(from: .shortcut)
    }

    /// A Spotlight result: the memory, ready to copy, above the Stack.
    func open(memoryID: UUID) {
        presentation.open(memoryID: memoryID)
        show(from: .shortcut)
    }

    func close() {
        panel.orderOut(nil)
    }

    func windowDidResignKey(_ notification: Notification) {
        // A click anywhere else closes the panel, as a menu would.
        close()
    }

    @objc private func statusItemClicked() {
        toggle(from: .statusItem)
    }

    /// The content grew or shrank: keep the top edge where it is and move the bottom.
    /// Deferred to the next turn of the run loop, outside SwiftUI's layout pass.
    private func resize(toHeight height: CGFloat) {
        DispatchQueue.main.async { [self] in
            var frame = panel.frame
            guard abs(frame.height - height) > 0.5 else { return }
            let top = frame.maxY
            frame.size.height = height
            frame.origin.y = top - height
            panel.setFrame(frame, display: true)
            panel.invalidateShadow()
        }
    }

    private func place(from origin: Origin) {
        let size = NSSize(width: panel.frame.width, height: presentation.contentHeight)
        let screen: NSScreen?
        let topLeft: NSPoint
        if origin == .statusItem, let buttonWindow = statusItem?.button?.window {
            screen = buttonWindow.screen
            let anchor = buttonWindow.frame
            topLeft = NSPoint(x: anchor.midX - size.width / 2, y: anchor.minY - 6)
        } else {
            let pointer = NSEvent.mouseLocation
            screen = NSScreen.screens.first { NSMouseInRect(pointer, $0.frame, false) } ?? NSScreen.main
            let visible = screen?.visibleFrame ?? .zero
            topLeft = NSPoint(x: visible.midX - size.width / 2, y: visible.maxY - visible.height * 0.16)
        }
        let visible = screen?.visibleFrame ?? .zero
        let x = min(max(topLeft.x, visible.minX + 8), visible.maxX - size.width - 8)
        panel.setFrame(NSRect(x: x, y: topLeft.y - size.height, width: size.width, height: size.height), display: false)
    }

    private func makePanel() -> FloatingPanel {
        let panel = FloatingPanel(
            contentRect: NSRect(x: 0, y: 0, width: 360, height: 420),
            styleMask: [.nonactivatingPanel, .borderless, .fullSizeContentView],
            backing: .buffered,
            defer: true
        )
        panel.isFloatingPanel = true
        panel.level = .statusBar
        panel.collectionBehavior = [.canJoinAllSpaces, .fullScreenAuxiliary, .transient]
        panel.backgroundColor = .clear
        panel.isOpaque = false
        panel.hasShadow = true
        panel.hidesOnDeactivate = false
        panel.isMovable = false
        panel.isReleasedWhenClosed = false
        panel.delegate = self
        panel.onCancel = { [weak self] in self?.presentation.escape() }
        // The panel follows the content's height through `resize`, not through the hosting
        // view's own sizing, which re-entered layout while the window moved.
        let hosting = NSHostingView(rootView: MenuBarPanelView(session: .shared, presentation: presentation))
        hosting.sizingOptions = []
        panel.contentView = hosting
        return panel
    }
}

/// A borderless panel that takes typing without making Mindrop the active app.
final class FloatingPanel: NSPanel {
    var onCancel: (() -> Void)?

    override var canBecomeKey: Bool { true }
    override var canBecomeMain: Bool { false }

    override func cancelOperation(_ sender: Any?) {
        onCancel?()
    }
}

/// What the panel's view needs from outside it: the shortcut, Services and Spotlight's
/// requests, the clipboard, and whether this is the first run.
@MainActor
@Observable
final class MenuBarPresentation {
    private(set) var model: MenuBarModel?
    private(set) var isFirstRun = !UserDefaults.standard.bool(forKey: MenuBarPresentation.introSeenKey)
    /// Grows each time the panel opens, so the view can put the cursor back in the card.
    private(set) var openCount = 0
    /// Text on the clipboard as the panel opened, offered as the details.
    private(set) var clipboardText: String?
    private(set) var shortcut = GlobalShortcut.saved
    var shortcutIsRegistered = true
    /// The content's height, which the panel follows.
    @ObservationIgnored private(set) var contentHeight: CGFloat = 420
    @ObservationIgnored var close: () -> Void = {}
    @ObservationIgnored var resize: (CGFloat) -> Void = { _ in }
    @ObservationIgnored private var pendingValue: String?
    @ObservationIgnored private var pendingMemoryID: UUID?

    private static let introSeenKey = "menuBarIntroSeen"

    /// Once the library has loaded.
    func connect(to repository: MemoryRepository) {
        guard model == nil else { return }
        let model = MenuBarModel(repository: repository, copy: { Clipboard.copy($0) })
        if let pendingValue { model.useAsValue(pendingValue) }
        if let pendingMemoryID { model.open(memoryID: pendingMemoryID) }
        pendingValue = nil
        pendingMemoryID = nil
        self.model = model
    }

    func panelWillOpen(clipboard: String?) {
        openCount += 1
        clipboardText = clipboard?.trimmingCharacters(in: .whitespacesAndNewlines)
        model?.clearSelection()
    }

    func fill(value: String) {
        if let model { model.useAsValue(value) } else { pendingValue = value }
    }

    func open(memoryID: UUID) {
        if let model { model.open(memoryID: memoryID) } else { pendingMemoryID = memoryID }
    }

    func contentHeightChanged(to height: CGFloat) {
        contentHeight = height
        resize(height)
    }

    /// Escape: clears what is being written first, then closes.
    func escape() {
        if model?.cancel() != true { close() }
    }

    func finishIntro(opensAtLogin: Bool) {
        if opensAtLogin { try? LaunchAtLogin.setEnabled(true) }
        UserDefaults.standard.set(true, forKey: Self.introSeenKey)
        isFirstRun = false
    }

    /// While a new shortcut is being recorded, the old one must not open the panel.
    func pauseShortcut() {
        HotKeyCenter.shared.unregister()
    }

    func resumeShortcut() {
        shortcutIsRegistered = HotKeyCenter.shared.register(shortcut)
    }

    /// Keeps the new shortcut only if it can be registered; otherwise the old one stays.
    @discardableResult
    func changeShortcut(to newShortcut: GlobalShortcut) -> Bool {
        if HotKeyCenter.shared.register(newShortcut) {
            GlobalShortcut.saved = newShortcut
            shortcut = newShortcut
            shortcutIsRegistered = true
            return true
        }
        resumeShortcut()
        shortcutIsRegistered = false
        return false
    }
}
#endif
