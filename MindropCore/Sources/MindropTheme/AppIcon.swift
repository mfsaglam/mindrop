import Foundation

/// Mindrop's app icons on iPhone and iPad. Cobalt is the primary icon and everyone's; the
/// others are a thank-you for Mindrop Supporter and stay off until it ships
/// (`SupporterPerks.isEnabled`). Each is a `mindrop_icon_<name>.icon` package in
/// `Mindrop/Resources`, the same artwork as the primary icon in other colours, and is listed
/// in the iOS target's `ASSETCATALOG_COMPILER_ALTERNATE_APPICON_NAMES`.
public enum AppIcon: String, CaseIterable, Sendable {
    case cobalt
    case ivory
    case graphite
    case ocean
    case plum
    case amber

    /// The name `setAlternateIconName(_:)` takes; nil for the primary icon.
    public var alternateIconName: String? {
        self == .cobalt ? nil : "mindrop_icon_\(rawValue)"
    }

    /// The icon the system reports by its alternate name; an unknown name, such as one a
    /// later version removed, reads as the primary icon.
    public init(alternateIconName: String?) {
        self = Self.allCases.first { $0.alternateIconName == alternateIconName } ?? .cobalt
    }
}

/// The switch for what Mindrop Supporter brings: themes and app icons.
public enum SupporterPerks {
    /// Off until Mindrop Supporter ships: every screen and widget draws Cobalt and there is
    /// no icon to choose. Debug builds turn it on so themes and icons can be reviewed;
    /// release builds, TestFlight included, never show them.
    public static var isEnabled: Bool {
        #if DEBUG
        true
        #else
        false
        #endif
    }
}
