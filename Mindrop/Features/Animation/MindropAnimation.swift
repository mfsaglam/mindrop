import Lottie
import MindropTheme
import SwiftUI

/// One of Mindrop's Lottie animations (`Resources/Animations`, made in `Design/lottie`).
/// Plays once when it appears (a waiting animation loops instead), in the theme's colours;
/// with Reduce Motion it shows only one still pose. Its strokes and fills are named `accent`
/// (the subject: card, cursor, magnifier) or `neutral` (the setting: box, lid, empty cards),
/// and are painted here, so one file serves every theme.
struct MindropAnimation: View {
    /// The file's name, without `.json`.
    let name: String
    /// The frame shown with Reduce Motion: the animation's settled pose.
    let stillFrame: AnimationFrameTime
    var size: CGFloat = 120
    /// Plays round and round, for as long as something is in progress.
    var loops = false

    @Environment(\.mindropTheme) private var theme
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    var body: some View {
        LottieView(animation: .named(name, bundle: .main))
            .configuration(LottieConfiguration(renderingEngine: .coreAnimation))
            .playbackMode(reduceMotion ? .paused(at: .frame(stillFrame)) : .playing(.fromProgress(0, toProgress: 1, loopMode: loops ? .loop : .playOnce)))
            .valueProvider(ColorValueProvider(Self.color(theme.palette.keyword)), for: AnimationKeypath(keypath: "**.accent.Color"))
            .valueProvider(ColorValueProvider(Self.neutral), for: AnimationKeypath(keypath: "**.neutral.Color"))
            .resizable()
            .frame(width: size, height: size)
            .accessibilityHidden(true)
    }

    /// The setting's grey: the system's dark grey, the same in every theme.
    private static let neutral = LottieColor(r: 0x8E / 255, g: 0x8E / 255, b: 0x93 / 255, a: 1)

    private static func color(_ color: ThemeColor) -> LottieColor {
        LottieColor(r: color.red, g: color.green, b: color.blue, a: 1)
    }
}
