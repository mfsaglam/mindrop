import MindropCore
import MindropDomain
import MindropFeatures
import SwiftUI

struct MemoryDetailView: View {
    let repository: MemoryRepository
    let memoryID: UUID
    /// What was typed in Spotlight to find this memory, marked on screen. Nil when it was
    /// opened from the list, or Spotlight did not say.
    var highlight: String?
    var narrowsActions = false
    private let valueCardShape = RoundedRectangle(cornerRadius: CornerRadius.panel, style: .continuous)

    @State private var model: MemoryDetailModel
    @State private var isEditing = false
    /// What was just copied, for its button's "Copied" moment.
    @State private var copied: CopiedPart?
    @State private var lockScreenToast: LockScreenToast?
    @State private var lockScreenToastCount = 0
    @State private var copyCount = 0
    @State private var contentWidth: CGFloat = 0
    @State private var unsavedPreview: (request: LinkPreview.Request, metadata: MemoryLinkPreview)?
    /// Whether Copy and Share below the value are on screen. A long value can push them
    /// off; then they are pinned to the bottom instead.
    @State private var inlineActionsVisible = true
    /// The memory Delete asks about; empty while no alert is up.
    @State private var pendingDeletion: [Memory] = []
    @State private var isConfirmingMatchRemoval = false

    init(repository: MemoryRepository, memoryID: UUID, highlight: String? = nil, narrowsActions: Bool = false) {
        self.repository = repository
        self.memoryID = memoryID
        self.highlight = highlight
        self.narrowsActions = narrowsActions
        _model = State(initialValue: MemoryDetailModel(repository: repository))
    }
    private enum CopiedPart {
        case value
        case wiFiPassword
        case previousValue
    }

    private struct HeaderArtwork {
        let source: LinkPreviewArtwork.Source
        let image: CGImage
        let focus: CGPoint?
    }

