#if os(macOS)
import AppKit
import MindropCore
import MindropDomain
import MindropEntities
import MindropIntents
import MindropNotifications
import MindropSpotlight

final class MacServices: NSObject, NSApplicationDelegate {
    func applicationWillFinishLaunching(_ notification: Notification) {
        // Before launching ends, so a reminder that launched the app is heard.
        UserNotificationReminders.shared.activate()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        MenuBarController.shared.install()
        // Control Center, Shortcuts and Siri's New Memory: the panel, ready for typing.
        NewMemoryRequest.shared.handleMacRequests { MenuBarController.shared.showCapture() }
        // A Spotlight result opened through its app entity: like the activity below.
        MemoryOpenRequest.shared.handle { destination in
            switch destination {
            case .memory(let id): MenuBarController.shared.open(memoryID: id)
            case .search: MenuBarController.shared.show(from: .shortcut)
            }
        }
        NSApp.servicesProvider = self
        NSUpdateDynamicServices()
        DistributedNotificationCenter.default().addObserver(
            self, selector: #selector(importSharedMemories), name: MacShareInbox.didSave,
            object: nil, suspensionBehavior: .deliverImmediately
        )
    }

    /// Opening Mindrop again, from Finder or Launchpad, while it already runs.
    func applicationShouldHandleReopen(_ sender: NSApplication, hasVisibleWindows flag: Bool) -> Bool {
        MenuBarController.shared.show(from: .shortcut)
        return false
    }

    /// A Spotlight result: the memory in the panel, ready to copy. "Search in Mindrop"
    /// opens the panel; it has no search of its own yet.
    func application(
        _ application: NSApplication,
        continue userActivity: NSUserActivity,
        restorationHandler: @escaping ([any NSUserActivityRestoring]) -> Void
    ) -> Bool {
        let destination = SpotlightRouter.destination(activityType: userActivity.activityType, userInfo: userActivity.userInfo)
        SpotlightEventLog.shared?.add(MindropSession.logLine(for: destination))
        switch destination {
        case .memory(let id, _):
            MenuBarController.shared.open(memoryID: id)
            return true
        case .search:
            MenuBarController.shared.show(from: .shortcut)
            return true
        case nil:
            return false
        }
    }

    @objc private func importSharedMemories(_ notification: Notification) {
        MindropSession.shared.importMacShares()
    }

    @objc(saveSelection:userData:error:)
    func saveSelection(
        _ pasteboard: NSPasteboard,
        userData: String?,
        error: AutoreleasingUnsafeMutablePointer<NSString?>
    ) {
        let details = MemoryNormalizer.normalizeValue(pasteboard.string(forType: .string) ?? "")
        guard !details.isEmpty else {
            error.pointee = String(localized: "Select some text to save in Mindrop.") as NSString
            return
        }
        MenuBarController.shared.showCapture(value: details)
    }
}
#endif
