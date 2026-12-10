import Foundation

/// A memory outside Mindrop: what an export writes and what an import reads, from
/// Mindrop's own files, CSV, Google Keep, Obsidian and other notes.
public struct PortableMemory: Hashable, Sendable {
    public var keyword: String
    public var value: String
    public var aliases: [String]
    /// The folder it belongs in, by name. Nil for General.
    public var folder: String?
    public var category: MemoryCategory?
    public var createdAt: Date?
    public var expiresAt: Date?
    public var isSensitive: Bool
    public var photo: EncodedPhoto?

    public init(
        keyword: String, value: String, aliases: [String] = [], folder: String? = nil,
        category: MemoryCategory? = nil, createdAt: Date? = nil, expiresAt: Date? = nil,
        isSensitive: Bool = false, photo: EncodedPhoto? = nil
    ) {
        self.keyword = keyword
        self.value = value
        self.aliases = aliases
        self.folder = folder
        self.category = category
        self.createdAt = createdAt
        self.expiresAt = expiresAt
        self.isSensitive = isSensitive
        self.photo = photo
    }

    /// The keyword and value Mindrop can save: a keyword too short to be found becomes
    /// the start of the value, so nothing is lost and the memory is found by its words.
    /// Nil when there is no value.
    public func saveable() -> (keyword: String, value: String)? {
        let keyword = MemoryNormalizer.normalizeKeyword(keyword)
        var value = MemoryNormalizer.normalizeValue(value)
        if value.isEmpty {
            // A note with a title alone (a Keep note, an empty Obsidian file) keeps the title.
            guard !keyword.isEmpty else { return nil }
            return ("", keyword)
        }
        guard !MemoryNormalizer.isTooShort(keyword: keyword) else {
            value = "\(keyword): \(value)"
            return ("", value)
        }
        return (keyword, value)
    }
}

// MARK: - Mindrop's own file

/// Mindrop's export file: plain JSON, readable by people and other apps.
public enum MindropExportFile {
    public static let app = "Mindrop"
    public static let version = 1

    public static func encode(_ memories: [PortableMemory], exportedAt: Date) throws -> Data {
        let file = File(
            app: app, version: version, exportedAt: exportedAt,
            memories: memories.map(Entry.init)
        )
        let encoder = JSONEncoder()
        encoder.outputFormatting = [.prettyPrinted, .sortedKeys, .withoutEscapingSlashes]
        encoder.dateEncodingStrategy = .iso8601
        return try encoder.encode(file)
    }

    /// The memories of a Mindrop export, or nil when the data is not one.
    public static func decode(_ data: Data) -> [PortableMemory]? {
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        guard let file = try? decoder.decode(File.self, from: data), file.app == app else { return nil }
        return file.memories.map(\.portable)
    }

    private struct File: Codable {
        let app: String
        let version: Int
        let exportedAt: Date
        let memories: [Entry]
    }

    private struct Entry: Codable {
        struct Photo: Codable {
            let data: Data
            let width: Int
            let height: Int
        }

        let keyword: String
        let value: String
        let aliases: [String]?
        let folder: String?
        let category: String?
        let createdAt: Date?
        let expiresAt: Date?
        let sensitive: Bool?
        let photo: Photo?

        init(_ memory: PortableMemory) {
            keyword = memory.keyword
            value = memory.value
            aliases = memory.aliases.isEmpty ? nil : memory.aliases
            folder = memory.folder
            category = memory.category?.rawValue
            createdAt = memory.createdAt
            expiresAt = memory.expiresAt
            sensitive = memory.isSensitive ? true : nil
            photo = memory.photo.map { Photo(data: $0.data, width: $0.width, height: $0.height) }
        }

        var portable: PortableMemory {
            PortableMemory(
                keyword: keyword, value: value, aliases: aliases ?? [], folder: folder,
                category: category.flatMap(MemoryCategory.init(rawValue:)), createdAt: createdAt,
                expiresAt: expiresAt, isSensitive: sensitive ?? false,
                photo: photo.map { EncodedPhoto(data: $0.data, width: $0.width, height: $0.height) }
            )
        }
    }
}

// MARK: - CSV

public enum MemoryCSV {
    static let columns = ["keyword", "value", "aliases", "folder", "created", "expires"]

