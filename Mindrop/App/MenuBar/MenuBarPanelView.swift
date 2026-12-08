#if os(macOS)
import AppKit
import Carbon.HIToolbox
import MindropCore
import MindropDomain
import MindropFeatures
import SwiftUI

/// The menu bar panel: the memory being written at the top, ready for typing as the panel
/// opens; the Stack below it, a click or Command and a number from the clipboard.
struct MenuBarPanelView: View {
    let session: MindropSession
    let presentation: MenuBarPresentation

    var body: some View {
        Group {
            switch session.phase {
            case .loading:
                ProgressView()
                    .frame(maxWidth: .infinity, minHeight: 120)
            case .ready(let repository):
                Group {
                    if let model = presentation.model {
                        MenuBarContent(model: model, presentation: presentation, sensitiveAccess: session.sensitiveAccess)
                    } else {
                        ProgressView().frame(maxWidth: .infinity, minHeight: 120)
                    }
                }
                .onAppear { presentation.connect(to: repository) }
            case .failed:
                ContentUnavailableView {
                    Label("Mindrop can’t open your memories", systemImage: "exclamationmark.triangle")
                } description: {
                    Text("Try closing Mindrop and opening it again.")
                } actions: {
                    // The panel is the whole Mac app: without this there is no way to close it.
                    Button("Quit Mindrop") { NSApp.terminate(nil) }
                        .keyboardShortcut("q", modifiers: .command)
                }
                .padding()
            }
        }
        .frame(width: MenuBarMetrics.width)
        .background(Color(.memoryScreenDarkBackground), in: .rect(cornerRadius: MenuBarMetrics.radius))
        .overlay {
            RoundedRectangle(cornerRadius: MenuBarMetrics.radius)
                .strokeBorder(.white.opacity(0.1), lineWidth: 1)
        }
        .clipShape(.rect(cornerRadius: MenuBarMetrics.radius))
        .fixedSize(horizontal: false, vertical: true)
        .onGeometryChange(for: CGFloat.self) { $0.size.height } action: { height in
            presentation.contentHeightChanged(to: height)
        }
        // While the window catches up with a new height, the panel stays at its top.
        .frame(maxWidth: .infinity, maxHeight: .infinity, alignment: .top)
        .environment(\.colorScheme, .dark)
    }
}

private enum MenuBarMetrics {
    static let width: CGFloat = 360
    static let radius: CGFloat = 14
}

private struct MenuBarContent: View {
    @Bindable var model: MenuBarModel
    let presentation: MenuBarPresentation
    let sensitiveAccess: SensitiveAccess

