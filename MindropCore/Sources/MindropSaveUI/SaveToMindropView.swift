#if os(iOS) || os(macOS)
import MindropCore
import MindropDomain
import MindropSpotlight
import SwiftUI

/// What the share sheet handed over.
public struct SharedContent: Sendable {
    public var text: String?
    public var image: Data?

    public init(text: String? = nil, image: Data? = nil) {
        self.text = text
        self.image = image
    }
}

/// Save-only form: the shared text arrives as the value, and the user may add a keyword
/// under it; with none, the value's words find it in Spotlight. A shared image is read on
/// the device and its lines offered to pick from.
///
/// Used by both share extensions and the iOS action extension.
@available(macOS 26.0, *)
public struct SaveToMindropView: View {
    private enum Field: Hashable {
        case keyword
        case details
    }

    let loadShared: () async -> SharedContent
    let onFinish: () -> Void
    let onCancel: () -> Void

    @State private var keyword = ""
    @State private var value = ""
    @State private var lifetime = MemoryLifetime.Option.forever
    @State private var untilDate = Date.now.addingTimeInterval(7 * 24 * 60 * 60)
    @State private var isSensitive = false
    @State private var isSaving = false
    @State private var showsSaveError = false
    /// Asks Replace or Keep Both when the keyword is already used. Created on first save,
    /// once the library is loaded.
    @State private var saving: NewMemorySaving?
    /// The keyword field was left with a keyword in it, so a short one is pointed out.
    @State private var hasLeftKeyword = false
    #if os(iOS)
    @State private var imageLines = ImageLinesState.none
    /// The shared image, shrunk, kept with the memory unless removed.
    @State private var photo: EncodedPhoto?
    #endif
    @FocusState private var focusedField: Field?

    public init(
        loadShared: @escaping () async -> SharedContent,
        onFinish: @escaping () -> Void,
        onCancel: @escaping () -> Void
    ) {
        self.loadShared = loadShared
        self.onFinish = onFinish
        self.onCancel = onCancel
    }

    private var canSave: Bool {
        !isSaving && (try? MemoryNormalizer.validate(keyword: keyword, value: value, isSensitive: isSensitive)) != nil
    }

    private var showsKeywordHint: Bool {
        hasLeftKeyword && MemoryNormalizer.isTooShort(keyword: keyword)
    }

    public var body: some View {
        platformContent
            .alert(localized("Couldn’t save"), isPresented: $showsSaveError) {
                Button {} label: { localized("OK") }
            } message: {
                localized("Please try again.")
            }
            .onChange(of: focusedField) { previous, field in
                if previous == .keyword, field != .keyword, !MemoryNormalizer.normalizeKeyword(keyword).isEmpty {
                    hasLeftKeyword = true
                }
            }
            .task { await load() }
            .modifier(OptionalReplaceDialog(saving: saving) { answer in
                Task { await finish { try await saving?.complete(answer) } }
            })
    }

    private var platformContent: some View {
        #if os(macOS)
        VStack(spacing: 0) {
            localized("Save to Mindrop")
                .font(.headline)
                .frame(maxWidth: .infinity, alignment: .leading)
                .padding([.top, .horizontal], 16)

            form.formStyle(.grouped)

            Divider()
            HStack {
                Spacer()
                Button(role: .cancel, action: onCancel)
                    .keyboardShortcut(.cancelAction)
                saveButton
                    .buttonStyle(.borderedProminent)
                    .keyboardShortcut(.defaultAction)
            }
            .padding(16)
        }
        .frame(width: 440, height: 455)
        #else
        NavigationStack {
            form
                .navigationTitle(localized("Save to Mindrop"))
                .navigationBarTitleDisplayMode(.inline)
                .toolbar {
                    ToolbarItem(placement: .cancellationAction) {
                        Button(role: .cancel, action: onCancel)
                    }
                    ToolbarItem(placement: .confirmationAction) {
                        saveButton
                    }
                }
        }
        #endif
    }

