#if os(iOS)
import MindropCore
import MindropFeatures
import MindropTheme
import SwiftUI
import UIKit

/// Settings → Become a Supporter: who made Mindrop, the one-time purchase, and for a
/// supporter, the theme and icon they can choose. It only draws `SupportModel`.
///
/// Reached only from Settings: Mindrop never opens it by itself (see the brief in
/// `AppStore/monetization-release-prompt.md`).
struct SupportView: View {
    @Bindable var support: SupportModel

    var body: some View {
        ScrollView {
            VStack(spacing: 32) {
                SupportStory(asksForSupport: !support.isSupporter)
                if support.isSupporter {
                    thanks
                }
                // Shown to everyone: seeing them is the best description. Until bought,
                // they are a preview that cannot be chosen.
                ThemeChoice(support: support)
                IconChoice(support: support)
                if !support.isSupporter {
                    purchase
                }
            }
            .frame(maxWidth: ReadableWidth.detail)
            .frame(maxWidth: .infinity)
        }
        .contentMargins(.horizontal, 20, for: .scrollContent)
        .contentMargins(.vertical, 24, for: .scrollContent)
        .memoryScreenBackground()
        .navigationTitle("Mindrop Supporter")
        .inlineNavigationTitle()
        .themeTint()
        .task { if support.product == nil { await support.loadProduct() } }
        .alert("Couldn’t Complete", isPresented: $support.actionFailed) {
            Button("OK") {}
        } message: {
            Text("The App Store couldn’t finish this. Try again in a moment.")
        }
        .alert("No Purchase Found", isPresented: restoreFoundNothing) {
            Button("OK") {}
        } message: {
            Text("This Apple Account hasn’t bought Mindrop Supporter.")
        }
    }

    private var restoreFoundNothing: Binding<Bool> {
        Binding { support.restoreFoundNothing } set: { if !$0 { support.dismissRestoreResult() } }
    }

    // MARK: - Not yet a supporter

    @ViewBuilder
    private var purchase: some View {
        VStack(spacing: 14) {
            if support.isPending {
                VStack(spacing: 4) {
                    Text("Waiting for approval.").font(.headline)
                    Text("You’ll become a supporter as soon as it’s approved.")
                        .font(.subheadline)
                        .foregroundStyle(.secondary)
                }
                .multilineTextAlignment(.center)
            } else if let product = support.product {
                Button {
                    Task { await support.purchase() }
                } label: {
                    Group {
                        if support.activity == .purchasing {
                            ProgressView()
                        } else {
                            Text("Become a Supporter for \(product.displayPrice)")
                        }
                    }
                    .font(.headline)
                    .frame(maxWidth: .infinity)
                }
                .buttonStyle(.borderedProminent)
                .controlSize(.large)
                .disabled(support.activity != .idle)
                Text("A one-time purchase, shared with your family.")
                    .font(.footnote)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
            } else if support.productUnavailable {
                Text("The App Store can’t be reached right now.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
                    .multilineTextAlignment(.center)
                Button("Try Again") { Task { await support.loadProduct() } }
            } else {
                ProgressView()
            }

            Button {
                Task { await support.restore() }
            } label: {
                if support.activity == .restoring {
                    ProgressView()
                } else {
                    Text("Restore Purchase")
                }
            }
            .font(.subheadline)
            .disabled(support.activity != .idle)
        }
    }

    // MARK: - A supporter

    private var thanks: some View {
        HStack(spacing: 14) {
            Image(systemName: "heart.fill")
                .font(.title2)
                .foregroundStyle(.themeKeyword)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 3) {
                Text("You’re a Mindrop Supporter").font(.headline)
                Text("Thank you. It means a lot to us.")
                    .font(.subheadline)
                    .foregroundStyle(.secondary)
            }
            Spacer(minLength: 0)
        }
        .padding(20)
        .memoryCellSurface()
        .accessibilityElement(children: .combine)
    }
}

/// The photo of the two of us and how Mindrop began, signed. The invitation to support is
/// left out once someone has.
private struct SupportStory: View {
    let asksForSupport: Bool
    @Environment(\.mindropTheme) private var theme

