#if os(macOS)
import ServiceManagement

/// Opening Mindrop when the Mac starts, so the menu bar icon, the shortcut and iCloud sync
/// are there without opening it by hand. macOS asks nothing; it lists Mindrop under Login
/// Items in System Settings, where the user can turn it off too.
enum LaunchAtLogin {
    static var isEnabled: Bool {
        SMAppService.mainApp.status == .enabled
    }

    static func setEnabled(_ enabled: Bool) throws {
        if enabled {
            try SMAppService.mainApp.register()
        } else {
            try SMAppService.mainApp.unregister()
        }
    }
}
#endif