    private var form: some View {
        Form {
            Section {
                TextField(text: $value, axis: .vertical) { localized("Value") }
                    #if os(macOS)
                    .lineLimit(2...5)
                    #else
                    .lineLimit(2...)
                    .textInputAutocapitalization(.never)
                    #endif
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .details)
            }
            #if os(iOS)
            ImageLinesSection(state: imageLines, value: $value)
            if let photo {
                PhotoAttachmentSection(data: photo.data) { withAnimation { self.photo = nil } }
            }
            #endif
            Section {
                TextField(text: $keyword) { localized("Keyword (Optional)") }
                    #if os(iOS)
                    .textInputAutocapitalization(.never)
                    #endif
                    .autocorrectionDisabled()
                    .focused($focusedField, equals: .keyword)
            } footer: {
                if showsKeywordHint {
                    localized("Use a keyword with at least 4 characters so Spotlight can find it.")
                } else {
                    localized("Optional. What you’ll type in Spotlight to find it; without one, words in the details find it.")
                }
            }
            MemoryOptionsSection(
                keyword: keyword,
                value: value,
                isSensitive: $isSensitive,
                option: $lifetime,
                date: $untilDate
            )
        }
    }

    private var saveButton: some View {
        Button(role: .confirm) { Task { await save() } }
            .disabled(!canSave)
    }

    private func load() async {
        let shared = await loadShared()
        if let text = shared.text, value.isEmpty { value = text }
        #if os(macOS)
        // Shared text fills the details, so the cursor waits in the optional keyword, where
        // Return saves. With nothing shared, the details come first.
        focusedField = value.isEmpty ? .details : .keyword
        #endif
        #if os(iOS)
        if let image = shared.image {
            imageLines = .reading
            async let encoded = Task.detached(priority: .userInitiated) { PhotoEncoding.encode(image) }.value
            imageLines = .read(await ImageTextReader.lines(in: image))
            photo = await encoded
        }
        #endif
    }

    /// Strings in a package resolve against `Bundle.main`, which inside an extension
    /// is the extension's own bundle, so the catalog has to be named explicitly.
    private func localized(_ key: LocalizedStringKey) -> Text {
        Text(key, bundle: .module)
    }

    private func save() async {
        guard canSave else { return }
        isSaving = true
        do {
            let expiresAt = MemoryLifetime(lifetime, until: untilDate).expiry(from: .now)
            #if os(macOS)
            try MacShareInbox.save(Memory.make(
                keyword: keyword, value: value, now: .now, expiresAt: expiresAt, isSensitive: isSensitive
            ))
            onFinish()
            #else
            let saving = try self.saving ?? {
                let repository = try MemoryRepository.live()
                try repository.load()
                let photos = MemoryPhotos(repository: repository, store: try FileMemoryPhotoStore.shared())
                return NewMemorySaving(repository: repository, photos: photos)
            }()
            self.saving = saving
            let draft = NewMemoryDraft(
                keyword: keyword, value: value, expiresAt: expiresAt, isSensitive: isSensitive, photo: photo
            )
            // Nil while Replace or Keep Both is asked; the dialog finishes it.
            if try await saving.save(draft) != nil { onFinish() } else { isSaving = false }
            #endif
        } catch {
            showsSaveError = true
            isSaving = false
        }
    }

    /// After Replace or Keep Both: closes, or shows the error.
    private func finish(_ outcome: () async throws -> NewMemorySaving.Outcome?) async {
        isSaving = true
        do {
            if try await outcome() != nil { onFinish() } else { isSaving = false }
        } catch {
            showsSaveError = true
            isSaving = false
        }
    }
}
/// The Replace or Keep Both dialog, once there is a library to ask about. The Mac share
/// sheet saves to an inbox the app imports, so it never asks.
private struct OptionalReplaceDialog: ViewModifier {
    let saving: NewMemorySaving?
    let onAnswer: (NewMemorySaving.Answer) -> Void

    func body(content: Content) -> some View {
        if let saving {
            content.replaceKeywordDialog(for: saving, onAnswer: onAnswer)
        } else {
            content
        }
    }
}
#endif
