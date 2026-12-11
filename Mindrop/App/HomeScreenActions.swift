import CloudKit
import MindropIntents
import MindropNotifications
import MindropWidgetData
import UIKit
import WidgetKit

final class HomeScreenActionAppDelegate: NSObject, UIApplicationDelegate {
    func application(
        _ application: UIApplication,
        didFinishLaunchingWithOptions launchOptions: [UIApplication.LaunchOptionsKey: Any]? = nil
    ) -> Bool {
        // Before launching ends, so a reminder that launched the app is heard.
        UserNotificationReminders.shared.activate()
        // After an update iOS can keep the old extension's widgets and controls, whose
        // buttons then do nothing: ask for fresh ones on the new build's first launch.
        let build = Bundle.main.object(forInfoDictionaryKey: "CFBundleVersion") as? String ?? ""
        if InstalledBuild.recordLaunch(of: build) {
            WidgetCenter.shared.reloadAllTimelines()
            ControlCenter.shared.reloadAllControls()
        }
        return true
    }

    func application(
        _ application: UIApplication,
        configurationForConnecting connectingSceneSession: UISceneSession,
        options: UIScene.ConnectionOptions
    ) -> UISceneConfiguration {
        let configuration = UISceneConfiguration(name: nil, sessionRole: connectingSceneSession.role)
        if connectingSceneSession.role == .windowApplication {
            configuration.delegateClass = HomeScreenActionSceneDelegate.self
        }
        return configuration
    }
}

final class HomeScreenActionSceneDelegate: NSObject, UIWindowSceneDelegate {
    func scene(
        _ scene: UIScene,
        willConnectTo session: UISceneSession,
        options connectionOptions: UIScene.ConnectionOptions
    ) {
        if let shortcutItem = connectionOptions.shortcutItem {
            handle(shortcutItem)
        }
        if let invitation = connectionOptions.cloudKitShareMetadata {
            SharedFolderInvitation.shared.receive(invitation)
        }
    }

    /// An invitation to a shared folder, tapped while Mindrop is running.
    func windowScene(_ windowScene: UIWindowScene, userDidAcceptCloudKitShareWith cloudKitShareMetadata: CKShare.Metadata) {
        SharedFolderInvitation.shared.receive(cloudKitShareMetadata)
    }

    func windowScene(
        _ windowScene: UIWindowScene,
        performActionFor shortcutItem: UIApplicationShortcutItem,
        completionHandler: @escaping (Bool) -> Void
    ) {
        completionHandler(handle(shortcutItem))
    }

    @discardableResult
    private func handle(_ item: UIApplicationShortcutItem) -> Bool {
        switch item.type {
        case "mfsaglam.Mindrop.newMemory":
            NewMemoryRequest.shared.request(scanning: false)
        case "mfsaglam.Mindrop.scan":
            NewMemoryRequest.shared.request(scanning: true)
        default:
            return false
        }
        return true
    }
}
