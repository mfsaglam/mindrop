import MindropCore
import MindropDomain
import SwiftUI

/// Deleted memories, kept for 30 days in case the delete was a mistake. Nothing here is
/// in Spotlight. Recover puts a memory back; Delete Now ends it on every device, and Delete
/// All ends every one of them.
struct RecentlyDeletedView: View {
    let repository: MemoryRepository
    #if os(iOS)
    let pullFeedback: FolderPullFeedback
    let isActiveScreen: Bool
    var isSplitColumn = false
    #endif

    /// The memory the user chose to delete for good, waiting for them to confirm.
    @State private var pendingDeletion: Memory?
    /// Delete All was tapped, waiting for the user to confirm.
    @State private var isConfirmingDeleteAll = false
    @State private var errorMessage: String?

    var body: some View {
        deletedMemories
            .navigationTitle("Recently Deleted")
            .toolbar {
                if !repository.deletedMemories.isEmpty {
                    ToolbarItem(placement: .primaryAction) {
                        Button("Delete All", systemImage: "trash", role: .destructive, action: confirmDeleteAll)
                            .tint(.red)
                    }
                }
            }
            .emptyTrashAlert(isPresented: $isConfirmingDeleteAll, repository: repository) { error in
                errorMessage = String(describing: error)
            }
            .alert(
                deletionTitle,
                isPresented: Binding(get: { pendingDeletion != nil }, set: { if !$0 { pendingDeletion = nil } }),
                presenting: pendingDeletion
            ) { memory in
                Button("Delete", role: .destructive) { deletePermanently(memory) }
                Button("Cancel", role: .cancel) {}
            } message: { _ in
                Text("This memory will be deleted on all your devices. This can’t be undone.")
            }
            .onChange(of: errorMessage) { _, message in
                guard message != nil else { return }
                ToastCenter.shared.show(.couldNotSave)
                errorMessage = nil
            }
    }

    private var retentionNotice: Text {
        Text("Memories are deleted for good 30 days after you delete them, on all your devices.")
    }

    @ViewBuilder
    private var deletedMemories: some View {
        let memories = repository.deletedMemories
        #if os(macOS)
        List {
            if !memories.isEmpty {
                retentionNotice
                    .font(.footnote)
                    .foregroundStyle(.secondary)

                ForEach(memories) { memory in
                    MacMemoryActionsRow {
                        VStack(alignment: .leading, spacing: 0) {
                            MacMemoryRow(memory: memory)
                            if let date = memory.deletedForGoodDate {
                                DeletedMemoryCountdown(date: date)
                            }
                        }
                        .padding(.bottom, 4)
                    } actions: {
                        actions(for: memory)
                    }
                }
            }
        }
        .overlay {
            if memories.isEmpty {
                ContentUnavailableView {
                    Label("Nothing Deleted", systemImage: "trash")
                } description: {
                    Text("A deleted memory waits here, so a mistake can be undone.")
                }
            }
        }
        #else
        ScrollView {
            if memories.isEmpty {
                EmptyRecentlyDeleted()
                    .onLeadingPage(when: !isSplitColumn)
            } else {
                retentionNotice
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .padding(.horizontal, 4)
                    .padding(.vertical, 12)
                    .onLeadingPage(when: !isSplitColumn)

                CardGrid(spansFold: !isSplitColumn) {
                    ForEach(memories) { memory in
                        Menu {
                            actions(for: memory)
                        } label: {
                            DeletedMemoryCard(memory: memory)
                        }
                        .buttonStyle(.plain)
                    }
                }
            }
        }
        .contentMargins(.horizontal, memories.isEmpty ? 0 : 16, for: .scrollContent)
        .contentMargins(.bottom, 24, for: .scrollContent)
        .modifier(FolderPullScrollFeedback(
            feedback: pullFeedback,
            enabled: isActiveScreen && pendingDeletion == nil && !isConfirmingDeleteAll && errorMessage == nil,
            onLaunch: confirmDeleteAll
        ))
        .memoryScreenBackground(usesGradient: true)
        #endif
    }

    @ViewBuilder
    private func actions(for memory: Memory) -> some View {
        Button { recover(memory) } label: { Label("Recover", systemImage: "arrow.uturn.backward") }
        Button(role: .destructive) { pendingDeletion = memory } label: {
            Label("Delete Now", systemImage: "trash")
        }
    }

    private var deletionTitle: Text {
        // The name is user content, so it is interpolated, never looked up.
        Text("Delete “\(pendingDeletion?.name ?? "")” for Good?")
    }

    private func recover(_ memory: Memory) {
        do {
            try repository.recoverDeleted(memory)
            ToastCenter.shared.show(.recovered)
        } catch {
            errorMessage = String(describing: error)
        }
    }

    private func confirmDeleteAll() {
        guard !repository.deletedMemories.isEmpty else { return }
        isConfirmingDeleteAll = true
    }

