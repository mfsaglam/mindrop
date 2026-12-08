import Foundation

/// Notices the first launch of a new build. After an update iOS can keep showing the widgets
/// and controls the old extension drew, and their buttons then do nothing; the app asks for
/// fresh ones on that launch.
public enum InstalledBuild {
    static let defaultsKey = "lastLaunchedBuild"

    /// Records `build` as launched and returns true when it differs from the build launched
    /// before it, a first install included.
    public static func recordLaunch(of build: String, in defaults: UserDefaults = .standard) -> Bool {
        guard defaults.string(forKey: defaultsKey) != build else { return false }
        defaults.set(build, forKey: defaultsKey)
        return true
    }
}
