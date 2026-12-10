#if os(iOS) || os(macOS)
import MindropCore
import MindropDomain
import SwiftUI

/// Sensitive and Keep, in one section: most memories use neither. Shared by the app's
/// editor and the share sheet's save form, so both offer the same choices in the same
/// words.
///
/// The footer says what Spotlight will show: the line itself once there are details, and
/// that anyone using this device may see it, next to the switch that prevents it. A
/// sensitive memory is shown by its keyword alone, so the footer asks for one.
public struct MemoryOptionsSection: View {
    let keyword: String
    let value: String
    let aliases: [String]
    @Binding var isSensitive: Bool
    @Binding var option: MemoryLifetime.Option
    @Binding var date: Date
    /// The earliest date the picker allows: now for a new memory, or an existing expiry
    /// that has already passed, so editing an expired memory does not move it.
    let earliestDate: Date
    let sensitiveToggleTint: Color?
    /// The memory is, or will be, in a shared folder, where it cannot be sensitive.
    let isInSharedFolder: Bool

    public init(
        keyword: String,
        value: String,
        aliases: [String] = [],
        isSensitive: Binding<Bool>,
        option: Binding<MemoryLifetime.Option>,
        date: Binding<Date>,
        earliestDate: Date = .now,
        sensitiveToggleTint: Color? = nil,
        isInSharedFolder: Bool = false
    ) {
        self.keyword = keyword
        self.value = value
        self.aliases = aliases
        _isSensitive = isSensitive
        _option = option
        _date = date
        self.earliestDate = earliestDate
        self.sensitiveToggleTint = sensitiveToggleTint
        self.isInSharedFolder = isInSharedFolder
    }

    /// The line Spotlight will show, as it is built for the index. Nil until there are
    /// details, and while the keyword is too short to save. Without a keyword it is the
    /// value alone.
    private var spotlightLine: String? {
        guard let fields = try? MemoryNormalizer.validate(keyword: keyword, value: value) else { return nil }
        var draft = Memory(keyword: fields.keyword, value: fields.value, createdAt: .now, updatedAt: .now)
        draft.aliases = (try? MemoryAliases.validate(aliases, keyword: fields.keyword)) ?? []
        return SpotlightAttributesFactory.make(for: draft).displayName
    }

    private var hasKeyword: Bool { !MemoryNormalizer.normalizeKeyword(keyword).isEmpty }

    public var body: some View {
        Section {
            Toggle(isOn: $isSensitive) {
                Label {
                    localized("Sensitive")
                } icon: {
                    Image(systemName: "eye.slash.fill")
                }
            }
            .tint(sensitiveToggleTint)
            // Left on for a memory that already is, so it can still be turned off.
            .disabled(isInSharedFolder && !isSensitive)
            Picker(selection: $option) {
                localized("Forever").tag(MemoryLifetime.Option.forever)
                localized("1 Day").tag(MemoryLifetime.Option.day)
                localized("1 Week").tag(MemoryLifetime.Option.week)
                localized("1 Month").tag(MemoryLifetime.Option.month)
                localized("Until a Date").tag(MemoryLifetime.Option.date)
            } label: {
                localized("Keep")
            }
            if option == .date {
                DatePicker(selection: $date, in: min(earliestDate, date)..., displayedComponents: .date) {
                    localized("Until")
                }
            }
        } footer: {
            VStack(alignment: .leading, spacing: 6) {
                if isInSharedFolder, !isSensitive {
                    localized("In a shared folder, so the people it’s shared with see it too, and it can’t be sensitive.")
                } else if isSensitive, !hasKeyword {
                    localized("A sensitive memory needs a keyword: Spotlight shows only the keyword, and Mindrop hides the value until you unlock it.")
                } else if isSensitive {
                    localized("Spotlight shows only the keyword, and Mindrop hides the value until you unlock it.")
                } else if let spotlightLine {
                    // The line is user content: interpolated, never looked up.
                    Text("Shows in Spotlight as “\(spotlightLine)”, where anyone using this device may see it.", bundle: .module)
                } else {
                    localized("Saved values can show up directly in Spotlight search results, where anyone using this device may see them.")
                }
                if option != .forever {
                    localized("Leaves Spotlight when it expires. You can still recover it in Mindrop for 7 days.")
                }
            }
        }
    }

    private func localized(_ key: LocalizedStringKey) -> Text {
        Text(key, bundle: .module)
    }
}
#endif
