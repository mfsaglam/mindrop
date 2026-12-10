import Foundation
import MindropDomain

/// What an import would do, shown before it is done.
public struct ImportPlan: Sendable {
    /// The memories it adds, each already checked.
    public let memories: [PortableMemory]
    /// Ones the library already has, or that the files repeat.
    public let duplicateCount: Int
    /// Ones that cannot be saved: empty, expired, or sensitive without a keyword.
    public let skippedCount: Int
    /// Folders it creates, by name.
    public let newFolders: [String]

    public var isEmpty: Bool { memories.isEmpty }
}

/// Plain export and import of the library: Mindrop's JSON (folders, aliases, photos) and
/// CSV out; those, Google Keep, Obsidian and other notes in. Unlike a Drive backup, the
/// files are not encrypted, so sensitive memories stay out unless asked for.
@available(watchOS 10.0, *)
@MainActor
public final class LibraryTransfer {
    private let repository: MemoryRepository
    private let photos: MemoryPhotos?
    private let now: () -> Date

    public init(repository: MemoryRepository, photos: MemoryPhotos?, now: @escaping () -> Date = { Date() }) {
        self.repository = repository
        self.photos = photos
        self.now = now
    }

    // MARK: Export

    /// Live memories that a plain file would show unencrypted.
    public var sensitiveCount: Int { live.filter(\.isSensitive).count }

    public func json(includingSensitive: Bool) throws -> Data {
        try MindropExportFile.encode(exported(includingSensitive: includingSensitive, withPhotos: true), exportedAt: now())
    }

    public func csv(includingSensitive: Bool) -> String {
        MemoryCSV.encode(exported(includingSensitive: includingSensitive, withPhotos: false))
    }

    func exported(includingSensitive: Bool, withPhotos: Bool) -> [PortableMemory] {
        let folders = Dictionary(repository.folders.custom.map { ($0.id, $0.name) }, uniquingKeysWith: { first, _ in first })
        return live.filter { includingSensitive || !$0.isSensitive }.map { memory in
            PortableMemory(
                keyword: memory.keyword, value: memory.value, aliases: memory.aliases,
                folder: folders[repository.folders.folderID(for: memory.id)],
                category: memory.category?.source == .manual ? memory.category?.category : nil,
                createdAt: memory.createdAt, expiresAt: memory.expiresAt, isSensitive: memory.isSensitive,
                photo: withPhotos ? encodedPhoto(of: memory) : nil
            )
        }
    }

    private var live: [Memory] {
        let now = now()
        return repository.memories.filter { !$0.isDeleted && !$0.isExpired(at: now) }
    }

    private func encodedPhoto(of memory: Memory) -> EncodedPhoto? {
        guard let photo = memory.photo, let data = photos?.data(for: memory) else { return nil }
        return EncodedPhoto(data: data, width: photo.width, height: photo.height)
    }

    // MARK: Import

    /// Checks what files gave: leaves out what cannot be saved and what the library (or
    /// the files themselves) already have, and says which folders would be created.
    public func plan(_ items: [PortableMemory]) -> ImportPlan {
        let now = now()
        var seen = Set(live.map { Content(keyword: $0.keyword, value: $0.value) })
        var planned: [PortableMemory] = []
        var duplicates = 0
        var skipped = 0
        var newFolders: [String] = []
        for item in items {
            guard let fields = item.saveable(), item.expiresAt.map({ $0 > now }) ?? true,
                  !(item.isSensitive && fields.keyword.isEmpty)
            else { skipped += 1; continue }
            guard seen.insert(Content(keyword: fields.keyword, value: fields.value)).inserted else {
                duplicates += 1
                continue
            }
            var memory = item
            memory.keyword = fields.keyword
            memory.value = fields.value
            memory.aliases = (try? MemoryAliases.validate(item.aliases, keyword: fields.keyword)) ?? []
            memory.folder = destinationName(for: memory)
            if let name = memory.folder, existingFolder(named: name) == nil,
               !newFolders.contains(where: { $0.caseInsensitiveCompare(name) == .orderedSame }) {
                newFolders.append(name)
            }
            planned.append(memory)
        }
        return ImportPlan(memories: planned, duplicateCount: duplicates, skippedCount: skipped, newFolders: newFolders)
    }