    /// Both first names, as written under the story. Names are not translated.
    static let signature = "Gamze & Fatih"

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            photo
            Text("Mindrop started as an idea my wife and I had together: one place for the small things we kept looking for, like a code, a gate number or a Wi‑Fi password, found in a second with Spotlight.")
            if asksForSupport {
                Text("Mindrop is free and stays free. If it helps you, you can support it with a one-time purchase. As thanks, you can pick a theme and an app icon.")
            }
            Text(verbatim: "— \(Self.signature)")
                .font(.body.italic())
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity, alignment: .trailing)
        }
        .fixedSize(horizontal: false, vertical: true)
    }

    /// `SupporterPhoto` in the asset catalog, as a circle in the middle. The placeholder is
    /// only for a Debug build that somehow lacks it.
    private var photo: some View {
        Group {
            if let image = UIImage(named: "SupporterPhoto") {
                Image(uiImage: image)
                    .resizable()
                    .scaledToFill()
                    .accessibilityLabel(Text("A photo of us"))
            } else {
                #if DEBUG
                Circle()
                    .fill(.themeSurface)
                    .overlay {
                        Image(systemName: "person.2.fill")
                            .font(.system(size: 40))
                            .foregroundStyle(.themeKeyword.opacity(0.5))
                    }
                    .accessibilityHidden(true)
                #endif
            }
        }
        .frame(width: Self.photoSize, height: Self.photoSize)
        .clipShape(Circle())
        .overlay { Circle().strokeBorder(.white.opacity(0.12), lineWidth: 1) }
        .background { backdrop }
        .frame(maxWidth: .infinity)
        .padding(.vertical, 8)
    }

    /// Two soft cards in the theme's colours, one leaning out to each side behind the photo.
    private var backdrop: some View {
        ZStack {
            card(LinearGradient(colors: [theme.color(.accent), theme.color(.gradientStart)],
                                startPoint: .topLeading, endPoint: .bottomTrailing),
                 angle: -11, offset: -74)
            card(LinearGradient(colors: [theme.color(.keyword).opacity(0.55), theme.color(.surface)],
                                startPoint: .topTrailing, endPoint: .bottomLeading),
                 angle: 9, offset: 74)
        }
        .accessibilityHidden(true)
    }

    private func card(_ fill: LinearGradient, angle: Double, offset: CGFloat) -> some View {
        RoundedRectangle(cornerRadius: 44, style: .continuous)
            .fill(fill)
            .frame(width: 150, height: 104)
            .rotationEffect(.degrees(angle))
            .offset(x: offset)
            .opacity(0.9)
    }

    /// Small enough to read as a portrait beside the words, not a banner.
    private static let photoSize: CGFloat = 132
}

/// A perk's heading. Before buying, it also says what the perk gives and that it is for
/// supporters, and the choices under it are a preview: drawn faded, locked and not chosen.
private struct PerkSection<Choices: View>: View {
    let title: Text
    let preview: Text
    let isActive: Bool
    @ViewBuilder var choices: Choices

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            VStack(alignment: .leading, spacing: 3) {
                title.font(.title3.weight(.bold))
                if !isActive {
                    preview.font(.subheadline).foregroundStyle(.secondary)
                    Label("Available to supporters.", systemImage: "lock.fill")
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .padding(.top, 2)
                }
            }
            // Not `disabled`: its dimming hides the colours a preview is for. The model
            // ignores a choice before buying anyway.
            choices
                .allowsHitTesting(isActive)
                .accessibilityRespondsToUserInteraction(isActive)
                .opacity(isActive ? 1 : 0.85)
        }
        .frame(maxWidth: .infinity, alignment: .leading)
    }
}

private struct ThemeChoice: View {
    let support: SupportModel

