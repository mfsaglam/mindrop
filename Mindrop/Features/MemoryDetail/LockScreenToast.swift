import SwiftUI

/// A short message from the top of the detail screen after the Lock Screen button: where
/// the memory now shows, or that it was taken off.
enum LockScreenToast: Equatable {
    case added
    case removed

    var title: LocalizedStringKey {
        switch self {
        case .added: "Added to the Lock Screen"
        case .removed: "Removed from the Lock Screen"
        }
    }

    var message: LocalizedStringKey? {
        switch self {
        case .added: "See it on the Lock Screen and in the Dynamic Island."
        case .removed: nil
        }
    }

    /// What VoiceOver reads, since the toast itself is not focusable.
    var announcement: String {
        switch self {
        case .added: String(localized: "Added to the Lock Screen. See it on the Lock Screen and in the Dynamic Island.")
        case .removed: String(localized: "Removed from the Lock Screen")
        }
    }
}

/// A glass capsule with the Lock Screen symbol, the title and an optional line below.
struct LockScreenToastView: View {
    let toast: LockScreenToast
    let symbol: String
    let tint: Color

    var body: some View {
        HStack(spacing: 12) {
            Image(systemName: symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(toast == .added ? tint : .secondary)
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(toast.title)
                    .font(.subheadline.weight(.semibold))
                if let message = toast.message {
                    Text(message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        // Opaque, not glass: the title and value below would show through the words. The
        // theme's surface over its background, like the cards.
        .background {
            RoundedRectangle(cornerRadius: 24).fill(.themeBackground)
            RoundedRectangle(cornerRadius: 24).fill(.themeSurface)
        }
        .overlay { RoundedRectangle(cornerRadius: 24).strokeBorder(.separator, lineWidth: 0.5) }
        .shadow(color: .black.opacity(0.3), radius: 16, y: 6)
        .padding(.horizontal, 16)
        .accessibilityHidden(true)
    }
}
