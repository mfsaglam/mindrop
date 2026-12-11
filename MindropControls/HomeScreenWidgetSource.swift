import AppIntents
import Foundation
import MindropWidgetData

/// What the Home Screen widget shows: the Stack, or one folder. A single choice, with the
/// Stack first and the default, so widgets placed before folders could be chosen keep
/// showing the Stack.
struct HomeScreenWidgetSource: AppEntity {
    static let typeDisplayRepresentation: TypeDisplayRepresentation = "Source"
    static let defaultQuery = HomeScreenWidgetSourceQuery()

    /// "stack", or a folder's UUID. Stored with each placed widget: never change it.
    let id: String
    let name: String

    var folderID: UUID? { UUID(uuidString: id) }

    var displayRepresentation: DisplayRepresentation {
        folderID == nil
            ? DisplayRepresentation(title: "Stack", image: .init(systemName: "square.stack"))
            : DisplayRepresentation(title: "\(name)", image: .init(systemName: "folder"))
    }

    static let stack = HomeScreenWidgetSource(id: "stack", name: "")

    init(id: String, name: String) {
        self.id = id
        self.name = name
    }

    init(_ folder: FolderWidgetSnapshot.Folder) {
        self.init(id: folder.id.uuidString, name: folder.name)
    }
}

/// The choices come from the folders Mindrop last wrote for the widget: the extension
/// cannot read the library itself.
struct HomeScreenWidgetSourceQuery: EntityQuery {
    func entities(for identifiers: [String]) async throws -> [HomeScreenWidgetSource] {
        let all = choices()
        return identifiers.compactMap { id in all.first { $0.id == id } }
    }

    func suggestedEntities() async throws -> [HomeScreenWidgetSource] {
        choices()
    }

    func defaultResult() async -> HomeScreenWidgetSource? {
        .stack
    }

    private func choices() -> [HomeScreenWidgetSource] {
        let folders = FolderWidgetSnapshot.read(from: FolderWidgetSnapshot.fileURL)?.folders ?? []
        return [.stack] + folders.map(HomeScreenWidgetSource.init)
    }
}

struct ConfigureHomeScreenWidget: WidgetConfigurationIntent {
    static let title: LocalizedStringResource = "Stack"
    static let description = IntentDescription("Choose the Stack or a folder.")

    @Parameter(title: "Show")
    var source: HomeScreenWidgetSource?

    init() {}
}
