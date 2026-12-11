import MindropCore
import MindropDomain
import SwiftUI

extension MemoryRepository {
    var activeMemoryCountsByFolder: [UUID: Int] {
        results(for: "").reduce(into: [:]) { counts, memory in
            counts[folders.folderID(for: memory.id), default: 0] += 1
        }
    }
}

struct LibrarySidebarLabel: View {
    static let rowHeight: CGFloat = 44

    let title: Text
    let symbol: String
    let count: Int

    @Environment(\.self) private var environment
    @Environment(\.backgroundProminence) private var backgroundProminence
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    /// The symbols' column, so a title that wraps at large text sizes stays beside it.
    @ScaledMetric(relativeTo: .body) private var iconWidth: CGFloat = 26

    var body: some View {
        let highlightForeground = backgroundProminence == .increased
            ? Color.accentColor.contrastingForeground(in: environment)
            : nil

        HStack(alignment: .firstTextBaseline, spacing: 10) {
            Image(systemName: symbol)
                .foregroundStyle(highlightForeground.map(AnyShapeStyle.init) ?? AnyShapeStyle(.themeFolder))
                .frame(width: iconWidth)
                .accessibilityHidden(true)
            title
                .foregroundStyle(highlightForeground ?? .primary)
                .frame(maxWidth: .infinity, alignment: .leading)
            Text(count, format: .number)
                .monospacedDigit()
                .foregroundStyle(highlightForeground ?? .secondary)
                .accessibilityLabel(Text("Memory Count"))
                .accessibilityValue(Text(count, format: .number))
        }
        .frame(minHeight: Self.rowHeight)
        // Rows have no inset of their own; at accessibility sizes they would touch.
        .padding(.vertical, dynamicTypeSize.isAccessibilitySize ? 8 : 0)
        .contentShape(.rect)
    }
}

struct FolderEditorView: View {
    enum Mode: Hashable, Identifiable {
        case create
        case rename(UUID)

        var id: Self { self }
    }

    let folders: MemoryFolders
    let mode: Mode

    @Environment(\.dismiss) private var dismiss
    @FocusState private var nameFocused: Bool
    @State private var name: String
    @State private var selection: TextSelection?
    @State private var selectsNameOnFocus: Bool
    @State private var saveFailed = false

    init(folders: MemoryFolders, mode: Mode) {
        self.folders = folders
        self.mode = mode
        let initialName = switch mode {
        case .create: ""
        case .rename(let id): folders.custom.first { $0.id == id }?.name ?? ""
        }
        _name = State(initialValue: initialName)
        _selectsNameOnFocus = State(initialValue: !initialName.isEmpty)
    }

    private var canSave: Bool { !MemoryNormalizer.normalizeValue(name).isEmpty }

    var body: some View {
        NavigationStack {
            MemorySheetForm {
                TextField("Folder Name", text: $name, selection: $selection)
                    .focused($nameFocused)
                    .onSubmit(save)
            }
            .navigationTitle(mode == .create ? Text("New Folder") : Text("Rename Folder"))
            .inlineNavigationTitle()
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button(action: save) {
                        mode == .create ? Text("Create") : Text("Save")
                    }
                    .disabled(!canSave)
                }
            }
            .alert("Couldn’t save", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Please try again.")
            }
            .defaultFocus($nameFocused, true)
            .onChange(of: nameFocused, initial: true) { _, focused in
                guard focused, selectsNameOnFocus else { return }
                selection = TextSelection(range: name.startIndex..<name.endIndex)
                selectsNameOnFocus = false
            }
            .onAppear {
                #if os(macOS)
                // The sheet can appear before AppKit makes its window key.
                DispatchQueue.main.async { nameFocused = true }
                #else
                nameFocused = true
                #endif
            }
        }
        #if os(macOS)
        .frame(minWidth: 350, minHeight: 180)
        #endif
    }

    private func save() {
        guard canSave else { return }
        do {
            switch mode {
            case .create: try folders.add(named: name)
            case .rename(let id): try folders.rename(id, to: name)
            }
            dismiss()
            ToastCenter.shared.show(mode == .create ? .folderCreated : .folderRenamed)
        } catch {
            saveFailed = true
        }
    }
}