    /// One row a memory, under a header. Aliases are separated by semicolons.
    public static func encode(_ memories: [PortableMemory]) -> String {
        let iso = ISO8601DateFormatter()
        var lines = [columns.joined(separator: ",")]
        for memory in memories {
            let fields = [
                memory.keyword, memory.value, memory.aliases.joined(separator: "; "), memory.folder ?? "",
                memory.createdAt.map(iso.string(from:)) ?? "", memory.expiresAt.map(iso.string(from:)) ?? "",
            ]
            lines.append(fields.map(quoted).joined(separator: ","))
        }
        return lines.joined(separator: "\r\n") + "\r\n"
    }

    /// Reads a CSV from Mindrop or any spreadsheet. With a header, the columns are found
    /// by name (keyword, title or name; value, text, content or note; and Mindrop's
    /// own). Without one, a single column is the value and two or more are keyword, value.
    public static func decode(_ text: String) -> [PortableMemory] {
        // Excel starts a UTF-8 file with a byte order mark.
        var rows = parse(text.hasPrefix("\u{FEFF}") ? String(text.dropFirst()) : text)
        guard let first = rows.first else { return [] }
        let header = first.map { $0.trimmingCharacters(in: .whitespaces).lowercased() }
        let names = header.map(Self.column(named:))
        let hasHeader = names.contains("keyword") || names.contains("value")
        if hasHeader { rows.removeFirst() }
        let iso = ISO8601DateFormatter()
        return rows.compactMap { row in
            guard row.contains(where: { !$0.trimmingCharacters(in: .whitespaces).isEmpty }) else { return nil }
            var memory = PortableMemory(keyword: "", value: "")
            if hasHeader {
                for (index, field) in row.enumerated() where index < names.count {
                    switch names[index] {
                    case "keyword": memory.keyword = field
                    case "value": memory.value = field
                    case "aliases": memory.aliases = field.split(separator: ";").map { $0.trimmingCharacters(in: .whitespaces) }.filter { !$0.isEmpty }
                    case "folder": memory.folder = field.trimmingCharacters(in: .whitespaces).isEmpty ? nil : field
                    case "created": memory.createdAt = iso.date(from: field)
                    case "expires": memory.expiresAt = iso.date(from: field)
                    default: break
                    }
                }
            } else if row.count == 1 {
                memory.value = row[0]
            } else {
                memory.keyword = row[0]
                memory.value = row[1]
            }
            return memory
        }
    }

    private static func column(named name: String) -> String? {
        switch name {
        case "keyword", "key", "title", "name": "keyword"
        case "value", "text", "content", "note", "notes", "body": "value"
        case "aliases", "folder", "created", "expires": name
        default: nil
        }
    }

    private static func quoted(_ field: String) -> String {
        guard field.contains(where: { $0 == "," || $0 == "\"" || $0 == "\n" || $0 == "\r" || $0 == ";" }) else {
            return field
        }
        return "\"" + field.replacingOccurrences(of: "\"", with: "\"\"") + "\""
    }

    /// RFC 4180, with the separator a comma or, as spreadsheets in many languages write
    /// it, a semicolon.
    static func parse(_ text: String) -> [[String]] {
        let firstLine = text.prefix { $0 != "\n" && $0 != "\r" }
        let separator: Character = firstLine.filter { $0 == ";" }.count > firstLine.filter { $0 == "," }.count ? ";" : ","
        var rows: [[String]] = []
        var row: [String] = []
        var field = ""
        var inQuotes = false
        var characters = text.makeIterator()
        var pending: Character? = nil
        while let character = pending ?? characters.next() {
            pending = nil
            if inQuotes {
                if character == "\"" {
                    let next = characters.next()
                    if next == "\"" { field.append("\"") } else { inQuotes = false; pending = next }
                } else {
                    field.append(character)
                }
                continue
            }
            switch character {
            case "\"" where field.isEmpty: inQuotes = true
            case separator: row.append(field); field = ""
            case "\n", "\r", "\r\n":
                row.append(field); field = ""
                rows.append(row); row = []
            default: field.append(character)
            }
        }
        if !field.isEmpty || !row.isEmpty { row.append(field); rows.append(row) }
        return rows.filter { $0 != [""] }
    }
}

// MARK: - Notes from other apps

