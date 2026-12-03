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
        case newMemory(folderID: UUID, scanning: Bool = false)
        case folderEditor(FolderEditorView.Mode)
        case stackPicker
        case settings

        var id: Self { self }
    }

    let repository: MemoryRepository
    let session: MindropSession
    var folderID: UUID? = nil
    var isSplitColumn = false
    var isGlobalSearch = false
    let folderPullFeedback: FolderPullFeedback

    @State private var localQuery = ""
    @State private var isSearching = false
    @State private var sheet: Sheet?
    @State private var model: MemoryListModel
    @State private var selectedIDs: Set<UUID>?
    @State private var pendingDeletion: [Memory] = []
    @State private var pendingFolderDeletion: MemoryFolder?
    @State private var isConfirmingEmptyTrash = false
    @State private var shouldRequestReviewAfterDismissal = false
    @State private var reviewRequestID: UUID?
    @AppStorage(Preference.groupsByCategory) private var groupsByCategory = true
    @ScaledMetric(relativeTo: .title3) private var folderIconWidth: CGFloat = 24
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
        folderPullFeedback: FolderPullFeedback
    ) {
        self.repository = repository
        self.session = session
        self.folderID = folderID
        self.isSplitColumn = isSplitColumn
        self.isGlobalSearch = isGlobalSearch
        self.folderPullFeedback = folderPullFeedback
        _model = State(initialValue: MemoryListModel(repository: repository, folderID: folderID))
    }

    private var searchText: Binding<String> {
        isGlobalSearch ? Bindable(session).globalSearchQuery : $localQuery
    }

    private var query: String { searchText.wrappedValue }
    private var isShowingFolders: Bool { !isGlobalSearch && folderID == nil && query.allSatisfy(\.isWhitespace) }

    private var listTitle: Text {
        if let folderID { return repository.folders.title(for: folderID) }
        return isGlobalSearch ? Text("Search memories") : Text("Mindrop")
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

    private var categories: [MemoryCategory] { model.categories }
    private var activeCategory: MemoryCategory? { model.activeCategory }
    private var results: [Memory] { model.results(for: query) }
    private var expiredResults: [Memory] { model.expiredResults(for: query) }

    private var isSelecting: Bool { selectedIDs != nil }

    private var selectedMemories: [Memory] { model.selectedMemories(selectedIDs) }

    /// Sections only once something is categorised: a list of nothing but "No Category"
    /// would just be the flat list with a heading.
    private var showsSections: Bool {
        groupsByCategory && !categories.isEmpty
    }

    /// Nothing saved at all, not even expired: the list shows the Spotlight guide, which is
    /// also how a new user learns what Mindrop does.
    private var hasNoMemories: Bool { model.isEmpty }

    var body: some View {
        let searchBeforePrimaryAction = isSplitColumn && UIDevice.current.userInterfaceIdiom == .phone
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
        .animation(.default, value: showsSections)
        .navigationTitle(listTitle)
        .searchable(text: searchText, isPresented: $isSearching, placement: .toolbar, prompt: "Search memories")
        .searchToolbarBehavior(.minimize)
        .toolbar {
            if searchBeforePrimaryAction {
                DefaultToolbarItem(kind: .search, placement: .topBarTrailing)
            }
            ToolbarItemGroup(placement: searchBeforePrimaryAction ? .topBarTrailing : .primaryAction) {
                if let folderID, isSelecting {
                    FolderSelectionMenu(
                        repository: repository, folderID: folderID, selection: selectedMemories,
                        requestDeletion: { pendingDeletion = $0 },
                        onSuccess: { selectedIDs = nil },
                        onFailure: { model.changeFailed = true },
                        showsSelectionCount: true
                    )
                } else {
                    if folderID == nil, !isSplitColumn {
                        Button("New Folder", systemImage: "folder.badge.plus") {
                            sheet = .folderEditor(.create)
                        }
                        .labelStyle(.iconOnly)
                    }
                    // On a single-column iPhone, New Memory sits at the bottom, in reach of
                    // the thumb: saving quickly is what Mindrop is for.
                    if isSplitColumn {
                        Button(action: createMemory) { Label("New Memory", systemImage: "plus") }
                    }
                }
            }
            if !filtersOnTop {
                ToolbarSpacer(.flexible, placement: .bottomBar)
            }
            if folderID != nil {
                ToolbarItemGroup(placement: filtersOnTop ? .topBarTrailing : .bottomBar) {
                    if !categories.isEmpty {
                        categoryMenu
                    }
                    if isSelecting {
                        Button("Done") { selectedIDs = nil }
                    } else {
                        Button("Choose Memories", systemImage: "checkmark.circle") { selectedIDs = [] }
                            .labelStyle(.iconOnly)
                            .disabled(results.isEmpty && expiredResults.isEmpty)
                    }
                }
                if !isSplitColumn { ToolbarSpacer(.fixed, placement: .bottomBar) }
            } else if !isSplitColumn {
                ToolbarItemGroup(placement: .memoryLeading) {
                    Button { sheet = .settings } label: { Label("Settings", systemImage: "gearshape") }
                    if !isShowingFolders, !categories.isEmpty {
                        categoryMenu
                    }
                }
            } else if !categories.isEmpty {
                ToolbarItem(placement: filtersOnTop ? .topBarTrailing : .bottomBar) { categoryMenu }
            }
            if !isSplitColumn {
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
                if !isSelecting {
                    ToolbarSpacer(.fixed, placement: .bottomBar)
                    ToolbarItem(placement: .bottomBar) {
                        Button(action: createMemory) { Label("New Memory", systemImage: "plus") }
                            .buttonStyle(.glassProminent)
                            .tint(Color(.brandCobalt))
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
            case .newMemory(let folderID, let scanning):
                MemoryEditorView(
                    mode: .create, repository: repository, startsScanning: scanning, folderID: folderID,
                    onCreate: { shouldRequestReviewAfterDismissal = AppReviewPrompt.recordSuccessfulCreation() }
                )
            case .folderEditor(let mode):
                FolderEditorView(folders: repository.folders, mode: mode)
            case .stackPicker:
                StackMemoryPicker(repository: repository)
            case .settings:
                SettingsView(repository: repository, session: session)
            }
        }
        .task(id: reviewRequestID) { await requestReviewAfterDismissal() }
        .onChange(of: scenePhase) { _, phase in
            if phase != .active { reviewRequestID = nil }
        }
        .onChange(of: sheet) { _, item in
            if item != nil { reviewRequestID = nil }
        }
        .onDisappear { reviewRequestID = nil }
        // A Control Center control, the Action button or Siri asked for a new memory.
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
            sheet = .newMemory(folderID: MemoryFolders.generalID, scanning: newMemoryRequest.scans)
        }
        .onChange(of: isGlobalSearch, initial: true) { _, search in
            if search { isSearching = true }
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
            model.deleteFolder(folder)
        }
        .emptyTrashAlert(isPresented: $isConfirmingEmptyTrash, repository: repository) { _ in
            model.changeFailed = true
        }
        .alert("Couldn’t save", isPresented: $model.changeFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please try again.")
        }
    }

    private struct FolderSummary {
        var count = 0
        var artwork: [LinkPreviewArtwork.StoredArtwork] = []
    }

    private var folderList: some View {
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
        let deletedCount = model.deletedCount
        return LazyVStack(spacing: 10) {
            stackPreview(repository.stackMemories)
                .padding(.bottom, 6)
            NavigationLink(value: LibraryRoute.folder(MemoryFolders.generalID)) {
                CompactFolderRow(title: Text("General"), count: general.count, artwork: general.artwork)
            }
            .buttonStyle(.plain)
            ForEach(repository.folders.custom) { folder in
                let summary = summaries[folder.id, default: FolderSummary()]
                Menu {
                    FolderMenuActions(
                        rename: { sheet = .folderEditor(.rename(folder.id)) },
                        delete: { pendingFolderDeletion = folder }
                    )
                } label: {
                    CompactFolderRow(title: Text(folder.name), count: summary.count, artwork: summary.artwork)
                } primaryAction: {
                    session.path.append(.folder(folder.id))
                }
                .buttonStyle(.plain)
                .menuOrder(.fixed)
            }
            if deletedCount > 0 {
                Menu {
                    Button(role: .destructive) {
                        isConfirmingEmptyTrash = true
                    } label: {
                        Label("Empty Trash", systemImage: "trash")
                    }
                } label: {
                    folderLabel(Text("Recently Deleted"), icon: Image(systemName: "trash"), count: deletedCount)
                } primaryAction: {
                    session.path.append(.recentlyDeleted)
                }
                .buttonStyle(.plain)
            }
        }
        .padding(.top, 8)
        .onLeadingPage()
    }

    @ViewBuilder
    private func stackPreview(_ memories: [Memory]) -> some View {
        if memories.isEmpty {
            Button {
                sheet = .stackPicker
            } label: {
                HStack(spacing: 10) {
                    stackTitle
                    Spacer(minLength: 0)
                    Label("Choose Memories", systemImage: "plus")
                        .font(.subheadline.weight(.medium))
                        .foregroundStyle(Color(.folderAccent))
                }
                .padding(.horizontal, 14)
                .padding(.vertical, 10)
                .frame(minHeight: 52)
                .memoryCellSurface()
            }
            .buttonStyle(.plain)
        } else {
            NavigationLink(value: LibraryRoute.stack) {
                VStack(alignment: .leading, spacing: 8) {
                    HStack(spacing: 10) {
                        stackTitle
                        Spacer(minLength: 0)
                        Image(systemName: "chevron.forward")
                            .font(.footnote.weight(.semibold))
                            .foregroundStyle(.secondary)
                            .accessibilityHidden(true)
                    }
                    .padding(.horizontal, 2)

                    StackWidgetPreview(memories: memories)
                }
                .contentShape(.rect)
            }
            .buttonStyle(.plain)
        }
    }

    private var stackTitle: some View {
        Label {
            Text("Stack")
        } icon: {
            Image(systemName: "square.stack")
                .foregroundStyle(Color(.folderAccent))
        }
        .font(.subheadline.weight(.semibold))
    }

    private func folderLabel(
        _ title: Text, icon: Image = Image(systemName: "folder"), count: Int
    ) -> some View {
        HStack(spacing: 12) {
            icon
                .font(.title3)
                .foregroundStyle(Color(.folderAccent))
                .frame(width: folderIconWidth)
                .accessibilityHidden(true)
            title
                .font(.headline)
                .lineLimit(dynamicTypeSize.isAccessibilitySize ? nil : 1)
            Spacer(minLength: 0)
            FolderRowCount(count: count)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 6)
        .frame(minHeight: 60)
        .memoryCellSurface()
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var memoryGrid: some View {
        if folderID == MemoryFolders.generalID, hasNoMemories, query.isEmpty,
           model.libraryIsEmpty {
            SpotlightGuide(newMemory: createMemory)
        }

        if usesCategoryBlocks {
            // On iPad, small categories sit side by side instead of one card to a row.
            CategoryBlockGrid(sections: results.groupedByCategory()) { section in
                sectionHeader(section)
            } cards: { section in
                cards(section.memories, showsCategory: false)
            }
            if !expiredResults.isEmpty {
                CardGrid { expiredSection }
            }
        } else {
            CardGrid {
                if showsSections {
                    ForEach(results.groupedByCategory()) { section in
                        Section {
                            cards(section.memories, showsCategory: false)
                        } header: {
                            sectionHeader(section)
                        }
                    }
                } else {
                    cards(results, showsCategory: true)
                }

                if !expiredResults.isEmpty { expiredSection }
            }
            .padding(.top, showsSections ? 0 : 12)
        }
    }

    /// On iPad every control sits in the top toolbar, beside New Memory and Search. iPhone,
    /// iPhone Duo included, keeps the filter and Choose Memories at the bottom, in reach.
    private var filtersOnTop: Bool {
        isSplitColumn && UIDevice.current.userInterfaceIdiom == .pad
    }

    /// Category blocks need room for three cards a row; iPhone keeps one grid with headings.
    private var usesCategoryBlocks: Bool {
        showsSections && UIDevice.current.userInterfaceIdiom == .pad
    }

    private func sectionHeader(_ section: CategorySection) -> some View {
        Group {
            if let category = section.category {
                category.label
            } else {
                Label("No Category", systemImage: "tag")
            }
        }
        .sectionHeaderStyle()
    }

    private var expiredSection: some View {
        Section {
            ForEach(expiredResults) { memory in
                if isSelecting {
                    selectionCard(memory, showsCategory: !showsSections)
                } else {
                    Menu {
                        Button { recover(memory) } label: { Label("Recover", systemImage: "arrow.uturn.backward") }
                        moveMenu(for: memory)
                        deleteAction(for: memory)
                    } label: {
                        memoryCard(memory, showsCategory: !showsSections)
                    } primaryAction: {
                        session.path.append(.memory(memory.id))
                    }
                    .buttonStyle(.plain)
                }
            }
        } header: {
            Label("Expired", systemImage: "calendar.badge.minus")
                .sectionHeaderStyle()
        } footer: {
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

    private var categoryMenu: some View {
        Menu {
            Picker("Category", selection: $model.categoryFilter) {
                Label("All", systemImage: "line.3.horizontal.decrease").tag(MemoryCategory?.none)
                ForEach(categories, id: \.self) { category in
                    category.menuLabel.tag(Optional(category))
                }
            }
        } label: {
            Label(
                "Category",
                systemImage: activeCategory == nil ? "line.3.horizontal.decrease.circle" : "line.3.horizontal.decrease.circle.fill"
            )
        }
    }

    @ViewBuilder
    private var emptyState: some View {
        if let activeCategory, query.isEmpty {
            ContentUnavailableView {
                activeCategory.label
            } description: {
                Text("Nothing in this category.")
            }
        } else if !query.isEmpty {
            ContentUnavailableView.search(text: query)
        } else if folderID != MemoryFolders.generalID
                    || !model.libraryIsEmpty {
            ContentUnavailableView("No Memories", systemImage: "folder")
        }
    }

    /// In sections the header already names the category, so the card's icon is dropped.
    /// A long press opens the card's actions.
    private func cards(_ memories: [Memory], showsCategory: Bool) -> some View {
        ForEach(memories) { memory in
            if isSelecting {
                selectionCard(memory, showsCategory: showsCategory)
            } else {
                Menu {
                    if sensitiveAccess.canShow(memory) {
                        Button {
                            Clipboard.copy(memory.value)
                        } label: {
                            Label("Copy", systemImage: "document.on.document")
                        }
                    }
                    if model.canAddToStack(memory) {
                        Button("Add to Stack", systemImage: "square.stack") {
                            model.addToStack(memory)
                        }
                    }
                    moveMenu(for: memory)
                    deleteAction(for: memory)
                } label: {
                    memoryCard(memory, showsCategory: showsCategory)
                } primaryAction: {
                    session.path.append(.memory(memory.id))
                }
                .buttonStyle(.plain)
            }
        }
    }

    private func selectionCard(_ memory: Memory, showsCategory: Bool) -> some View {
        let isSelected = selectedIDs?.contains(memory.id) == true
        return Button {
            if isSelected {
                selectedIDs?.remove(memory.id)
            } else {
                selectedIDs?.insert(memory.id)
            }
        } label: {
            memoryCard(memory, showsCategory: showsCategory, isSelected: isSelected)
        }
        .buttonStyle(.plain)
        .accessibilityAddTraits(isSelected ? .isSelected : [])
    }

    private func memoryCard(_ memory: Memory, showsCategory: Bool, isSelected: Bool? = nil) -> some View {
        MemoryCard(
            memory: memory, showsCategory: showsCategory, query: query,
            isSelected: isSelected, showsArtwork: folderID != nil
        )
    }

    @ViewBuilder
    private func moveMenu(for memory: Memory) -> some View {
        if !repository.folders.custom.isEmpty {
            let source = repository.folders.folderID(for: memory.id)
            MoveToFolderMenu(folders: repository.folders, sourceFolderID: source) { id in
                model.move(memory, to: id)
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
        model.recover(memory)
    }

    private func delete(_ ids: [UUID]) {
        if model.delete(ids: ids) { selectedIDs = nil }
    }
}

private extension View {
    /// A section's heading over the cards: the category's tinted symbol and its name.
    func sectionHeaderStyle() -> some View {
        font(.headline)
            .padding(.top, 16)
            .padding(.leading, 4)
    }
}
#endif
