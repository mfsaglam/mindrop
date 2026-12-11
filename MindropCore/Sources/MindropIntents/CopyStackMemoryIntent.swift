#if os(iOS)
import AppIntents
import MindropWidgetData
import UIKit

/// The copy button on a Stack widget's memory: puts its value on the clipboard without
/// opening Mindrop. Runs in the widget's extension and reads the value from the widget's
/// own copy of the Stack (`StackWidgetSnapshot`), which never holds a sensitive memory.
/// It leaves a `StackWidgetCopyMark`, so the widget, drawn again after the intent, shows
/// a checkmark on the memory for a moment. Kept out of Shortcuts and Siri.
public struct CopyStackMemoryIntent: AppIntent {
    public static let title: LocalizedStringResource = "Copy Memory"
    public static let isDiscoverable = false

    @Parameter(title: "Memory")
    public var memoryID: String

    public init() {}

    public init(memoryID: UUID) {
        self.memoryID = memoryID.uuidString
    }

    @MainActor
    public func perform() async throws -> some IntentResult {
        guard let id = UUID(uuidString: memoryID),
              let value = StackWidgetSnapshot.read(from: StackWidgetSnapshot.fileURL)?
                .copyableValue(for: id, at: .now)
        else { return .result() }
        UIPasteboard.general.string = value
        try? StackWidgetCopyMark(id: id, copiedAt: .now).write(to: StackWidgetCopyMark.fileURL)
        return .result()
    }
}
#endif
