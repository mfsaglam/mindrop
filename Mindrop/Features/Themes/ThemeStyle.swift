import MindropTheme
import SwiftUI

nonisolated extension EnvironmentValues {
    /// The theme Mindrop's screens and the Home Screen widget draw. The app's root sets it
    /// from `ThemeSetting`; the widget sets it from its timeline entry. Cobalt elsewhere.
    @Entry var mindropTheme: Theme = .cobalt
}

/// A colour of the current theme, by what it is for. Mindrop's screens are always dark;
/// the widget follows the system, so a role can differ by appearance.
nonisolated enum ThemeRole {
    case gradientStart
    case background
    case surface
    case accent
    /// Keywords: the theme's light keyword on dark surfaces, its accent on light ones.
    case keyword
    /// Folder symbols: light on dark surfaces, the accent on light ones.
    case folder
    case widgetTop
    case widgetBottom
}

nonisolated extension Theme {
    func color(_ role: ThemeRole, in scheme: ColorScheme = .dark) -> Color {
        let palette = palette
        let dark = scheme == .dark
        let value: ThemeColor = switch role {
        case .gradientStart: palette.gradientStart
        case .background: palette.background
        case .surface: palette.surface
        case .accent: palette.accent
        case .keyword: dark ? palette.keyword : palette.accent
        case .folder: dark ? palette.folder : palette.accent
        case .widgetTop: dark ? palette.widgetDarkTop : palette.widgetLightTop
        case .widgetBottom: dark ? palette.widgetDarkBottom : palette.widgetLightBottom
        }
        return Color(value)
    }
}

nonisolated extension Color {
    init(_ color: ThemeColor) {
        self.init(.sRGB, red: color.red, green: color.green, blue: color.blue)
    }
}

/// A theme colour as a shape style, read from the environment where it is drawn, so a view
/// needs no theme of its own: `.foregroundStyle(.themeAccent)`.
nonisolated struct ThemeStyle: ShapeStyle {
    let role: ThemeRole

    func resolve(in environment: EnvironmentValues) -> Color.Resolved {
        environment.mindropTheme.color(role, in: environment.colorScheme).resolve(in: environment)
    }
}

nonisolated extension ShapeStyle where Self == ThemeStyle {
    static var themeBackground: ThemeStyle { ThemeStyle(role: .background) }
    static var themeSurface: ThemeStyle { ThemeStyle(role: .surface) }
    static var themeAccent: ThemeStyle { ThemeStyle(role: .accent) }
    static var themeKeyword: ThemeStyle { ThemeStyle(role: .keyword) }
    static var themeFolder: ThemeStyle { ThemeStyle(role: .folder) }
}

extension View {
    /// Tints switches, pickers and buttons with the theme's accent.
    func themeTint() -> some View {
        tint(ThemeStyle(role: .accent))
    }
}
