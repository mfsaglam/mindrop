#if os(iOS)
import MindropCore
import MindropDomain
import MindropFeatures
import MindropIntents
import MindropWidgetData
import StoreKit
import SwiftUI
import UIKit

struct MemoryListView: View {
    private enum Sheet: Hashable, Identifiable {
        case newMemory(folderID: UUID, scanning: Bool = false, addsToStack: Bool = false)
        case folderEditor(FolderEditorView.Mode)
        case folderSharing(UUID)
        case stackPicker
        case settings

        var id: Self { self }
    }

    let repository: MemoryRepository
    let session: MindropSession
    var folderID: UUID? = nil
    var isSplitColumn = false
    var isGlobalSearch = false
    /// The whole library from Recently Saved's All: the global search, titled for what it
    /// lists and not starting in the search field.
    var showsAllMemories = false
    let folderPullFeedback: FolderPullFeedback

    @State private var localQuery = ""
    @State private var isSearching = false
    @State private var sheet: Sheet?
    @State private var model: MemoryListModel
    @State private var selectedIDs: Set<UUID>?
    @State private var pendingDeletion: [Memory] = []
    @State private var pendingFolderDeletion: MemoryFolder?
    @State private var pendingLeave: MemoryFolder?
    @State private var isConfirmingEmptyTrash = false
    @State private var shouldRequestReviewAfterDismissal = false
    @State private var reviewRequestID: UUID?
    @State private var didCreateMemory = false
    /// The memory just saved, outlined for a moment where it appears.
    @State private var highlightedMemoryID: UUID?
    @Environment(\.sensitiveAccess) private var sensitiveAccess
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.requestReview) private var requestReview
    @Environment(\.scenePhase) private var scenePhase
    private let newMemoryRequest = NewMemoryRequest.shared

    init(
        repository: MemoryRepository,
        session: MindropSession,
        folderID: UUID? = nil,
        isSplitColumn: Bool = false,
        isGlobalSearch: Bool = false,
        showsAllMemories: Bool = false,
        folderPullFeedback: FolderPullFeedback
    ) {
        self.repository = repository
        self.session = session
        self.folderID = folderID
        self.isSplitColumn = isSplitColumn
        self.isGlobalSearch = isGlobalSearch
        self.showsAllMemories = showsAllMemories
        self.folderPullFeedback = folderPullFeedback
        _model = State(initialValue: MemoryListModel(repository: repository, folderID: folderID))
    }

    private var searchText: Binding<String> {
        isGlobalSearch ? Bindable(session).globalSearchQuery : $localQuery
    }

    private var query: String { searchText.wrappedValue }
    /// The iPhone's first screen, whether it shows the library's sections or search results.
    private var isLibraryHome: Bool { !isGlobalSearch && folderID == nil && !isSplitColumn }

    private var isShowingFolders: Bool { !isGlobalSearch && folderID == nil && query.allSatisfy(\.isWhitespace) }

    private var listTitle: Text {
        if let folderID { return repository.folders.title(for: folderID) }
        if isGlobalSearch { return showsAllMemories ? Text("All Memories") : Text("Search memories") }
        return Text("Mindrop")
    }

    private var canPullForFeedback: Bool {
        guard !isGlobalSearch, !isSearching, query.allSatisfy(\.isWhitespace), !isSelecting, sheet == nil else { return false }
        return isCurrentLibraryScreen
    }

    private var isCurrentLibraryScreen: Bool {
        if let folderID { return session.path.last == .folder(folderID) }
        if isGlobalSearch { return session.path.last == .search }
        return session.path.isEmpty
    }

    private var shouldHandleNewMemoryRequest: Bool {
        newMemoryRequest.isPending && (!isSplitColumn || isCurrentLibraryScreen)
    }

    private var activeCategory: MemoryCategory? { model.activeCategory }
    private var results: [Memory] { model.results(for: query) }
    private var expiredResults: [Memory] { model.expiredResults(for: query) }

    private var isSelecting: Bool { selectedIDs != nil }

    private var selectedMemories: [Memory] { model.selectedMemories(selectedIDs) }

    /// Nothing saved at all, not even expired: the list shows the Spotlight guide, which is
    /// also how a new user learns what Mindrop does.
    private var hasNoMemories: Bool { model.isEmpty }

    var body: some View {
        ScrollView {
            if isShowingFolders {
                folderList
            } else {
                memoryGrid
            }
        }
        .contentMargins(.horizontal, 16, for: .scrollContent)
        .contentMargins(.bottom, 24, for: .scrollContent)
        .modifier(FolderPullScrollFeedback(
            feedback: folderPullFeedback,
            enabled: canPullForFeedback,
            onLaunch: createMemory
        ))
        .animation(.default, value: activeCategory)
        .navigationTitle(listTitle)
        // The first screen's sections need the room more than the app's name does.
        .navigationBarTitleDisplayMode(isLibraryHome ? .inline : .automatic)
        .searchable(text: searchText, isPresented: $isSearching, placement: .toolbar, prompt: "Search memories")
        .searchToolbarBehavior(searchShowsField ? .automatic : .minimize)
        .toolbar {
            ToolbarItemGroup(placement: .primaryAction) {
                if let folderID, isSelecting {
                    FolderSelectionMenu(
                        repository: repository, folderID: folderID, selection: selectedMemories,
                        requestDeletion: { pendingDeletion = $0 },
                        onSuccess: { selectedIDs = nil },
                        onFailure: { model.changeFailed = true },
                        showsSelectionCount: true
                    )
                } else {
                    // On iPhone, New Memory sits at the bottom, in reach of the thumb: saving
                    // quickly is what Mindrop is for.
                    if controlsOnTop {
                        Button(action: createMemory) { Label("New Memory", systemImage: "plus") }
                    }
                }
            }
            if !controlsOnTop {
                ToolbarSpacer(.flexible, placement: .bottomBar)
            }
            if folderID != nil {
                ToolbarItemGroup(placement: controlsOnTop ? .topBarTrailing : .bottomBar) {
                    if isSelecting {
                        Button("Done") { selectedIDs = nil }
                    } else {
                        Button("Choose Memories", systemImage: "checkmark.circle") { selectedIDs = [] }
                            .labelStyle(.iconOnly)
                            .disabled(results.isEmpty && expiredResults.isEmpty)
                    }
                }
                if !controlsOnTop { ToolbarSpacer(.fixed, placement: .bottomBar) }
            } else if isLibraryHome {
                ToolbarItem(placement: .memoryLeading) {
                    Button { sheet = .settings } label: { Label("Settings", systemImage: "gearshape") }
                }
            }
            if !controlsOnTop {
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
                if !isSelecting {
                    ToolbarSpacer(.fixed, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) {
                        Button(action: createMemory) { Label("New Memory", systemImage: "plus") }
                            .buttonStyle(.glassProminent)
                            .themeTint()
                    }
                }
            }
        }
        .overlay {
            if !isShowingFolders, results.isEmpty, expiredResults.isEmpty {
                emptyState.onLeadingPage().allowsHitTesting(false)
            }
        }
        // One sheet modifier for both: a second `.sheet` on the same view never presented.
        .sheet(item: $sheet, onDismiss: sheetDidDismiss) { sheet in
            switch sheet {
            case .newMemory(let folderID, let scanning, let addsToStack):
                MemoryEditorView(
                    mode: .create, repository: repository, startsScanning: scanning, folderID: folderID,
                    addsToStack: addsToStack,
                    onCreate: {
                        didCreateMemory = true
                        shouldRequestReviewAfterDismissal = AppReviewPrompt.recordSuccessfulCreation()
                    }
                )
            case .folderEditor(let mode):
                FolderEditorView(folders: repository.folders, mode: mode)
            case .folderSharing(let id):
                #if os(iOS)
                if let folder = repository.folders.custom.first(where: { $0.id == id }) {
                    FolderSharingView(folder: folder, session: session)
                }
                #endif
            case .stackPicker:
                StackMemoryPicker(repository: repository)
            case .settings:
                SettingsView(repository: repository, session: session)
            }
        }
        .task(id: reviewRequestID) { await requestReviewAfterDismissal() }
        .task(id: highlightedMemoryID) {
            guard highlightedMemoryID != nil else { return }
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            withAnimation(.easeOut(duration: 0.4)) { highlightedMemoryID = nil }
        }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { reviewRequestID = nil }
        }
        .onChange(of: sheet) { _, item in
            if item != nil { reviewRequestID = nil }
        }
        .onDisappear { reviewRequestID = nil }
        // A Control Center control, the Action button, Siri or the Stack widget's plus asked
        // for a new memory.
        // Replaces Settings if it was open: the user came here to write something down.
        .onChange(of: shouldHandleNewMemoryRequest, initial: true) { _, shouldHandle in
            guard shouldHandle else { return }
            if !isSplitColumn {
                let openFolderID = session.path.compactMap { route -> UUID? in
                    if case .folder(let id) = route { return id }
                    return nil
                }.last
                guard folderID == openFolderID, isGlobalSearch == (session.path.first == .search) else { return }
            }
            newMemoryRequest.isPending = false
            sheet = .newMemory(
                folderID: MemoryFolders.generalID,
                scanning: newMemoryRequest.scans,
                addsToStack: newMemoryRequest.addsToStack
            )
        }
        .onChange(of: isGlobalSearch, initial: true) { _, search in
            if search, !showsAllMemories { isSearching = true }
        }
        // "Search in Mindrop" in Spotlight: the same search here, across every category.
        .onChange(of: session.pendingSearch, initial: true) { _, pending in
            guard folderID == nil, isCurrentLibraryScreen, let pending else { return }
            session.pendingSearch = nil
            model.categoryFilter = nil
            searchText.wrappedValue = pending
            isSearching = true
        }
        .memoryDeletionAlert(for: $pendingDeletion, onDelete: delete)
        .folderDeletionAlert(for: $pendingFolderDeletion) { folder in
            if model.deleteFolder(folder) { ToastCenter.shared.show(.folderDeleted) }
        }
        .folderLeaveAlert(for: $pendingLeave) { session.leave($0) }
        .emptyTrashAlert(isPresented: $isConfirmingEmptyTrash, repository: repository) { _ in
            model.changeFailed = true
        }
        .failureToast($model.changeFailed)
    }

    private struct FolderSummary {
        var count = 0
        var artwork: [LinkPreviewArtwork.StoredArtwork] = []
    }

    /// The iPhone's first screen: the Stack, the newest memories and the folders. Before
    /// anything is saved, the Spotlight guide takes the Stack's and the memories' place.
    private var folderList: some View {
        VStack(alignment: .leading, spacing: 24) {
            if model.libraryIsEmpty {
                SpotlightGuide(newMemory: createMemory)
            } else {
                stackSection(repository.stackMemories)
                recentSection
            }
            folderSection
        }
        .padding(.top, 8)
        .onLeadingPage()
    }

    @ViewBuilder
    private func stackSection(_ memories: [Memory]) -> some View {
        if memories.isEmpty {
            Button {
                sheet = .stackPicker
            } label: {
                HStack(spacing: 10) {
                    stackTitle
                    Spacer(minLength: 0)
                    Label("Choose Memories", systemImage: "rectangle.stack.badge.plus")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(.themeFolder)
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(minHeight: 52)
                .memoryCellSurface()
            }
            .buttonStyle(.plain)
        } else {
            VStack(alignment: .leading, spacing: 8) {
                NavigationLink(value: LibraryRoute.stack) {
                    HomeSectionHeader(title: Text("Stack")) {
                        FolderRowCount(count: memories.count, inline: true)
                            .font(.subheadline)
                    }
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityElement(children: .combine)

                HomeStackStrip(
                    memories: memories,
                    open: { session.path.append(.memory($0.id)) },
                    remove: { memory in
                        if model.perform({ try repository.setStackMembership([memory.id], included: false) }) {
                            ToastCenter.shared.show(.removedFromStack)
                        }
                    }
                )
            }
        }
    }

    private var stackTitle: some View {
        Label {
            Text("Stack")
        } icon: {
            Image(systemName: "square.stack")
                .foregroundStyle(.themeFolder)
        }
        .font(.subheadline.weight(.semibold))
    }

    /// The newest memories, two rows of the mosaic at most: what was just saved can be read
    /// and copied without opening a folder.
    @ViewBuilder
    private var recentSection: some View {
        let recent = model.recentMemories(limit: Self.recentLimit)
        if !recent.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                HomeSectionHeader(title: Text("Recently Saved")) {
                    // Two memories always fit two rows: All would list nothing more.
                    if model.liveMemoryCount > 2 { allMemoriesLink }
                }
                mosaic(recent, areExpired: false, maximumRowCount: 2)
            }
        }
    }

    private var allMemoriesLink: some View {
        NavigationLink(value: LibraryRoute.search) {
            HStack(spacing: 4) {
                Text("All")
                Image(systemName: "chevron.forward")
                    .font(.footnote.weight(.semibold))
                    .accessibilityHidden(true)
            }
            .font(.subheadline.weight(.medium))
            .foregroundStyle(.themeFolder)
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .accessibilityLabel(Text("All Memories"))
    }

    /// Enough for two rows of short values.
    private static let recentLimit = 6

    private var folderSection: some View {
        let summaries = model.memoriesByFolder.mapValues { memories in
            var summary = FolderSummary(count: memories.count)
            for memory in memories where summary.artwork.count < CompactFolderRow.maximumThumbnailCount {
                if let artwork = LinkPreviewArtwork.storedArtwork(for: memory), !summary.artwork.contains(artwork) {
                    summary.artwork.append(artwork)
                }
            }
            return summary
        }
        let general = summaries[MemoryFolders.generalID, default: FolderSummary()]
        let custom = repository.folders.custom
        let deletedCount = model.deletedCount
        let rowCount = 1 + custom.count + (deletedCount > 0 ? 1 : 0)
        return VStack(alignment: .leading, spacing: 8) {
            HomeSectionHeader(title: Text("Folders")) {
                Button("New Folder", systemImage: "folder.badge.plus") {
                    sheet = .folderEditor(.create)
                }
                .labelStyle(.iconOnly)
                .font(.body.weight(.medium))
                .foregroundStyle(.themeFolder)
                .frame(minWidth: 44, minHeight: 32, alignment: .trailing)
                .contentShape(.rect)
            }
            VStack(spacing: 0) {
                NavigationLink(value: LibraryRoute.folder(MemoryFolders.generalID)) {
                    CompactFolderRow(
                        title: Text("General"), count: general.count, artwork: general.artwork,
                        position: .init(index: 0, count: rowCount)
                    )
                }
                .buttonStyle(.plain)
                // Over the folders themselves, which the reorder container moves.
                ForEach(custom) { folder in
                    let summary = summaries[folder.id, default: FolderSummary()]
                    let offset = custom.firstIndex { $0.id == folder.id } ?? 0
                    // A context menu, not a Menu: holding still shows Rename and Delete, and
                    // moving the finger picks the folder up to reorder it.
                    Button {
                        session.path.append(.folder(folder.id))
                    } label: {
                        CompactFolderRow(
                            title: Text(folder.name), systemImage: folder.symbol, count: summary.count,
                            artwork: summary.artwork, position: .init(index: offset + 1, count: rowCount)
                        )
                    }
                    .buttonStyle(.plain)
                    .contextMenu {
                        FolderMenuActions(
                            folder: folder,
                            rename: { sheet = .folderEditor(.rename(folder.id)) },
                            delete: { pendingFolderDeletion = folder },
                            share: sharingAction(for: folder),
                            leave: { pendingLeave = folder }
                        )
                    }
                }
                .reorderableFolders()
                if deletedCount > 0 {
                    Menu {
                        Button(role: .destructive) {
                            isConfirmingEmptyTrash = true
                        } label: {
                            Label("Empty Trash", systemImage: "trash")
                        }
                    } label: {
                        CompactFolderRow(
                            title: Text("Recently Deleted"), systemImage: "trash", count: deletedCount,
                            artwork: [], position: .init(index: rowCount - 1, count: rowCount)
                        )
                    } primaryAction: {
                        session.path.append(.recentlyDeleted)
                    }
                    .buttonStyle(.plain)
                }
            }
            .folderReorderContainer(repository.folders) { model.changeFailed = true }
        }
    }

    @ViewBuilder
    private var memoryGrid: some View {
        if folderID == MemoryFolders.generalID, hasNoMemories, query.isEmpty,
           model.libraryIsEmpty {
            SpotlightGuide(newMemory: createMemory)
        }

        let chips = model.categoryChips(for: query)
        VStack(alignment: .leading, spacing: CardGridMetrics.spacing) {
            // Filters by category; the cards no longer sit in sections, so each shows its
            // category's symbol instead.
            if !chips.isEmpty {
                CategoryChipBar(chips: chips, selection: activeCategory, select: { model.categoryFilter = $0 })
            }
            mosaic(results, areExpired: false)
            if !expiredResults.isEmpty { expiredSection }
        }
        .padding(.top, chips.isEmpty ? 12 : 4)
    }

    /// The cards in the mosaic, as wide as their values need.
    private func mosaic(_ memories: [Memory], areExpired: Bool, maximumRowCount: Int? = nil) -> some View {
        let showsArtwork = folderID != nil
        let sensitiveAccess = sensitiveAccess
        return MemoryMosaicGrid(memories: memories, width: { memory in
            MemoryCard.mosaicWidth(for: memory, showsArtwork: showsArtwork, canShow: sensitiveAccess.canShow(memory))
        }, maximumRowCount: maximumRowCount) { memory, width in
            card(memory, width: width, isExpired: areExpired)
        }
    }

    /// On iPad every control sits in the top toolbar, beside New Memory and Search. iPhone
    /// keeps Choose Memories, Search and the cobalt New Memory at the bottom, in reach; on
    /// iPhone Duo that is the foot of the vertical bar, the same on both displays. The
    /// category filter is the chips above the grid everywhere.
    private var controlsOnTop: Bool {
        isSplitColumn && UIDevice.current.userInterfaceIdiom == .pad
    }

    /// A split column at the bottom (iPhone Duo's inner display) has the width for a search
    /// field between Choose Memories and New Memory. Minimised there, the magnifier merged
    /// into one wide capsule with the checkmark. A narrow iPhone and the iPad's top toolbar
    /// keep the magnifier.
    private var searchShowsField: Bool {
        isSplitColumn && !controlsOnTop
    }

    private var expiredSection: some View {
        VStack(alignment: .leading, spacing: CardGridMetrics.spacing) {
            Label("Expired", systemImage: "calendar.badge.minus")
                .sectionHeaderStyle()
                .onLeadingPage()
            mosaic(expiredResults, areExpired: true)
            Text("Expired memories are deleted for good 7 days after they expire.")
                .font(.footnote)
                .foregroundStyle(.secondary)
                .padding(.horizontal, 4)
                .onLeadingPage()
        }
    }

    private func createMemory() {
        sheet = .newMemory(folderID: folderID ?? MemoryFolders.generalID)
    }

    private func sheetDidDismiss() {
        if didCreateMemory {
            didCreateMemory = false
            // The newest memory is the one just saved, here or wherever it went.
            highlightedMemoryID = model.recentMemories(limit: 1).first?.id
        }
        guard shouldRequestReviewAfterDismissal else { return }
        shouldRequestReviewAfterDismissal = false
        reviewRequestID = UUID()
    }

    private func requestReviewAfterDismissal() async {
        guard let scheduledID = reviewRequestID else { return }
        try? await Task.sleep(for: AppReviewPrompt.presentationDelay)
        guard !Task.isCancelled, reviewRequestID == scheduledID else { return }
        reviewRequestID = nil
        guard scenePhase == .active, isCurrentLibraryScreen, sheet == nil, !isSearching, !isSelecting,
              !model.changeFailed, pendingDeletion.isEmpty, pendingFolderDeletion == nil, !isConfirmingEmptyTrash else { return }
        AppReviewPrompt.requestIfEligible { requestReview() }
    }

    @ViewBuilder
    private var emptyState: some View {
        if let activeCategory, query.isEmpty {
            ContentUnavailableView {
                Label { Text(activeCategory.title) } icon: { emptyAnimation }
            } description: {
                Text("Nothing in this category.")
            }
        } else if !query.isEmpty {
            ContentUnavailableView.search(text: query)
        } else if folderID != MemoryFolders.generalID
                    || !model.libraryIsEmpty {
            ContentUnavailableView {
                Label { Text("No Memories") } icon: { emptyAnimation }
            }
        }
    }

    /// A magnifier looks over three empty cards and settles on the free slot.
    private var emptyAnimation: some View {
        MindropAnimation(name: "empty-folder", stillFrame: 171)
    }

    /// A tap opens the memory; a long press opens its actions. While choosing, a tap picks it.
    @ViewBuilder
    private func card(_ memory: Memory, width: MemoryMosaic.Width, isExpired: Bool) -> some View {
        if isSelecting {
            selectionCard(memory, width: width)
        } else {
            Menu {
                if isExpired {
                    Button { recover(memory) } label: { Label("Recover", systemImage: "arrow.uturn.backward") }
                } else {
                    if sensitiveAccess.canShow(memory) {
                        Button {
                            Clipboard.copy(memory)
                        } label: {
                            Label("Copy", systemImage: "document.on.document")
                        }
                    }
                    if model.canAddToStack(memory) {
                        Button("Add to Stack", systemImage: "square.stack") {
                            if model.addToStack(memory) { ToastCenter.shared.show(.addedToStack) }
                        }
                    }
                }
                moveMenu(for: memory)
                deleteAction(for: memory)
            } label: {
                memoryCard(memory, width: width, reservesCorner: showsCopyButton(for: memory, isExpired: isExpired))
            } primaryAction: {
                session.path.append(.memory(memory.id))
            }
            .buttonStyle(.plain)
            .overlay(alignment: .topTrailing) {
                if showsCopyButton(for: memory, isExpired: isExpired) {
                    MemoryCardCopyButton(
                        memory: memory,
                        onArtwork: folderID != nil && LinkPreviewArtwork.storedArtwork(for: memory) != nil
                    )
                }
            }
            .accessibilityAction(named: Text("Copy")) {
                if showsCopyButton(for: memory, isExpired: isExpired) { Clipboard.copy(memory) }
            }
            .overlay {
                if memory.id == highlightedMemoryID {
                    RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
                        .strokeBorder(.themeKeyword, lineWidth: 2)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                        .transition(.opacity)
                }
            }
        }
    }

    /// Not on an expired card, whose menu has no Copy either, nor on a value still locked.
    private func showsCopyButton(for memory: Memory, isExpired: Bool) -> Bool {
        !isExpired && sensitiveAccess.canShow(memory)
    }

    private func selectionCard(_ memory: Memory, width: MemoryMosaic.Width) -> some View {
        let isSelected = selectedIDs?.contains(memory.id) == true
        return Button {
            if isSelected {
                selectedIDs?.remove(memory.id)
            } else {
                selectedIDs?.insert(memory.id)
            }
        } label: {
            memoryCard(memory, width: width, isSelected: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func memoryCard(
        _ memory: Memory, width: MemoryMosaic.Width, isSelected: Bool? = nil, reservesCorner: Bool = false
    ) -> some View {
        MemoryCard(
            memory: memory, width: width, query: query,
            isSelected: isSelected, showsArtwork: folderID != nil, reservesCorner: reservesCorner
        )
    }

    /// Sharing a folder is offered on the iPhone and iPad.
    private func sharingAction(for folder: MemoryFolder) -> (() -> Void)? {
        #if os(iOS)
        { sheet = .folderSharing(folder.id) }
        #else
        nil
        #endif
    }

    @ViewBuilder
    private func moveMenu(for memory: Memory) -> some View {
        if !repository.folders.custom.isEmpty {
            let source = repository.folders.folderID(for: memory.id)
            MoveToFolderMenu(folders: repository.folders, sourceFolderID: source, memories: [memory]) { id in
                if model.move(memory, to: id) {
                    ToastCenter.shared.show(.moved(to: repository.folders.name(for: id)))
                }
            }
        }
    }

    /// Deleting reaches every device, so the menu only asks; the alert does the deleting.
    private func deleteAction(for memory: Memory) -> some View {
        Button(role: .destructive) {
            pendingDeletion = [memory]
        } label: {
            Label("Delete", systemImage: "trash")
        }
    }

    /// Brings an expired memory back for good, not on a new timer.
    private func recover(_ memory: Memory) {
        if model.recover(memory) { ToastCenter.shared.show(.recovered) }
    }

    private func delete(_ ids: [UUID]) {
        guard model.delete(ids: ids) else { return }
        selectedIDs = nil
        ToastCenter.shared.show(.movedToRecentlyDeleted)
    }
}

private extension View {
    /// The Expired heading over its cards.
    func sectionHeaderStyle() -> some View {
        font(.headline)
            .padding(.top, 16)
            .padding(.leading, 4)
    }
}
#endif
