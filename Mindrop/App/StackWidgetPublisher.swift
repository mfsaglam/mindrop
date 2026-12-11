#if os(iOS)
import Foundation
import MindropCore
import MindropDomain
import MindropWidgetData
import OSLog
import WidgetKit

extension StackWidgetSnapshot.Record {
    init(memory: Memory) {
        self.init(
            id: memory.id,
            keyword: String(memory.keyword.prefix(128)),
            value: String(memory.value.prefix(256)),
            expiresAt: memory.expiresAt
        )
    }
}

@MainActor
final class StackWidgetPublisher {
    private let logger = Logger(subsystem: "mfsaglam.Mindrop", category: "stack-widget")
    private var lastPublished: StackWidgetSnapshot?

    func publish(_ snapshot: StackWidgetSnapshot) {
        guard let url = StackWidgetSnapshot.fileURL else { return }
        if lastPublished == nil { lastPublished = StackWidgetSnapshot.read(from: url) }
        guard snapshot != lastPublished else { return }

        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            lastPublished = snapshot
        } catch {
            logger.error("Could not publish the Stack snapshot: \(error.localizedDescription, privacy: .private)")
            // A stale file may now contain a removed or newly sensitive record.
            try? FileManager.default.removeItem(at: url)
            lastPublished = nil
        }
        WidgetCenter.shared.reloadTimelines(ofKind: StackWidgetSnapshot.lockScreenKind)
        WidgetCenter.shared.reloadTimelines(ofKind: StackWidgetSnapshot.homeScreenKind)
        WidgetCenter.shared.reloadTimelines(ofKind: StackWidgetSnapshot.glanceKind)
    }

    private var lastPublishedFolders: FolderWidgetSnapshot?

    /// The folders for a Home Screen widget set to show one (`WidgetFolders`). Written on
    /// every library change; an unchanged copy is neither written nor reloaded.
    func publish(_ folders: [WidgetFolder]) {
        let snapshot = FolderWidgetSnapshot(folders: folders.map { folder in
            FolderWidgetSnapshot.Folder(
                id: folder.id,
                name: folder.name ?? String(localized: "General"),
                records: folder.memories.map(StackWidgetSnapshot.Record.init(memory:)),
                moreCount: folder.moreCount
            )
        })
        guard let url = FolderWidgetSnapshot.fileURL else { return }
        if lastPublishedFolders == nil { lastPublishedFolders = FolderWidgetSnapshot.read(from: url) }
        guard snapshot != lastPublishedFolders else { return }

        do {
            let data = try JSONEncoder().encode(snapshot)
            try data.write(to: url, options: [.atomic, .completeFileProtectionUntilFirstUserAuthentication])
            lastPublishedFolders = snapshot
        } catch {
            logger.error("Could not publish the folders: \(error.localizedDescription, privacy: .private)")
            // A stale file may now contain a removed or newly sensitive record.
            try? FileManager.default.removeItem(at: url)
            lastPublishedFolders = nil
        }
        WidgetCenter.shared.reloadTimelines(ofKind: StackWidgetSnapshot.homeScreenKind)
    }
}
#endif