    @State private var loadedHeader: (sources: [LinkPreviewArtwork.Source], artwork: HeaderArtwork?)?
    @ScaledMetric(relativeTo: .body) private var minimumActionWidth: CGFloat = 280
    @ScaledMetric(relativeTo: .largeTitle) private var artworkTitleOverlap: CGFloat = 60
    @Environment(\.self) private var environment
    @Environment(\.dynamicTypeSize) private var dynamicTypeSize
    @Environment(\.sensitiveAccess) private var sensitiveAccess
    @Environment(\.liveMemory) private var liveMemory
    @Environment(\.detailArtworkLoader) private var artworkLoader
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.dismiss) private var dismiss

    private var memory: Memory? {
        model.memory(id: memoryID)
    }

    private var actionWidth: CGFloat? {
        guard narrowsActions, contentWidth > 0 else { return nil }
        return min(contentWidth, max(contentWidth / 2, minimumActionWidth))
    }

    var body: some View {
        Group {
            if let memory {
                // Drawn again the moment it expires, so Recover and the end of suggestions
                // appear without leaving the screen. The schedule starts now: given only a
                // future expiry, SwiftUI draws the screen before it as that date, and a
                // memory expiring in 2033 showed Expired and Recover today.
                let opened = Date.now
                let expiry = memory.expiresAt.flatMap { $0 > opened ? [$0] : nil } ?? []
                TimelineView(.explicit([opened] + expiry)) { context in
                    content(for: memory, now: max(context.date, .now))
                }
            } else {
                // Reachable from a Spotlight result whose memory has since been deleted.
                ContentUnavailableView {
                    Label("Memory Not Found", systemImage: "info.circle")
                } description: {
                    Text("This memory is no longer saved in Mindrop.")
                }
            }
        }
        .memoryScreenBackground(usesGradient: true)
        .task(id: memoryID) {
            // Keep the open page in step with enrichment and edits from outside this screen.
            await model.follow(id: memoryID)
        }
    }

    /// The keyword above one glass card holding the value, touched with the category's
    /// colour, and Copy, Share and the value's own action below it. On iPhone Duo's inner
    /// display, the value on the leading page and what to do with it on the trailing one.
    private func content(for memory: Memory, now: Date) -> some View {
        let narrowsActions = narrowsActions
        let canShow = sensitiveAccess.canShow(memory)
        let url = canShow ? ValueDetector.webAddress(in: memory.value) : nil
        let previewURL = memory.isSensitive || memory.deletedAt != nil ? nil : url
        let storedPreview = previewURL.flatMap { LinkPreview.storedPreview(for: memory, url: $0) }
        let request = storedPreview == nil ? previewURL.map { LinkPreview.Request(memory: memory, url: $0) } : nil
        let preview = storedPreview ?? (unsavedPreview?.request == request ? unsavedPreview?.metadata : nil)
        let media: (title: MemoryMedia.Title, details: MemoryMedia.Details?)? = if canShow,
            case .matched(let title, let details) = memory.media {
            (title, details)
        } else {
            nil
        }
        let backdrop = media?.title.backdropURL.map(LinkPreviewArtwork.Source.thumbnail)
        let poster = media?.title.posterURL.map(LinkPreviewArtwork.Source.thumbnail)
        let artworkSources = [backdrop, poster].compactMap { $0 }
        let headerArtwork = loadedHeader?.sources == artworkSources
            ? loadedHeader?.artwork
            : cachedHeaderArtwork(for: artworkSources)
        let showsMediaTitle = !artworkSources.isEmpty
        // A long value can push Copy and Share off the screen: then they stay in reach at the bottom.
        let pinsActions = canShow && url == nil && !showsMediaTitle && !inlineActionsVisible
        return ScrollView {
            VStack(spacing: 0) {
                if let headerArtwork, let media {
                    artworkHeader(headerArtwork, isBackdrop: headerArtwork.source == backdrop)
                    mediaTitle(media.title, details: media.details)
                        .padding(.horizontal)
                        .padding(.top, -artworkTitleOverlap)
                }
                if showsMediaTitle, let media {
                    mediaActionFirst(
                        for: memory, title: media.title, details: media.details, hasHeader: headerArtwork != nil, now: now
                    )
                } else {
                    FoldSpread(spacing: 18) {
                        header(for: memory)

                        expiry(for: memory, now: now)

                        valueCard(for: memory, url: url, preview: preview?.card)

                        if !memory.isDeleted, !memory.isSensitive, !memory.isExpired(at: now),
                           case .suggestions(let titles) = memory.media {
                            let undo = model.undoableDismissal(for: memory)
                            if !titles.isEmpty || undo != nil {
                                mediaSuggestions(titles, for: memory, undo: titles.isEmpty ? undo : nil)
                            }
                        }
                    } secondary: {
                        if canShow {
                            Group {
                                if let url {
                                    let action = LinkPreview.OpenAction(
                                        originalURL: url,
                                        kind: memory.isSensitive ? .web : MemoryLink(url: preview?.destination ?? url),
                                        directions: preview?.directions
                                    )
                                    linkActions(for: memory, action: action)
                                } else {
                                    actions(for: memory)
                                        .onScrollVisibilityChange(threshold: 0.3) { visible in
                                            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.2)) {
                                                inlineActionsVisible = visible
                                            }
                                        }
                                }
                            }
                            .frame(width: actionWidth, alignment: .leading)
                        }

                        if model.isEligibleForStack(memory) {
                            stackToggle(for: memory)
                                .frame(width: actionWidth, alignment: .leading)
                        }

                        // Hidden with the value while a sensitive memory is locked.
                        if canShow {
                            previousValues(for: memory)
                        }

                        info(for: memory)
                    }
                    .onGeometryChange(for: CGFloat.self) { geometry in
                        narrowsActions ? geometry.size.width : 0
                    } action: { contentWidth = $0 }
                    .padding()
                    .frame(maxWidth: ReadableWidth.detail ?? .infinity)
                    .frame(maxWidth: .infinity)
                }
            }
        }
        .scrollBounceBehavior(headerArtwork == nil ? .automatic : .always, axes: .vertical)
        .safeAreaBar(edge: .bottom) {
            if pinsActions {
                actions(for: memory)
                    .frame(width: actionWidth, alignment: .leading)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal)
                    .frame(maxWidth: ReadableWidth.detail ?? .infinity)
                    .frame(maxWidth: .infinity)
                    .padding(.bottom, 8)
                    .transition(.move(edge: .bottom).combined(with: .opacity))
            }
        }
        .ignoresSafeArea(.container, edges: headerArtwork == nil ? [] : .top)
        #if os(macOS)
        .toolbarBackgroundVisibility(headerArtwork == nil ? .automatic : .hidden, for: .windowToolbar)
        #else
        .toolbarBackgroundVisibility(headerArtwork == nil ? .automatic : .hidden, for: .navigationBar)
        #endif
        .task(id: artworkSources) {
            guard !artworkSources.isEmpty else {
                loadedHeader = nil
                return
            }
            let artwork = await loadHeaderArtwork(for: artworkSources)
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.28)) {
                loadedHeader = (artworkSources, artwork)
            }
        }
        // No navigation title: the keyword is already on screen, above the value.
        .inlineNavigationTitle()
        .toolbar {
            ToolbarItem(placement: .primaryAction) {
                // The editor shows the value, so a hidden one is unlocked first.
                Button {
                    if memory.isSensitive {
                        Task { isEditing = await sensitiveAccess.unlock() }
                    } else {
                        isEditing = true
                    }
                } label: {
                    Label("Edit", systemImage: "pencil")
                }
            }
            if !memory.isDeleted {
                ToolbarItem(placement: .primaryAction) {
                    actionsMenu(for: memory)
                }
            }
        }
        .memoryDeletionAlert(for: $pendingDeletion) { _ in
            if model.delete(memory) { dismiss() }
        }
        .confirmationDialog(
            removeMatchTitle(for: memory), isPresented: $isConfirmingMatchRemoval, titleVisibility: .visible
        ) {
            Button("Remove Match", role: .destructive) {
                withAnimation(reduceMotion ? nil : .easeInOut(duration: 0.28)) { model.removeMatch(of: memory) }
            }
        } message: {
            Text("Mindrop stops showing its poster and details. The memory is kept as it is.")
        }
        .sheet(isPresented: $isEditing) {
            MemoryEditorView(mode: .edit(memory), repository: repository)
        }
        // Opening a sensitive memory, from the list or from Spotlight, is asking to see it.
        // Opening any memory is using it, which Spotlight's ranking hears about.
        .task(id: memoryID) {
            model.recordUse(of: memory)
            if memory.isSensitive { await sensitiveAccess.unlock() }
        }
        .task(id: request) {
            guard !Task.isCancelled else { return }
            guard let request else {
                unsavedPreview = nil
                return
            }
            guard let preview = await LinkPreview.load(request, in: repository), !Task.isCancelled,
                  let current = repository.memory(id: request.id),
                  LinkPreview.storedPreview(for: current, url: request.url) == nil else { return }
            unsavedPreview = (request, preview)
        }
        .sensoryFeedback(.success, trigger: copyCount)
        // A new copy cancels the wait, so a second tap is not cut short by the first.
        .task(id: copyCount) {
            guard copied != nil else { return }
            try? await Task.sleep(for: .seconds(1.6))
            guard !Task.isCancelled else { return }
            withAnimation { copied = nil }
        }
        .overlay(alignment: .top) {
            if let lockScreenToast {
                LockScreenToastView(
                    toast: lockScreenToast,
                    symbol: Self.liveActivitySymbol,
                    tint: memory.category?.category.tint ?? .accentColor
                )
                .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                .onTapGesture { withAnimation { self.lockScreenToast = nil } }
            }
        }
        .sensoryFeedback(.success, trigger: lockScreenToastCount)
        // Another tap starts the wait again.
        .task(id: lockScreenToastCount) {
            guard lockScreenToast != nil else { return }
            try? await Task.sleep(for: .seconds(3))
            guard !Task.isCancelled else { return }
            withAnimation(reduceMotion ? nil : .smooth) { lockScreenToast = nil }
        }
        .alert("Couldn’t save", isPresented: $model.changeFailed) {
            Button("OK", role: .cancel) {}
        } message: {
            Text("Please try again.")
        }
    }

    /// What else can be done with the memory: file it, give it an expiry, take off a wrong
    /// film or TV match, or delete it.
    private func actionsMenu(for memory: Memory) -> some View {
        Menu {
            MoveToFolderMenu(folders: model.folders, sourceFolderID: model.folderID(of: memory)) { folderID in
                model.move(memory, to: folderID)
            }
            .disabled(!model.canMove(memory))

            if model.canSetLifetime(of: memory) {
                Menu("Keep", systemImage: "timer") {
                    Button("1 Day") { model.setLifetime(.day, for: memory, now: .now) }
                    Button("1 Week") { model.setLifetime(.week, for: memory, now: .now) }
                    Button("1 Month") { model.setLifetime(.month, for: memory, now: .now) }
                }
            }

            if model.canRemoveMatch(of: memory) {
                Button("Not This Title", systemImage: "rectangle.badge.xmark") { isConfirmingMatchRemoval = true }
            }

            // A Live Activity: never for a sensitive memory, the Lock Screen being anyone's.
            if let liveMemory {
                if liveMemory.isShown(memory) {
                    Button("Remove from Lock Screen", systemImage: Self.liveActivitySymbol) { removeFromLockScreen(liveMemory) }
                } else if liveMemory.canShow(memory) {
                    Button("Show on Lock Screen", systemImage: Self.liveActivitySymbol) { showOnLockScreen(memory, liveMemory) }
                }
            }

            Divider()

            Button("Delete", systemImage: "trash", role: .destructive) { pendingDeletion = [memory] }
        } label: {
            Label("Actions", systemImage: "ellipsis")
        }
    }

    private func removeMatchTitle(for memory: Memory) -> Text {
        if case .matched(let title, _) = memory.media {
            Text("Remove the match with “\(title.name)”?")
        } else {
            Text("Not This Title")
        }
    }

    /// Where the memory is filed and when it was saved, quietly at the end.
    private func info(for memory: Memory) -> some View {
        let dates = model.dates(of: memory)
        let format = Date.FormatStyle.dateTime.day().month(.abbreviated).year()
        return VStack(alignment: .leading, spacing: 4) {
            Label {
                model.folders.title(for: model.folderID(of: memory))
            } icon: {
                Image(systemName: "folder")
            }
            Text("Saved \(dates.saved, format: format)")
            if let edited = dates.edited {
                Text("Edited \(edited, format: format)")
            }
        }
        .font(.footnote)
        .foregroundStyle(.secondary)
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }

    /// The values this memory held before, newest first. Tap to copy one; the menu also
    /// brings it back.
    @ViewBuilder
    private func previousValues(for memory: Memory) -> some View {
        let previous = model.previousValues(of: memory)
        if !previous.isEmpty {
            VStack(alignment: .leading, spacing: 8) {
                Text("Previous")
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.secondary)
                ForEach(previous, id: \.self) { old in
                    Menu {
                        Button("Copy", systemImage: "document.on.document") {
                            Clipboard.copy(old.value, from: memory)
                            confirmCopy(.previousValue)
                        }
                        Button("Restore", systemImage: "arrow.uturn.backward") {
                            model.restore(old, for: memory)
                        }
                    } label: {
                        VStack(alignment: .leading, spacing: 2) {
                            Text(old.value)
                                .lineLimit(2)
                                .foregroundStyle(.primary)
                            Text("Replaced \(old.replacedAt, format: .relative(presentation: .named))")
                                .font(.caption)
                                .foregroundStyle(.secondary)
                        }
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .menuStyle(.button)
                    .buttonStyle(.plain)
                }
            }
            .frame(maxWidth: .infinity, alignment: .leading)
        }
    }

    private func stackToggle(for memory: Memory) -> some View {
        Toggle("Show in Stack", isOn: Binding(
            get: { model.isInStack(memory) },
            set: { model.setInStack($0, for: memory) }
        ))
        .toggleStyle(.switch)
        .themeTint()
    }

    private func mediaActionFirst(
        for memory: Memory, title: MemoryMedia.Title, details: MemoryMedia.Details?, hasHeader: Bool, now: Date
    ) -> some View {
        VStack(alignment: .leading, spacing: 18) {
            if !hasHeader {
                mediaTitle(title, details: details)
            }
            mediaActions(for: memory, title: title)
            Divider()
            ViewThatFits(in: .horizontal) {
                HStack {
                    mediaKeyword(for: memory).fixedSize(horizontal: true, vertical: false)
                    Spacer(minLength: 8)
                    mediaCategoryMenu(for: memory).fixedSize()
                }
                VStack(alignment: .leading, spacing: 8) {
                    mediaKeyword(for: memory)
                    mediaCategoryMenu(for: memory)
                }
            }
            expiry(for: memory, now: now)
            if model.isEligibleForStack(memory) {
                stackToggle(for: memory)
            }
            if let presentation = title.presentation {
                mediaOverview(presentation, kind: title.id.kind)
            }
            info(for: memory)
        }
        .padding()
        .frame(maxWidth: 682)
        .frame(maxWidth: .infinity)
    }

    private func mediaActions(for memory: Memory, title: MemoryMedia.Title) -> some View {
        let trailer = title.presentation?.trailerURL
        let actionTitle: LocalizedStringResource = trailer == nil ? "Open in TMDB" : "Watch Trailer"
        let actionSymbol = trailer == nil ? "arrow.up.right" : "play.fill"
        let destination = trailer ?? TMDBClient.pageURL(for: title)
        return GlassEffectContainer(spacing: 10) {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) {
                    mediaPrimaryLink(actionTitle, symbol: actionSymbol, destination: destination, singleLine: true)
                    mediaSecondaryActions(for: memory, iconsOnly: true)
                }
                VStack(spacing: 8) {
                    mediaPrimaryLink(actionTitle, symbol: actionSymbol, destination: destination, singleLine: false)
                    mediaSecondaryActions(for: memory, iconsOnly: false)
                }
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    private func mediaPrimaryLink(
        _ title: LocalizedStringResource, symbol: String, destination: URL, singleLine: Bool
    ) -> some View {
        let tint = environment.mindropTheme.color(.accent)
        return Link(destination: destination) {
            Label { Text(title) } icon: { Image(systemName: symbol) }
                .font(.headline)
                .foregroundStyle(tint.contrastingForeground(in: environment))
                .fixedSize(horizontal: singleLine, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 4)
        }
        .buttonStyle(.glassProminent)
        .tint(tint)
    }

    @ViewBuilder
    private func mediaSecondaryActions(for memory: Memory, iconsOnly: Bool) -> some View {
        if iconsOnly {
            Button {
                copy(memory)
            } label: {
                copyLabel.labelStyle(.iconOnly).padding(6)
            }
            .buttonStyle(.glass)

            ShareLink(item: memory.value) {
                Label("Share", systemImage: "square.and.arrow.up")
                    .labelStyle(.iconOnly)
                    .font(.headline)
                    .padding(6)
            }
            .buttonStyle(.glass)
        } else {
            ViewThatFits(in: .horizontal) {
                HStack(spacing: 8) { linkSecondaryActions(for: memory, singleLine: true) }
                VStack(spacing: 8) { linkSecondaryActions(for: memory) }
            }
        }
    }

    private func mediaKeyword(for memory: Memory) -> some View {
        VStack(alignment: .leading, spacing: 3) {
            Text("Keyword")
                .font(.caption)
                .foregroundStyle(.secondary)
            if memory.hasKeyword {
                HighlightedText(memory.keyword, query: highlight)
                    .font(.headline)
            } else {
                Text("None")
                    .font(.headline)
                    .foregroundStyle(.secondary)
            }
        }
        .accessibilityElement(children: .combine)
    }

    private func mediaCategoryMenu(for memory: Memory) -> some View {
        let category = memory.category?.category
        return Menu {
            categoryPicker(for: memory)
        } label: {
            HStack(spacing: 6) {
                CategoryTile(category: category, size: 25)
                Text(category?.title ?? "No Category")
                    .font(.footnote.weight(.medium))
                Image(systemName: "chevron.up.chevron.down")
                    .font(.caption2)
                    .foregroundStyle(.secondary)
            }
            .padding(.horizontal, 7)
            .padding(.vertical, 4)
            .background(.white.opacity(0.06), in: .capsule)
        }
        .accessibilityLabel(Text("Category"))
        .accessibilityValue(Text(category?.title ?? "No Category"))
        .menuIndicator(.hidden)
        .buttonStyle(.plain)
    }

    private func mediaOverview(_ presentation: MemoryMedia.Presentation, kind: MemoryMedia.Kind) -> some View {
        let creditLabel: LocalizedStringResource = kind == .movie ? "Director" : "Created by"
        return VStack(alignment: .leading, spacing: 8) {
            if !presentation.genres.isEmpty {
                Text(verbatim: presentation.genres.joined(separator: " · "))
                    .font(.footnote.weight(.semibold))
                    .foregroundStyle(.themeFolder)
            }
            if !presentation.credits.isEmpty {
                VStack(alignment: .leading, spacing: 2) {
                    Text(creditLabel).font(.caption).foregroundStyle(.secondary)
                    Text(verbatim: presentation.credits.formatted()).font(.subheadline.weight(.medium))
                }
                .accessibilityElement(children: .combine)
            }
            if let overview = presentation.overview {
                Text(verbatim: overview)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }

    private func header(for memory: Memory) -> some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 10) {
                CategoryTile(category: memory.category?.category)
                HStack(spacing: 4) {
                    if memory.hasKeyword {
                        HighlightedText(memory.keyword, query: highlight)
                            .lineLimit(2)
                    } else {
                        // A quick memory: Edit adds a keyword.
                        Text("No Keyword")
                            .foregroundStyle(.secondary)
                    }
                    if memory.isSensitive {
                        SensitiveBadge()
                    }
                }
                .font(.headline)
                Spacer(minLength: 8)
                #if os(iOS)
                categoryMenu(for: memory)
                #endif
            }
            // Also findable by these, as Spotlight draws them after the keyword.
            if memory.hasKeyword, !memory.aliases.isEmpty {
                HighlightedText(memory.aliases.joined(separator: " · "), query: highlight)
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .lineLimit(2)
            }
            #if os(macOS)
            VStack(alignment: .leading, spacing: 5) {
                Text("Category")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .accessibilityHidden(true)
                categoryPicker(for: memory)
                    .pickerStyle(.menu)
                    .labelsHidden()
            }
            #endif
        }
    }

    /// Only the title: tapping a heading should not copy. Copy sits right below it.
    private func mediaTitle(_ title: MemoryMedia.Title, details: MemoryMedia.Details?) -> some View {
        MediaCaption(title: title, details: details, highlight: highlight, prominent: true)
            .accessibilityAddTraits(.isHeader)
    }

    private func cachedHeaderArtwork(for sources: [LinkPreviewArtwork.Source]) -> HeaderArtwork? {
        guard artworkLoader == nil else { return nil }
        for source in sources {
            guard let cached = LinkPreviewArtwork.cachedDetail(for: source) else { return nil }
            if let image = cached {
                return HeaderArtwork(source: source, image: image, focus: ArtworkFraming.cachedFocus(for: source.cacheKey))
            }
        }
        return nil
    }

    private func loadHeaderArtwork(for sources: [LinkPreviewArtwork.Source]) async -> HeaderArtwork? {
        for source in sources {
            guard !Task.isCancelled else { return nil }
            let image = if let artworkLoader {
                await artworkLoader(source)
            } else {
                await LinkPreviewArtwork.detail(for: source)
            }
            if let image {
                let focus = await ArtworkFraming.focus(for: image, cacheKey: artworkLoader == nil ? source.cacheKey : nil)
                return HeaderArtwork(source: source, image: image, focus: focus)
            }
        }
        return nil
    }

    private func artworkHeader(_ artwork: HeaderArtwork, isBackdrop: Bool) -> some View {
        Color.clear
            .aspectRatio(isBackdrop ? 4.0 / 3 : 1, contentMode: .fit)
            .overlay {
                GeometryReader { geometry in
                    let pull = max(0, geometry.frame(in: .scrollView(axis: .vertical)).minY)
                    let fadeHeight = geometry.size.height * 0.65
                    let viewport = CGSize(width: geometry.size.width, height: geometry.size.height + pull)
                    let imageFrame = ArtworkFraming.imageFrame(
                        imageSize: CGSize(width: artwork.image.width, height: artwork.image.height),
                        viewport: viewport, focus: artwork.focus, isBackdrop: isBackdrop
                    )
                    Color.clear
                        .frame(width: viewport.width, height: viewport.height)
                        .overlay {
                            Image(decorative: artwork.image, scale: 1)
                                .resizable()
                                .frame(width: imageFrame.width, height: imageFrame.height)
                                .position(x: imageFrame.midX, y: imageFrame.midY)
                        }
                        .clipped()
                        .mask {
                            VStack(spacing: 0) {
                                Rectangle()
                                LinearGradient(stops: [
                                    .init(color: .black, location: 0),
                                    .init(color: .black.opacity(0.90), location: 0.2),
                                    .init(color: .black.opacity(0.65), location: 0.4),
                                    .init(color: .black.opacity(0.35), location: 0.6),
                                    .init(color: .black.opacity(0.10), location: 0.8),
                                    .init(color: .clear, location: 1)
                                ], startPoint: .top, endPoint: .bottom)
                                .frame(height: fadeHeight)
                            }
                        }
                        .offset(y: -pull)
                }
            }
            .accessibilityHidden(true)
            .transition(.opacity)
    }

    private func valueCard(for memory: Memory, url: URL?, preview: LinkPreview.Card?) -> some View {
        let category = memory.category?.category
        return Group {
            if sensitiveAccess.canShow(memory) {
                if case .matched(let title, let details) = memory.media {
                    Button {
                        copy(memory)
                    } label: {
                        MediaTitleRow(title: title, details: details, highlight: highlight)
                            .foregroundStyle(.primary)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Double tap to copy to the clipboard")
                } else if let preview, let url {
                    Button {
                        copy(memory)
                    } label: {
                        LinkPreviewView(card: preview, savedValue: memory.value, highlight: highlight)
                            .id(url)
                            .foregroundStyle(.primary)
                            .multilineTextAlignment(.leading)
                            .frame(maxWidth: .infinity, alignment: .leading)
                            .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityHint("Double tap to copy to the clipboard")
                } else {
                    VStack(alignment: .leading, spacing: 18) {
                        // Shown laid out, copied exactly as saved.
                        Button {
                            copy(memory)
                        } label: {
                            MemoryValueView(value: memory.value, category: url == nil ? category : .link, highlight: highlight)
                                .foregroundStyle(.primary)
                                .multilineTextAlignment(.leading)
                                .frame(maxWidth: .infinity, alignment: .leading)
                                .contentShape(.rect)
                        }
                        .buttonStyle(.plain)
                        .accessibilityLabel("Value")
                        .accessibilityValue(memory.value)
                        .accessibilityHint("Double tap to copy to the clipboard")

                        if url == nil, category == .network, let credentials = WiFiCredentials(value: memory.value) {
                            WiFiQRCodeView(credentials: credentials)
                        }

                        if let password = model.wiFiPassword(in: memory) {
                            Button {
                                copyWiFiPassword(password, from: memory)
                            } label: {
                                Group {
                                    if copied == .wiFiPassword {
                                        Label("Copied", systemImage: "checkmark.circle")
                                    } else {
                                        Label("Copy Password", systemImage: "key")
                                    }
                                }
                                .font(.subheadline.weight(.medium))
                            }
                            .buttonStyle(.glass)
                            .buttonBorderShape(.capsule)
                        }
                    }
                }
            } else {
                // Unlocking only reveals: copying is a second, deliberate tap.
                Button {
                    Task { await sensitiveAccess.unlock() }
                } label: {
                    VStack(alignment: .leading, spacing: 12) {
                        HiddenValue()
                            .font(.largeTitle)
                            .foregroundStyle(.secondary)
                        Label("Show Value", systemImage: "lock.open")
                            .font(.body.weight(.medium))
                            .foregroundStyle(.tint)
                    }
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .contentShape(.rect)
                }
                .buttonStyle(.plain)
                .accessibilityLabel("Show Value")
            }
        }
        .padding(24)
        .frame(maxWidth: .infinity, alignment: .leading)
        .glassEffect(.category(category ?? (url == nil ? nil : .link)), in: valueCardShape)
    }

    private func mediaSuggestions(
        _ titles: [MemoryMedia.Title], for memory: Memory, undo: MemoryDetailModel.DismissedSuggestion?
    ) -> some View {
        let heading: LocalizedStringKey = titles.count == 1 ? "Did you mean?" : "Choose a match"
        return VStack(alignment: .leading, spacing: 0) {
            HStack {
                if !titles.isEmpty {
                    Text(heading)
                        .font(.headline)
                        .accessibilityAddTraits(.isHeader)
                }
                Spacer(minLength: 8)
                SuggestionDismissButton(undoDeadline: undo?.deadline) {
                    withAnimation(suggestionAnimation) {
                        model.dismissSuggestions(titles, for: memory, undoUntil: SuggestionDismissButton.makeUndoDeadline())
                    }
                } onUndo: {
                    guard undo != nil else { return }
                    withAnimation(suggestionAnimation) { model.undoDismissal() }
                } onExpire: {
                    withAnimation(suggestionAnimation) { model.forgetDismissal() }
                }
            }
            .padding(.leading, 18)
            .padding(.trailing, 12)
            VStack(spacing: 0) {
                ForEach(titles.prefix(3)) { title in
                    Divider()
                    Button {
                        model.select(title, for: memory)
                    } label: {
                        HStack(spacing: 8) {
                            MediaTitleRow(title: title)
                            Image(systemName: "chevron.forward")
                                .font(.footnote.weight(.semibold))
                                .foregroundStyle(.secondary)
                                .accessibilityHidden(true)
                        }
                        .padding(.vertical, 12)
                        .frame(maxWidth: .infinity, alignment: .leading)
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                }
            }
            .padding(.horizontal, 18)
        }
        .padding(.vertical, titles.isEmpty ? 0 : 10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background {
            if !titles.isEmpty {
                Color.clear.glassEffect(.regular, in: valueCardShape)
            }
        }
    }

    private var suggestionAnimation: Animation? {
        reduceMotion ? nil : .easeInOut(duration: 0.22)
    }

    private func linkActions(for memory: Memory, action: LinkPreview.OpenAction) -> some View {
        let tint = (memory.category?.category ?? .link).tint
        let labelColor = tint.contrastingForeground(in: environment)
        return GlassEffectContainer(spacing: 10) {
            VStack(spacing: 10) {
                Link(destination: action.url) {
                    Label { Text(action.title) } icon: { Image(systemName: action.symbol) }
                        .font(.headline)
                        .foregroundStyle(labelColor)
                        .frame(maxWidth: .infinity)
                        .fixedSize(horizontal: false, vertical: true)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .tint(tint)

                if dynamicTypeSize.isAccessibilitySize {
                    VStack(spacing: 10) { linkSecondaryActions(for: memory) }
                } else {
                    ViewThatFits(in: .horizontal) {
                        HStack(spacing: 10) { linkSecondaryActions(for: memory, singleLine: true) }
                        VStack(spacing: 10) { linkSecondaryActions(for: memory) }
                    }
                }
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    @ViewBuilder
    private func linkSecondaryActions(for memory: Memory, singleLine: Bool = false) -> some View {
        Button {
            copy(memory)
        } label: {
            copyLabel
                .fixedSize(horizontal: singleLine, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.glass)

        ShareLink(item: memory.value) {
            Label("Share", systemImage: "square.and.arrow.up")
                .font(.headline)
                .fixedSize(horizontal: singleLine, vertical: true)
                .frame(maxWidth: .infinity)
                .padding(.vertical, 6)
        }
        .buttonStyle(.glass)
    }

    private var copyLabel: some View {
        Group {
            if copied == .value {
                Label("Copied", systemImage: "checkmark.circle")
            } else {
                Label("Copy", systemImage: "document.on.document")
            }
        }
        .font(.headline)
    }

    /// Copy, in the category's colour, says "Copied" for a moment after copying.
    private func actions(for memory: Memory) -> some View {
        let copyTint = memory.category?.category.tint ?? .accentColor
        let labelColor = copyTint.contrastingForeground(in: environment)
        return GlassEffectContainer(spacing: 10) {
            HStack(spacing: 10) {
                Button {
                    copy(memory)
                } label: {
                    copyLabel
                        .foregroundStyle(labelColor)
                        .frame(maxWidth: .infinity)
                        .padding(.vertical, 6)
                }
                .buttonStyle(.glassProminent)
                .tint(copyTint)

                ShareLink(item: memory.value) {
                    Label("Share", systemImage: "square.and.arrow.up")
                        .labelStyle(.iconOnly)
                        .font(.headline)
                        .padding(6)
                }
                .buttonStyle(.glass)

                liveActivityButton(for: memory)

                if let action = MemoryAction(memory: memory) {
                    Link(destination: action.url) {
                        Label { Text(action.title) } icon: { Image(systemName: action.symbolName) }
                            .labelStyle(.iconOnly)
                            .font(.headline)
                            .padding(6)
                    }
                    .buttonStyle(.glass)
                }
            }
        }
        .buttonBorderShape(.capsule)
        .controlSize(.large)
    }

    private func showOnLockScreen(_ memory: Memory, _ liveMemory: LiveMemoryCoordinator) {
        liveMemory.show(memory)
        announce(.added)
    }

    private func removeFromLockScreen(_ liveMemory: LiveMemoryCoordinator) {
        liveMemory.hide()
        announce(.removed)
    }

    /// The toast from the top, and the same words for VoiceOver.
    private func announce(_ toast: LockScreenToast) {
        withAnimation(reduceMotion ? nil : .spring(duration: 0.4, bounce: 0.2)) { lockScreenToast = toast }
        lockScreenToastCount += 1
        AccessibilityNotification.Announcement(toast.announcement).post()
    }

    /// An iPhone with a card at the bottom of its screen: the Lock Screen's Live Activity.
    static let liveActivitySymbol = "platter.filled.bottom.iphone"

    /// Shows the memory on the Lock Screen, or takes it off: filled in the category's
    /// colour while it is there. Not offered for a sensitive memory.
    @ViewBuilder
    private func liveActivityButton(for memory: Memory) -> some View {
        if let liveMemory, liveMemory.isShown(memory) || liveMemory.canShow(memory) {
            let isShown = liveMemory.isShown(memory)
            let tint = memory.category?.category.tint ?? .accentColor
            let label = Label(
                isShown ? "Remove from Lock Screen" : "Show on Lock Screen",
                systemImage: Self.liveActivitySymbol
            )
            .labelStyle(.iconOnly)
            .font(.headline)
            .padding(6)
            if isShown {
                Button { removeFromLockScreen(liveMemory) } label: {
                    label.foregroundStyle(tint.contrastingForeground(in: environment))
                }
                .buttonStyle(.glassProminent)
                .tint(tint)
            } else {
                Button { showOnLockScreen(memory, liveMemory) } label: { label }
                    .buttonStyle(.glass)
            }
        }
    }

    /// The exact expiry date and the remaining time to expire or be deleted.
    @ViewBuilder
    private func expiry(for memory: Memory, now: Date) -> some View {
        if let expiresAt = memory.expiresAt {
            let dateFormat = Date.FormatStyle.dateTime.day().month(.wide).year()
            if memory.isExpired(at: now) {
                HStack(spacing: 10) {
                    VStack(alignment: .leading, spacing: 4) {
                        Text("Expired on \(expiresAt, format: dateFormat)")
                            .font(.subheadline.weight(.medium))
                            .foregroundStyle(.orange)
                        ExpiryText(memory: memory, now: now)
                            .font(.caption)
                            .foregroundStyle(.secondary)
                    }
                    Spacer(minLength: 0)
                    Button { setExpiry(nil, for: memory) } label: { Label("Recover", systemImage: "arrow.uturn.backward") }
                        .font(.footnote.weight(.medium))
                    #if os(macOS)
                    .buttonStyle(.bordered)
                    #else
                    .buttonStyle(.borderedProminent)
                    .tint(.green)
                    #endif
                }
            } else {
                VStack(alignment: .leading, spacing: 6) {
                    Text("Expires on \(expiresAt, format: dateFormat)")
                        .font(.subheadline.weight(.medium))
                    Menu {
                        expiryActions(for: memory, expiresAt: expiresAt)
                    } label: {
                        Label {
                            Text(expiresAt, format: .relative(presentation: .named))
                        } icon: {
                            Image(systemName: "timer")
                        }
                        #if os(iOS)
                        .font(.footnote.weight(.medium))
                        .padding(.horizontal, 10)
                        .padding(.vertical, 5)
                        .background(.orange.opacity(0.12), in: .capsule)
                        .foregroundStyle(.orange)
                        #endif
                    }
                    #if os(macOS)
                    .fixedSize()
                    #else
                    .accessibilityLabel("Expiry")
                    .accessibilityValue(Text(expiresAt, format: .relative(presentation: .named)))
                    #endif
                }
            }
        }
    }

    @ViewBuilder
    private func expiryActions(for memory: Memory, expiresAt: Date) -> some View {
        Button {
            setExpiry(expiresAt.addingTimeInterval(24 * 60 * 60), for: memory)
        } label: {
            Label("1 More Day", systemImage: "plus")
        }
        Button {
            setExpiry(expiresAt.addingTimeInterval(7 * 24 * 60 * 60), for: memory)
        } label: {
            Label("1 More Week", systemImage: "plus")
        }
        #if os(macOS)
        Divider()
        #endif
        Button { setExpiry(nil, for: memory) } label: {
            Label("Keep Forever", systemImage: "infinity")
        }
    }

    private func setExpiry(_ expiresAt: Date?, for memory: Memory) {
        model.setExpiry(expiresAt, for: memory)
    }

    #if os(iOS)
    private func categoryMenu(for memory: Memory) -> some View {
        Menu {
            categoryPicker(for: memory)
        } label: {
            // The tile beside the keyword already shows the category's symbol.
            Group {
                if let category = memory.category?.category {
                    Text(category.title)
                } else {
                    Text("No Category")
                }
            }
            .font(.footnote.weight(.medium))
            .foregroundStyle(.primary)
            .padding(.horizontal, 10)
            .padding(.vertical, 5)
            .glassEffect(.category(memory.category?.category), in: .capsule)
        }
        .accessibilityLabel("Category")
    }
    #endif

    /// "Automatic" hands the choice back to Apple Intelligence.
    private func categoryPicker(for memory: Memory) -> some View {
        Picker("Category", selection: categoryBinding(for: memory)) {
            #if os(macOS)
            if let assignment = memory.category, assignment.source == .automatic {
                Text("\(Text("Automatic")) (\(Text(assignment.category.title)))")
                    .tag(MemoryCategory?.none)
            } else {
                Text("Automatic").tag(MemoryCategory?.none)
            }
            #else
            Label("Automatic", systemImage: "sparkles").tag(MemoryCategory?.none)
            #endif
            ForEach(MemoryCategory.allCases, id: \.self) { category in
                #if os(macOS)
                Text(category.title).tag(Optional(category))
                #else
                category.menuLabel.tag(Optional(category))
                #endif
            }
        }
    }

    /// What the picker shows as chosen: only a manual pick, so "Automatic" stays ticked
    /// while Apple Intelligence decides.
    private func categoryBinding(for memory: Memory) -> Binding<MemoryCategory?> {
        Binding {
            model.chosenCategory(of: memory)
        } set: { category in
            model.setCategory(category, for: memory)
        }
    }

    /// "Copied" is reset by the `.task(id: copyCount)` in `content(for:)`, so each copy
    /// shows it for the full time.
    private func copy(_ memory: Memory) {
        Clipboard.copy(memory)
        confirmCopy(.value)
    }

    private func copyWiFiPassword(_ password: String, from memory: Memory) {
        Clipboard.copy(password, from: memory)
        confirmCopy(.wiFiPassword)
    }

    private func confirmCopy(_ part: CopiedPart) {
        copyCount += 1
        withAnimation { copied = part }
        AccessibilityNotification.Announcement(String(localized: "Copied")).post()
    }
}

extension EnvironmentValues {
    /// The Live Activity's coordinator, on the iPhone once the library is loaded.
    @Entry var liveMemory: LiveMemoryCoordinator? = nil
}
