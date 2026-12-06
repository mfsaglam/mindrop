import Foundation

/// The palettes of Mindrop's screens and of the Home Screen widget. Cobalt is the brand's
/// and everyone's. The others are a thank-you for Mindrop Supporter and stay off until it
/// ships (`SupporterPerks.isEnabled`). Every theme is dark, as Mindrop's screens are; the
/// widget follows the system's appearance, so each theme also has a light widget.
public enum Theme: String, CaseIterable, Codable, Sendable {
    case cobalt
    case graphite
    case ocean
    case plum
    case amber

    public var palette: ThemePalette {
        switch self {
        case .cobalt:
            ThemePalette(
                gradientStart: 0x263554, background: 0x101522, surface: 0x25324A,
                accent: 0x3456D1, keyword: 0xB9CAFF, folder: 0xE0E8FF,
                widgetLightBottom: 0xF1F4FF, widgetDarkTop: 0x2A3956, widgetDarkBottom: 0x192438
            )
        case .graphite:
            ThemePalette(
                gradientStart: 0x2B2D33, background: 0x0E0F12, surface: 0x24262C,
                accent: 0x3456D1, keyword: 0xB9CAFF, folder: 0xE3E5EA,
                widgetLightBottom: 0xF2F3F5, widgetDarkTop: 0x2E3036, widgetDarkBottom: 0x1C1D21
            )
        case .ocean:
            ThemePalette(
                gradientStart: 0x1C4049, background: 0x08191D, surface: 0x1A3A42,
                accent: 0x0E7480, keyword: 0x9BE4EA, folder: 0xD6F6F8,
                widgetLightBottom: 0xEDF7F8, widgetDarkTop: 0x1F4750, widgetDarkBottom: 0x132D33
            )
        case .plum:
            ThemePalette(
                gradientStart: 0x3B2A55, background: 0x150E21, surface: 0x30244A,
                accent: 0x6E45C9, keyword: 0xD5C4FF, folder: 0xEEE6FF,
                widgetLightBottom: 0xF4F0FC, widgetDarkTop: 0x3D2D5A, widgetDarkBottom: 0x251A38
            )
        case .amber:
            ThemePalette(
                gradientStart: 0x4A3020, background: 0x1B110A, surface: 0x3D281B,
                accent: 0xA8501A, keyword: 0xFFCFA6, folder: 0xFFEBDA,
                widgetLightBottom: 0xFBF2EA, widgetDarkTop: 0x4C3323, widgetDarkBottom: 0x2E1F14
            )
        }
    }
}

/// One theme's colours, in sRGB.
public struct ThemePalette: Hashable, Sendable {
    /// The top-left of the screens' gradient.
    public let gradientStart: ThemeColor
    /// Screens and sheets, and the end of the gradient.
    public let background: ThemeColor
    /// Cards, folder rows and form rows.
    public let surface: ThemeColor
    /// Buttons, switches and the widget's New Memory button. Text on it is white.
    public let accent: ThemeColor
    /// Keywords on dark surfaces. On the light widget, keywords take `accent`.
    public let keyword: ThemeColor
    /// Folder symbols on dark surfaces.
    public let folder: ThemeColor
    /// The light widget's background runs from white to this.
    public let widgetLightTop = ThemeColor(0xFFFFFF)
    public let widgetLightBottom: ThemeColor
    public let widgetDarkTop: ThemeColor
    public let widgetDarkBottom: ThemeColor

    init(
        gradientStart: UInt32, background: UInt32, surface: UInt32,
        accent: UInt32, keyword: UInt32, folder: UInt32,
        widgetLightBottom: UInt32, widgetDarkTop: UInt32, widgetDarkBottom: UInt32
    ) {
        self.gradientStart = ThemeColor(gradientStart)
        self.background = ThemeColor(background)
        self.surface = ThemeColor(surface)
        self.accent = ThemeColor(accent)
        self.keyword = ThemeColor(keyword)
        self.folder = ThemeColor(folder)
        self.widgetLightBottom = ThemeColor(widgetLightBottom)
        self.widgetDarkTop = ThemeColor(widgetDarkTop)
        self.widgetDarkBottom = ThemeColor(widgetDarkBottom)
    }
}

/// An opaque sRGB colour, with the WCAG contrast arithmetic the palettes are checked by.
public struct ThemeColor: Hashable, Sendable {
    public let red: Double
    public let green: Double
    public let blue: Double

    public init(_ hex: UInt32) {
        red = Double((hex >> 16) & 0xFF) / 255
        green = Double((hex >> 8) & 0xFF) / 255
        blue = Double(hex & 0xFF) / 255
    }

    public static let white = ThemeColor(0xFFFFFF)

    /// WCAG 2 relative luminance.
    public var luminance: Double {
        func linear(_ channel: Double) -> Double {
            channel <= 0.04045 ? channel / 12.92 : pow((channel + 0.055) / 1.055, 2.4)
        }
        return 0.2126 * linear(red) + 0.7152 * linear(green) + 0.0722 * linear(blue)
    }

    /// WCAG 2 contrast ratio, 1 to 21.
    public func contrast(with other: ThemeColor) -> Double {
        let lighter = max(luminance, other.luminance)
        let darker = min(luminance, other.luminance)
        return (lighter + 0.05) / (darker + 0.05)
    }
}
