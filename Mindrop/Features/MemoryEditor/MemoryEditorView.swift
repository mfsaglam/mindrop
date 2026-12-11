import MindropCore
import MindropDomain
import MindropFeatures
import MindropSaveUI
import PhotosUI
import SwiftUI

struct MemoryEditorView: View {
    private enum Field: Hashable {
        case keyword
        case details
        case alias(Int)
    }

    enum Mode {
        case create
        case edit(Memory)

        var memory: Memory? {
            if case .edit(let memory) = self { memory } else { nil }
        }
    }

    let mode: Mode
    let repository: MemoryRepository
    /// Opens on the camera, for the Scan control: the value is scanned, a keyword may follow.
    var startsScanning = false
    private let folderID: UUID
    private let onCreate: (() -> Void)?
    private let onClose: (() -> Void)?

    @Environment(\.dismiss) private var dismiss
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.mindropTheme) private var theme
    @State private var keyword: String
    @State private var value: String
    /// More keywords, drawn after the keyword in Spotlight. Kept while the keyword is
    /// cleared, but saved only with one.
    @State private var aliases: [String]
    @State private var lifetime: MemoryLifetime.Option
    @State private var untilDate: Date
    @State private var isSensitive: Bool
    @State private var addsToStack: Bool
    @State private var saveError: String?
    /// Asks Replace or Keep Both when a new memory's keyword is already used.
    @State private var saving: NewMemorySaving
    /// The keyword field was left with a keyword in it, so a short one is pointed out.
    @State private var hasLeftKeyword = false
    @State private var keywordWarningID: UUID?
    @State private var highlightsKeywordWarning = false
    @State private var valueWarningID: UUID?
    @State private var showsValueWarning = false
    #if os(iOS)
    @State private var isScanning = false
    #if os(iOS)
    @State private var place = CurrentPlaceModel(locator: CoreLocationPlaceLocator())
    /// Why the location could not be added, for its alert.
    @State private var locationProblem: CurrentPlaceModel.Outcome?
    #endif
    #endif
    @State private var isChoosingPhoto = false
    @State private var photo: PhotosPickerItem?
    @State private var imageLines = ImageLinesState.none
    #if os(iOS)
    @Environment(\.memoryPhotos) private var memoryPhotos
    /// The photo kept with the memory as it is saved now.
    @State private var savedPhoto: Data?
    /// What Save does to the kept photo.
    @State private var photoChange = PhotoChange.none
    #endif
    @FocusState private var focusedField: Field?

    init(
        mode: Mode, repository: MemoryRepository, startsScanning: Bool = false,
        initialDetails: String = "", folderID: UUID = MemoryFolders.generalID,
        addsToStack: Bool = false,
        onCreate: (() -> Void)? = nil, onClose: (() -> Void)? = nil
    ) {
        self.mode = mode
        self.repository = repository
        self.startsScanning = startsScanning
        self.folderID = folderID
        self.onCreate = onCreate
        self.onClose = onClose
        _saving = State(initialValue: NewMemorySaving(repository: repository))
        switch mode {
        case .create:
            _keyword = State(initialValue: "")
            _value = State(initialValue: initialDetails)
        case .edit(let memory):
            _keyword = State(initialValue: memory.keyword)
            _value = State(initialValue: memory.value)
        }
        // An existing expiry shows as its date, so saving a text edit leaves it exactly
        // where it was.
        _isSensitive = State(initialValue: mode.memory?.isSensitive ?? false)
        _aliases = State(initialValue: mode.memory?.aliases ?? [])
        // On when the Stack widget's plus opened the editor; the switch still shows it.
        _addsToStack = State(initialValue: addsToStack && mode.memory == nil)
        let expiresAt = mode.memory?.expiresAt
        _lifetime = State(initialValue: expiresAt == nil ? .forever : .date)
        _untilDate = State(initialValue: expiresAt ?? .now.addingTimeInterval(7 * 24 * 60 * 60))
    }

    private var normalizedKeyword: String { MemoryNormalizer.normalizeKeyword(keyword) }
    /// The keyword is optional; one that is typed must be long enough for Spotlight.
    private var isKeywordTooShort: Bool { MemoryNormalizer.isTooShort(keyword: keyword) }
    /// Spotlight shows a sensitive memory by its keyword alone.
    private var sensitiveNeedsKeyword: Bool { isSensitive && normalizedKeyword.isEmpty }
    /// The aliases to save: none without a keyword.
    private var activeAliases: [String] { normalizedKeyword.isEmpty ? [] : aliases }
    private var hasShortAlias: Bool { activeAliases.contains { MemoryNormalizer.isTooShort(keyword: $0) } }
    private var keywordIsMissing: Bool { isKeywordTooShort || hasShortAlias || sensitiveNeedsKeyword }
    /// `Kadikoy` for `Kadıköy`, offered while it is not a keyword already.
    private var plainSpellingSuggestion: String? {
        guard aliases.count < MemoryAliases.limit, let plain = MemoryAliases.plainSpelling(of: keyword) else { return nil }
        let taken = ([normalizedKeyword] + aliases.map(MemoryNormalizer.normalizeKeyword)).map { $0.lowercased() }
        return taken.contains(plain.lowercased()) ? nil : plain
    }
    private var isValueEmpty: Bool { MemoryNormalizer.normalizeValue(value).isEmpty }
    private var isCreating: Bool {
        if case .create = mode { true } else { false }
    }

    var body: some View {
        editor
            // A new memory starts with the keyboard up in the value, so the control and the
            // Action button land the user straight in typing what to keep.
            .onAppear {
                #if os(macOS)
                if case .create = mode {
                    // AppKit may load the hosting view before it makes the window key.
                    DispatchQueue.main.async { focusedField = .keyword }
                }
                #else
                if startsScanning, ValueScanner.isSupported {
                    isScanning = true
                    return
                }
                if case .create = mode { focusedField = .details }
                #endif
            }
            #if os(iOS)
            // Scanned or not, the keyword comes next; it can be left empty.
            .sheet(isPresented: $isScanning, onDismiss: { if keyword.isEmpty { focusedField = .keyword } }) {
                ValueScanner { fill($0) }
            }
            #endif
            .photosPicker(isPresented: $isChoosingPhoto, selection: $photo, matching: .images)
            #if os(iOS)
            .task {
                if let memory = mode.memory { savedPhoto = memoryPhotos?.data(for: memory) }
            }
            #endif
            .task(id: photo) {
                guard let photo else { return }
                imageLines = .reading
                if let data = try? await photo.loadTransferable(type: Data.self) {
                    #if os(iOS)
                    async let encoded = Task.detached(priority: .userInitiated) { PhotoEncoding.encode(data) }.value
                    imageLines = .read(await ImageTextReader.lines(in: data))
                    if let encoded = await encoded { withAnimation { photoChange = .keep(encoded) } }
                    #else
                    imageLines = .read(await ImageTextReader.lines(in: data))
                    #endif
                } else {
                    imageLines = .read([])
                }
            }
            .onChange(of: focusedField) { previous, field in
                if previous == .keyword, field != .keyword, !normalizedKeyword.isEmpty {
                    hasLeftKeyword = true
                }
            }
            .onChange(of: keywordIsMissing) { _, isMissing in
                if !isMissing { highlightsKeywordWarning = false }
            }
            .onChange(of: isValueEmpty) { _, isEmpty in
                if !isEmpty { showsValueWarning = false }
            }
            // A new memory saves on Return in the details, for a quick memory in one go.
            // An edit keeps Return as a line break; a pasted or scanned value keeps its own.
            .onChange(of: value) { previous, text in
                guard isCreating, focusedField == .details,
                      let before = TypedReturn.textBefore(text, previous: previous) else { return }
                value = before
                save()
            }
            .task(id: keywordWarningID) {
                guard let warningID = keywordWarningID else { return }
                try? await Task.sleep(for: .seconds(1.5))
                guard !Task.isCancelled, keywordWarningID == warningID else { return }
                highlightsKeywordWarning = false
            }
            .onChange(of: isSensitive) { _, sensitive in
                if sensitive { addsToStack = false }
            }
            .replaceKeywordDialog(for: saving) { answer in
                Task { await finishCreating { try await saving.complete(answer) } }
            }
            .alert("Couldn’t save", isPresented: .constant(saveError != nil)) {
                Button("OK") { saveError = nil }
            } message: {
                Text("Please try again.")
            }
    }

    private var keywordHint: some View {
        let showsLengthHint = (isKeywordTooShort || hasShortAlias) && (highlightsKeywordWarning || hasLeftKeyword)
        let showsSensitiveHint = sensitiveNeedsKeyword && highlightsKeywordWarning
        let message: LocalizedStringKey = if showsLengthHint {
            "Use a keyword with at least 4 characters so Spotlight can find it."
        } else if showsSensitiveHint {
            "A sensitive memory needs a keyword."
        } else {
            "Optional. What you’ll type in Spotlight to find it; without one, words in the details find it."
        }
        return Text(message)
            .foregroundStyle((showsLengthHint || showsSensitiveHint) && highlightsKeywordWarning ? Color.pink : Color.secondary)
            .shakeOnInvalidSave(trigger: keywordWarningID, reduceMotion: reduceMotion)
    }

    /// More keywords under the keyword, once there is one: a field each, the plain
    /// spelling as a suggestion, and a button for another, up to `MemoryAliases.limit`.
    @ViewBuilder
    private var aliasRows: some View {
        if !normalizedKeyword.isEmpty {
            ForEach(Array(aliases.enumerated()), id: \.offset) { index, _ in
                HStack {
                    TextField("Another Keyword", text: Binding(
                        get: { aliases.indices.contains(index) ? aliases[index] : "" },
                        set: { if aliases.indices.contains(index) { aliases[index] = $0 } }
                    ))
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .alias(index))
                    Button("Remove", systemImage: "minus.circle.fill") {
                        if aliases.indices.contains(index) { aliases.remove(at: index) }
                    }
                    .labelStyle(.iconOnly)
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                }
            }
            if let plain = plainSpellingSuggestion {
                Button("Also Find with “\(plain)”", systemImage: "character") { aliases.append(plain) }
            }
            if aliases.count < MemoryAliases.limit {
                Button("Add Another Keyword", systemImage: "plus") {
                    aliases.append("")
                    focusedField = .alias(aliases.count - 1)
                }
            }
        }
    }

    private func valueWarningOutline(cornerRadius: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: cornerRadius)
            .strokeBorder(showsValueWarning ? Color.pink : Color.clear, lineWidth: 2)
            .allowsHitTesting(false)
    }

    private var memoryOptions: some View {
        MemoryOptionsSection(
            keyword: keyword,
            value: value,
            aliases: activeAliases,
            isSensitive: $isSensitive,
            option: $lifetime,
            date: $untilDate,
            earliestDate: mode.memory?.expiresAt.map { min($0, .now) } ?? .now,
            sensitiveToggleTint: theme.color(.accent),
            isInSharedFolder: repository.folders.sharing(
                of: mode.memory.map { repository.folders.folderID(for: $0.id) } ?? folderID
            ) != nil
        )
    }

    private var stackOption: some View {
        Toggle("Show in Stack", isOn: $addsToStack)
            .themeTint()
            .disabled(isSensitive)
    }

    #if os(macOS)
    private var editor: some View {
        VStack(alignment: .leading, spacing: 0) {
            ScrollView {
                VStack(alignment: .leading, spacing: 16) {
                    Text(title)
                        .font(.title2.weight(.semibold))
                        .accessibilityAddTraits(.isHeader)
                    VStack(alignment: .leading, spacing: 5) {
                        Text("Keyword").fontWeight(.medium)
                        TextField("Keyword", text: $keyword, prompt: Text(verbatim: ""))
                            .labelsHidden()
                            .textFieldStyle(.roundedBorder)
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .keyword)
                            .onSubmit { focusedField = .details }
                        aliasRows
                            .controlSize(.small)
                        keywordHint
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    VStack(alignment: .leading, spacing: 6) {
                        Text("Value").fontWeight(.medium)
                        TextEditor(text: $value)
                            .accessibilityLabel(Text("Value"))
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .details)
                            .font(.body)
                            .padding(6)
                            .frame(minHeight: 116)
                            .background(.background, in: .rect(cornerRadius: 8))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8).strokeBorder(.quaternary)
                            }
                            .overlay { valueWarningOutline(cornerRadius: 8) }
                            .shakeOnInvalidSave(trigger: valueWarningID, reduceMotion: reduceMotion)
                            .accessibilityHint(showsValueWarning ? Text("Add the details to remember.") : Text(verbatim: ""))
                        Button("Choose Photo", systemImage: "photo") {
                            isChoosingPhoto = true
                        }
                        .controlSize(.small)
                        .frame(maxWidth: .infinity, alignment: .trailing)
                    }
                    ImageLinesSection(state: imageLines, value: $value)
                    memoryOptions
                    if case .create = mode { stackOption }
                }
                .padding(24)
            }
            Divider()
            HStack {
                Spacer()
                Button("Cancel", role: .cancel, action: close)
                    .keyboardShortcut(.cancelAction)
                Button("Save", action: save)
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.return, modifiers: .command)
            }
            .controlSize(.large)
            .padding(.horizontal, 24)
            .padding(.vertical, 14)
        }
        .defaultFocus($focusedField, .keyword)
        .frame(width: 500, height: 510)
    }
    #else
    private var editor: some View {
        NavigationStack {
            MemorySheetForm {
                Section {
                    HStack(alignment: .top, spacing: 12) {
                        TextField("Value", text: $value, axis: .vertical)
                            .lineLimit(2...)
                            #if os(iOS)
                            .textInputAutocapitalization(.never)
                            .submitLabel(isCreating ? .done : .return)
                            #endif
                            .autocorrectionDisabled()
                            .focused($focusedField, equals: .details)
                            .accessibilityHint(showsValueWarning ? Text("Add the details to remember.") : Text(verbatim: ""))
                        detailsSources
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 16)
                    .padding(.vertical, 10)
                    .overlay { valueWarningOutline(cornerRadius: 24) }
                    .shakeOnInvalidSave(trigger: valueWarningID, reduceMotion: reduceMotion)
                    .listRowInsets(EdgeInsets())
                } footer: {
                    // The system's Paste button: it reads the clipboard without asking
                    // "Allow Paste?", which a button in a menu could not.
                    HStack {
                        Spacer()
                        PasteButton(payloadType: String.self) { @Sendable strings in
                            guard let text = strings.first else { return }
                            Task { @MainActor in fill(text) }
                        }
                        .labelStyle(.titleAndIcon)
                        .buttonBorderShape(.capsule)
                        .controlSize(.small)
                    }
                }
                ImageLinesSection(state: imageLines, value: $value)
                if let shownPhoto {
                    PhotoAttachmentSection(data: shownPhoto) { withAnimation { photoChange = .remove } }
                }
                Section {
                    TextField("Keyword (Optional)", text: $keyword)
                        #if os(iOS)
                        .textInputAutocapitalization(.never)
                        .submitLabel(.done)
                        #endif
                        .autocorrectionDisabled()
                        .focused($focusedField, equals: .keyword)
                        .onSubmit(save)
                    aliasRows
                } footer: {
                    keywordHint
                }
                memoryOptions
                if case .create = mode {
                    Section { stackOption }
                }
            }
            .navigationTitle(title)
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button(role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(role: .confirm, action: save)
                }
            }
        }
    }
    #endif

    /// One + beside the details, for filling them other than by typing: Scan, where the
    /// iPhone can, and a photo, whose lines are then offered as pills.
    #if os(iOS)
    private var detailsSources: some View {
        Menu {
            #if os(iOS)
            if ValueScanner.isSupported {
                Button { isScanning = true } label: {
                    Label("Scan", systemImage: "text.viewfinder")
                }
            }
            #endif
            Button {
                // The keyboard stays down after the picker, so the lines can be seen and picked.
                focusedField = nil
                isChoosingPhoto = true
            } label: {
                Label("Choose Photo", systemImage: "photo")
            }
            Button {
                Task { await addCurrentLocation() }
            } label: {
                Label("Add Current Location", systemImage: "location")
            }
        } label: {
            Group {
                if place.isLocating {
                    ProgressView()
                } else {
                    Image(systemName: "plus")
                        .font(.title3)
                        .foregroundStyle(.secondary)
                }
            }
            .frame(minWidth: 28, minHeight: 28)
            .contentShape(.rect)
        }
        .disabled(place.isLocating)
        .accessibilityLabel(Text("Fill In Details"))
        .alert(
            locationProblem == .denied ? Text("Location Access Is Off") : Text("Couldn’t Find Your Location"),
            isPresented: Binding(get: { locationProblem != nil }, set: { if !$0 { locationProblem = nil } })
        ) {
            if locationProblem == .denied, let settings = URL(string: UIApplication.openSettingsURLString) {
                Button("Open Settings") { UIApplication.shared.open(settings) }
            }
            Button("OK", role: .cancel) {}
        } message: {
            locationProblem == .denied
                ? Text("Turn on Location for Mindrop in Settings to add where you are.")
                : Text("Please try again.")
        }
    }

    /// Writes the street address and the exact point below the details, for "parking".
    private func addCurrentLocation() async {
        guard let outcome = await place.add(to: value) else { return }
        if case .added(let text) = outcome {
            value = text
            if keyword.isEmpty { focusedField = .keyword }
        } else {
            locationProblem = outcome
        }
    }

    #endif

    /// Takes a scanned or pasted value, then offers the keyword if there is none yet. It is
    /// never filled in for the user, since it is what they will search for, and it may stay
    /// empty: Save works from here.
    private func fill(_ text: String) {
        let text = MemoryNormalizer.normalizeValue(text)
        guard !text.isEmpty else { return }
        value = text
        #if os(iOS)
        guard !isScanning else { return }
        #endif
        if keyword.isEmpty { focusedField = .keyword }
    }

    /// A `LocalizedStringKey`, not a `String`: `navigationTitle` only localises
    /// literals, so a plain String variable would ship the English through.
    private var title: LocalizedStringKey {
        switch mode {
        case .create: "New Memory"
        case .edit: "Edit Memory"
        }
    }

    private func save() {
        let needsKeyword = keywordIsMissing
        let needsValue = isValueEmpty
        if needsKeyword || needsValue {
            if needsKeyword {
                hasLeftKeyword = true
                highlightsKeywordWarning = true
                keywordWarningID = UUID()
            }
            if needsValue {
                showsValueWarning = true
                valueWarningID = UUID()
            }
            // The value comes first on the form, so it is fixed first.
            focusedField = needsValue ? .details : .keyword
            return
        }

        do {
            let expiresAt = MemoryLifetime(lifetime, until: untilDate).expiry(from: .now)
            switch mode {
            case .create:
                let draft = NewMemoryDraft(
                    keyword: keyword, value: value, expiresAt: expiresAt, isSensitive: isSensitive,
                    aliases: activeAliases, folderID: folderID, addsToStack: addsToStack
                )
                Task { await finishCreating { try await saving.save(draft) } }
                return
            case .edit(let memory):
                let edited = try repository.update(
                    memory,
                    keyword: keyword,
                    value: value,
                    expiresAt: expiresAt,
                    isSensitive: isSensitive,
                    aliases: activeAliases
                )
                #if os(iOS)
                try applyPhotoChange(to: edited)
                #endif
            }
            close()
        } catch {
            saveError = String(describing: error)
        }
    }

    /// Closes once a new memory is saved; stays open while Replace or Keep Both is asked.
    private func finishCreating(_ outcome: () async throws -> NewMemorySaving.Outcome?) async {
        do {
            guard let outcome = try await outcome() else { return }
            #if os(iOS)
            switch outcome {
            case .created(let memory), .replaced(let memory):
                // The memory is saved: a photo that cannot be kept does not undo it.
                try? applyPhotoChange(to: memory)
            }
            #endif
            onCreate?()
            close()
        } catch {
            saveError = String(describing: error)
        }
    }

    #if os(iOS)
    /// What Save does to the kept photo: nothing, keep a newly chosen one, or take it off.
    enum PhotoChange {
        case none
        case keep(EncodedPhoto)
        case remove
    }

    /// The photo the row shows: the one chosen now, otherwise the one already kept.
    private var shownPhoto: Data? {
        switch photoChange {
        case .none: savedPhoto
        case .keep(let photo): photo.data
        case .remove: nil
        }
    }

    private func applyPhotoChange(to memory: Memory) throws {
        guard let memoryPhotos else { return }
        switch photoChange {
        case .none: break
        case .keep(let photo): try memoryPhotos.attach(photo, to: memory)
        case .remove: try memoryPhotos.remove(from: memory)
        }
    }
    #endif

    private func close() {
        if let onClose { onClose() } else { dismiss() }
    }
}

private extension View {
    func shakeOnInvalidSave(trigger: UUID?, reduceMotion: Bool) -> some View {
        keyframeAnimator(initialValue: CGFloat.zero, trigger: trigger) { content, offset in
            content.offset(x: reduceMotion ? 0 : offset)
        } keyframes: { _ in
            CubicKeyframe(-5, duration: 0.06)
            CubicKeyframe(5, duration: 0.08)
            CubicKeyframe(-3, duration: 0.08)
            CubicKeyframe(2, duration: 0.07)
            CubicKeyframe(0, duration: 0.07)
        }
    }
}
