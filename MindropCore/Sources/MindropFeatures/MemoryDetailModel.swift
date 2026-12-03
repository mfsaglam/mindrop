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

    public func setInStack(_ included: Bool, for memory: Memory) {
        perform { try repository.setStackMembership([memory.id], included: included) }
    }

    /// With nil, keeps the memory for good; for an expired one that is recovering it.
    public func setExpiry(_ expiresAt: Date?, for memory: Memory) {
        perform { try repository.setExpiry(expiresAt, for: memory) }
    }

    /// What the category picker shows as chosen: only a manual pick, so "Automatic" stays
    /// chosen while Apple Intelligence decides.
    public func chosenCategory(of memory: Memory) -> MemoryCategory? {
        memory.category?.source == .manual ? memory.category?.category : nil
    }

    /// With nil, hands the choice back to Apple Intelligence.
    public func setCategory(_ category: MemoryCategory?, for memory: Memory) {
        perform { try repository.setCategory(category, for: memory) }
    }

    // MARK: - Film and TV suggestions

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

    private func perform(_ change: () throws -> Void) {
        do {
            try change()
        } catch {
            changeFailed = true
        }
    }
}
#endif
