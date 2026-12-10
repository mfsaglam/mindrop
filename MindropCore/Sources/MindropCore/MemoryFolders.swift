import Foundation
import MindropDomain
import Observation

public struct MemoryFolder: Codable, Identifiable, Sendable {
    public let id: UUID
    public let name: String
    /// Nil unless the folder is shared with other people.
    public var sharing: FolderSharing?

    public init(id: UUID, name: String, sharing: FolderSharing? = nil) {
        self.id = id
        self.name = name
        self.sharing = sharing
    }
}

/// The local folder index. Folder changes and assignments have their own revisions,
/// independent of edits to a memory's content.
@available(watchOS 10.0, *)
@MainActor
@Observable
public final class MemoryFolders {
    nonisolated public static let generalID = UUID(uuid: (0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0, 0))

    public enum ValidationError: Error {
        case emptyName
        case unknownFolder
        /// A sensitive memory stays out of a shared folder, and a memory in one cannot be
        /// made sensitive: the people it is shared with would read the value.
        case sensitiveInSharedFolder
        /// Memories do not move into or out of a folder someone else shares with you; they
        /// are created, edited and deleted there.
        case joinedFolder
    }

    private struct LegacyIndex: Decodable {
        var folders: [MemoryFolder] = []
        var assignments: [UUID: UUID] = [:]
    }

    private struct Index: Codable, Equatable {
        var definitions: [UUID: LibraryChange<LibraryFolderDetails>] = [:]
        var placements: [UUID: LibraryChange<UUID>] = [:]
    }

    private var index = Index()
    private let file: CoordinatedFile?
    var onLocalChange: (() -> Void)?

    public init(url: URL? = nil) {
        file = url.map { CoordinatedFile(url: $0) }
    }

    /// The gap between neighbouring folders after they are renumbered, so a later move
    /// usually fits between its new neighbours and changes only the folder that moved.
    private static let orderSpacing = 1024

    public var custom: [MemoryFolder] {
        Self.ordered(index.definitions).map { MemoryFolder(id: $0.id, name: $0.details.name, sharing: $0.details.sharing) }
    }

    var definitions: [UUID: LibraryChange<LibraryFolderDetails>] { index.definitions }
    var placements: [UUID: LibraryChange<UUID>] { index.placements }

    public func load() throws {
        guard let file else { return }
        index = try Self.decode(file.read())
    }

    public func folderID(for memoryID: UUID) -> UUID {
        guard let folderID = index.placements[memoryID]?.value,
              index.definitions[folderID]?.value != nil else {
            return Self.generalID
        }
        return folderID
    }

    @discardableResult
    public func add(named rawName: String) throws -> UUID {
        let name = try Self.validatedName(rawName)
        let id = UUID()
        try update { index in
            let order = index.definitions.values.compactMap { $0.value?.order }.max() ?? -1
            index.definitions[id] = .set(LibraryFolderDetails(name: name, order: order + 1), replacing: nil)
        }
        return id
    }

    public func rename(_ id: UUID, to rawName: String) throws {
        let name = try Self.validatedName(rawName)
        try update { index in
            guard let previous = index.definitions[id], let details = previous.value else {
                throw ValidationError.unknownFolder
            }
            guard details.name != name else { return }
            index.definitions[id] = .set(
                LibraryFolderDetails(name: name, order: details.order, sharing: details.sharing), replacing: previous
            )
        }
    }

    /// Whether the folder is shared, and from which side. Nil for General and for a folder
    /// that is not shared.
    public func sharing(of folderID: UUID) -> FolderSharing? {
        index.definitions[folderID]?.value?.sharing
    }

    /// Whether a memory's folder is shared.
    public func sharing(ofFolderHolding memoryID: UUID) -> FolderSharing? {
        sharing(of: folderID(for: memoryID))
    }

    /// Why these memories may not move to the folder, or nil when they may. Memories
    /// already there are left out.
    public func refusal(moving memories: [Memory], to folderID: UUID) -> ValidationError? {
        let target = sharing(of: folderID)
        for memory in memories where self.folderID(for: memory.id) != folderID {
            if sharing(ofFolderHolding: memory.id) == .participant || target == .participant { return .joinedFolder }
            if target != nil, memory.isSensitive { return .sensitiveInSharedFolder }
        }
        return nil
    }

    /// Marks a folder as shared from this account, or as no longer shared.
    package func setSharing(_ sharing: FolderSharing?, for id: UUID) throws {
        try update { index in
            guard let previous = index.definitions[id], let details = previous.value else {
                throw ValidationError.unknownFolder
            }
            guard details.sharing != sharing else { return }
            index.definitions[id] = .set(
                LibraryFolderDetails(name: details.name, order: details.order, sharing: sharing), replacing: previous
            )
        }
    }

