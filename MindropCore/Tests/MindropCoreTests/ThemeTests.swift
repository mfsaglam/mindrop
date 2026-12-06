import Foundation
import MindropTheme
import Testing

@Suite("Themes")
struct ThemeTests {
    @Test("Cobalt is the brand's colours, as the asset catalogs held them")
    func cobaltMatchesTheBrand() {
        let palette = Theme.cobalt.palette
        #expect(palette.accent == ThemeColor(0x3456D1))
        #expect(palette.background == ThemeColor(0x101522))
        #expect(palette.gradientStart == ThemeColor(0x263554))
        #expect(palette.surface == ThemeColor(0x25324A))
        #expect(palette.keyword == ThemeColor(0xB9CAFF))
        #expect(palette.folder == ThemeColor(0xE0E8FF))
        #expect(palette.widgetLightTop == ThemeColor.white)
        #expect(palette.widgetLightBottom == ThemeColor(0xF1F4FF))
        #expect(palette.widgetDarkTop == ThemeColor(0x2A3956))
        #expect(palette.widgetDarkBottom == ThemeColor(0x192438))
    }

    @Test("Contrast is computed as WCAG 2 defines it")
    func contrastArithmetic() {
        #expect(abs(ThemeColor(0x000000).contrast(with: .white) - 21) < 0.001)
        #expect(ThemeColor(0x3456D1).contrast(with: .white) == ThemeColor.white.contrast(with: ThemeColor(0x3456D1)))
    }

    @Test("White text on every accent meets AA", arguments: Theme.allCases)
    func buttonsAreReadable(theme: Theme) {
        #expect(ThemeColor.white.contrast(with: theme.palette.accent) >= 4.5)
    }

    @Test("Keywords and folder symbols stand out on every surface", arguments: Theme.allCases)
    func keywordsAreReadable(theme: Theme) {
        let palette = theme.palette
        for surface in [palette.surface, palette.background, palette.gradientStart] {
            #expect(palette.keyword.contrast(with: surface) >= 7)
            #expect(palette.folder.contrast(with: surface) >= 7)
        }
    }

    @Test("Text on cards meets AA, including secondary text", arguments: Theme.allCases)
    func cardTextIsReadable(theme: Theme) {
        let surface = theme.palette.surface
        #expect(ThemeColor.white.contrast(with: surface) >= 7)
        // Secondary text is white at about 60% over the card.
        let secondary = ThemeColor(blending: .white, over: surface, opacity: 0.6)
        #expect(secondary.contrast(with: surface) >= 4.5)
    }

    @Test("Switches and buttons are told apart from the screen", arguments: Theme.allCases)
    func controlsStandOut(theme: Theme) {
        // Cobalt itself sits just under 3:1; no theme may be fainter than the brand.
        let cobalt = Theme.cobalt.palette
        let brand = cobalt.accent.contrast(with: cobalt.background)
        #expect(theme.palette.accent.contrast(with: theme.palette.background) >= brand)
    }

    @Test("Keywords on the widget are readable in light and dark", arguments: Theme.allCases)
    func widgetIsReadable(theme: Theme) {
        let palette = theme.palette
        for background in [palette.widgetLightTop, palette.widgetLightBottom] {
            #expect(palette.accent.contrast(with: background) >= 4.5)
        }
        for background in [palette.widgetDarkTop, palette.widgetDarkBottom] {
            #expect(palette.keyword.contrast(with: background) >= 4.5)
            #expect(ThemeColor.white.contrast(with: background) >= 7)
        }
    }

    @Test("Themes stay off: everyone gets Cobalt, whatever was chosen")
    func offMeansCobalt() {
        #expect(ThemeSetting.effective(.plum, isEnabled: false) == .cobalt)
        #expect(ThemeSetting.effective(nil, isEnabled: false) == .cobalt)
    }

    @Test("With themes on, the chosen one is drawn, and Cobalt when none was chosen")
    func onMeansChosen() {
        #expect(ThemeSetting.effective(.ocean, isEnabled: true) == .ocean)
        #expect(ThemeSetting.effective(nil, isEnabled: true) == .cobalt)
    }

    @Test("The choice is read back from defaults, and an unknown value is no choice")
    func readsTheChoice() throws {
        let suite = "ThemeTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        #expect(ThemeSetting.chosen(in: defaults) == nil)
        defaults.set(Theme.amber.rawValue, forKey: ThemeSetting.defaultsKey)
        #expect(ThemeSetting.chosen(in: defaults) == .amber)
        defaults.set("sunset", forKey: ThemeSetting.defaultsKey)
        #expect(ThemeSetting.chosen(in: defaults) == nil)
    }

    @Test("Choosing saves the theme, and choosing Cobalt clears it")
    func savesTheChoice() throws {
        let suite = "ThemeTests-\(UUID().uuidString)"
        let defaults = try #require(UserDefaults(suiteName: suite))
        defer { defaults.removePersistentDomain(forName: suite) }

        ThemeSetting.choose(.plum, in: defaults)
        #expect(ThemeSetting.chosen(in: defaults) == .plum)
        ThemeSetting.choose(.cobalt, in: defaults)
        #expect(defaults.object(forKey: ThemeSetting.defaultsKey) == nil)
    }
}

private extension ThemeColor {
    init(blending top: ThemeColor, over bottom: ThemeColor, opacity: Double) {
        func channel(_ a: Double, _ b: Double) -> UInt32 { UInt32((a * opacity + b * (1 - opacity)) * 255 + 0.5) }
        self.init(
            channel(top.red, bottom.red) << 16 | channel(top.green, bottom.green) << 8 | channel(top.blue, bottom.blue)
        )
    }
}
