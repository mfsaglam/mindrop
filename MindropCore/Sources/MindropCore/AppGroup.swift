import Foundation

/// Shared container configuration. The app and the share extension both write here,
/// which is what lets a memory saved from the share sheet exist without opening the app.
public enum AppGroup {
    public static let identifier = "group.mfsaglam.Mindrop"

    /// The shared container, or `nil` when the entitlement is missing.
    public static var containerURL: URL? {
        #if os(macOS)
        let fileManager = FileManager.default
        guard let support = fileManager.urls(for: .applicationSupportDirectory, in: .userDomainMask).first else {
            return nil
        }
        let container = support.appending(path: "Mindrop", directoryHint: .isDirectory)
        do {
            try fileManager.createDirectory(at: container, withIntermediateDirectories: true)
            return container
        } catch {
            return nil
        }
        #else
        return FileManager.default.containerURL(forSecurityApplicationGroupIdentifier: identifier)
        #endif
    }

    /// The iCloud container: CloudKit sync and backups, and the iCloud Drive backup folder.
    public static let iCloudContainerIdentifier = "iCloud.mfsaglam.Mindrop"

    public static let memoriesFileName = "memories.json"
    public static let syncStateFileName = "spotlight-sync.json"
    public static let cloudSyncStateFileName = "cloud-sync.json"
    /// What the sync of folders shared with this account has seen.
    public static let sharedFolderSyncStateFileName = "shared-folder-sync.json"
    /// Kept photos, one file each (`FileMemoryPhotoStore`).
    public static let photosFolderName = "Photos"
}
