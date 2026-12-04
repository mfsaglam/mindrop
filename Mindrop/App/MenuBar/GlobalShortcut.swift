#if os(macOS)
import AppKit
import Carbon.HIToolbox

/// The system-wide shortcut that opens the menu bar panel: a key and its modifiers, as it
/// is stored, registered and shown.
struct GlobalShortcut: Codable, Equatable {
    var keyCode: UInt32
    var modifierFlags: UInt
    /// The key as it is printed on the keyboard, for showing the shortcut.
    var key: String

    /// Control-Command-M. The usual launcher shortcuts belong to other tools: Option-Space
    /// to Raycast, Alfred, ChatGPT and Claude; Shift-Command-Space to 1Password;
    /// Control-Option-Space to switching input sources; Option-Command-M minimises windows.
    static let standard = GlobalShortcut(
        keyCode: UInt32(kVK_ANSI_M),
        modifierFlags: NSEvent.ModifierFlags([.control, .command]).rawValue,
        key: "M"
    )

    private static let defaultsKey = "globalShortcut"

    static var saved: GlobalShortcut {
        get {
            guard let data = UserDefaults.standard.data(forKey: defaultsKey),
                  let shortcut = try? JSONDecoder().decode(GlobalShortcut.self, from: data) else { return .standard }
            return shortcut
        }
        set {
            UserDefaults.standard.set(try? JSONEncoder().encode(newValue), forKey: defaultsKey)
        }
    }

    /// A key pressed while recording a new shortcut. Nil without Control, Option or
    /// Command: a shortcut of Shift and a letter would take that letter from every app.
    init?(event: NSEvent) {
        let flags = event.modifierFlags.intersection([.control, .option, .shift, .command])
        guard !flags.intersection([.control, .option, .command]).isEmpty else { return nil }
        let key: String
        switch Int(event.keyCode) {
        case kVK_Space: key = "Space"
        case kVK_Return: key = "↩"
        case kVK_Delete: key = "⌫"
        case kVK_Escape: return nil
        default:
            guard let characters = event.charactersIgnoringModifiers?.uppercased(), !characters.isEmpty else { return nil }
            key = characters
        }
        self.init(keyCode: UInt32(event.keyCode), modifierFlags: flags.rawValue, key: key)
    }

    init(keyCode: UInt32, modifierFlags: UInt, key: String) {
        self.keyCode = keyCode
        self.modifierFlags = modifierFlags
        self.key = key
    }

    private var flags: NSEvent.ModifierFlags { NSEvent.ModifierFlags(rawValue: modifierFlags) }

    /// Each key in the order macOS prints them: ⌃ ⌥ ⇧ ⌘, then the key.
    var keys: [String] {
        var keys: [String] = []
        if flags.contains(.control) { keys.append("⌃") }
        if flags.contains(.option) { keys.append("⌥") }
        if flags.contains(.shift) { keys.append("⇧") }
        if flags.contains(.command) { keys.append("⌘") }
        return keys + [key]
    }

    fileprivate var carbonModifiers: UInt32 {
        var modifiers = 0
        if flags.contains(.control) { modifiers |= controlKey }
        if flags.contains(.option) { modifiers |= optionKey }
        if flags.contains(.shift) { modifiers |= shiftKey }
        if flags.contains(.command) { modifiers |= cmdKey }
        return UInt32(modifiers)
    }
}

/// Registers the global shortcut with the Carbon event manager, which needs no
/// Accessibility permission and works in the sandbox.
@MainActor
final class HotKeyCenter {
    static let shared = HotKeyCenter()

    /// Called on the main actor each time the shortcut is pressed.
    var onPress: (() -> Void)?
    /// False when the last registration failed, usually because another app holds the shortcut.
    private(set) var isRegistered = false

    private var hotKey: EventHotKeyRef?
    private var handler: EventHandlerRef?

    private init() {}

    @discardableResult
    func register(_ shortcut: GlobalShortcut) -> Bool {
        installHandlerIfNeeded()
        unregister()
        let id = EventHotKeyID(signature: OSType(0x4D44_5250), id: 1) // "MDRP"
        let status = RegisterEventHotKey(
            shortcut.keyCode, shortcut.carbonModifiers, id, GetApplicationEventTarget(), 0, &hotKey
        )
        isRegistered = status == noErr
        if !isRegistered { hotKey = nil }
        return isRegistered
    }

    func unregister() {
        if let hotKey { UnregisterEventHotKey(hotKey) }
        hotKey = nil
        isRegistered = false
    }

    private func installHandlerIfNeeded() {
        guard handler == nil else { return }
        var pressed = EventTypeSpec(eventClass: OSType(kEventClassKeyboard), eventKind: UInt32(kEventHotKeyPressed))
        InstallEventHandler(GetApplicationEventTarget(), { _, _, _ in
            Task { @MainActor in HotKeyCenter.shared.onPress?() }
            return noErr
        }, 1, &pressed, nil, &handler)
    }
}
#endif
