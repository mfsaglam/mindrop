import MindropCore
import MindropDomain
import SwiftUI
#if os(iOS)
import MindropWidgetData
import UIKit
#endif

struct MemoryStackView: View {
    let repository: MemoryRepository
    #if os(macOS)
    let selection: Binding<UUID?>
    #else
    let pullFeedback: FolderPullFeedback
    let isActiveScreen: Bool
    let openMemory: (UUID) -> Void
    #endif
    var isSplitColumn = false

    @State private var showsPicker = false
    @State private var changeFailed = false
    #if os(iOS)
    @State private var editMode: EditMode = .inactive
    @AppStorage(StackWidgetPreview.chosenSizeKey) private var chosenSize: StackWidgetSize?
    @State private var installedSizes: Set<StackWidgetSize> = []

    private var usesDuoToolbar: Bool {
        isSplitColumn && UIDevice.current.userInterfaceIdiom == .phone
    }
    #endif

    private var toolbarPlacement: ToolbarItemPlacement {
        #if os(iOS)
        if usesDuoToolbar { return .topBarTrailing }
        #endif
        return .primaryAction
    }

    var body: some View {
        let memories = repository.stackMemories
        stackList(memories)
            .overlay {
                if memories.isEmpty {
                    let emptyState = ContentUnavailableView {
                        Label {
                            Text("Stack is Empty")
                        } icon: {
                            // Two cards drop into place; the top one stays open, a dashed slot.
                            MindropAnimation(name: "empty-stack", stillFrame: 125)
                        }
                    } description: {
                        Text("Choose memories from your folders to keep them together here.")
                    } actions: {
                        Button("Choose Memories") { showsPicker = true }
                            .buttonStyle(.borderedProminent)
                            .themeTint()
                    }
                    if isSplitColumn {
                        emptyState.frame(maxWidth: .infinity, alignment: .center)
                    } else {
                        emptyState.onLeadingPage()
                    }
                }
            }
            .navigationTitle("Stack")
            .toolbar {
                if !memories.isEmpty {
                    ToolbarItemGroup(placement: toolbarPlacement) {
                        #if os(iOS)
                        if usesDuoToolbar, memories.count > 1 { reorderButton }
                        #endif
                        // Not "plus": next to New Memory elsewhere, that means making something new.
                        Button("Choose Memories", systemImage: "rectangle.stack.badge.plus") { showsPicker = true }
                        #if os(iOS)
                        if !usesDuoToolbar, memories.count > 1 { EditButton() }
                        #endif
                    }
                }
            }
            #if os(iOS)
            .environment(\.editMode, $editMode)
            .onChange(of: memories.count) { _, count in
                if count < 2 { editMode = .inactive }
            }
            #endif
            .sheet(isPresented: $showsPicker) {
                StackMemoryPicker(repository: repository)
            }
            .failureToast($changeFailed)
    }

    #if os(iOS)
    private var reorderButton: some View {
        Button {
            withAnimation { editMode = editMode.isEditing ? .inactive : .active }
        } label: {
            Label {
                editMode.isEditing ? Text("Done") : Text("Edit")
            } icon: {
                Image(systemName: editMode.isEditing ? "checkmark" : "arrow.up.arrow.down")
            }
            .labelStyle(.iconOnly)
        }
    }
    #endif