/// Shared folders are on hold until a later release: the code, the sync and the rules stay,
/// but no folder can be newly shared and no invitation is accepted while this is false.
/// A folder already shared (from a TestFlight build) can still have its sharing managed and
/// stopped, and a joined one can still be left.
enum SharedFolders {
    static let isOffered = false
}

struct FolderMenuActions: View {
    let folder: MemoryFolder
    let rename: () -> Void
    let delete: () -> Void
    /// Shares the folder, or manages its sharing. Nil where sharing is not offered.
    var share: (() -> Void)?
    var leave: () -> Void = {}

    var body: some View {
        if folder.sharing == .participant {
            // Its name and its life are the owner's.
            Button("Leave Folder", systemImage: "person.2.slash", role: .destructive, action: leave)
        } else {
            Button("Rename", systemImage: "pencil", action: rename)
            if let share, SharedFolders.isOffered || folder.sharing == .owner {
                if folder.sharing == .owner {
                    Button("Manage Sharing", systemImage: "person.2", action: share)
                } else {
                    Button("Share Folder", systemImage: "person.crop.circle.badge.plus", action: share)
                }
            }
            Button("Delete Folder", systemImage: "trash", role: .destructive, action: delete)
        }
    }
}

extension MemoryFolder {
    /// A shared folder shows people on its folder.
    var symbol: String { sharing == nil ? "folder" : "folder.badge.person.crop" }
}

/// The folders the memories may move to: never into or out of a folder someone shares
/// with you, and a sensitive memory never into a shared folder.
struct MoveToFolderMenu: View {
    let folders: MemoryFolders
    let sourceFolderID: UUID
    let memories: [Memory]
    let move: (UUID) -> Void

    var body: some View {
        let destinations = ([MemoryFolders.generalID] + folders.custom.map(\.id)).filter {
            $0 != sourceFolderID && folders.refusal(moving: memories, to: $0) == nil
        }
        Menu("Move to Folder", systemImage: "folder") {
            ForEach(destinations, id: \.self) { id in
                Button { move(id) } label: { folders.title(for: id) }
            }
        }
        .disabled(destinations.isEmpty)
    }
}

struct FolderSelectionMenu: View {
    let repository: MemoryRepository
    let folderID: UUID
    let selection: [Memory]
    let requestDeletion: ([Memory]) -> Void
    let onSuccess: () -> Void
    let onFailure: () -> Void
    var showsSelectionCount = false

    var body: some View {
        let stackAdditions = selection.filter {
            repository.isEligibleForStack($0) && !repository.isInStack($0.id)
        }.map(\.id)

        Menu {
            MoveToFolderMenu(folders: repository.folders, sourceFolderID: folderID, memories: selection) { destination in
                perform(.moved(to: repository.folders.name(for: destination))) {
                    try repository.move(ids: selection.map(\.id), to: destination)
                }
            }

            Button {
                perform(.addedToStack) { try repository.setStackMembership(stackAdditions, included: true) }
            } label: {
                Label {
                    if !stackAdditions.isEmpty, stackAdditions.count < selection.count {
                        Text("Add to Stack (\(stackAdditions.count))")
                    } else {
                        Text("Add to Stack")
                    }
                } icon: {
                    Image(systemName: "square.stack")
                }
            }
            .disabled(stackAdditions.isEmpty)

            Button("Delete", systemImage: "trash", role: .destructive) { requestDeletion(selection) }
        } label: {
            if showsSelectionCount {
                HStack(spacing: 8) {
                    Image(systemName: "ellipsis.circle")
                        .accessibilityHidden(true)
                    Text("\(selection.count) selected")
                        .font(.subheadline.weight(.medium))
                        .monospacedDigit()
                        .lineLimit(1)
                        .accessibilityLabel("Manage Memories")
                        .accessibilityValue(Text("\(selection.count) selected"))
                }
                .padding(.horizontal, 8)
            } else {
                Label("Manage Memories", systemImage: "ellipsis.circle")
                    .labelStyle(.iconOnly)
            }
        }
        .disabled(selection.isEmpty)
    }

