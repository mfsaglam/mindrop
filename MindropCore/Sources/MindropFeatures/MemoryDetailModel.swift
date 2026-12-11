#if os(iOS) || os(macOS)
import Foundation
import MindropCore
import MindropDomain
import Observation

/// What the detail screen shows and does: the memory as it stands, its Stack, expiry and
/// category, choosing or dismissing film and TV suggestions, and whether a change failed.
///
/// Not tied to one memory: on iPad and Mac the same screen follows the selection, so every
/// call names the memory it is about.
@available(iOS 26.0, macOS 26.0, *)
@MainActor
@Observable
public final class MemoryDetailModel {
    /// Suggestions the user just dismissed, kept so the dismissal can be undone until the deadline.
    public struct DismissedSuggestion: Sendable {
        public let memory: Memory
        public let titles: [MemoryMedia.Title]
        public let deadline: ContinuousClock.Instant
    }

    public let repository: MemoryRepository
    /// A change could not be saved. The screen shows an alert and resets it.
    public var changeFailed = false
    public private(set) var dismissedSuggestion: DismissedSuggestion?
    /// The memory as last seen, so the screen keeps showing what it just saved.
    private var displayed: Memory?

    public init(repository: MemoryRepository) {
        self.repository = repository
    }

    // MARK: - The memory

    public func memory(id: UUID) -> Memory? {
        displayed?.id == id ? displayed : repository.memory(id: id)
    }

    /// Keeps the open memory in step with enrichment and edits from outside the screen,
    /// until cancelled.
    public func follow(id: UUID) async {
        for await updated in Observations({ [repository] in repository.memory(id: id) }) {
            guard !Task.isCancelled else { return }
            displayed = updated
        }
    }

    /// Opening a memory is using it, which Spotlight's ranking hears about.
    public func recordUse(of memory: Memory) {
        repository.recordUse(of: memory)
    }

    // MARK: - Stack, expiry, category

    public func isEligibleForStack(_ memory: Memory) -> Bool {
        repository.isEligibleForStack(memory)
    }

    public func isInStack(_ memory: Memory) -> Bool {
        repository.isInStack(memory.id)
    }

    @discardableResult
    public func setInStack(_ included: Bool, for memory: Memory) -> Bool {
        perform { try repository.setStackMembership([memory.id], included: included) }
    }

    /// One line of the memory's history: a value it held, or another change.
    public enum HistoryEntry: Hashable, Sendable, Identifiable {
        case value(PreviousValue)
        case edit(MemoryEdit)

        public var date: Date {
            switch self {
            case .value(let previous): previous.replacedAt
            case .edit(let edit): edit.changedAt
            }
        }

        public var id: String {
            switch self {
            case .value(let previous): "value-\(previous.replacedAt.timeIntervalSinceReferenceDate)-\(previous.value)"
            case .edit(let edit): "edit-\(edit.id)"
            }
        }
    }

    /// History lines shown before Show All.
    public static let historyPreviewCount = 3

    /// The values the memory held and its other changes, newest first: none while it is
    /// in Recently Deleted. A value and an edit made in one save keep the value first.
    public func history(of memory: Memory) -> [HistoryEntry] {
        guard !memory.isDeleted else { return [] }
        let entries = memory.previousValues.map(HistoryEntry.value) + memory.edits.map(HistoryEntry.edit)
        return entries.enumerated()
            .sorted { $0.element.date != $1.element.date ? $0.element.date > $1.element.date : $0.offset < $1.offset }
            .map(\.element)
    }

    /// What the history shows: the newest `historyPreviewCount` until Show All.
    public func visibleHistory(_ history: [HistoryEntry], showsAll: Bool) -> [HistoryEntry] {
        showsAll ? history : Array(history.prefix(Self.historyPreviewCount))
    }

    /// Makes an old value the memory's value again; the current one goes to Previous.
    @discardableResult
    public func restore(_ previous: PreviousValue, for memory: Memory) -> Bool {
        perform { try repository.update(memory, keyword: memory.keyword, value: previous.value) }
    }

    /// With nil, keeps the memory for good; for an expired one that is recovering it.
    @discardableResult
    public func setExpiry(_ expiresAt: Date?, for memory: Memory) -> Bool {
        perform { try repository.setExpiry(expiresAt, for: memory) }
    }

    /// What the category picker shows as chosen: only a manual pick, so "Automatic" stays
    /// chosen while Apple Intelligence decides.
    public func chosenCategory(of memory: Memory) -> MemoryCategory? {
        memory.category?.source == .manual ? memory.category?.category : nil
    }

    /// With nil, hands the choice back to Apple Intelligence.
    @discardableResult
    public func setCategory(_ category: MemoryCategory?, for memory: Memory) -> Bool {
        perform { try repository.setCategory(category, for: memory) }
    }

