import Foundation
@testable import MindropCore
@testable import MindropDomain
@testable import MindropFeatures
import Testing

@Suite("The Mac menu bar panel")
@MainActor
struct MenuBarModelTests {
    private final class Pasteboard {
        var items: [ClipboardItem] = []
        var copied: [String] { items.map(\.text) }
    }

    private func makeModel(now: @escaping @Sendable () -> Date = { Date(timeIntervalSince1970: 1_000) })
        throws -> (MenuBarModel, MemoryRepository, Pasteboard) {
        let (repository, _, _) = try makeRepository(now: now)
        let pasteboard = Pasteboard()
        let model = MenuBarModel(repository: repository, copy: { pasteboard.items.append($0) }, now: now)
        return (model, repository, pasteboard)
    }

    @Test("A memory saved from the panel goes to the Stack, and the card starts over")
    func saveAddsToStack() throws {
        let (model, repository, _) = try makeModel()
        model.keyword = "parking"
        model.value = "Level B2 blue zone 147"
        model.category = .vehicle

        let saved = try #require(model.save())

        #expect(repository.stackMemories.map(\.id) == [saved.id])
        #expect(repository.memory(id: saved.id)?.category?.category == .vehicle)
        #expect(repository.memory(id: saved.id)?.category?.source == .manual)
        #expect(!model.hasDraft)
        #expect(model.addsToStack)
    }

    @Test("A sensitive memory never enters the Stack, whatever the switch says")
    func sensitiveStaysOutOfStack() throws {
        let (model, repository, _) = try makeModel()
        model.keyword = "bank pin"
        model.value = "4821"
        model.isSensitive = true
        model.addsToStack = true

        let saved = try #require(model.save())

        #expect(!model.canAddToStack || saved.isSensitive)
        #expect(repository.stackMemories.isEmpty)
        #expect(repository.memory(id: saved.id)?.isSensitive == true)
    }

    @Test("A keyword Spotlight cannot find is refused, and what was typed stays")
    func shortKeywordIsRefused() throws {
        let (model, repository, _) = try makeModel()
        model.keyword = "gat"
        model.value = "C24"
        #expect(model.keywordIsTooShort)

        #expect(model.save() == nil)

        #expect(model.problem == .keywordTooShort)
        #expect(model.value == "C24")
        #expect(repository.memories.isEmpty)
    }

    @Test("Keep for a day sets the expiry from now")
    func lifetimeSetsExpiry() throws {
        let start = Date(timeIntervalSince1970: 1_000)
        let (model, repository, _) = try makeModel(now: { start })
        model.keyword = "gate"
        model.value = "C24"
        model.lifetime = .day

        let saved = try #require(model.save())

        #expect(repository.memory(id: saved.id)?.expiresAt == Calendar.current.date(byAdding: .day, value: 1, to: start))
    }

    @Test("Spotlight's line shows once both fields hold something")
    func spotlightPreview() throws {
        let (model, _, _) = try makeModel()
        model.keyword = "otopark"
        #expect(model.spotlightPreview == nil)

        model.value = "  B2 mavi bölge 147 "

        let preview = try #require(model.spotlightPreview)
        #expect(preview.keyword == "otopark")
        #expect(preview.line.contains("B2 mavi bölge 147"))
    }

    @Test("Details alone save a quick memory, whose Spotlight line is the value")
    func quickMemory() throws {
        let (model, repository, _) = try makeModel()
        model.value = "Parked on B2, blue zone"

        let preview = try #require(model.spotlightPreview)
        #expect(preview.keyword == nil)
        #expect(preview.line == "Parked on B2, blue zone")

        let saved = try #require(model.save())
        #expect(!saved.hasKeyword)
        #expect(repository.memories == [saved])
    }

