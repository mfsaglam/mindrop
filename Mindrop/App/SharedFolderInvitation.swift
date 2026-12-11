import CloudKit

/// Hands an invitation to someone's shared folder, opened from Messages or Mail, to the
/// session. One that arrives before the library has loaded waits for it.
@MainActor
final class SharedFolderInvitation {
    static let shared = SharedFolderInvitation()

    private var waiting: [CKShare.Metadata] = []

    var onAccept: ((CKShare.Metadata) -> Void)? {
        didSet {
            guard let onAccept else { return }
            let pending = waiting
            waiting = []
            pending.forEach(onAccept)
        }
    }

    func receive(_ metadata: CKShare.Metadata) {
        if let onAccept { onAccept(metadata) } else { waiting.append(metadata) }
    }
}
