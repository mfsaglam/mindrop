import Foundation
import MindropDomain

/// A folder as the Home Screen widget can show it: General first, then the custom folders
/// in their order, each with its newest memories as the folder's list shows them.
public struct WidgetFolder: Equatable, Sendable {
    public let id: UUID
    /// Nil for General, whose name the app writes in the person's language.
    public let name: String?
    public let memories: [Memory]
    /// Memories past `WidgetFolders.memoryLimit`, sensitive ones not counted.
    public let moreCount: Int
}

@available(watchOS 10.0, *)
@MainActor
public enum WidgetFolders {
    /// The most a widget shows: the extra-large size's capacity, with room to spare once
    /// some of them expire.
    public static let memoryLimit = 16

    /// Every folder, an empty one too so it can still be chosen. Sensitive memories never
    /// leave the app: the widget's file is readable without Face ID. Expired and deleted
    /// ones are already out of the list.
    public static func folders(in repository: MemoryRepository) -> [WidgetFolder] {
        [folder(MemoryFolders.generalID, name: nil, repository)] + repository.folders.custom.map { folder in
            Self.folder(folder.id, name: folder.name, repository)
        }
    }

    private static func folder(_ id: UUID, name: String?, _ repository: MemoryRepository) -> WidgetFolder {
        let shown = repository.results(for: "", folderID: id).filter { !$0.isSensitive }
        return WidgetFolder(
            id: id, name: name,
            memories: Array(shown.prefix(memoryLimit)),
            moreCount: max(shown.count - memoryLimit, 0)
        )
    }
}
