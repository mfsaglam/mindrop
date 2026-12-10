import SwiftUI

/// A short message that drops from the top of the screen after an action: what happened,
/// sometimes where to look next. Gone after a few seconds or a tap.
struct Toast: Identifiable {
    enum Style {
        /// Something was added, saved or brought back: a light green tone.
        case success
        /// Something was taken away or moved, as asked: the theme's own colours.
        case info
        /// The action failed: a light red tone, and it stays a little longer.
        case failure
    }

    let id = UUID()
    let style: Style
    let symbol: String
    /// Already localised: a title can carry a folder or memory name.
    let title: String
    let message: String?

    init(_ style: Style, symbol: String, title: String, message: String? = nil) {
        self.style = style
        self.symbol = symbol
        self.title = title
        self.message = message
    }

    /// What VoiceOver reads, since the toast itself is not focusable.
    var announcement: String {
        [title, message].compactMap(\.self).joined(separator: ". ")
    }

    var duration: Duration { style == .failure ? .seconds(4) : .seconds(3) }
}

// MARK: - The messages

extension Toast {
    /// An iPhone with a card at the bottom of its screen: the Lock Screen's Live Activity.
    static let liveActivitySymbol = "platter.filled.bottom.iphone"

    static var couldNotSave: Toast {
        Toast(.failure, symbol: "exclamationmark.triangle.fill",
              title: String(localized: "Couldn’t save"), message: String(localized: "Please try again."))
    }

    static var liveActivityAdded: Toast {
        Toast(.success, symbol: liveActivitySymbol,
              title: String(localized: "Added as a Live Activity"),
              message: String(localized: "See it on the Lock Screen and in the Dynamic Island."))
    }

    static var liveActivityRemoved: Toast {
        Toast(.info, symbol: liveActivitySymbol, title: String(localized: "Live Activity removed"))
    }

    static var addedToStack: Toast {
        Toast(.success, symbol: "square.stack", title: String(localized: "Added to the Stack"))
    }

    static var removedFromStack: Toast {
        Toast(.info, symbol: "square.stack", title: String(localized: "Removed from the Stack"))
    }

    static func moved(to folder: String) -> Toast {
        Toast(.success, symbol: "folder", title: String(localized: "Moved to \(folder)"))
    }

    /// A new expiry: "Expires tomorrow", "Expires in 1 week".
    static func expires(_ date: Date) -> Toast {
        let when = date.formatted(.relative(presentation: .named))
        return Toast(.success, symbol: "timer", title: String(localized: "Expires \(when)"))
    }

    static var keptForever: Toast {
        Toast(.success, symbol: "infinity", title: String(localized: "Kept forever"))
    }

    static var recovered: Toast {
        Toast(.success, symbol: "arrow.uturn.backward", title: String(localized: "Recovered"))
    }

    static var previousValueRestored: Toast {
        Toast(.success, symbol: "arrow.uturn.backward", title: String(localized: "Previous value restored"))
    }

    static var movedToRecentlyDeleted: Toast {
        Toast(.info, symbol: "trash", title: String(localized: "Moved to Recently Deleted"),
              message: String(localized: "Deleted for good after 30 days."))
    }

    static var folderDeleted: Toast {
        Toast(.info, symbol: "folder.badge.minus", title: String(localized: "Folder deleted"),
              message: String(localized: "Its memories are in Recently Deleted."))
    }

    static var folderCreated: Toast {
        Toast(.success, symbol: "folder.badge.plus", title: String(localized: "Folder created"))
    }

    static var folderRenamed: Toast {
        Toast(.success, symbol: "folder", title: String(localized: "Folder renamed"))
    }

    static var deletedForGood: Toast {
        Toast(.info, symbol: "trash", title: String(localized: "Deleted for good"))
    }

    static func joinedSharedFolder(_ name: String?) -> Toast {
        Toast(.success, symbol: "person.2.fill",
              title: name.map { String(localized: "Joined \($0)") } ?? String(localized: "Joined the shared folder"),
              message: String(localized: "Its memories show up in Spotlight too."))
    }

    static var sharedFolderNeedsSync: Toast {
        Toast(.failure, symbol: "icloud.slash", title: String(localized: "Turn on iCloud Sync"),
              message: String(localized: "Shared folders come through iCloud. Turn it on in Settings, then open the invitation again."))
    }

    static var couldNotJoinSharedFolder: Toast {
        Toast(.failure, symbol: "exclamationmark.triangle.fill", title: String(localized: "Couldn’t join the folder"),
              message: String(localized: "Check that you’re signed in to iCloud, then try again."))
    }