public enum ForeignNote {
    /// A Google Keep note from Google Takeout (one JSON file a note), or nil when the data
    /// is not one or the note is in Keep's trash. The title is the keyword, a checklist
    /// becomes one line an item, and the first label names the folder.
    public static func keep(_ data: Data) -> PortableMemory? {
        struct Note: Decodable {
            struct Item: Decodable { let text: String; let isChecked: Bool? }
            struct Label: Decodable { let name: String }
            let title: String?
            let textContent: String?
            let listContent: [Item]?
            let labels: [Label]?
            let isTrashed: Bool?
            let createdTimestampUsec: Int64?
        }
        guard let note = try? JSONDecoder().decode(Note.self, from: data),
              note.textContent != nil || note.listContent != nil || note.createdTimestampUsec != nil,
              note.isTrashed != true
        else { return nil }
        let list = note.listContent?.map { ($0.isChecked == true ? "☑ " : "☐ ") + $0.text }.joined(separator: "\n")
        let value = [note.textContent, list].compactMap { $0?.isEmpty == false ? $0 : nil }.joined(separator: "\n")
        return PortableMemory(
            keyword: note.title ?? "", value: value, folder: note.labels?.first?.name,
            createdAt: note.createdTimestampUsec.map { Date(timeIntervalSince1970: Double($0) / 1_000_000) }
        )
    }

    /// A Markdown or text note (an Obsidian vault, Bear, Notes exported as text): its
    /// file name is the keyword and its text the value. Front matter is left out, its
    /// `aliases` become the memory's aliases, and a first heading that repeats the name
    /// is dropped.
    public static func markdown(named name: String, text: String, folder: String? = nil) -> PortableMemory {
        var lines = text.replacingOccurrences(of: "\r\n", with: "\n").components(separatedBy: "\n")
        var aliases: [String] = []
        if lines.first?.trimmingCharacters(in: .whitespaces) == "---",
           let end = lines.dropFirst().firstIndex(where: { $0.trimmingCharacters(in: .whitespaces) == "---" }) {
            aliases = frontMatterAliases(Array(lines[1..<end]))
            lines.removeSubrange(0...end)
        }
        while let first = lines.first, first.trimmingCharacters(in: .whitespaces).isEmpty { lines.removeFirst() }
        if let first = lines.first, first.hasPrefix("# "),
           first.dropFirst(2).trimmingCharacters(in: .whitespaces).caseInsensitiveCompare(name) == .orderedSame {
            lines.removeFirst()
        }
        return PortableMemory(keyword: name, value: lines.joined(separator: "\n"), aliases: aliases, folder: folder)
    }

    /// Text pasted from Notes or anywhere: a line "keyword: value" (or with a tab) is a
    /// memory under that keyword, any other line a memory of its own.
    public static func lines(_ text: String) -> [PortableMemory] {
        text.components(separatedBy: .newlines).compactMap { raw in
            let line = raw.trimmingCharacters(in: .whitespaces)
                .replacing(/^([-*•]|\d+[.)])\s+/, with: "")
            guard !line.isEmpty else { return nil }
            for separator in [": ", "\t"] {
                guard let range = line.range(of: separator) else { continue }
                let keyword = line[..<range.lowerBound].trimmingCharacters(in: .whitespaces)
                let value = line[range.upperBound...].trimmingCharacters(in: .whitespaces)
                // "Note: see https://…" splits, a sentence with a colon late in it does not.
                guard !keyword.isEmpty, !value.isEmpty, keyword.count <= 40 else { break }
                return PortableMemory(keyword: keyword, value: value)
            }
            return PortableMemory(keyword: "", value: line)
        }
    }

    /// `aliases: [a, b]`, `aliases: a`, or a list on the lines below.
    private static func frontMatterAliases(_ lines: [String]) -> [String] {
        guard let start = lines.firstIndex(where: { $0.hasPrefix("aliases:") || $0.hasPrefix("alias:") }) else { return [] }
        let inline = lines[start].drop { $0 != ":" }.dropFirst().trimmingCharacters(in: .whitespaces)
        let items: [String]
        if !inline.isEmpty {
            items = inline.trimmingCharacters(in: CharacterSet(charactersIn: "[]")).components(separatedBy: ",")
        } else {
            items = lines[(start + 1)...].prefix { $0.trimmingCharacters(in: .whitespaces).hasPrefix("- ") }
                .map { String($0.trimmingCharacters(in: .whitespaces).dropFirst(2)) }
        }
        return items.map { $0.trimmingCharacters(in: CharacterSet.whitespaces.union(CharacterSet(charactersIn: "\"'"))) }
            .filter { !$0.isEmpty }
    }
}