    @ViewBuilder
    private func stackList(_ memories: [Memory]) -> some View {
        #if os(macOS)
        List(selection: selection) { rows(memories) }
        #else
        let records = memories.map(StackWidgetSnapshot.Record.init(memory:))
        let size = StackWidgetSize.preview(chosen: chosenSize, installed: installedSizes, records: records)
        let shown = Set(size.shownIndices(of: records))
        let faded = Set(memories.indices.filter { !shown.contains($0) }.map { memories[$0].id })
        List {
            if !memories.isEmpty {
                // The Stack as the widget shows it, at a size the person can change; the
                // cards below it are where it is edited.
                widgetPreview(memories: memories, records: records, size: size, fadesSome: !faded.isEmpty)
                    .moveDisabled(true)
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 11, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            rows(memories, faded: faded)
        }
            .animation(.smooth, value: faded)
            .readsInstalledStackWidgets($installedSizes)
            .listStyle(.plain)
            .modifier(FolderPullScrollFeedback(
                feedback: pullFeedback,
                enabled: isActiveScreen && !showsPicker && !changeFailed,
                onLaunch: { showsPicker = true }
            ))
            .onLeadingPage(when: !isSplitColumn)
            .memoryScreenBackground(usesGradient: true)
        #endif
    }

    #if os(iOS)
    private func widgetPreview(
        memories: [Memory], records: [StackWidgetSnapshot.Record], size: StackWidgetSize, fadesSome: Bool
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            // The preview first, then the sizes right under it, with the note on why this one.
            StackWidgetPreview(memories: memories, size: size)
                .accessibilityHidden(true)

            Picker("Widget Size", selection: Binding {
                size
            } set: { picked in
                chosenSize = StackWidgetSize.choice(picking: picked, installed: installedSizes, records: records)
            }) {
                ForEach(StackWidgetSize.offered, id: \.self) { size in
                    Text(size.title).tag(size)
                }
            }
            .pickerStyle(.segmented)

            VStack(alignment: .leading, spacing: 2) {
                StackWidgetSizeNoteText(note: StackWidgetSize.note(for: size, installed: installedSizes, records: records))
                if fadesSome {
                    Text("Faded memories don’t fit in this size.")
                }
            }
            .font(.footnote)
            .foregroundStyle(.secondary)
            .padding(.horizontal, 4)
        }
    }
    #endif

    private func rows(_ memories: [Memory], faded: Set<UUID> = []) -> some View {
        ForEach(Array(memories.enumerated()), id: \.element.id) { index, memory in
            row(for: memory, index: index, count: memories.count)
                .fadedOutOfWidget(faded.contains(memory.id))
        }
        .onMove { offsets, destination in
            var order = memories.map(\.id)
            order.move(fromOffsets: offsets, toOffset: destination)
            change { try repository.reorderStack(order) }
        }
    }

    @ViewBuilder
    private func row(for memory: Memory, index: Int, count: Int) -> some View {
        #if os(macOS)
        MacMemoryActionsRow {
            StackMemoryLabel(memory: memory)
                .padding(.vertical, 4)
        } actions: {
            actions(for: memory, index: index, count: count)
        }
        .tag(memory.id)
        #else
        // A context menu, not a Menu: holding still shows the actions, and moving the
        // finger picks the memory up for the List's onMove, without Edit.
        // The folder's card, a whole row wide: the Stack keeps one order, which a mosaic
        // filling its gaps would scramble. Its memories are never sensitive, so the value
        // always shows and the copy button is always there.
        Button {
            openMemory(memory.id)
        } label: {
            MemoryCard(
                memory: memory,
                width: MemoryCard.mosaicWidth(for: memory, showsArtwork: false, canShow: true),
                reservesCorner: true,
                spansRow: true
            )
        }
        .buttonStyle(.plain)
        .overlay(alignment: .topTrailing) {
            MemoryCardCopyButton(memory: memory)
        }
        // Lift the card, not the whole List row.
        .contentShape(.contextMenuPreview, RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous))
        .contextMenu {
            actions(for: memory, index: index, count: count)
        }
        .accessibilityAction(named: Text("Copy")) { Clipboard.copy(memory) }
        .swipeActions(edge: .trailing, allowsFullSwipe: true) {
            Button("Remove from Stack", systemImage: "minus.circle") {
                remove(memory.id)
            }
            .tint(.red)
        }
        // The folder grid's spacing between cards.
        .listRowInsets(EdgeInsets(top: CardGridMetrics.spacing / 2, leading: 16, bottom: CardGridMetrics.spacing / 2, trailing: 16))
        .listRowBackground(Color.clear)
        .listRowSeparator(.hidden)
        #endif
    }

    @ViewBuilder
    private func actions(for memory: Memory, index: Int, count: Int) -> some View {
        // First, as in a folder card's menu.
        Button("Copy", systemImage: "document.on.document") { Clipboard.copy(memory) }
        if index > 0 {
            Button("Move Up", systemImage: "arrow.up") { move(memory.id, by: -1) }
        }
        if index + 1 < count {
            Button("Move Down", systemImage: "arrow.down") { move(memory.id, by: 1) }
        }
        Button("Remove from Stack", systemImage: "minus.circle") {
            remove(memory.id)
        }
    }

    private func remove(_ id: UUID) {
        if change({ try repository.setStackMembership([id], included: false) }) {
            ToastCenter.shared.show(.removedFromStack)
        }
    }

    private func move(_ id: UUID, by offset: Int) {
        var order = repository.stackMemories.map(\.id)
        guard let position = order.firstIndex(of: id), order.indices.contains(position + offset) else { return }
        order.swapAt(position, position + offset)
        change { try repository.reorderStack(order) }
    }

    @discardableResult
    private func change(_ action: () throws -> Void) -> Bool {
        do {
            try action()
            return true
        } catch {
            changeFailed = true
            return false
        }
    }
}

