import CloudKit
import MindropCloud
import MindropCore
import SwiftUI
#if os(iOS)
import UIKit

/// Shares one of your folders: prepares its share in iCloud, then shows the system screen
/// that invites people and lists them. Stopping the share there, or later, leaves the
/// folder's memories here as an ordinary folder.
struct FolderSharingView: View {
    let folder: MemoryFolder
    let session: MindropSession

    @Environment(\.dismiss) private var dismiss
    @State private var share: CKShare?
    @State private var failed = false

    var body: some View {
        Group {
            if let share, let cloudSync = session.cloudSync {
                CloudSharingController(share: share, folder: folder, cloudSync: cloudSync)
                    .ignoresSafeArea()
            } else if failed {
                ContentUnavailableView {
                    Label {
                        Text("Couldn’t share the folder")
                    } icon: {
                        MindropAnimation(name: "share-failed", stillFrame: 131)
                    }
                } description: {
                    Text("Sharing needs iCloud Sync. Check that it’s on in Settings and that you’re signed in to iCloud.")
                } actions: {
                    Button("OK") { dismiss() }
                }
            } else {
                MindropAnimation(name: "backup-loader", stillFrame: 98, size: 120, loops: true)
            }
        }
        .task {
            guard let cloudSync = session.cloudSync, MindropSession.syncsWithICloud else {
                failed = true
                return
            }
            do {
                share = try await cloudSync.share(folderID: folder.id, named: folder.name)
            } catch {
                failed = true
            }
        }
    }
}

/// `UICloudSharingController`, for a folder already shared.
private struct CloudSharingController: UIViewControllerRepresentable {
    let share: CKShare
    let folder: MemoryFolder
    let cloudSync: CloudSync

    func makeUIViewController(context: Context) -> UICloudSharingController {
        let controller = UICloudSharingController(share: share, container: CKContainer(identifier: CloudSync.containerIdentifier))
        controller.availablePermissions = [.allowPrivate, .allowReadWrite]
        controller.delegate = context.coordinator
        return controller
    }

    func updateUIViewController(_ controller: UICloudSharingController, context: Context) {}

    func makeCoordinator() -> Coordinator { Coordinator(folder: folder, cloudSync: cloudSync) }

    final class Coordinator: NSObject, UICloudSharingControllerDelegate {
        let folder: MemoryFolder
        let cloudSync: CloudSync

        init(folder: MemoryFolder, cloudSync: CloudSync) {
            self.folder = folder
            self.cloudSync = cloudSync
        }

        func itemTitle(for csc: UICloudSharingController) -> String? { folder.name }

        func cloudSharingController(_ csc: UICloudSharingController, failedToSaveShareWithError error: any Error) {
            Task { @MainActor in ToastCenter.shared.show(.couldNotSave) }
        }

        func cloudSharingControllerDidStopSharing(_ csc: UICloudSharingController) {
            Task { @MainActor in
                try? cloudSync.sharingStopped(folderID: folder.id)
                ToastCenter.shared.show(.sharingStopped)
            }
        }
    }
}
#endif

extension View {
    /// Asks before leaving a folder someone shares with you.
    func folderLeaveAlert(for folder: Binding<MemoryFolder?>, onLeave: @escaping (MemoryFolder) -> Void) -> some View {
        alert(
            Text("Leave “\(folder.wrappedValue?.name ?? "")”?"),
            isPresented: Binding(get: { folder.wrappedValue != nil }, set: { if !$0 { folder.wrappedValue = nil } }),
            presenting: folder.wrappedValue
        ) { folder in
            Button("Cancel", role: .cancel) {}
            Button("Leave Folder", role: .destructive) { onLeave(folder) }
        } message: { _ in
            Text("Its memories go from your devices and from Spotlight. The person who shared it keeps them.")
        }
    }
}

extension MindropSession {
    /// Leaves a folder someone shares with this account.
    func leave(_ folder: MemoryFolder) {
        Task {
            do {
                try await sharedFolders?.leave(folderID: folder.id)
                ToastCenter.shared.show(.leftSharedFolder)
            } catch {
                ToastCenter.shared.show(.couldNotSave)
            }
        }
    }
}