    private enum Field { case keyword, value }
    @FocusState private var focus: Field?
    @AppStorage(Preference.syncsWithICloud) private var syncsWithICloud = true
    @Environment(\.openSettings) private var openSettings

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            if presentation.isFirstRun {
                MenuBarIntro(presentation: presentation) { focus = .value }
            } else {
                captureCard
                if let clipboard = presentation.clipboardText, !clipboard.isEmpty, model.value.isEmpty {
                    pasteSuggestion(clipboard)
                }
                if model.hasDraft {
                    options
                    if let preview = model.spotlightPreview { spotlightPreview(preview) }
                }
                if let memory = model.openedMemory { openedMemory(memory) }
                stack
            }
            footer
        }
        .padding(12)
        .onChange(of: presentation.openCount, initial: true) {
            if !presentation.isFirstRun { focus = .value }
        }
        .task(id: model.copiedID) {
            guard let id = model.copiedID else { return }
            try? await Task.sleep(for: .seconds(1.5))
            model.copiedFeedbackEnded(for: id)
        }
    }

    // MARK: - The memory being written

    private var captureCard: some View {
        VStack(alignment: .leading, spacing: 8) {
            VStack(alignment: .leading, spacing: 2) {
                cardLabel(Text("Value"))
                TextField("Value", text: $model.value, prompt: Text(verbatim: ""))
                    .textFieldStyle(.plain)
                    .font(.system(size: 16, weight: .semibold))
                    .focused($focus, equals: .value)
                    .onSubmit(submitValue)
                    .onKeyPress(keys: [.upArrow, .downArrow], action: moveInStack)
            }
            Rectangle()
                .fill(Color(.folderAccent).opacity(0.22))
                .frame(height: 1)
            VStack(alignment: .leading, spacing: 2) {
                cardLabel(Text("Keyword (Optional)"))
                TextField("Keyword", text: $model.keyword, prompt: Text(verbatim: ""))
                    .textFieldStyle(.plain)
                    .font(.system(size: 14))
                    // Drawn here rather than as the field's prompt, whose colour AppKit picks.
                    .background(alignment: .leading) {
                        if model.keyword.isEmpty {
                            Text("What you’ll type in Spotlight to find it.")
                                .font(.system(size: 14))
                                .foregroundStyle(.tertiary)
                                .lineLimit(1)
                                .allowsHitTesting(false)
                                .accessibilityHidden(true)
                        }
                    }
                    .focused($focus, equals: .keyword)
                    .onSubmit(submitKeyword)
                    .onKeyPress(keys: [.upArrow, .downArrow], action: moveInStack)
            }
            HStack(alignment: .firstTextBaseline, spacing: 8) {
                Group {
                    if model.problem == .keywordTooShort || model.keywordIsTooShort {
                        Text("Use a keyword with at least 4 characters so Spotlight can find it.")
                            .foregroundStyle(model.problem == .keywordTooShort ? Color.pink : Color.secondary)
                    } else if model.problem == .emptyValue {
                        Text("Add the details to remember.").foregroundStyle(.pink)
                    } else if model.problem == .sensitiveNeedsKeyword || model.sensitiveNeedsKeyword {
                        Text("A sensitive memory needs a keyword.")
                            .foregroundStyle(model.problem == .sensitiveNeedsKeyword ? Color.pink : Color.secondary)
                    } else if model.changeFailed {
                        Text("Couldn’t save") + Text(verbatim: " · ") + Text("Please try again.")
                    }
                }
                .font(.system(size: 11))
                .fixedSize(horizontal: false, vertical: true)
                Spacer(minLength: 0)
                Button(action: save) {
                    HStack(spacing: 6) {
                        Text("Save")
                        Text(verbatim: "⌘↩").opacity(0.8)
                    }
                }
                .buttonStyle(MenuBarPrimaryButtonStyle())
                .keyboardShortcut(.return, modifiers: .command)
                .disabled(!model.hasDraft)
            }
        }
        .padding(12)
        .background(Color(.memorySheetDarkRowBackground).opacity(0.55), in: .rect(cornerRadius: CornerRadius.inset))
        .overlay {
            RoundedRectangle(cornerRadius: CornerRadius.inset)
                .strokeBorder(focus == nil ? Color.white.opacity(0.08) : Color(.brandCobalt), lineWidth: 1)
        }
    }

    private func cardLabel(_ text: Text) -> some View {
        text
            .font(.system(size: 10, weight: .semibold))
            .textCase(.uppercase)
            .tracking(0.4)
            .foregroundStyle(.secondary)
    }

    private func pasteSuggestion(_ text: String) -> some View {
        Button {
            model.useAsValue(text)
            focus = .value
        } label: {
            HStack(spacing: 6) {
                Image(systemName: "doc.on.clipboard")
                    .foregroundStyle(Color(.folderAccent))
                Text("Paste")
                Text(verbatim: text)
                    .lineLimit(1)
                    .truncationMode(.tail)
                    .foregroundStyle(.primary)
                Spacer(minLength: 4)
                Text(verbatim: "⇧⌘V").foregroundStyle(.secondary)
            }
            .font(.system(size: 12))
            .modifier(MenuBarChip())
        }
        .buttonStyle(.plain)
        .keyboardShortcut("v", modifiers: [.command, .shift])
    }

    private var options: some View {
        Grid(horizontalSpacing: 6, verticalSpacing: 6) {
            GridRow {
                Menu {
                    Button("Automatic") { model.category = nil }
                    Divider()
                    ForEach(MemoryCategory.allCases, id: \.self) { category in
                        Button { model.category = category } label: { category.menuLabel }
                    }
                } label: {
                    optionLabel(Text("Category"), value: model.category.map { Text($0.title) } ?? Text("Automatic"))
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
                Menu {
                    Picker("Keep", selection: $model.lifetime) {
                        Text("Forever").tag(MemoryLifetime.Option.forever)
                        Text("1 Day").tag(MemoryLifetime.Option.day)
                        Text("1 Week").tag(MemoryLifetime.Option.week)
                        Text("1 Month").tag(MemoryLifetime.Option.month)
                    }
                    .pickerStyle(.inline)
                } label: {
                    optionLabel(Text("Keep"), value: lifetimeTitle)
                }
                .menuStyle(.button)
                .buttonStyle(.plain)
                .menuIndicator(.hidden)
            }
            GridRow {
                Toggle(isOn: $model.isSensitive) { Text("Sensitive") }
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .modifier(MenuBarChip())
                Toggle(isOn: $model.addsToStack) { Text("Add to Stack") }
                    .toggleStyle(.switch)
                    .controlSize(.mini)
                    .tint(Color(.brandCobalt))
                    .disabled(!model.canAddToStack)
                    .modifier(MenuBarChip())
            }
        }
        .font(.system(size: 12))
    }

    private var lifetimeTitle: Text {
        switch model.lifetime {
        case .forever, .date: Text("Forever")
        case .day: Text("1 Day")
        case .week: Text("1 Week")
        case .month: Text("1 Month")
        }
    }

    private func optionLabel(_ title: Text, value: Text) -> some View {
        HStack(spacing: 4) {
            title
            Spacer(minLength: 4)
            value.foregroundStyle(Color(.folderAccent)).lineLimit(1)
            Image(systemName: "chevron.up.chevron.down")
                .font(.system(size: 8, weight: .semibold))
                .foregroundStyle(.secondary)
        }
        .modifier(MenuBarChip())
    }

    private func spotlightPreview(_ preview: MenuBarModel.SpotlightPreview) -> some View {
        HStack(spacing: 10) {
            MindropMark(size: 28)
            VStack(alignment: .leading, spacing: 1) {
                Text(verbatim: preview.line)
                    .font(.system(size: 13, weight: .semibold))
                    .lineLimit(1)
                Group {
                    if let keyword = preview.keyword {
                        Text("Found when you type “\(keyword)”")
                    } else {
                        Text("Found by the words in the details")
                    }
                }
                    .font(.system(size: 11))
                    .foregroundStyle(.secondary)
                    .lineLimit(1)
            }
        }
        .padding(10)
        .frame(maxWidth: .infinity, alignment: .leading)
        .background(.black.opacity(0.25), in: .rect(cornerRadius: 10))
        .accessibilityElement(children: .combine)
    }

    // MARK: - A memory opened from Spotlight

    private func openedMemory(_ memory: Memory) -> some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack {
                if memory.hasKeyword {
                    Text(verbatim: memory.keyword)
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                        .lineLimit(1)
                }
                Spacer()
                Button { model.closeOpenedMemory() } label: { Image(systemName: "xmark") }
                    .buttonStyle(.plain)
                    .foregroundStyle(.secondary)
                    .accessibilityLabel(Text("Close"))
            }
            if sensitiveAccess.canShow(memory) {
                Text(verbatim: memory.value)
                    .font(valueFont(for: memory, size: 18))
                    .textSelection(.enabled)
                    .lineLimit(4)
                Button {
                    model.copy(memory)
                } label: {
                    Label(model.copiedID == memory.id ? "Copied" : "Copy", systemImage: model.copiedID == memory.id ? "checkmark" : "doc.on.doc")
                }
                .buttonStyle(MenuBarPrimaryButtonStyle())
            } else {
                Button("Show Value", systemImage: "lock.open") {
                    Task { await sensitiveAccess.unlock() }
                }
                .buttonStyle(.bordered)
                .controlSize(.small)
            }
        }
        .padding(12)
        .background(Color(.memorySheetDarkRowBackground), in: .rect(cornerRadius: CornerRadius.inset))
    }

    // MARK: - The Stack

    private var stack: some View {
        let memories = model.stack
        return VStack(alignment: .leading, spacing: 2) {
            HStack(alignment: .firstTextBaseline) {
                (Text("Stack") + Text(verbatim: memories.isEmpty ? "" : " · \(memories.count)"))
                    .font(.system(size: 11, weight: .bold))
                    .textCase(.uppercase)
                    .tracking(0.4)
                    .foregroundStyle(Color(.folderAccent))
                Spacer()
                if !memories.isEmpty {
                    Text(verbatim: memories.count == 1 ? "⌘1" : "⌘1–\(min(memories.count, 9))")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .padding(.horizontal, 10)
            .padding(.bottom, 4)
            if memories.isEmpty {
                MenuBarEmptyStack()
            } else {
                ForEach(Array(memories.enumerated()), id: \.element.id) { index, memory in
                    stackRow(memory, index: index)
                }
            }
        }
    }

    private func stackRow(_ memory: Memory, index: Int) -> some View {
        let isCopied = model.copiedID == memory.id
        return Button {
            model.copy(at: index)
        } label: {
            HStack(spacing: 10) {
                Text(verbatim: index < 9 ? "\(index + 1)" : "")
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.secondary)
                    .frame(width: 22, height: 22)
                    .background(Color(.memorySheetDarkRowBackground), in: .rect(cornerRadius: 6))
                VStack(alignment: .leading, spacing: 1) {
                    if memory.hasKeyword {
                        Text(verbatim: memory.keyword)
                            .font(.system(size: 12))
                            .foregroundStyle(.secondary)
                            .lineLimit(1)
                    }
                    Text(verbatim: memory.value)
                        .font(valueFont(for: memory, size: 15))
                        .lineLimit(1)
                }
                Spacer(minLength: 4)
                if isCopied {
                    Label("Copied", systemImage: "checkmark")
                        .font(.system(size: 12, weight: .semibold))
                        .foregroundStyle(Color(.folderAccent))
                } else if let expiresAt = memory.expiresAt {
                    Label {
                        Text(expiresAt, format: .relative(presentation: .numeric, unitsStyle: .abbreviated))
                    } icon: {
                        Image(systemName: "timer")
                    }
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(.orange)
                    .padding(.horizontal, 8)
                    .padding(.vertical, 2)
                    .background(.orange.opacity(0.16), in: .capsule)
                }
            }
            .padding(.horizontal, 10)
            .padding(.vertical, 7)
            .background(
                model.selection == index || isCopied ? Color(.memorySheetDarkRowBackground) : .clear,
                in: .rect(cornerRadius: 10)
            )
            .contentShape(.rect)
        }
        .buttonStyle(.plain)
        .keyboardShortcut(index < 9 ? KeyboardShortcut(KeyEquivalent(Character("\(index + 1)")), modifiers: .command) : nil)
        .accessibilityHint(Text("Copy"))
    }

    private func valueFont(for memory: Memory, size: CGFloat) -> Font {
        let exact = ValueStyle(value: memory.value, category: memory.category?.category) == .exact
        return .system(size: size, weight: .semibold, design: exact ? .monospaced : .default)
    }

    // MARK: - Footer

    private var footer: some View {
        HStack(spacing: 4) {
            HStack(spacing: 6) {
                Circle()
                    .fill(syncsWithICloud ? Color.green : Color.gray)
                    .frame(width: 7, height: 7)
                Text("iCloud Sync")
            }
            .font(.system(size: 12))
            .foregroundStyle(.secondary)
            Spacer()
            Button {
                presentation.close()
                NSApp.activate()
                openSettings()
            } label: {
                Image(systemName: "gearshape")
                    .frame(width: 28, height: 28)
                    .contentShape(.rect)
            }
            .accessibilityLabel(Text("Settings"))
            .help(Text("Settings"))
            .keyboardShortcut(",", modifiers: .command)
            Button {
                NSApp.terminate(nil)
            } label: {
                Image(systemName: "power")
                    .frame(width: 28, height: 28)
                    .contentShape(.rect)
            }
            .accessibilityLabel(Text("Quit Mindrop"))
            .help(Text("Quit Mindrop"))
            .keyboardShortcut("q", modifiers: .command)
        }
        .buttonStyle(.plain)
        .foregroundStyle(.secondary)
        .padding(.top, 8)
        .overlay(alignment: .top) {
            Rectangle().fill(.white.opacity(0.08)).frame(height: 1)
        }
    }

    // MARK: - Keys

    /// The value comes first; Return moves on to the optional keyword, and Return there,
    /// or ⌘↩ anywhere, saves.
    private func submitValue() {
        if model.copySelection() { return }
        focus = .keyword
    }

    private func submitKeyword() {
        if model.copySelection() { return }
        save()
    }

    private func save() {
        if model.save() != nil {
            focus = .value
        } else if model.problem == .emptyValue {
            focus = .value
        } else if model.problem != nil {
            focus = .keyword
        }
    }

    private func moveInStack(_ press: KeyPress) -> KeyPress.Result {
        guard !model.stack.isEmpty else { return .ignored }
        model.moveSelection(by: press.key == .downArrow ? 1 : -1)
        return .handled
    }
}