    static var leftSharedFolder: Toast {
        Toast(.info, symbol: "person.2.slash", title: String(localized: "Left the shared folder"))
    }

    static var sharingStopped: Toast {
        Toast(.info, symbol: "person.2.slash", title: String(localized: "Folder no longer shared"),
              message: String(localized: "Its memories stay here."))
    }

    static var recentlyDeletedEmptied: Toast {
        Toast(.success, symbol: "trash.slash", title: String(localized: "Recently Deleted is empty"),
              message: String(localized: "Deleted for good on all your devices."))
    }
}

// MARK: - Showing them

/// The one toast on screen. Views raise toasts here; `toastHost` at the root draws them.
@MainActor
@Observable
final class ToastCenter {
    static let shared = ToastCenter()

    private(set) var current: Toast?

    /// Replaces any toast on screen, so the latest action is the one described.
    func show(_ toast: Toast) {
        current = toast
        AccessibilityNotification.Announcement(toast.announcement).post()
    }

    func dismiss(_ id: Toast.ID? = nil) {
        guard id == nil || current?.id == id else { return }
        current = nil
    }
}

extension EnvironmentValues {
    @Entry var toasts: ToastCenter = .shared
}

extension View {
    /// Draws the toasts raised anywhere below: from the top, with a haptic for their kind.
    func toastHost(_ center: ToastCenter = .shared) -> some View {
        modifier(ToastHost(center: center))
    }

    /// Shows "Couldn’t save" as a toast whenever `failed` turns true, then clears it.
    func failureToast(_ failed: Binding<Bool>) -> some View {
        onChange(of: failed.wrappedValue) { _, isFailed in
            guard isFailed else { return }
            ToastCenter.shared.show(.couldNotSave)
            failed.wrappedValue = false
        }
    }
}

private struct ToastHost: ViewModifier {
    let center: ToastCenter
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    func body(content: Content) -> some View {
        content
            .overlay(alignment: .top) {
                if let toast = center.current {
                    ToastView(toast: toast)
                        .id(toast.id)
                        .transition(reduceMotion ? .opacity : .move(edge: .top).combined(with: .opacity))
                        .onTapGesture { center.dismiss(toast.id) }
                }
            }
            .animation(reduceMotion ? .easeInOut(duration: 0.2) : .spring(duration: 0.4, bounce: 0.2), value: center.current?.id)
            .sensoryFeedback(trigger: center.current?.id) { _, id in
                guard id != nil, let style = center.current?.style else { return nil }
                return switch style {
                case .success: .success
                case .info: .impact(weight: .light)
                case .failure: .error
                }
            }
            .task(id: center.current?.id) {
                guard let toast = center.current else { return }
                try? await Task.sleep(for: toast.duration)
                guard !Task.isCancelled else { return }
                center.dismiss(toast.id)
            }
    }
}

/// The theme's surface, tinted green for success and red for a failure, the symbol in the
/// same colour.
private struct ToastView: View {
    let toast: Toast

    private var tone: Color? {
        switch toast.style {
        case .success: .green
        case .failure: .red
        case .info: nil
        }
    }

    var body: some View {
        let shape = RoundedRectangle(cornerRadius: 24)
        HStack(spacing: 12) {
            Image(systemName: toast.symbol)
                .font(.title3.weight(.semibold))
                .foregroundStyle(tone.map(AnyShapeStyle.init) ?? AnyShapeStyle(.themeAccent))
                .frame(width: 28)
            VStack(alignment: .leading, spacing: 2) {
                Text(verbatim: toast.title)
                    .font(.subheadline.weight(.semibold))
                if let message = toast.message {
                    Text(verbatim: message)
                        .font(.footnote)
                        .foregroundStyle(.secondary)
                        .fixedSize(horizontal: false, vertical: true)
                }
            }
            Spacer(minLength: 0)
        }
        .padding(.horizontal, 18)
        .padding(.vertical, 12)
        // Opaque, not glass: the screen below would show through the words.
        .background {
            shape.fill(.themeBackground)
            shape.fill(.themeSurface)
            if let tone { shape.fill(tone.opacity(0.16)) }
        }
        .overlay { shape.strokeBorder((tone ?? .white).opacity(tone == nil ? 0.08 : 0.35), lineWidth: 0.75) }
        .shadow(color: .black.opacity(0.3), radius: 16, y: 6)
        .padding(.horizontal, 16)
        .padding(.top, 4)
        .accessibilityHidden(true)
    }
}