struct StackMemoryPicker: View {
    let repository: MemoryRepository

    @Environment(\.dismiss) private var dismiss
    @State private var query = ""
    @State private var selected: [UUID] = []
    @State private var saveFailed = false

    var body: some View {
        let candidates = repository.stackCandidates(matching: query)
        let byFolder = Dictionary(grouping: candidates) { repository.folders.folderID(for: $0.id) }
        NavigationStack {
            MemorySheetForm {
                section(for: MemoryFolders.generalID, memories: byFolder[MemoryFolders.generalID] ?? [])
                ForEach(repository.folders.custom) { folder in
                    section(for: folder.id, memories: byFolder[folder.id] ?? [])
                }
            }
            .overlay {
                if candidates.isEmpty {
                    if query.isEmpty {
                        ContentUnavailableView("No Memories to Add", systemImage: "square.stack")
                    } else {
                        NoSearchResults(query: query)
                    }
                }
            }
            .navigationTitle("Choose Memories")
            .inlineNavigationTitle()
            .searchable(text: $query, prompt: "Search memories")
            .toolbar {
                ToolbarItem(placement: .cancellationAction) {
                    Button("Cancel", role: .cancel) { dismiss() }
                }
                ToolbarItem(placement: .confirmationAction) {
                    Button("Add", action: save)
                        .disabled(selected.isEmpty)
                }
            }
            .alert("Couldn’t save", isPresented: $saveFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Please try again.")
            }
        }
        #if os(macOS)
        .frame(minWidth: 400, minHeight: 360)
        #endif
    }