    private func deletePermanently(_ memory: Memory) {
        do {
            try repository.deletePermanently(ids: [memory.id])
            ToastCenter.shared.show(repository.deletedMemories.isEmpty ? .recentlyDeletedEmptied : .deletedForGood)
        } catch {
            errorMessage = String(describing: error)
        }
    }
}

extension View {
    @MainActor
    func emptyTrashAlert(
        isPresented: Binding<Bool>, repository: MemoryRepository, onError: @escaping (Error) -> Void
    ) -> some View {
        alert("Delete All for Good?", isPresented: isPresented) {
            Button("Delete All", role: .destructive) {
                do {
                    try repository.deletePermanently(ids: repository.deletedMemories.map(\.id))
                    ToastCenter.shared.show(.recentlyDeletedEmptied)
                } catch {
                    onError(error)
                }
            }
            Button("Cancel", role: .cancel) {}
        } message: {
            Text("Every memory in Recently Deleted will be deleted on all your devices. This can’t be undone.")
        }
    }
}

/// A deleted memory: its category's icon and keyword, the value, and how long until it is
/// deleted for good, red in the last three days.
private struct DeletedMemoryCard: View {
    let memory: Memory

    @Environment(\.sensitiveAccess) private var sensitiveAccess

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 5) {
                if let category = memory.category?.category {
                    Image(systemName: category.symbolName)
                        .symbolRenderingMode(.hierarchical)
                        .foregroundStyle(category.tint)
                        .accessibilityLabel(Text(category.title))
                }
                if memory.hasKeyword {
                    Text(memory.keyword)
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                if memory.isSensitive {
                    SensitiveBadge()
                }
            }
            .font(.footnote.weight(.medium))

            Group {
                if sensitiveAccess.canShow(memory) {
                    Text(memory.value)
                } else {
                    HiddenValue()
                }
            }
            .font(.headline)
            .lineLimit(2)
            .multilineTextAlignment(.leading)

            Spacer(minLength: 4)

            if let date = memory.deletedForGoodDate {
                DeletedMemoryCountdown(date: date)
            }
        }
        .padding(14)
        .frame(maxWidth: .infinity, minHeight: 118, alignment: .topLeading)
        .memoryCellSurface()
        .accessibilityElement(children: .combine)
        .accessibilityHint(Text("Double tap to recover or delete now"))
    }
}

private struct DeletedMemoryCountdown: View {
    let date: Date

    var body: some View {
        HStack(spacing: 4) {
            Image(systemName: "clock")
            Text(date, format: Self.daysAway)
        }
        .font(.caption.weight(.medium))
        .foregroundStyle(date.timeIntervalSinceNow < 3 * 24 * 60 * 60 ? AnyShapeStyle(.red) : AnyShapeStyle(.secondary))
        .accessibilityElement(children: .ignore)
        .accessibilityLabel(Text("Deleted for good \(date, format: Self.daysAway)"))
    }

    private static let daysAway = Date.RelativeFormatStyle(
        allowedFields: [.day],
        presentation: .numeric,
        unitsStyle: .wide
    )
}

/// Recently Deleted with nothing in it, reached when the last memory here is recovered or
/// deleted for good. Says what the screen is for: a deleted memory's three stages.
private struct EmptyRecentlyDeleted: View {
    var body: some View {
        VStack(spacing: 28) {
            Image(systemName: "trash.fill")
                .symbolRenderingMode(.hierarchical)
                .font(.system(size: 40))
                .foregroundStyle(.secondary)
                .frame(width: 96, height: 96)
                .glassEffect(.regular, in: .circle)
                .padding(.top, 40)
                .accessibilityHidden(true)

            VStack(spacing: 8) {
                Text("Nothing Deleted")
                    .font(.title2.weight(.bold))
                Text("A deleted memory waits here, so a mistake can be undone.")
                    .foregroundStyle(.secondary)
            }
            .multilineTextAlignment(.center)

            HStack(alignment: .top, spacing: 0) {
                stage("trash", Text("Deleted"))
                connector
                stage("clock", Text("30 days to recover"))
                connector
                stage("xmark.circle", Text("Gone for good"))
            }
            .accessibilityElement(children: .combine)
        }
        .padding(.horizontal, 24)
        .frame(maxWidth: .infinity)
    }

    private func stage(_ symbol: String, _ title: Text) -> some View {
        VStack(spacing: 8) {
            Image(systemName: symbol)
                .font(.title3)
                .frame(width: 52, height: 52)
                .glassEffect(.regular, in: .circle)
            title
                .font(.caption.weight(.medium))
                .multilineTextAlignment(.center)
                .foregroundStyle(.secondary)
                // Wraps rather than truncates: "30 days to recover" needs two lines.
                .fixedSize(horizontal: false, vertical: true)
        }
        .frame(maxWidth: 106)
        .layoutPriority(1)
    }

    private var connector: some View {
        Rectangle()
            .fill(.quaternary)
            .frame(height: 2)
            .frame(minWidth: 12, maxWidth: .infinity)
            .padding(.top, 25)
    }
}
