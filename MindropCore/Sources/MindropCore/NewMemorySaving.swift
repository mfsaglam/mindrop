import Foundation
import MindropDomain
import Observation

/// A new memory as typed in the editor or in Save to Mindrop, before it is saved.
@available(watchOS 10.0, *)
public struct NewMemoryDraft: Equatable, Sendable {
    public var keyword: String
    public var value: String
    public var expiresAt: Date?
    public var isSensitive: Bool
    public var aliases: [String]
    public var folderID: UUID
    public var addsToStack: Bool
    /// A photo to keep with the memory: the shared image, or one chosen in the editor.
    public var photo: EncodedPhoto?

    public init(
        keyword: String, value: String, expiresAt: Date? = nil, isSensitive: Bool = false,
        aliases: [String] = [], folderID: UUID = MemoryFolders.generalID, addsToStack: Bool = false,
        photo: EncodedPhoto? = nil
    ) {
        self.photo = photo
        self.aliases = aliases
        self.keyword = keyword
        self.value = value
        self.expiresAt = expiresAt
        self.isSensitive = isSensitive
        self.folderID = folderID
        self.addsToStack = addsToStack
    }
}

/// Saves a new memory, stopping to ask when its keyword is already used: Replace brings the
/// existing memory up to date (its old value goes to Previous, and Spotlight keeps one
/// row), Keep Both adds another memory, as before.
///
/// Used where someone can answer: the editor and Save to Mindrop. Siri, Shortcuts, the
/// Apple Watch and the Mac panel keep both without asking.
@available(watchOS 10.0, *)
@MainActor
@Observable
public final class NewMemorySaving {
    public enum Choice: Sendable {
        case replace
        case keepBoth
    }

    public enum Outcome: Equatable, Sendable {
        case created(Memory)
        /// The existing memory, as it is now.
        case replaced(Memory)
    }

    /// The memory already under the draft's keyword, while the person chooses.
    public private(set) var match: Memory?
    @ObservationIgnored private var pendingDraft: NewMemoryDraft?
    @ObservationIgnored private let repository: MemoryRepository
    @ObservationIgnored private let photos: MemoryPhotos?

    public init(repository: MemoryRepository, photos: MemoryPhotos? = nil) {
        self.repository = repository
        self.photos = photos
    }

    /// Saves the draft, or returns nil with `match` set when its keyword is already used,
    /// for the caller to ask and then `resolve`. The same value under the same keyword is
    /// not asked about: the memory is simply brought up to date. Throws what validation
    /// throws, before anything is asked.
    public func save(_ draft: NewMemoryDraft) async throws -> Outcome? {
        let fields = try MemoryNormalizer.validate(keyword: draft.keyword, value: draft.value, isSensitive: draft.isSensitive)
        if let existing = repository.memory(withKeyword: fields.keyword) {
            if existing.value == fields.value {
                return try await replace(existing, with: draft)
            }
            match = existing
            pendingDraft = draft
            return nil
        }
        return try await create(draft)
    }

    /// A choice taken, to be saved with `complete`.
    public struct Answer: Sendable {
        let choice: Choice
        let existing: Memory
        let draft: NewMemoryDraft
    }

    /// Takes the answer to `match` at once, so the dialog closes before anything is saved
    /// and is not asked again. Nil if nothing was waiting.
    public func answer(_ choice: Choice) -> Answer? {
        guard let existing = match, let draft = pendingDraft else { return nil }
        cancel()
        return Answer(choice: choice, existing: existing, draft: draft)
    }

    /// Saves an answer.
    public func complete(_ answer: Answer) async throws -> Outcome {
        switch answer.choice {
        case .replace: try await replace(answer.existing, with: answer.draft)
        case .keepBoth: try await create(answer.draft)
        }
    }

    /// `answer` and `complete` in one. Nil if nothing was waiting.
    public func resolve(_ choice: Choice) async throws -> Outcome? {
        guard let answer = answer(choice) else { return nil }
        return try await complete(answer)
    }

    /// Back to editing, nothing saved.
    public func cancel() {
        match = nil
        pendingDraft = nil
    }

    private func create(_ draft: NewMemoryDraft) async throws -> Outcome {
        let memory = try repository.create(
            keyword: draft.keyword, value: draft.value, expiresAt: draft.expiresAt, isSensitive: draft.isSensitive,
            aliases: draft.aliases, folderID: draft.folderID, addsToStack: draft.addsToStack
        )
        let saved = keepPhoto(of: draft, with: memory)
        await repository.indexingTask?.value
        return .created(saved)
    }

    /// The existing memory takes the new value and the new save's expiry; its keyword,
    /// folder, category and aliases stay, and the draft's aliases join them, up to the
    /// limit. It stays sensitive if it was, so a hidden memory's
    /// history is never shown by saving over it.
    private func replace(_ existing: Memory, with draft: NewMemoryDraft) async throws -> Outcome {
        let current = repository.memory(id: existing.id) ?? existing
        let updated = try repository.update(
            current,
            keyword: current.keyword,
            value: draft.value,
            expiresAt: draft.expiresAt,
            isSensitive: current.isSensitive || draft.isSensitive,
            aliases: current.aliases + draft.aliases
        )
        if draft.addsToStack, !repository.isInStack(updated.id), repository.isEligibleForStack(updated) {
            try repository.setStackMembership([updated.id], included: true)
        }
        let saved = keepPhoto(of: draft, with: updated)
        await repository.indexingTask?.value
        return .replaced(saved)
    }

    /// The memory is saved by now, so a photo that cannot be kept does not undo it: the
    /// text is what the memory is for.
    private func keepPhoto(of draft: NewMemoryDraft, with memory: Memory) -> Memory {
        guard let photo = draft.photo, let photos else { return memory }
        return (try? photos.attach(photo, to: memory)) ?? memory
    }
}
