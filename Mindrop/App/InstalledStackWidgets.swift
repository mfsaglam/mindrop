#if os(iOS)
import MindropWidgetData
import WidgetKit

/// The sizes of the Stack widgets on the Home Screen, so the Stack's preview starts at the
/// size the person actually uses. WidgetKit says which sizes are there, not which page.
enum InstalledStackWidgets {
    static func sizes() async -> Set<StackWidgetSize> {
        guard let widgets = try? await WidgetCenter.shared.currentConfigurations() else { return [] }
        return Set(widgets.lazy
            .filter { $0.kind == StackWidgetSnapshot.homeScreenKind }
            .map { StackWidgetSize($0.family) })
    }
}
#endif
