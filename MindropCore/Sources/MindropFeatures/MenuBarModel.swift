#if os(iOS) || os(macOS)
import Foundation
import MindropCore
import MindropDomain
import Observation

/// What the Mac's menu bar panel shows and does: a memory being written at the top, the
/// Stack below it to copy from, and a memory a Spotlight result opened.
///
/// Kept apart from AppKit: copying goes through `copy`, so every rule here is testable.
@MainActor
@Observable
public final class MenuBarModel {
    /// How the memory being written will look in Spotlight.
    public struct SpotlightPreview: Equatable, Sendable {
        /// The line Spotlight draws, as it is built for the index.
        public let line: String
        /// The keyword typed in Spotlight to find it. Nil for a quick memory, found by
        /// the words in its value.
        public let keyword: String?
    }

    public let repository: MemoryRepository
    private let copyToPasteboard: (ClipboardItem) -> Void
    private let now: () -> Date

    // MARK: - The memory being written

    // Editing what a refused save complained about clears the complaint, so the card's
    // hint goes back to describing what is typed now.
    public var keyword = "" { didSet { problem = nil } }
    public var value = "" { didSet { problem = nil } }
    /// Nil hands the choice to the categorizer.
    public var category: MemoryCategory?
    public var lifetime: MemoryLifetime.Option = .forever
    public var isSensitive = false { didSet { problem = nil } }
    /// On by default: on the Mac, the Stack is what a new memory is usually for.
    public var addsToStack = true
    /// Why the last save was refused, so the card can point at the field.
    public private(set) var problem: MemoryValidationError?
    /// A save failed for a reason the user cannot fix by editing.
    public var changeFailed = false

    // MARK: - The Stack

    /// The Stack row chosen with the arrow keys, by position.
    public private(set) var selection: Int?
    /// The memory just copied, for the row's "Copied" confirmation.
    public private(set) var copiedID: UUID?

    /// A memory opened from a Spotlight result, shown above the Stack until dismissed.
    public private(set) var openedMemoryID: UUID?

    public init(
        repository: MemoryRepository,
        copy: @escaping (ClipboardItem) -> Void,
        now: @escaping () -> Date = { .now }
    ) {
        self.repository = repository
        self.copyToPasteboard = copy
        self.now = now
    }

    // MARK: - Writing

    public var hasDraft: Bool { !keyword.isEmpty || !value.isEmpty }

    /// Spotlight finds keywords of four characters and more. No keyword at all is fine.
    public var keywordIsTooShort: Bool { MemoryNormalizer.isTooShort(keyword: keyword) }

    /// Sensitive is on and there is no keyword: Spotlight would have nothing to show.
    public var sensitiveNeedsKeyword: Bool {
        isSensitive && MemoryNormalizer.normalizeKeyword(keyword).isEmpty
    }

    /// A sensitive memory never enters the Stack.
    public var canAddToStack: Bool { !isSensitive }

    /// Nil until the details hold something, and while it could not be saved as it is.
    public var spotlightPreview: SpotlightPreview? {
        guard let fields = try? MemoryNormalizer.validate(keyword: keyword, value: value, isSensitive: isSensitive)
        else { return nil }
        let draft = Memory(
            keyword: fields.keyword, value: fields.value, createdAt: now(), updatedAt: now(), isSensitive: isSensitive
        )
        return SpotlightPreview(
            line: SpotlightAttributesFactory.make(for: draft).displayName,
            keyword: draft.hasKeyword ? draft.keyword : nil
        )
    }

    /// Saves the memory being written and starts a new one. Nil when it could not be saved:
    /// `problem` says which field to fix, or `changeFailed` that storage failed.
    @discardableResult
    public func save() -> Memory? {
        problem = nil
        changeFailed = false
        let expiresAt = MemoryLifetime(lifetime, until: now()).expiry(from: now())
        do {
            let memory = try repository.create(
                keyword: keyword, value: value, expiresAt: expiresAt, isSensitive: isSensitive,
                addsToStack: addsToStack && canAddToStack
            )
            if let category { try repository.setCategory(category, for: memory) }
            clearDraft()
            return memory
        } catch let error as MemoryValidationError {
            problem = error
            return nil
        } catch {
            changeFailed = true
            return nil
        }
    }

    public func clearDraft() {
        keyword = ""
        value = ""
        category = nil
        lifetime = .forever
        isSensitive = false
        addsToStack = true
        problem = nil
        changeFailed = false
    }

    /// Escape: clears what is being written first. False when there was nothing to clear,
    /// so the panel closes instead.
    public func cancel() -> Bool {
        guard hasDraft || openedMemoryID != nil else { return false }
        clearDraft()
        openedMemoryID = nil
        return true
    }

    /// Text from elsewhere, such as the clipboard or a Services selection, as the details.
    public func useAsValue(_ text: String) {
        value = MemoryNormalizer.normalizeValue(text)
    }

    // MARK: - The Stack

    public var stack: [Memory] { repository.stackMemories }

    public func copy(_ memory: Memory) {
        copyToPasteboard(ClipboardItem(memory: memory, now: now()))
        copiedID = memory.id
        repository.recordUse(of: memory)
    }

    /// Command-1 to 9 and a click: copies the row at that position.
    public func copy(at index: Int) {
        let stack = stack
        guard stack.indices.contains(index) else { return }
        selection = index
        copy(stack[index])
    }

    /// Return: copies the chosen row. False when no row is chosen.
    @discardableResult
    public func copySelection() -> Bool {
        guard let selection else { return false }
        copy(at: selection)
        return true
    }

    /// The arrow keys: moves the choice, stopping at the first and the last row.
    public func moveSelection(by offset: Int) {
        let count = stack.count
        guard count > 0 else {
            selection = nil
            return
        }
        let start = selection ?? (offset > 0 ? -1 : count)
        selection = min(max(start + offset, 0), count - 1)
    }

    public func clearSelection() {
        selection = nil
    }

    /// The "Copied" confirmation has been shown long enough.
    public func copiedFeedbackEnded(for id: UUID) {
        if copiedID == id { copiedID = nil }
    }

    // MARK: - A Spotlight result

    public func open(memoryID: UUID) {
        openedMemoryID = memoryID
    }

    /// The opened memory, while it still exists and is not deleted.
    public var openedMemory: Memory? {
        openedMemoryID.flatMap(repository.memory(id:)).flatMap { $0.isDeleted ? nil : $0 }
    }

    public func closeOpenedMemory() {
        openedMemoryID = nil
    }
}
#endif
