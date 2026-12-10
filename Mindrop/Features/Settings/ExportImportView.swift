import MindropCore
import MindropDomain
import SwiftUI
import UniformTypeIdentifiers

/// Plain files in and out: Mindrop's JSON or CSV to take memories elsewhere; those,
/// Google Keep, Obsidian and other notes, or pasted text, to bring them in. The rules are
/// `LibraryTransfer`'s; this screen picks files and asks before importing.
struct ExportImportView: View {
    let repository: MemoryRepository
    let session: MindropSession

    @Environment(\.sensitiveAccess) private var sensitiveAccess
    @State private var includesSensitive = false
    @State private var export: ExportFile?
    @State private var showsImporter = false
    @State private var showsPaste = false
    @State private var isReading = false
    @State private var plan: ImportPlan?
    @State private var nothingToImport = false
    @State private var importedCount: Int?
    @State private var failed = false

    private var transfer: LibraryTransfer { LibraryTransfer(repository: repository, photos: session.photos) }

    var body: some View {
        MemorySheetForm {
            Section {
                Button("Export as JSON", systemImage: "curlybraces") { prepareExport(.json) }
                Button("Export as CSV", systemImage: "tablecells") { prepareExport(.commaSeparatedText) }
                if transfer.sensitiveCount > 0 {
                    Toggle("Include Sensitive Memories", isOn: $includesSensitive)
                        #if os(macOS)
                        .toggleStyle(.switch)
                        #endif
                        .themeTint()
                        .onChange(of: includesSensitive) { _, included in
                            guard included else { return }
                            Task { if !(await sensitiveAccess.unlock()) { includesSensitive = false } }
                        }
                }
            } header: {
                Text("Export")
            } footer: {
                Text(includesSensitive
                     ? "The file is not encrypted: anyone who opens it sees your sensitive values too."
                     : "JSON keeps folders, aliases and photos; CSV opens in any spreadsheet. The file is not encrypted, so sensitive memories stay out.")
            }

            Section {
                Button("Import Files", systemImage: "square.and.arrow.down") { showsImporter = true }
                    .disabled(isReading)
                Button("Paste Text", systemImage: "doc.on.clipboard") { showsPaste = true }
            } header: {
                Text("Import")
            } footer: {
                Text("Mindrop’s JSON or CSV, any spreadsheet’s CSV, Google Keep notes from Google Takeout (unzipped), or an Obsidian vault and other Markdown or text notes: each note becomes a memory named after it, and its first-level folder a folder. Pasted text becomes a memory a line; “keyword: value” saves the value under the keyword.")
            }
        }
        .navigationTitle("Export and Import")
        .fileExporter(
            isPresented: Binding(get: { export != nil }, set: { if !$0 { export = nil } }),
            document: export,
            contentType: export?.contentType ?? .json,
            defaultFilename: export?.filename
        ) { result in
            if case .failure = result { failed = true }
        }
        .fileImporter(
            isPresented: $showsImporter, allowedContentTypes: Self.importTypes, allowsMultipleSelection: true
        ) { result in
            guard case .success(let urls) = result else { return }
            Task { await read(urls) }
        }
        .sheet(isPresented: $showsPaste) {
            PasteImportView { text in
                showPlan(for: ForeignNote.lines(text))
            }
        }
        .confirmationDialog(
            "Import Memories",
            isPresented: Binding(get: { plan != nil }, set: { if !$0 { plan = nil } }),
            titleVisibility: .visible,
            presenting: plan
        ) { plan in
            Button("Import \(plan.memories.count)") { run(plan) }
            Button("Cancel", role: .cancel) {}
        } message: { plan in
            Text(Self.summary(of: plan))
        }
        .alert(
            "Import Finished",
            isPresented: Binding(get: { importedCount != nil }, set: { if !$0 { importedCount = nil } }),
            presenting: importedCount
        ) { _ in
            Button("OK", role: .cancel) {}
        } message: { count in
            Text("New memories: \(count)")
        }
        .alert("Couldn’t save", isPresented: $failed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please try again.")
        }
        .alert("Nothing to Import", isPresented: $nothingToImport) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Everything in it is already in Mindrop, or there was nothing Mindrop can read.")
        }
    }

    static let importTypes: [UTType] = [
        .json, .commaSeparatedText, .plainText, UTType("net.daringfireball.markdown") ?? .plainText, .folder,
    ]

    private func prepareExport(_ type: UTType) {
        let date = Date.now.formatted(.iso8601.year().month().day())
        do {
            let data = type == .json
                ? try transfer.json(includingSensitive: includesSensitive)
                : Data(transfer.csv(includingSensitive: includesSensitive).utf8)
            export = ExportFile(data: data, contentType: type, filename: "Mindrop \(date)")
        } catch {
            failed = true
        }
    }

    private func read(_ urls: [URL]) async {
        isReading = true
        defer { isReading = false }
        let items = await Task.detached {
            let scoped = urls.filter { $0.startAccessingSecurityScopedResource() }
            defer { scoped.forEach { $0.stopAccessingSecurityScopedResource() } }
            return ImportFiles.read(urls)
        }.value
        showPlan(for: items)
    }

    private func showPlan(for items: [PortableMemory]) {
        let plan = transfer.plan(items)
        if plan.isEmpty { nothingToImport = true } else { self.plan = plan }
    }

    private func run(_ plan: ImportPlan) {
        do {
            importedCount = try transfer.run(plan)
        } catch {
            failed = true
        }
    }

    private static func summary(of plan: ImportPlan) -> String {
        var lines = [String(localized: "New memories: \(plan.memories.count)")]
        if plan.duplicateCount > 0 { lines.append(String(localized: "Already in Mindrop: \(plan.duplicateCount)")) }
        if plan.skippedCount > 0 { lines.append(String(localized: "Can’t be saved: \(plan.skippedCount)")) }
        if !plan.newFolders.isEmpty {
            lines.append(String(localized: "New folders: \(plan.newFolders.formatted(.list(type: .and)))"))
        }
        return lines.joined(separator: "\n")
    }
}

