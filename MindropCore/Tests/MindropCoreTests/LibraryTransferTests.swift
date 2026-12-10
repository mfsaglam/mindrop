import Foundation
@testable import MindropCore
@testable import MindropDomain
import Testing

@Suite("Export and import: the formats")
struct PortableFormatTests {
    @Test("Mindrop's JSON keeps everything a memory has, photo included")
    func jsonRoundTrip() throws {
        let memory = PortableMemory(
            keyword: "home wifi", value: "Ev-5G\nSuperFast", aliases: ["wlan"], folder: "Ev", category: .network,
            createdAt: Date(timeIntervalSince1970: 1_000), expiresAt: Date(timeIntervalSince1970: 9_000),
            isSensitive: true, photo: EncodedPhoto(data: Data([1, 2, 3]), width: 4, height: 3)
        )
        let data = try MindropExportFile.encode([memory], exportedAt: Date(timeIntervalSince1970: 2_000))
        #expect(MindropExportFile.decode(data) == [memory])
        #expect(MindropExportFile.decode(Data(#"{"title":"x"}"#.utf8)) == nil)
    }

    @Test("CSV round-trips commas, quotes and line breaks")
    func csvRoundTrip() {
        let memories = [
            PortableMemory(keyword: "door code", value: "4821", aliases: ["gate", "kapı"], folder: "Ev"),
            PortableMemory(keyword: "", value: "Says \"hi\", then\nleaves"),
        ]
        let decoded = MemoryCSV.decode(MemoryCSV.encode(memories))
        #expect(decoded == memories)
    }

    @Test("A spreadsheet's CSV: columns by name, semicolons, a byte order mark, or no header")
    func foreignCSV() {
        let named = MemoryCSV.decode("\u{FEFF}Title;Notes;Other\nwifi;Ev-5G;x\n")
        #expect(named == [PortableMemory(keyword: "wifi", value: "Ev-5G")])
        let bare = MemoryCSV.decode("plate,34 ABC 12\r\nlocker,118\r\n")
        #expect(bare.map(\.keyword) == ["plate", "locker"])
        #expect(bare.map(\.value) == ["34 ABC 12", "118"])
        #expect(MemoryCSV.decode("just a line\n").map(\.value) == ["just a line"])
    }

    @Test("A Google Keep note: title, text or checklist, first label, not when trashed")
    func keep() throws {
        let note = """
        {"title":"Groceries","listContent":[{"text":"milk","isChecked":true},{"text":"eggs","isChecked":false}],
         "labels":[{"name":"Home"}],"isTrashed":false,"createdTimestampUsec":1700000000000000}
        """
        let memory = try #require(ForeignNote.keep(Data(note.utf8)))
        #expect(memory.keyword == "Groceries")
        #expect(memory.value == "☑ milk\n☐ eggs")
        #expect(memory.folder == "Home")
        #expect(memory.createdAt == Date(timeIntervalSince1970: 1_700_000_000))
        #expect(ForeignNote.keep(Data(#"{"title":"x","textContent":"y","isTrashed":true}"#.utf8)) == nil)
        #expect(ForeignNote.keep(Data(#"{"app":"Other"}"#.utf8)) == nil)
    }

    @Test("An Obsidian note: front matter left out, its aliases kept, a repeated title dropped")
    func obsidian() {
        let text = """
        ---
        tags: [home]
        aliases:
          - wlan
          - "router"
        ---

        # Wi-Fi
        Network: Ev-5G
        Password: SuperFast
        """
        let memory = ForeignNote.markdown(named: "Wi-Fi", text: text, folder: "Home")
        #expect(memory.keyword == "Wi-Fi")
        #expect(memory.value == "Network: Ev-5G\nPassword: SuperFast")
        #expect(memory.aliases == ["wlan", "router"])
        #expect(memory.folder == "Home")
        #expect(ForeignNote.markdown(named: "x", text: "---\naliases: [a, b]\n---\nbody").aliases == ["a", "b"])
    }

    @Test("Pasted lines: 'keyword: value' is a memory under the keyword, any other line a quick memory")
    func pastedLines() {
        let memories = ForeignNote.lines("""
        - Wi-Fi: SuperFast
        Door code\t4821

        Buy a new filter for the main valve
        https://example.com/manual
        """)
        #expect(memories.map(\.keyword) == ["Wi-Fi", "Door code", "", ""])
        #expect(memories.map(\.value) == ["SuperFast", "4821", "Buy a new filter for the main valve", "https://example.com/manual"])
    }

    @Test("A keyword too short to be found becomes the start of the value")
    func shortKeyword() {
        #expect(PortableMemory(keyword: "pin", value: "1234").saveable()! == ("", "pin: 1234"))
        #expect(PortableMemory(keyword: "Groceries", value: "").saveable()! == ("", "Groceries"))
        #expect(PortableMemory(keyword: "", value: "  ").saveable() == nil)
    }
}

@Suite("Export and import: the library")
@MainActor
struct LibraryTransferTests {
    @Test("Export leaves out deleted, expired and, unless asked, sensitive memories; keeps folders and manual categories")
    func export() throws {
        let wifi = makeMemory(keyword: "wifi", value: "Ev-5G")
        var bank = makeMemory(keyword: "bank pin", value: "0000")
        bank.isSensitive = true
        var gone = makeMemory(keyword: "old code", value: "1")
        gone.deletedAt = Date(timeIntervalSince1970: 500)
        let (repository, _, _) = try makeRepository(memories: [wifi, bank, gone])
        let home = try repository.folders.add(named: "Ev")
        try repository.move(wifi, to: home)
        try repository.setCategory(.network, for: wifi)
        let transfer = LibraryTransfer(repository: repository, photos: nil, now: { Date(timeIntervalSince1970: 1_000) })

        #expect(transfer.sensitiveCount == 1)
        let plain = transfer.exported(includingSensitive: false, withPhotos: false)
        #expect(plain.map(\.keyword) == ["wifi"])
        #expect(plain.first?.folder == "Ev")
        #expect(plain.first?.category == .network)
        #expect(transfer.exported(includingSensitive: true, withPhotos: false).count == 2)
    }