/// Cobalt whether or not the panel holds the keyboard: AppKit greys out its own tinted
/// buttons in a window that is not key.
private struct MenuBarPrimaryButtonStyle: ButtonStyle {
    @Environment(\.isEnabled) private var isEnabled

    func makeBody(configuration: Configuration) -> some View {
        configuration.label
            .font(.system(size: 12, weight: .semibold))
            .foregroundStyle(.white.opacity(isEnabled ? 1 : 0.55))
            .padding(.horizontal, 12)
            .padding(.vertical, 5)
            .background(
                Color(.brandCobalt).opacity(isEnabled ? (configuration.isPressed ? 0.8 : 1) : 0.4),
                in: .capsule
            )
            .contentShape(.capsule)
    }
}

private struct MenuBarChip: ViewModifier {
    func body(content: Content) -> some View {
        content
            .padding(.horizontal, 10)
            .padding(.vertical, 6)
            .frame(maxWidth: .infinity, alignment: .leading)
            .background(Color(.memorySheetDarkRowBackground), in: .rect(cornerRadius: 8))
            .contentShape(.rect)
    }
}

/// Mindrop's mark on its cobalt tile, as Spotlight shows a result.
private struct MindropMark: View {
    let size: CGFloat

    var body: some View {
        Image("MindropMenuBarMark")
            .renderingMode(.template)
            .resizable()
            .scaledToFit()
            .foregroundStyle(.white)
            .padding(size * 0.2)
            .frame(width: size, height: size)
            .background(Color(.brandCobalt), in: .rect(cornerRadius: size * 0.25))
            .accessibilityHidden(true)
    }
}