    var body: some View {
        PerkSection(
            title: Text("Theme"),
            preview: Text("Four more colors for Mindrop and its Home Screen widget."),
            isActive: support.perksUnlocked
        ) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 64), spacing: 12)], spacing: 16) {
                ForEach(Theme.allCases, id: \.self) { theme in
                    let isSelected = support.theme == theme
                    Button {
                        support.chooseTheme(theme)
                    } label: {
                        VStack(spacing: 8) {
                            ThemeSwatch(theme: theme, isSelected: isSelected)
                                .overlay(alignment: .bottomTrailing) {
                                    if !support.perksUnlocked && theme != .cobalt { LockBadge() }
                                }
                            Text(theme.displayName)
                                .font(.caption)
                                .foregroundStyle(isSelected ? .primary : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }
}

/// The theme's screen gradient with its accent, as a circle.
private struct ThemeSwatch: View {
    let theme: Theme
    let isSelected: Bool

    var body: some View {
        Circle()
            .fill(LinearGradient(
                colors: [theme.color(.gradientStart), theme.color(.background)],
                startPoint: .topLeading,
                endPoint: .bottomTrailing
            ))
            .overlay {
                Circle()
                    .fill(theme.color(.accent))
                    .frame(width: 18, height: 18)
            }
            .overlay {
                Circle().strokeBorder(.white.opacity(0.18), lineWidth: 1)
            }
            .frame(width: 56, height: 56)
            .padding(4)
            .overlay {
                if isSelected {
                    Circle().strokeBorder(.themeKeyword, lineWidth: 2.5)
                }
            }
            .accessibilityHidden(true)
    }
}

private struct IconChoice: View {
    let support: SupportModel

    var body: some View {
        PerkSection(
            title: Text("App Icon"),
            preview: Text("Five more icons for your Home Screen."),
            isActive: support.perksUnlocked
        ) {
            LazyVGrid(columns: [GridItem(.adaptive(minimum: 72), spacing: 12)], spacing: 16) {
                ForEach(AppIcon.allCases, id: \.self) { icon in
                    let isSelected = support.icon == icon
                    Button {
                        Task { await support.chooseIcon(icon) }
                    } label: {
                        VStack(spacing: 8) {
                            icon.preview
                                .resizable()
                                .frame(width: 60, height: 60)
                                .padding(4)
                                .overlay {
                                    if isSelected {
                                        RoundedRectangle(cornerRadius: 18, style: .continuous)
                                            .strokeBorder(.themeKeyword, lineWidth: 2.5)
                                    }
                                }
                                .overlay(alignment: .bottomTrailing) {
                                    if !support.perksUnlocked && icon != .cobalt { LockBadge() }
                                }
                                .accessibilityHidden(true)
                            Text(icon.displayName)
                                .font(.caption)
                                .foregroundStyle(isSelected ? .primary : .secondary)
                        }
                    }
                    .buttonStyle(.plain)
                    .accessibilityAddTraits(isSelected ? .isSelected : [])
                }
            }
        }
    }
}

/// Marks a theme or icon that only a supporter can choose. Cobalt, everyone's, has none.
private struct LockBadge: View {
    var body: some View {
        Image(systemName: "lock.fill")
            .font(.system(size: 10, weight: .bold))
            .foregroundStyle(.white)
            .frame(width: 22, height: 22)
            .background(Circle().fill(.black.opacity(0.6)))
            .overlay { Circle().strokeBorder(.white.opacity(0.25), lineWidth: 1) }
            .accessibilityHidden(true)
    }
}

extension Theme {
    var displayName: LocalizedStringResource {
        switch self {
        case .cobalt: "Cobalt"
        case .graphite: "Graphite"
        case .ocean: "Ocean"
        case .plum: "Plum"
        case .amber: "Amber"
        }
    }
}

extension AppIcon {
    var displayName: LocalizedStringResource {
        switch self {
        case .cobalt: "Cobalt"
        case .ivory: "Ivory"
        case .graphite: "Graphite"
        case .ocean: "Ocean"
        case .plum: "Plum"
        case .amber: "Amber"
        }
    }

    /// Exported from the `.icon` package with `ictool`; re-export after changing an icon.
    var preview: Image {
        switch self {
        case .cobalt: Image(.iconPreviewCobalt)
        case .ivory: Image(.iconPreviewIvory)
        case .graphite: Image(.iconPreviewGraphite)
        case .ocean: Image(.iconPreviewOcean)
        case .plum: Image(.iconPreviewPlum)
        case .amber: Image(.iconPreviewAmber)
        }
    }
}
#endif