/// Text to import a memory a line, pasted from Notes or anywhere.
private struct PasteImportView: View {
    let onImport: (String) -> Void

    @Environment(\.dismiss) private var dismiss
    @State private var text = ""
    @FocusState private var isFocused: Bool

    var body: some View {
        NavigationStack {
            TextEditor(text: $text)
                .focused($isFocused)
                .onAppear { isFocused = true }
                .padding(.horizontal)
                .overlay(alignment: .topLeading) {
                    if text.isEmpty {
                        Text("Wi-Fi: SuperFast2026\nDoor code: 4821")
                            .foregroundStyle(.tertiary)
                            .padding(.horizontal, 20)
                            .padding(.top, 8)
                            .allowsHitTesting(false)
                    }
                }
                .navigationTitle("Paste Text")
                #if os(iOS)
                .navigationBarTitleDisplayMode(.inline)
                #endif
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button("Cancel", role: .cancel) { dismiss() }
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        Button("Continue") {
                            let pasted = text
                            dismiss()
                            // After the sheet is gone, so the confirmation can show.
                            Task { try? await Task.sleep(for: .milliseconds(400)); onImport(pasted) }
                        }
                        .disabled(text.trimmingCharacters(in: .whitespacesAndNewlines).isEmpty)
                    }
                }
        }
    }
}

/// An export, written where the person chooses.
struct ExportFile: FileDocument {
    static let readableContentTypes: [UTType] = [.json, .commaSeparatedText]

    let data: Data
    var contentType: UTType = .json
    var filename = "Mindrop"

    init(data: Data, contentType: UTType, filename: String) {
        self.data = data
        self.contentType = contentType
        self.filename = filename
    }

    init(configuration: ReadConfiguration) throws {
        data = configuration.file.regularFileContents ?? Data()
    }

    func fileWrapper(configuration: WriteConfiguration) throws -> FileWrapper {
        FileWrapper(regularFileWithContents: data)
    }
}