private struct MenuBarEmptyStack: View {
    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            Label("Stack is Empty", systemImage: "square.stack")
                .font(.system(size: 12, weight: .semibold))
                .foregroundStyle(Color(.folderAccent))
            Text("Keep the few memories you need at hand here. Turn on Add to Stack when you save one, or touch and hold one on iPhone and choose Add to Stack.")
                .font(.system(size: 12))
                .foregroundStyle(.secondary)
                .fixedSize(horizontal: false, vertical: true)
        }
        .padding(12)
        .frame(maxWidth: .infinity, alignment: .leading)
        .overlay {
            RoundedRectangle(cornerRadius: CornerRadius.inset)
                .strokeBorder(Color(.folderAccent).opacity(0.3), style: StrokeStyle(lineWidth: 1, dash: [4, 3]))
        }
    }
}

/// The first time Mindrop opens: where it lives, the shortcut, and opening at login.
private struct MenuBarIntro: View {
    let presentation: MenuBarPresentation
    let onFinish: () -> Void
    @State private var opensAtLogin = true

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 12) {
                MindropMark(size: 40)
                VStack(alignment: .leading, spacing: 2) {
                    Text("Mindrop Lives in the Menu Bar")
                        .font(.system(size: 16, weight: .bold))
                    Text("Above every app, one shortcut away.")
                        .font(.system(size: 12))
                        .foregroundStyle(.secondary)
                }
            }
            VStack(alignment: .leading, spacing: 8) {
                Text("Open it from anywhere and start typing:")
                    .font(.system(size: 12))
                ShortcutRecorder(presentation: presentation)
            }
            .padding(12)
            .background(Color(.memorySheetDarkRowBackground).opacity(0.55), in: .rect(cornerRadius: CornerRadius.inset))
            Toggle(isOn: $opensAtLogin) {
                VStack(alignment: .leading, spacing: 2) {
                    Text("Open at Login").font(.system(size: 13, weight: .semibold))
                    Text("So the shortcut and iCloud are always ready.")
                        .font(.system(size: 11))
                        .foregroundStyle(.secondary)
                }
            }
            .toggleStyle(.switch)
            .tint(Color(.brandCobalt))
            .frame(maxWidth: .infinity, alignment: .leading)
            .padding(12)
            .background(Color(.memorySheetDarkRowBackground).opacity(0.55), in: .rect(cornerRadius: CornerRadius.inset))
            MenuBarEmptyStack()
            HStack {
                Spacer()
                Button("Add Your First Memory") {
                    presentation.finishIntro(opensAtLogin: opensAtLogin)
                    onFinish()
                }
                .buttonStyle(MenuBarPrimaryButtonStyle())
                .keyboardShortcut(.defaultAction)
            }
        }
    }
}