    /// A folder someone else shares with this account, under the owner's id and name, or
    /// its new name. Placed after the other folders the first time.
    package func join(_ id: UUID, named name: String) throws {
        try update { index in
            let previous = index.definitions[id]
            if let details = previous?.value {
                guard details.name != name || details.sharing != .participant else { return }
                index.definitions[id] = .set(
                    LibraryFolderDetails(name: name, order: details.order, sharing: .participant), replacing: previous
                )
            } else {
                let order = index.definitions.values.compactMap { $0.value?.order }.max() ?? -1
                index.definitions[id] = .set(
                    LibraryFolderDetails(name: name, order: order + 1, sharing: .participant), replacing: previous
                )
            }
        }
    }

    /// Takes a joined folder off this device after leaving it, or after its owner stopped
    /// sharing it. Its memories are removed by the caller; they were never this account's.
    package func leave(_ id: UUID) throws {
        try update { index in
            guard let previous = index.definitions[id], previous.value?.sharing == .participant else { return }
            index.definitions[id] = .set(nil, replacing: previous)
            for (memoryID, placement) in index.placements where placement.value == id {
                index.placements[memoryID] = nil
            }
        }
    }

    /// Moves custom folders, in the given order, to just before `target`, or after the last
    /// folder when `target` is nil. General is not a custom folder and never moves.
    ///
    /// A folder's order travels with its name in one synchronized record. When there is room
    /// between the new neighbours only the moved folders change, so a rename or a move of
    /// another folder on another device keeps its own edit. Otherwise every folder is
    /// renumbered with gaps, and the next move fits again.
    public func move(_ folderIDs: [UUID], before target: UUID?) throws {
        var seen = Set<UUID>()
        let movingIDs = folderIDs.filter { seen.insert($0).inserted }
        guard !movingIDs.isEmpty else { return }
        let moving = Set(movingIDs)
        try update { index in
            let current = Self.ordered(index.definitions)
            let currentIDs = Set(current.map(\.id))
            guard moving.isSubset(of: currentIDs), target.map(currentIDs.contains) ?? true else {
                throw ValidationError.unknownFolder
            }
            // Dropping a folder before itself leaves it where it is.
            let target = target.flatMap { target in
                guard moving.contains(target) else { return target }
                return current.drop { $0.id != target }.first { !moving.contains($0.id) }?.id
            }
            let moved = movingIDs.compactMap { id in current.first { $0.id == id } }
            let remaining = current.filter { !moving.contains($0.id) }
            let insertion = target.flatMap { target in remaining.firstIndex { $0.id == target } } ?? remaining.endIndex
            var arranged = remaining
            arranged.insert(contentsOf: moved, at: insertion)
            guard arranged.map(\.id) != current.map(\.id) else { return }

            let orders: [(id: UUID, order: Int)]
            if let fitted = Self.orders(
                count: moved.count,
                after: insertion > remaining.startIndex ? remaining[insertion - 1].details.order : nil,
                before: insertion < remaining.endIndex ? remaining[insertion].details.order : nil
            ) {
                orders = Array(zip(moved.map(\.id), fitted))
            } else {
                orders = arranged.enumerated().map { ($0.element.id, $0.offset * Self.orderSpacing) }
            }
            for (id, order) in orders {
                guard let previous = index.definitions[id], let details = previous.value, details.order != order else {
                    continue
                }
                index.definitions[id] = .set(
                    LibraryFolderDetails(name: details.name, order: order, sharing: details.sharing), replacing: previous
                )
            }
        }
    }

    /// `move(_:before:)` for a `List`'s `onMove`: offsets and a destination in `custom`.
    public func move(fromOffsets offsets: IndexSet, toOffset destination: Int) throws {
        let folders = custom
        guard offsets.allSatisfy(folders.indices.contains), (0...folders.count).contains(destination) else {
            throw ValidationError.unknownFolder
        }
        try move(offsets.map { folders[$0].id }, before: destination < folders.count ? folders[destination].id : nil)
    }

    func assign(_ memoryID: UUID, to folderID: UUID) throws {
        try assign([memoryID], to: folderID)
    }

    func assign(_ memoryIDs: [UUID], to folderID: UUID) throws {
        try update { index in
            let isGeneral = folderID == Self.generalID
            guard isGeneral || index.definitions[folderID]?.value != nil else {
                throw ValidationError.unknownFolder
            }
            for memoryID in memoryIDs {
                let previous = index.placements[memoryID]
                let destination: UUID? = isGeneral ? nil : folderID
                if let previous, previous.value == destination { continue }
                index.placements[memoryID] = .set(destination, replacing: previous)
            }
        }
    }

