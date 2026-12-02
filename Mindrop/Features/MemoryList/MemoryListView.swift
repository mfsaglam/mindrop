#if os(iOS)
import MindropCore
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
    @State private var categoryFilter: MemoryCategory?
    @State private var sheet: Sheet?
    @State private var changeFailed = false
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

    private var categories: [MemoryCategory] { repository.categories(in: folderID) }

    /// The filter, unless its last memory has since left that category.
    private var activeCategory: MemoryCategory? {
        categoryFilter.flatMap { categories.contains($0) ? $0 : nil }
    }

    private var results: [Memory] {
        repository.results(for: query, in: activeCategory, folderID: folderID)
    }

    /// Hidden while filtering by category: an expired memory is no longer really in one.
    private var expiredResults: [Memory] {
        activeCategory == nil ? repository.expiredResults(for: query, folderID: folderID) : []
    }

    private var isSelecting: Bool { selectedIDs != nil }

    private var selectedMemories: [Memory] {
        guard let folderID, let selectedIDs, !selectedIDs.isEmpty else { return [] }
        return repository.memories.filter {
            selectedIDs.contains($0.id) && !$0.isDeleted && repository.folders.folderID(for: $0.id) == folderID
        }
    }

    /// Sections only once something is categorised: a list of nothing but "No Category"
    /// would just be the flat list with a heading.
    private var showsSections: Bool {
        groupsByCategory && !categories.isEmpty
    }

    /// Nothing saved at all, not even expired: the list shows the Spotlight guide, which is
    /// also how a new user learns what Mindrop does.
    private var hasNoMemories: Bool {
        repository.results(for: "", folderID: folderID).isEmpty
            && repository.expiredResults(for: "", folderID: folderID).isEmpty
    }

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
                        onFailure: { changeFailed = true },
                        showsSelectionCount: true
                    )
                } else {
                    if folderID == nil, !isSplitColumn {
                        Button("New Folder", systemImage: "folder.badge.plus") {
                            sheet = .folderEditor(.create)
                        }
                        .labelStyle(.iconOnly)
                    }
                    Button(action: createMemory) { Label("New Memory", systemImage: "plus") }
                }
            }
            ToolbarSpacer(.flexible, placement: .bottomBar)
            if folderID != nil {
                ToolbarItemGroup(placement: .bottomBar) {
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
                ToolbarItem(placement: .bottomBar) { categoryMenu }
            }
            if !isSplitColumn {
                DefaultToolbarItem(kind: .search, placement: .bottomBar)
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
            categoryFilter = nil
            searchText.wrappedValue = pending
            isSearching = true
        }
        .memoryDeletionAlert(for: $pendingDeletion, onDelete: delete)
        .folderDeletionAlert(for: $pendingFolderDeletion) { folder in
            change { try repository.deleteFolder(folder.id) }
        }
        .emptyTrashAlert(isPresented: $isConfirmingEmptyTrash, repository: repository) { _ in
            changeFailed = true
        }
        .alert("Couldn’t save", isPresented: $changeFailed) {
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
        let summaries = repository.results(for: "").reduce(into: [UUID: FolderSummary]()) { summaries, memory in
            let id = repository.folders.folderID(for: memory.id)
            var summary = summaries[id, default: FolderSummary()]
            summary.count += 1
            if summary.artwork.count < 4, let artwork = LinkPreviewArtwork.storedArtwork(for: memory),
               !summary.artwork.contains(artwork) {
                summary.artwork.append(artwork)
            }
            summaries[id] = summary
        }
        let general = summaries[MemoryFolders.generalID, default: FolderSummary()]
        let deletedCount = repository.deletedMemories.count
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
                .contentShape(.rect)
                .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 18))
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

                    StackWidgetGrid(records: memories.prefix(StackWidgetGrid.capacity).map(
                        StackWidgetSnapshot.Record.init(memory:)
                    ))
                        .background(StackWidgetGrid.background, in: .rect(cornerRadius: 23))
                        .overlay {
                            RoundedRectangle(cornerRadius: 23)
                                .strokeBorder(.primary.opacity(0.12), lineWidth: 1)
                                .allowsHitTesting(false)
                        }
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
        .contentShape(.rect(cornerRadius: 18))
        .glassEffect(.regular.interactive(), in: .rect(cornerRadius: 18))
        .accessibilityElement(children: .combine)
    }

    @ViewBuilder
    private var memoryGrid: some View {
        if folderID == MemoryFolders.generalID, hasNoMemories, query.isEmpty,
           repository.results(for: "").isEmpty, repository.expiredResults(for: "").isEmpty {
            SpotlightGuide(newMemory: createMemory)
        }

        CardGrid {
            if showsSections {
                ForEach(results.groupedByCategory()) { section in
                    Section {
                        cards(section.memories, showsCategory: false)
                    } header: {
                        Group {
                            if let category = section.category {
                                category.label
                            } else {
                                Label("No Category", systemImage: "tag")
                            }
                        }
                        .sectionHeaderStyle()
                    }
                }
            } else {
                cards(results, showsCategory: true)
            }

            if !expiredResults.isEmpty {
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
        }
        .padding(.top, showsSections ? 0 : 12)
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
              !changeFailed, pendingDeletion.isEmpty, pendingFolderDeletion == nil, !isConfirmingEmptyTrash else { return }
        AppReviewPrompt.requestIfEligible { requestReview() }
    }

    private var categoryMenu: some View {
        Menu {
            Picker("Category", selection: $categoryFilter) {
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
                    || !repository.results(for: "").isEmpty || !repository.expiredResults(for: "").isEmpty {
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
                    if repository.isEligibleForStack(memory), !repository.isInStack(memory.id) {
                        Button("Add to Stack", systemImage: "square.stack") {
                            change { try repository.setStackMembership([memory.id], included: true) }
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
                change { try repository.move(memory, to: id) }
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
        change { try repository.setExpiry(nil, for: memory) }
    }

    private func delete(_ ids: [UUID]) {
        change {
            try repository.delete(ids: ids)
            selectedIDs = nil
        }
    }

    private func change(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            changeFailed = true
        }
    }

}

/// A memory in the grid. Folder cards with artwork place compact text over the image.
struct MemoryCard: View {
    let memory: Memory
    /// The category's symbol beside the keyword, when no section heading names it.
    let showsCategory: Bool
    /// The search in progress, whose words are marked in the keyword and value.
    var query: String = ""
    /// A checkmark is shown when the card is in selection mode.
    var isSelected: Bool?
    var showsArtwork = false

    @Environment(\.sensitiveAccess) private var sensitiveAccess
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @State private var loadedArtwork: (source: LinkPreviewArtwork.StoredArtwork, image: CGImage?)?
    @ScaledMetric(relativeTo: .body) private var selectionMarkSpace: CGFloat = 26

    var body: some View {
        let source = showsArtwork ? LinkPreviewArtwork.storedArtwork(for: memory) : nil
        let image = source.flatMap { source in
            loadedArtwork?.source == source ? loadedArtwork?.image : LinkPreviewArtwork.cachedDetail(for: source)
        }
        let hasArtwork = image != nil
        let shape = RoundedRectangle(cornerRadius: 22, style: .continuous)

        // The regular labels still size the card while the compact labels sit over the image.
        labels(overArtwork: false)
            .opacity(hasArtwork ? 0 : 1)
            .accessibilityHidden(hasArtwork)
            .padding(14)
            .frame(maxWidth: .infinity, minHeight: 104, alignment: .topLeading)
            .background {
                if let image {
                    Color.clear
                        .overlay { Image(decorative: image, scale: 1).resizable().scaledToFill() }
                        .overlay {
                            LinearGradient(
                                colors: [.clear, .black.opacity(0.40)],
                                startPoint: UnitPoint(x: 0.5, y: 0.25),
                                endPoint: .bottom
                            )
                        }
                        .clipShape(shape)
                        .accessibilityHidden(true)
                        .allowsHitTesting(false)
                        .transition(.opacity)
                }
            }
            .overlay(alignment: .bottomLeading) {
                if hasArtwork {
                    labels(overArtwork: true)
                        .padding(14)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .transition(.opacity)
                }
            }
            .contentShape(shape)
            .glassEffect(.regular.interactive(), in: shape)
            .overlay(alignment: .topTrailing) {
                if let isSelected {
                    Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                        .font(.body.weight(.medium))
                        .foregroundStyle(hasArtwork ? Color.white : (isSelected ? Color(.folderAccent) : .secondary))
                        .shadow(color: hasArtwork ? .black.opacity(0.6) : .clear, radius: 2)
                        .padding(14)
                        .allowsHitTesting(false)
                        .accessibilityHidden(true)
                }
            }
            .task(id: source) {
                guard !Task.isCancelled else { return }
                guard let source else {
                    loadedArtwork = nil
                    return
                }
                let image = await LinkPreviewArtwork.detail(for: source)
                guard !Task.isCancelled else { return }
                withAnimation(reduceMotion ? nil : .easeOut(duration: 0.2)) {
                    loadedArtwork = (source, image)
                }
            }
            .accessibilityElement(children: .combine)
    }

    private func labels(overArtwork: Bool) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                if showsCategory, let category = memory.category?.category {
                    Image(systemName: category.symbolName)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(overArtwork ? Color.white : category.tint)
                        .accessibilityLabel(Text(category.title))
                }
                HighlightedText(memory.keyword, query: query, highlightsBackground: !overArtwork)
                    .foregroundStyle(overArtwork ? Color.white : .secondary)
                    .lineLimit(1)
                if memory.isSensitive {
                    SensitiveBadge()
                }
            }
            .font(.footnote.weight(.medium))
            .padding(.trailing, isSelected == nil || overArtwork ? 0 : selectionMarkSpace)

            if !overArtwork { Spacer(minLength: 0) }

            Group {
                if sensitiveAccess.canShow(memory) {
                    HighlightedText(memory.value, query: query, highlightsBackground: !overArtwork)
                } else {
                    HiddenValue()
                }
            }
            .font(.headline)
            .lineLimit(overArtwork ? 1 : 3)
            .multilineTextAlignment(.leading)

            if let expiry = ExpiryText(memory: memory) {
                expiry
                    .font(.caption)
                    .foregroundStyle(overArtwork ? Color.white : .orange)
            }
        }
        .foregroundStyle(overArtwork ? Color.white : .primary)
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