/// The global shortcut as keycaps, and Change to record a new one.
struct ShortcutRecorder: View {
    let presentation: MenuBarPresentation
    @State private var isRecording = false
    @State private var monitor: Any?

    var body: some View {
        VStack(alignment: .leading, spacing: 6) {
            HStack(spacing: 6) {
                if isRecording {
                    Text("Press the new shortcut")
                        .font(.system(size: 13, weight: .medium))
                        .foregroundStyle(Color(.folderAccent))
                } else {
                    ForEach(presentation.shortcut.keys, id: \.self) { key in
                        Text(verbatim: key)
                            .font(.system(size: 14, weight: .semibold))
                            .frame(minWidth: 28, minHeight: 28)
                            .padding(.horizontal, 4)
                            .background(Color(.memorySheetDarkRowBackground), in: .rect(cornerRadius: 7))
                            .overlay {
                                RoundedRectangle(cornerRadius: 7).strokeBorder(.white.opacity(0.14), lineWidth: 1)
                            }
                    }
                    .accessibilityElement(children: .combine)
                }
                Spacer(minLength: 8)
                Button(isRecording ? "Cancel" : "Change") {
                    isRecording ? stopRecording(resume: true) : startRecording()
                }
                .buttonStyle(.link)
            }
            if !presentation.shortcutIsRegistered {
                Text("That shortcut is in use. Choose another.")
                    .font(.system(size: 11))
                    .foregroundStyle(.orange)
            }
        }
        .onDisappear { if isRecording { stopRecording(resume: true) } }
    }

    private func startRecording() {
        presentation.pauseShortcut()
        isRecording = true
        monitor = NSEvent.addLocalMonitorForEvents(matching: .keyDown) { event in
            if Int(event.keyCode) == kVK_Escape {
                stopRecording(resume: true)
            } else if let shortcut = GlobalShortcut(event: event) {
                presentation.changeShortcut(to: shortcut)
                stopRecording(resume: false)
            }
            return nil
        }
    }

    private func stopRecording(resume: Bool) {
        if let monitor { NSEvent.removeMonitor(monitor) }
        monitor = nil
        isRecording = false
        if resume { presentation.resumeShortcut() }
    }
}
#endif