    @Test("Sensitive with no keyword is refused, since Spotlight would show nothing to find")
    func sensitiveQuickMemoryIsRefused() throws {
        let (model, repository, _) = try makeModel()
        model.value = "4821"
        model.isSensitive = true
        #expect(model.sensitiveNeedsKeyword)
        #expect(model.spotlightPreview == nil)

        #expect(model.save() == nil)

        #expect(model.problem == .sensitiveNeedsKeyword)
        #expect(repository.memories.isEmpty)
    }

    @Test("Fixing what a save was refused for clears the refusal")
    func editingClearsProblem() throws {
        let (model, _, _) = try makeModel()
        model.value = "4821"
        model.isSensitive = true
        #expect(model.save() == nil)
        #expect(model.problem == .sensitiveNeedsKeyword)

        model.isSensitive = false
        #expect(model.problem == nil)

        model.keyword = "gat"
        #expect(model.save() == nil)
        #expect(model.problem == .keywordTooShort)

        model.keyword = "gate"
        #expect(model.problem == nil)
        #expect(model.save() != nil)
    }

    @Test("A storage failure is reported until the next save succeeds")
    func changeFailedClearsOnNextSave() throws {
        let store = InMemoryMemoryStore()
        let (repository, _, _) = try makeRepository(store: store)
        let model = MenuBarModel(repository: repository, copy: { _ in }, now: { Date(timeIntervalSince1970: 1_000) })
        model.value = "Parked on B2"
        store.saveError = CocoaError(.fileWriteUnknown)

        #expect(model.save() == nil)
        #expect(model.changeFailed)
        #expect(model.value == "Parked on B2")

        store.saveError = nil
        #expect(model.save() != nil)
        #expect(!model.changeFailed)
    }

    @Test("Escape clears what is being written first, then lets the panel close")
    func escapeClearsThenCloses() throws {
        let (model, _, _) = try makeModel()
        model.keyword = "gate"

        #expect(model.cancel())
        #expect(!model.hasDraft)
        #expect(!model.cancel())
    }

    @Test("The arrow keys choose a Stack row, Return copies it, and the row confirms")
    func keyboardCopy() throws {
        let (model, repository, pasteboard) = try makeModel()
        let gate = try repository.create(keyword: "gate", value: "C24", addsToStack: true)
        let seat = try repository.create(keyword: "flight seat", value: "18A", addsToStack: true)
        #expect(!model.copySelection())

        model.moveSelection(by: 1)
        model.moveSelection(by: 1)
        model.moveSelection(by: 1)
        #expect(model.selection == 1)
        #expect(model.copySelection())

        #expect(pasteboard.copied == [gate.value])
        #expect(model.copiedID == gate.id)
        model.copiedFeedbackEnded(for: seat.id)
        #expect(model.copiedID == gate.id)
        model.copiedFeedbackEnded(for: gate.id)
        #expect(model.copiedID == nil)
    }

    @Test("Command and a number copies that row; a number past the Stack does nothing")
    func numberCopy() throws {
        let (model, repository, pasteboard) = try makeModel()
        try repository.create(keyword: "gate", value: "C24", addsToStack: true)

        model.copy(at: 0)
        model.copy(at: 4)

        #expect(pasteboard.copied == ["C24"])
    }

    @Test("A sensitive memory is copied concealed, to leave the clipboard again")
    func sensitiveCopy() throws {
        let (model, repository, pasteboard) = try makeModel()
        let ssn = try repository.create(keyword: "atlas ssn", value: "123-45-6789", isSensitive: true)

        model.copy(ssn)

        let item = try #require(pasteboard.items.first)
        #expect(item.isConcealed)
        #expect(item.expiresAt == Date(timeIntervalSince1970: 1_000).addingTimeInterval(ClipboardItem.sensitiveLifetime))
    }

    @Test("A memory opened from Spotlight disappears once it is deleted")
    func openedMemory() throws {
        let (model, repository, _) = try makeModel()
        let gate = try repository.create(keyword: "gate", value: "C24")

        model.open(memoryID: gate.id)
        #expect(model.openedMemory?.id == gate.id)

        try repository.delete(ids: [gate.id])
        #expect(model.openedMemory == nil)
    }
}
