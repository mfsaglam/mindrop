#if !os(watchOS)
import AppIntents
import Foundation
import MindropCore
import MindropDomain

/// "What's my gate in Mindrop": Siri says the value, and Shortcuts gets it as text for the
/// next action. A sensitive memory is never said aloud: Mindrop opens on it, to unlock,
/// where the app can come forward; elsewhere (CarPlay, a HomePod) Siri only says it is hidden.
@available(iOS 26.0, macOS 26.0, *)
public struct ReadMemoryIntent: AppIntent {
    public static let title: LocalizedStringResource = "Get Memory"
    public static let description = IntentDescription("Get what a memory holds, or hear it from Siri.")
    /// Answers without opening the app; only a sensitive memory brings it forward.
    public static var supportedModes: IntentModes { [.background, .foreground(.dynamic)] }

    @Parameter(title: "Memory", requestValueDialog: "Which memory?")
    public var memory: MemoryEntity

    public static var parameterSummary: some ParameterSummary {
        Summary("Get \(\.$memory)")
    }

    public init() {}

    public init(memory: MemoryEntity) {
        self.memory = memory
    }

    public func perform() async throws -> some IntentResult & ReturnsValue<String?> & ProvidesDialog {
        guard let stored = await MemoryEntityLibrary.shared.memory(id: memory.id) else {
            throw ReadMemoryError.notFound
        }
        let name = stored.name
        switch SiriMemoryLookup.reading(of: stored) {
        case .value(let value):
            return .result(value: value, dialog: "\(value)")
        case .hidden:
            guard systemContext.currentMode.canContinueInForeground else {
                return .result(value: nil, dialog: "“\(name)” is sensitive. Open Mindrop to see it.")
            }
            // The one irreversible step, done last: bring Mindrop forward on the memory.
            try await continueInForeground("“\(name)” is sensitive. Open it in Mindrop?", alwaysConfirm: false)
            await MainActor.run { MemoryOpenRequest.shared.request(.memory(stored.id)) }
            return .result(value: nil, dialog: "Unlock Mindrop to see “\(name)”.")
        }
    }
}

enum ReadMemoryError: Error, CustomLocalizedStringResourceConvertible {
    case notFound

    var localizedStringResource: LocalizedStringResource {
        switch self {
        case .notFound: "That memory is no longer in Mindrop."
        }
    }
}
#endif