    /// Adds a plan's memories in one write, creating its folders. Returns how many.
    @discardableResult
    public func run(_ plan: ImportPlan) throws -> Int {
        let now = now()
        var folderIDs: [String: UUID] = [:]
        var added: [Memory] = []
        var placements: [UUID: UUID] = [:]
        for item in plan.memories {
            var memory = Memory(
                keyword: item.keyword, value: item.value,
                createdAt: min(item.createdAt ?? now, now), updatedAt: now,
                category: item.category.map { CategoryAssignment(category: $0, source: .manual) },
                expiresAt: item.expiresAt, isSensitive: item.isSensitive
            )
            memory.aliases = item.aliases
            memory.photo = item.photo.flatMap { photos?.store($0) }
            if let name = item.folder, let folderID = try folderID(named: name, created: &folderIDs) {
                placements[memory.id] = folderID
            }
            added.append(memory)
        }
        try repository.add(added, placements: placements)
        return added.count
    }

    /// The folder an item goes to: a folder of the same name, or a new one, unless the
    /// rules for shared folders keep it in General.
    private func destinationName(for item: PortableMemory) -> String? {
        guard let name = item.folder?.trimmingCharacters(in: .whitespacesAndNewlines), !name.isEmpty,
              name.caseInsensitiveCompare("General") != .orderedSame
        else { return nil }
        guard let existing = existingFolder(named: name) else { return name }
        switch existing.sharing {
        case .participant: return nil
        case .owner: return item.isSensitive ? nil : existing.name
        case nil: return existing.name
        }
    }

    private func existingFolder(named name: String) -> MemoryFolder? {
        repository.folders.custom.first { $0.name.caseInsensitiveCompare(name) == .orderedSame }
    }

    private func folderID(named name: String, created: inout [String: UUID]) throws -> UUID? {
        if let folder = existingFolder(named: name) { return folder.id }
        if let id = created[name.lowercased()] { return id }
        // A name the folder rules refuse (too long) leaves the memory in General.
        guard let id = try? repository.folders.add(named: name) else { return nil }
        created[name.lowercased()] = id
        return id
    }

    private struct Content: Hashable {
        let keyword: String
        let value: String
    }
}

// MARK: - Reading files

/// Turns the files and folders someone picked into memories: Mindrop exports, CSV,
/// Google Keep notes (from Google Takeout), and Markdown or text notes, such as an
/// Obsidian vault, whose first-level folders become Mindrop folders.
public enum ImportFiles {
    public static let noteExtensions: Set<String> = ["md", "markdown", "txt", "text"]

    public static func read(_ urls: [URL]) -> [PortableMemory] {
        urls.flatMap { url -> [PortableMemory] in
            if (try? url.resourceValues(forKeys: [.isDirectoryKey]).isDirectory) == true {
                return readFolder(url)
            }
            return read(file: url, folder: nil)
        }
    }

    private static func readFolder(_ root: URL) -> [PortableMemory] {
        guard let enumerator = FileManager.default.enumerator(
            at: root, includingPropertiesForKeys: [.isRegularFileKey],
            options: [.skipsHiddenFiles, .skipsPackageDescendants]
        ) else { return [] }
        let rootComponents = root.standardizedFileURL.pathComponents
        var files: [URL] = []
        for case let url as URL in enumerator where (try? url.resourceValues(forKeys: [.isRegularFileKey]).isRegularFile) == true {
            files.append(url)
        }
        return files.sorted { $0.path < $1.path }.flatMap { url in
            let relative = url.standardizedFileURL.pathComponents.dropFirst(rootComponents.count)
            return read(file: url, folder: relative.count > 1 ? relative.first : nil)
        }
    }

    private static func read(file url: URL, folder: String?) -> [PortableMemory] {
        let ext = url.pathExtension.lowercased()
        guard let data = try? Data(contentsOf: url) else { return [] }
        switch ext {
        case "json":
            if let memories = MindropExportFile.decode(data) { return memories }
            return ForeignNote.keep(data).map { [$0] } ?? []
        case "csv":
            return MemoryCSV.decode(String(decoding: data, as: UTF8.self))
        case _ where noteExtensions.contains(ext):
            let name = url.deletingPathExtension().lastPathComponent
            return [ForeignNote.markdown(named: name, text: String(decoding: data, as: UTF8.self), folder: folder)]
        default:
            return []
        }
    }
}
