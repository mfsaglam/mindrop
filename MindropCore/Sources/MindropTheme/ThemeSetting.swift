import Foundation

/// The chosen theme, shared by Mindrop and its widget extension through the widget's App
/// Group, and the rule for which theme is drawn.
public enum ThemeSetting {
    public static let defaultsKey = "theme"

    /// Readable by Mindrop and the Home Screen widget.
    public static var defaults: UserDefaults? {
        UserDefaults(suiteName: "group.mfsaglam.Mindrop.widget")
    }

    /// The theme to draw: the one chosen while supporter perks are on, Cobalt otherwise.
    public static func effective(_ chosen: Theme?, isEnabled: Bool = SupporterPerks.isEnabled) -> Theme {
        guard isEnabled else { return .cobalt }
        return chosen ?? .cobalt
    }

    /// The chosen theme in `defaults`; nil when none was chosen or the value is unknown.
    public static func chosen(in defaults: UserDefaults?) -> Theme? {
        defaults?.string(forKey: defaultsKey).flatMap(Theme.init(rawValue:))
    }

    /// Saves the choice; Cobalt, the default, is saved by removing it.
    public static func choose(_ theme: Theme, in defaults: UserDefaults?) {
        if theme == .cobalt {
            defaults?.removeObject(forKey: defaultsKey)
        } else {
            defaults?.set(theme.rawValue, forKey: defaultsKey)
        }
    }

    /// The theme to draw now, as the widget reads it.
    public static var current: Theme {
        effective(chosen(in: defaults))
    }
}
