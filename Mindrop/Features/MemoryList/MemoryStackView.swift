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

    private var usesDuoToolbar: Bool {
        isSplitColumn && UIDevice.current.userInterfaceIdiom == .phone
    }

    /// How the Home Screen widget will look, above the list on iPad.
    private var showsWidgetPreview: Bool {
        isSplitColumn && UIDevice.current.userInterfaceIdiom == .pad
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
                        Label("Stack is Empty", systemImage: "square.stack")
                    } description: {
                        Text("Choose memories from your folders to keep them together here.")
                    } actions: {
                        Button("Choose Memories") { showsPicker = true }
                            .buttonStyle(.borderedProminent)
                            .tint(Color(.brandCobalt))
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
            .alert("Couldn’t save", isPresented: $changeFailed) {
                Button("OK", role: .cancel) {}
            } message: {
                Text("Please try again.")
            }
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
        List {
            if showsWidgetPreview, !memories.isEmpty {
                // iPhone shows this on its library screen; iPad has no such screen.
                StackWidgetPreview(memories: memories)
                    .frame(maxWidth: 420, alignment: .leading)
                    .padding(.bottom, 8)
                    .accessibilityHidden(true)
                    .moveDisabled(true)
                    .listRowInsets(EdgeInsets(top: 5, leading: 16, bottom: 5, trailing: 16))
                    .listRowBackground(Color.clear)
                    .listRowSeparator(.hidden)
            }
            rows(memories)
        }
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

    private func rows(_ memories: [Memory]) -> some View {
        ForEach(Array(memories.enumerated()), id: \.element.id) { index, memory in
            row(for: memory, index: index, count: memories.count)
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
        change { try repository.setStackMembership([id], included: false) }
    }

    private func move(_ id: UUID, by offset: Int) {
        var order = repository.stackMemories.map(\.id)
        guard let position = order.firstIndex(of: id), order.indices.contains(position + offset) else { return }
        order.swapAt(position, position + offset)
        change { try repository.reorderStack(order) }
    }

    private func change(_ action: () throws -> Void) {
        do {
            try action()
        } catch {
            changeFailed = true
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
                        ContentUnavailableView.search(text: query)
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
                                .foregroundStyle(isSelected ? Color(.folderAccent) : .secondary)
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

#if os(iOS)
/// The Stack as a Home Screen widget shows it, at the smallest widget size that holds every
/// memory (`StackWidgetPreviewSize`): small for one, medium while two rows hold them all,
/// then large. Here rather than beside `StackWidgetGrid`, which the widget extension shares.
struct StackWidgetPreview: View {
    let memories: [Memory]

    var body: some View {
        let records = memories.prefix(StackWidgetGrid.capacity(rowCount: StackWidgetPreviewSize.largeRowCount))
            .map(StackWidgetSnapshot.Record.init(memory:))
        let size = StackWidgetPreviewSize(records: records)
        Group {
            if size == .small, let record = records.first {
                StackWidgetSingleRecord(record: record, valueLineLimit: 4)
                    .padding(16)
                    .frame(minHeight: 128)
            } else {
                StackWidgetGrid(records: records, rowCount: size.rowCount)
            }
        }
        .memoryCellSurface()
        .overlay {
            RoundedRectangle(cornerRadius: CornerRadius.card, style: .continuous)
                .strokeBorder(.primary.opacity(0.12), lineWidth: 1)
                .allowsHitTesting(false)
        }
        .animation(.smooth, value: size)
    }
}
#endif