    /// Sets an expiry on a memory kept forever, counted from `now`. A memory that already
    /// expires is extended from its expiry instead, with `setExpiry`.
    public func canSetLifetime(of memory: Memory) -> Bool {
        memory.expiresAt == nil && !memory.isDeleted
    }

    @discardableResult
    public func setLifetime(_ lifetime: MemoryLifetime, for memory: Memory, now: Date) -> Bool {
        guard canSetLifetime(of: memory), let expiresAt = lifetime.expiry(from: now) else { return false }
        return perform { try repository.setExpiry(expiresAt, for: memory) }
    }

    // MARK: - Folder and deletion

    public var folders: MemoryFolders { repository.folders }

    public func folderID(of memory: Memory) -> UUID {
        repository.folders.folderID(for: memory.id)
    }

    /// Only with a folder of the user's own to move to: General alone leaves nowhere to go.
    public func canMove(_ memory: Memory) -> Bool {
        !memory.isDeleted && !repository.folders.custom.isEmpty
    }

    @discardableResult
    public func move(_ memory: Memory, to folderID: UUID) -> Bool {
        perform { try repository.move(memory, to: folderID) }
    }

    /// Moves it to Recently Deleted. True when it went, so the screen can close.
    @discardableResult
    public func delete(_ memory: Memory) -> Bool {
        var deleted = false
        perform {
            try repository.delete(ids: [memory.id])
            deleted = true
        }
        return deleted
    }

    /// When it was saved, and when its keyword or value last changed, if since then.
    public struct Dates: Equatable, Sendable {
        public let saved: Date
        public let edited: Date?
    }

    public func dates(of memory: Memory) -> Dates {
        // The JSON store keeps whole seconds, so a second's difference is not an edit.
        let edited = memory.updatedAt.timeIntervalSince(memory.createdAt) >= 1 ? memory.updatedAt : nil
        return Dates(saved: memory.createdAt, edited: edited)
    }

    // MARK: - Wi-Fi

    /// The password on its own, for a Wi-Fi memory that also names its network. Without a
    /// network name the value is the password, and Copy already copies it.
    public func wiFiPassword(in memory: Memory) -> String? {
        guard memory.category?.category == .network,
              let credentials = WiFiCredentials(value: memory.value), credentials.networkName != nil
        else { return nil }
        return credentials.password
    }

    // MARK: - Film and TV suggestions

    /// A matched title can be taken off when it is the wrong one. The value stays as it is,
    /// and the lookup does not run again until the value is edited.
    public func canRemoveMatch(of memory: Memory) -> Bool {
        guard !memory.isDeleted, case .matched = memory.media else { return false }
        return true
    }

    public func removeMatch(of memory: Memory) {
        guard canRemoveMatch(of: memory) else { return }
        perform {
            if let saved = try repository.saveMedia(.suggestions([]), for: memory) { displayed = saved }
        }
    }

    public func select(_ title: MemoryMedia.Title, for memory: Memory) {
        perform { try MediaLookup.select(title, for: memory, in: repository) }
    }

    /// Records that none of the suggestions is right, undoable until `deadline`.
    public func dismissSuggestions(_ titles: [MemoryMedia.Title], for memory: Memory, undoUntil deadline: ContinuousClock.Instant) {
        guard !titles.isEmpty else { return }
        perform {
            guard let saved = try repository.saveMedia(.suggestions([]), for: memory) else { return }
            dismissedSuggestion = DismissedSuggestion(memory: saved, titles: titles, deadline: deadline)
            displayed = saved
        }
    }

    /// The dismissal that can still be undone for the memory as it stands: none once the
    /// memory was edited, here or elsewhere.
    public func undoableDismissal(for memory: Memory) -> DismissedSuggestion? {
        guard let dismissal = dismissedSuggestion,
              dismissal.memory.id == memory.id, dismissal.memory.updatedAt == memory.updatedAt,
              dismissal.memory.keyword == memory.keyword, dismissal.memory.value == memory.value
        else { return nil }
        return dismissal
    }

    /// Brings the dismissed suggestions back.
    public func undoDismissal() {
        guard let dismissal = dismissedSuggestion else { return }
        perform {
            let saved = try repository.saveMedia(.suggestions(dismissal.titles), for: dismissal.memory)
            dismissedSuggestion = nil
            if let saved { displayed = saved }
        }
    }

    /// The undo deadline passed.
    public func forgetDismissal() {
        dismissedSuggestion = nil
    }

    /// Returns whether it worked; a failure raises `changeFailed`.
    @discardableResult
    private func perform(_ change: () throws -> Void) -> Bool {
        do {
            try change()
            return true
        } catch {
            changeFailed = true
            return false
        }
    }
}
#endif
