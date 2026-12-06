import Foundation

/// What copying a memory puts on the clipboard, and for how long. The value is always
/// copied exactly as saved; a sensitive one is kept to this device and cleared again.
public struct ClipboardItem: Equatable, Sendable {
    /// How long a sensitive value stays on the clipboard: enough to switch apps and paste.
    public static let sensitiveLifetime: TimeInterval = 90

    public let text: String
    /// Kept to this device: not offered to nearby devices through Universal Clipboard,
    /// and marked so that clipboard managers do not keep it.
    public let isConcealed: Bool
    /// When the clipboard lets it go. Nil keeps it until something else is copied.
    public let expiresAt: Date?

    public init(memory: Memory, now: Date) {
        self.init(memory.value, from: memory, now: now)
    }

    /// Part of a memory's value, such as a Wi-Fi password, under the memory's rules.
    public init(_ text: String, from memory: Memory, now: Date) {
        self.text = text
        isConcealed = memory.isSensitive
        expiresAt = memory.isSensitive ? now.addingTimeInterval(Self.sensitiveLifetime) : nil
    }
}