    func remove(_ id: UUID, deletingMemories: ([UUID]) throws -> Void) throws {
        try update { index in
            guard let previous = index.definitions[id], previous.value != nil else {
                throw ValidationError.unknownFolder
            }
            let members = index.placements.compactMap { $0.value.value == id ? $0.key : nil }
            // Keep the folder until its memories are safely in Recently Deleted.
            // A retry leaves any existing deletion timestamps alone.
            try deletingMemories(members)
            // Keeping the assignment lets a concurrent move to another folder win on its own.
            // A deleted folder's UUID resolves to General, including on recovery from the trash.
            index.definitions[id] = .set(nil, replacing: previous)
        }
    }

    func applyRemote(
        definitions: [UUID: LibraryChange<LibraryFolderDetails>], placements: [UUID: LibraryChange<UUID>]
    ) throws {
        guard !definitions.isEmpty || !placements.isEmpty else { return }
        try update(isLocal: false) { index in
            index.definitions.merge(definitions) { $0.merging($1) }
            index.placements.merge(placements) { $0.merging($1) }
        }
    }

    #if os(iOS) || os(macOS)
    func restore(
        _ folders: [DriveBackupLibrary.Folder], memoryIDs: [UUID: UUID], restoredFolderID: ((UUID) -> UUID)? = nil
    ) throws {
        guard !folders.isEmpty else { return }
        try update(isLocal: false) { index in
            var order = (index.definitions.values.compactMap { $0.value?.order }.max() ?? -1) + 1
            for folder in folders where folder.id != Self.generalID {
                var id = folder.id
                if let previous = index.definitions[id], previous.value == nil {
                    guard let restoredFolderID else { continue }
                    id = restoredFolderID(id)
                }
                if index.definitions[id] == nil {
                    // A restored definition must yield to newer folder edits from iCloud Sync.
                    index.definitions[id] = .legacy(LibraryFolderDetails(name: folder.name, order: order))
                    order += 1
                }
                guard index.definitions[id]?.value != nil else { continue }
                for source in folder.memoryIDs {
                    guard let memoryID = memoryIDs[source], index.placements[memoryID] == nil else { continue }
                    index.placements[memoryID] = .legacy(id)
                }
            }
        }
    }
    #endif

    private func update(isLocal: Bool = true, _ change: (inout Index) throws -> Void) throws {
        var updated = index
        var changed = false
        if let file {
            try file.update { data in
                let previous = try Self.decode(data)
                updated = previous
                try change(&updated)
                changed = updated != previous
                return changed ? try JSONEncoder.mindrop.encode(updated) : nil
            }
        } else {
            try change(&updated)
            changed = updated != index
        }
        if updated != index { index = updated }
        if changed, isLocal { onLocalChange?() }
    }

    private static func ordered(
        _ definitions: [UUID: LibraryChange<LibraryFolderDetails>]
    ) -> [(id: UUID, details: LibraryFolderDetails)] {
        definitions.compactMap { id, change in
            change.value.map { (id: id, details: $0) }
        }
        .sorted { ($0.details.order, $0.id.uuidString) < ($1.details.order, $1.id.uuidString) }
    }

    /// `count` increasing orders strictly between two neighbours, or nil when they don't fit.
    private static func orders(count: Int, after lower: Int?, before upper: Int?) -> [Int]? {
        let steps = 1...count
        switch (lower, upper) {
        case (nil, nil):
            return steps.map { ($0 - 1) * orderSpacing }
        case (let lower?, nil):
            return steps.map { lower + $0 * orderSpacing }
        case (nil, let upper?):
            return steps.map { upper - (count + 1 - $0) * orderSpacing }
        case (let lower?, let upper?):
            let step = (upper - lower) / (count + 1)
            guard step > 0 else { return nil }
            return steps.map { lower + $0 * step }
        }
    }

    private static func decode(_ data: Data?) throws -> Index {
        guard let data else { return Index() }
        let decoder = JSONDecoder.mindrop
        if let index = try? decoder.decode(Index.self, from: data) { return index }
        let legacy = try decoder.decode(LegacyIndex.self, from: data)
        var index = Index()
        for (order, folder) in legacy.folders.enumerated() {
            index.definitions[folder.id] = .legacy(LibraryFolderDetails(name: folder.name, order: order))
        }
        index.placements = legacy.assignments.mapValues { .legacy($0) }
        return index
    }

    private static func validatedName(_ rawName: String) throws -> String {
        let name = MemoryNormalizer.normalizeValue(rawName)
        guard !name.isEmpty else { throw ValidationError.emptyName }
        return name
    }
}
