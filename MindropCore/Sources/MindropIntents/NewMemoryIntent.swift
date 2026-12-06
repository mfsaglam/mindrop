import AppIntents
import Observation

/// Opens Mindrop on a blank editor. Behind the Control Center control, the Action button
/// and Siri ("New memory in Mindrop").
///
/// In a package of its own because the control's widget extension must contain the intent
/// too, and the share extensions, which link `MindropCore`, must not offer it.
public struct NewMemoryIntent: AppIntent {
    public static let title: LocalizedStringResource = "New Memory"
    public static let description = IntentDescription("Open Mindrop to start a new memory.")
    #if os(macOS)
    @available(macOS 26.0, *)
    public static let supportedModes: IntentModes = .foreground
    #else
    /// Always runs in the app, even when started from the control's extension.
    public static let openAppWhenRun = true
    #endif

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        NewMemoryRequest.shared.request(scanning: false)
        return .result()
    }
}

/// The plus on the Stack widget: a blank editor with Show in Stack already on, since the
/// person asked for it from the Stack. Kept out of Shortcuts and Siri, which have New Memory;
/// it reuses that one's title and description, already translated.
#if os(iOS)
public struct NewStackMemoryIntent: AppIntent {
    public static let title: LocalizedStringResource = "New Memory"
    public static let description = IntentDescription("Open Mindrop to start a new memory.")
    public static let isDiscoverable = false
    /// Always runs in the app, even when started from the widget's extension.
    public static let openAppWhenRun = true

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        NewMemoryRequest.shared.request(scanning: false, addingToStack: true)
        return .result()
    }
}
#endif

/// Opens Mindrop on the camera, to scan a value: a router sticker, a parking ticket, a
/// Wi-Fi QR code. The editor follows, waiting for the keyword. Behind the Scan control, the
/// Action button and Siri ("Scan with Mindrop").
#if os(iOS)
public struct ScanValueIntent: AppIntent {
    public static let title: LocalizedStringResource = "Scan with Mindrop"
    public static let description = IntentDescription("Open Mindrop’s camera to scan text or a QR code.")
    /// Always runs in the app, even when started from the control's extension.
    public static let openAppWhenRun = true

    public init() {}

    @MainActor
    public func perform() async throws -> some IntentResult {
        NewMemoryRequest.shared.request(scanning: true)
        return .result()
    }
}
#endif

/// Carries a request for the editor from an intent to the UI. The intent can run before the
/// list is on screen, so it leaves a flag rather than calling into a view.
@MainActor
@Observable
public final class NewMemoryRequest {
    public static let shared = NewMemoryRequest()

    public var isPending = false
    /// The request came from Scan, so the editor opens on the camera.
    public private(set) var scans = false
    /// The request came from the Stack widget, so Show in Stack starts on.
    public private(set) var addsToStack = false
    #if os(macOS)
    @ObservationIgnored private var macHandler: (() -> Void)?
    #endif

    package init() {}

    public func request(scanning: Bool, addingToStack: Bool = false) {
        #if os(macOS)
        if let macHandler {
            macHandler()
            return
        }
        #endif
        scans = scanning
        addsToStack = addingToStack
        isPending = true
    }

    #if os(macOS)
    public func handleMacRequests(with handler: @escaping () -> Void) {
        macHandler = handler
        if isPending {
            isPending = false
            handler()
        }
    }
    #endif
}

/// Lets the app's and the extension's App Intents metadata include the intent defined here.
public struct MindropIntentsPackage: AppIntentsPackage {}