    @Test("Import adds what is new in one write, into folders of the same name or new ones")
    func importIntoFolders() throws {
        let wifi = makeMemory(keyword: "wifi", value: "Ev-5G")
        let (repository, store, _) = try makeRepository(memories: [wifi])
        let home = try repository.folders.add(named: "Ev")
        let transfer = LibraryTransfer(repository: repository, photos: nil, now: { Date(timeIntervalSince1970: 2_000) })

        let plan = transfer.plan([
            PortableMemory(keyword: "wifi", value: "Ev-5G"),
            PortableMemory(keyword: "door code", value: "4821", folder: "ev"),
            PortableMemory(keyword: "door code", value: "4821"),
            PortableMemory(keyword: "locker", value: "118", folder: "Gym"),
            PortableMemory(keyword: "", value: " "),
            PortableMemory(keyword: "hotel", value: "512", expiresAt: Date(timeIntervalSince1970: 1_500)),
        ])
        #expect(plan.memories.map(\.keyword) == ["door code", "locker"])
        #expect(plan.duplicateCount == 2)
        #expect(plan.skippedCount == 2)
        #expect(plan.newFolders == ["Gym"])

        #expect(try transfer.run(plan) == 2)
        #expect(try store.load().count == 3)
        let door = try #require(repository.memory(withKeyword: "door code"))
        #expect(repository.folders.folderID(for: door.id) == home)
        let locker = try #require(repository.memory(withKeyword: "locker"))
        let gym = try #require(repository.folders.custom.first { $0.name == "Gym" })
        #expect(repository.folders.folderID(for: locker.id) == gym.id)
        #expect(transfer.plan([PortableMemory(keyword: "locker", value: "118")]).isEmpty)
    }

    @Test("Shared folders: nothing goes into a joined one, nothing sensitive into an owned one")
    func sharedFolderRules() throws {
        let (repository, _, _) = try makeRepository()
        let owned = try repository.folders.add(named: "Ev")
        try repository.folders.setSharing(.owner, for: owned)
        try repository.folders.join(UUID(), named: "Ofis")
        let transfer = LibraryTransfer(repository: repository, photos: nil)

        let plan = transfer.plan([
            PortableMemory(keyword: "wifi", value: "Ev-5G", folder: "Ev"),
            PortableMemory(keyword: "alarm code", value: "9911", folder: "Ev", isSensitive: true),
            PortableMemory(keyword: "printer", value: "2F", folder: "Ofis"),
            PortableMemory(keyword: "pin", value: "0000", isSensitive: true),
        ])
        #expect(plan.memories.map(\.folder) == ["Ev", nil, nil])
        #expect(plan.skippedCount == 1)
        #expect(plan.newFolders.isEmpty)
    }

    @Test("Photos and aliases come along; invalid aliases are dropped, not the memory")
    func photosAndAliases() throws {
        let (repository, _, _) = try makeRepository()
        let files = InMemoryPhotoStore()
        let photos = MemoryPhotos(repository: repository, store: files)
        let transfer = LibraryTransfer(repository: repository, photos: photos)
        let photo = EncodedPhoto(data: Data([9, 9]), width: 2, height: 1)

        try transfer.run(transfer.plan([
            PortableMemory(keyword: "parking", value: "B2", aliases: ["car park"], photo: photo),
            PortableMemory(keyword: "gate code", value: "77", aliases: ["gate code"]),
        ]))
        let parking = try #require(repository.memory(withKeyword: "parking"))
        #expect(parking.aliases == ["car park"])
        #expect(photos.data(for: parking) == photo.data)
        #expect(repository.memory(withKeyword: "gate code")?.aliases == [])

        let exported = try #require(MindropExportFile.decode(try transfer.json(includingSensitive: false)))
        #expect(exported.first { $0.keyword == "parking" }?.photo == photo)
    }

    @Test("Files: a vault's notes with their first-level folders, a Keep folder, CSV; hidden folders skipped")
    func readingFiles() throws {
        let root = FileManager.default.temporaryDirectory.appendingPathComponent(UUID().uuidString)
        defer { try? FileManager.default.removeItem(at: root) }
        func write(_ path: String, _ text: String) throws {
            let url = root.appendingPathComponent(path)
            try FileManager.default.createDirectory(at: url.deletingLastPathComponent(), withIntermediateDirectories: true)
            try Data(text.utf8).write(to: url)
        }
        try write("Vault/Wi-Fi.md", "Ev-5G")
        try write("Vault/Home/Network/Router.md", "admin")
        try write("Vault/.obsidian/app.json", "{}")
        try write("Vault/image.png", "x")
        try write("Takeout/Keep/note.json", #"{"title":"Locker","textContent":"118"}"#)
        try write("list.csv", "keyword,value\nplate,34 ABC\n")

        let vault = ImportFiles.read([root.appendingPathComponent("Vault")])
        #expect(vault.map(\.keyword) == ["Router", "Wi-Fi"])
        #expect(vault.map(\.folder) == ["Home", nil])
        let others = ImportFiles.read([root.appendingPathComponent("Takeout"), root.appendingPathComponent("list.csv")])
        #expect(others.map(\.keyword) == ["Locker", "plate"])
        #expect(others.first?.folder == nil)
    }
}