    @ViewBuilder
    private func section(for folderID: UUID, memories: [Memory]) -> some View {
        if !memories.isEmpty {
            Section {
                ForEach(memories) { memory in
                    let isSelected = selected.contains(memory.id)
                    Button {
                        if let index = selected.firstIndex(of: memory.id) {
                            selected.remove(at: index)
                        } else {
                            selected.append(memory.id)
                        }
                    } label: {
                        HStack(spacing: 12) {
                            StackMemoryLabel(memory: memory)
                            Image(systemName: isSelected ? "checkmark.circle.fill" : "circle")
                                .foregroundStyle(isSelected ? AnyShapeStyle(.themeFolder) : AnyShapeStyle(.secondary))
                                .accessibilityHidden(true)
                        }
                        .contentShape(.rect)
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            } header: {
                repository.folders.title(for: folderID)
            }
        }
    }

    private func save() {
        do {
            try repository.setStackMembership(selected, included: true)
            dismiss()
            ToastCenter.shared.show(.addedToStack)
        } catch {
            let available = Set(repository.stackCandidates(matching: "").map(\.id))
            selected.removeAll { !available.contains($0) }
            saveFailed = true
        }
    }
}

private struct StackMemoryLabel: View {
    let memory: Memory

    var body: some View {
        VStack(alignment: .leading, spacing: 4) {
            if memory.hasKeyword {
                Text(memory.keyword)
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
            Text(memory.value)
                .font(.headline)
                .lineLimit(2)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
        .accessibilityElement(children: .combine)
    }
}

extension View {
    /// A memory the widget leaves out at the previewed size: faded, and said so to VoiceOver.
    @ViewBuilder
    func fadedOutOfWidget(_ isFaded: Bool) -> some View {
        if isFaded {
            opacity(0.4).accessibilityValue(Text("Not in the widget"))
        } else {
            self
        }
    }
}

#if os(iOS)
/// The Stack as the Home Screen widget shows it at `size`, drawn at the widget's real size
/// on this iPhone (`StackWidgetDisplaySizes`, which the widget records), so a value the
/// widget would cut short is cut short here too. Centred, as the Home Screen centres it.
/// The library screen and the Stack show it at the same size (`chosenSizeKey`).
struct StackWidgetPreview: View {
    let memories: [Memory]
    let size: StackWidgetSize

    @Environment(\.scenePhase) private var scenePhase
    @State private var displaySizes = StackWidgetDisplaySizes.read(from: StackWidgetDisplaySizes.fileURL)

    /// The size the person picked; none follows the Home Screen and the Stack.
    static let chosenSizeKey = "stackWidgetPreviewSize"

    var body: some View {
        let records = memories.prefix(size.capacity).map(StackWidgetSnapshot.Record.init(memory:))
        WidgetProportions(size: size, displaySizes: displaySizes) {
            Group {
                if size == .small, let record = records.first {
                    StackWidgetSingleRecord(record: record)
                        .padding(16)
                } else {
                    StackWidgetGrid(
                        records: records, fillsAvailableHeight: true,
                        rowCount: size.rowCount, columnCount: size.columnCount
                    )
                }
            }
            // Counts down as the widget does.
            .environment(\.stackWidgetDate, .now)
            // Clear, drawn in lines: the widget as a clear or tinted Home Screen shows it.
            // Filled folders and cards around it, a line-drawn grid tells it apart without a
            // colour of its own. The frame keeps the size readable, which is what it previews.
            .contentShape(.rect(cornerRadius: CornerRadius.card, style: .continuous))
            .overlay {
                RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
                    .strokeBorder(.themeKeyword.opacity(0.24), lineWidth: 1)
                    .allowsHitTesting(false)
                    .accessibilityHidden(true)
            }
        }
        .frame(maxWidth: .infinity)
        .animation(.smooth, value: size)
        .task(id: scenePhase) {
            // A widget placed or resized meanwhile has recorded its size.
            guard scenePhase == .active else { return }
            displaySizes = StackWidgetDisplaySizes.read(from: StackWidgetDisplaySizes.fileURL)
        }
    }
}

/// Takes the frame of a Home Screen widget of `size`: the size the widget recorded on this
/// device, else an estimate, never wider than the width offered (`StackWidgetDisplaySizes`).
private struct WidgetProportions: Layout {
    let size: StackWidgetSize
    let displaySizes: StackWidgetDisplaySizes

    func sizeThatFits(proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) -> CGSize {
        let frame = displaySizes.frame(for: size, available: proposal.width ?? .infinity)
        return CGSize(width: frame.width, height: frame.height)
    }

    func placeSubviews(in bounds: CGRect, proposal: ProposedViewSize, subviews: Subviews, cache: inout ()) {
        // `bounds` is already the widget's shape, from `sizeThatFits`.
        for subview in subviews {
            subview.place(at: bounds.origin, proposal: ProposedViewSize(bounds.size))
        }
    }
}

extension StackWidgetSize {
    /// The sizes the picker offers here: the extra-large widget is iPad's alone.
    @MainActor static var offered: [Self] {
        UIDevice.current.userInterfaceIdiom == .pad ? allCases : phoneSizes
    }

    var title: LocalizedStringResource {
        switch self {
        case .small: "Small"
        case .medium: "Medium"
        case .large: "Large"
        case .extraLarge: "Extra Large"
        }
    }
}

private struct StackWidgetSizeNoteText: View {
    let note: StackWidgetSizeNote

    var body: some View {
        switch note {
        case .onHomeScreen: Text("On your Home Screen")
        case .suggested: Text("Suggested for this Stack")
        case .suggests(let size): Text("Suggested: \(String(localized: size.title))")
        }
    }
}

extension View {
    /// Keeps `sizes` to the Stack widgets on the Home Screen, read again whenever Mindrop
    /// comes back, as a widget may have been added or removed meanwhile.
    func readsInstalledStackWidgets(_ sizes: Binding<Set<StackWidgetSize>>) -> some View {
        modifier(InstalledStackWidgetsReader(sizes: sizes))
    }
}

private struct InstalledStackWidgetsReader: ViewModifier {
    @Binding var sizes: Set<StackWidgetSize>
    @Environment(\.scenePhase) private var scenePhase

    func body(content: Content) -> some View {
        content.task(id: scenePhase) {
            guard scenePhase == .active else { return }
            sizes = await InstalledStackWidgets.sizes()
        }
    }
}
#endif