    private func perform(_ toast: Toast, _ action: () throws -> Void) {
        do {
            try action()
            onSuccess()
            ToastCenter.shared.show(toast)
        } catch {
            onFailure()
        }
    }
}

extension MemoryFolders {
    /// The folder's name for a message, "General" for the default folder.
    func name(for id: UUID) -> String {
        custom.first { $0.id == id }?.name ?? String(localized: "General")
    }

    func title(for id: UUID) -> Text {
        if let folder = custom.first(where: { $0.id == id }) {
            Text(folder.name)
        } else {
            Text("General")
        }
    }
}

extension View {
    func memoryDeletionAlert(
        for memories: Binding<[Memory]>, onDelete: @escaping ([UUID]) -> Void
    ) -> some View {
        let pending = memories.wrappedValue
        let title = if pending.count > 1 {
            Text("Delete \(pending.count) memories?")
        } else {
            Text("Delete “\(pending.first?.name ?? "")”?")
        }
        return alert(
            title,
            isPresented: Binding(
                get: { !memories.wrappedValue.isEmpty },
                set: { if !$0 { memories.wrappedValue = [] } }
            ),
            presenting: pending
        ) { selection in
            Button("Delete", role: .destructive) { onDelete(selection.map(\.id)) }
            Button("Cancel", role: .cancel) {}
        } message: { selection in
            if selection.count > 1 {
                Text("These memories will be removed from Spotlight and kept in Recently Deleted for 30 days.")
            } else {
                Text("It will be removed from Spotlight and kept in Recently Deleted for 30 days.")
            }
        }
    }

    func folderDeletionAlert(
        for folder: Binding<MemoryFolder?>, onDelete: @escaping (MemoryFolder) -> Void
    ) -> some View {
        alert(
            Text("Delete folder “\(folder.wrappedValue?.name ?? "")”?"),
            isPresented: Binding(
                get: { folder.wrappedValue != nil },
                set: { if !$0 { folder.wrappedValue = nil } }
            ),
            presenting: folder.wrappedValue
        ) { folder in
            Button("Cancel", role: .cancel) {}
            Button("Delete Folder", role: .destructive) { onDelete(folder) }
        } message: { folder in
            if folder.sharing == .owner {
                Text("The folder will be removed, also for the people it’s shared with. Its memories will move to Recently Deleted, where you can recover them for 30 days.")
            } else {
                Text("The folder will be removed. Its memories will move to Recently Deleted, where you can recover them for 30 days.")
            }
        }
    }
}

// MARK: - Reordering

extension DynamicViewContent {
    /// Lets the custom folders be held and dragged into a new order (iOS 27 and later).
    @ViewBuilder
    func reorderableFolders() -> some View {
        if #available(iOS 27, macOS 27, *) {
            reorderable()
        } else {
            self
        }
    }
}

extension View {
    /// The container for `reorderableFolders()`: saves a dropped folder's new place.
    /// Not for a `List` that has rows outside the folders' `ForEach`: there every drop
    /// reports `.end`. The sidebar uses `onMove` instead.
    @ViewBuilder
    func folderReorderContainer(_ folders: MemoryFolders, onFailure: @escaping () -> Void) -> some View {
        if #available(iOS 27, macOS 27, *) {
            reorderContainer(for: MemoryFolder.self) { difference in
                let target: UUID? = switch difference.destination.position {
                case .before(let id): id
                case .end: nil
                }
                do { try folders.move(difference.sources, before: target) } catch { onFailure() }
            }
        } else {
            self
        }
    }
}
