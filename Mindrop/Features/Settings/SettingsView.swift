import MindropCore
import MindropDomain
import MindropTheme
import SwiftUI
#if os(iOS)
import MindropWidgetData
import UIKit
import WidgetKit
#endif

/// Preferences that only the app reads, so they live in the app's own defaults rather
/// than the App Group.
enum Preference {
    static let syncsWithICloud = "syncsWithICloud"
    static let automaticDriveBackup = "automaticDriveBackup"
    static let automaticDriveBackupDefault = true
    static var makesAutomaticDriveBackups: Bool {
        UserDefaults.standard.object(forKey: automaticDriveBackup) as? Bool ?? automaticDriveBackupDefault
    }
}

struct SettingsView: View {
    let repository: MemoryRepository
    let session: MindropSession

    #if os(iOS)
    @Environment(\.dismiss) private var dismiss
    #endif
    @AppStorage(Preference.syncsWithICloud) private var syncsWithICloud = true
    #if DEBUG && os(iOS)
    @AppStorage(ThemeSetting.defaultsKey, store: ThemeSetting.defaults) private var chosenTheme: Theme = .cobalt
    @State private var appIcon = AppIcon(alternateIconName: UIApplication.shared.alternateIconName)
    #endif
    #if os(macOS)
    @State private var opensAtLogin = LaunchAtLogin.isEnabled
    #endif

    var body: some View {
        NavigationStack {
            MemorySheetForm {
                #if os(macOS)
                Section {
                    LabeledContent("Global Shortcut") {
                        ShortcutRecorder(presentation: MenuBarController.shared.presentation)
                            .frame(maxWidth: 220)
                    }
                    Toggle("Open at Login", isOn: $opensAtLogin)
                        .themeTint()
                        .onChange(of: opensAtLogin) { _, enabled in
                            do {
                                try LaunchAtLogin.setEnabled(enabled)
                            } catch {
                                opensAtLogin = LaunchAtLogin.isEnabled
                            }
                        }
                } footer: {
                    Text("So the shortcut and iCloud are always ready.")
                }
                #endif
                Section {
                    Toggle("iCloud Sync", isOn: $syncsWithICloud)
                        .themeTint()
                        .onChange(of: syncsWithICloud) { session.syncPreferenceChanged() }
                    NavigationLink("iCloud Drive Backups") {
                        DriveBackupsView(repository: repository, session: session)
                            .settingsBackButton()
                    }
                } footer: {
                    Text("Keeps your memories the same on every device signed in to your iCloud account. Keywords and values are end-to-end encrypted.")
                }

                Section {
                    NavigationLink("How Mindrop Works") {
                        HowMindropWorksView(repository: repository)
                            .settingsBackButton()
                    }
                }

                Section {
                    Link("Privacy Policy", destination: URL(string: "https://mfsaglam.github.io/mindrop/privacy.html")!)
                    Link("Terms of Use", destination: URL(string: "https://mfsaglam.github.io/mindrop/terms.html")!)
                    Link("Support", destination: URL(string: "https://mfsaglam.github.io/mindrop/support.html")!)
                }

                if TMDBClient.configured != nil || repository.memories.contains(where: { $0.media != nil }) {
                    Section("Credits") {
                        Link(destination: URL(string: "https://www.themoviedb.org")!) {
                            Image(.tmdbLogo)
                                .resizable()
                                .scaledToFit()
                                .frame(width: 88)
                                .accessibilityLabel("The Movie Database")
                        }
                        Text("This product uses the TMDB API but is not endorsed or certified by TMDB.")
                            .font(.footnote)
                            .foregroundStyle(.secondary)
                    }
                }

                #if DEBUG
                Section {
                    if let categorizationLog = session.categorizationLog {
                        NavigationLink {
                            CategorizationLogView(log: categorizationLog, repository: repository)
                                .settingsBackButton()
                        } label: {
                            Label { Text(verbatim: "Apple Intelligence Log") } icon: { Image(systemName: "ladybug") }
                        }
                    }
                    NavigationLink {
                        SpotlightExperimentsView(repository: repository, session: session)
                            .settingsBackButton()
                    } label: {
                        Label { Text(verbatim: "Spotlight Experiments") } icon: { Image(systemName: "magnifyingglass") }
                    }
                    NavigationLink {
                        TMDBRequestLogView()
                            .settingsBackButton()
                    } label: {
                        Label { Text(verbatim: "TMDB Requests") } icon: { Image(systemName: "network") }
                    }
                    #if os(iOS)
                    // Themes and app icons are off in release builds until Mindrop Supporter
                    // ships; here they can be reviewed. The Home Screen widget follows the theme.
                    Picker(selection: $chosenTheme) {
                        ForEach(Theme.allCases, id: \.self) { theme in
                            Text(verbatim: theme.rawValue.capitalized)
                        }
                    } label: {
                        Label { Text(verbatim: "Theme") } icon: { Image(systemName: "paintpalette") }
                    }
                    .onChange(of: chosenTheme) {
                        WidgetCenter.shared.reloadTimelines(ofKind: StackWidgetSnapshot.homeScreenKind)
                    }
                    Picker(selection: $appIcon) {
                        ForEach(AppIcon.allCases, id: \.self) { icon in
                            Text(verbatim: icon.rawValue.capitalized)
                        }
                    } label: {
                        Label { Text(verbatim: "App Icon") } icon: { Image(systemName: "app.badge") }
                    }
                    .onChange(of: appIcon) {
                        let name = appIcon.alternateIconName
                        Task { try? await UIApplication.shared.setAlternateIconName(name) }
                    }
                    #endif
                } header: {
                    Text(verbatim: "Debug")
                }
                #endif
            }
            .navigationTitle("Settings")
            .inlineNavigationTitle()
            #if os(macOS)
            .formStyle(.grouped)
            #else
            .toolbar {
                ToolbarItem(placement: .confirmationAction) {
                    Button("Done") { dismiss() }
                }
            }
            #endif
        }
    }
}

extension View {
    @ViewBuilder
    func settingsBackButton() -> some View {
        #if os(macOS)
        modifier(SettingsBackButton())
        #else
        self
        #endif
    }
}

#if os(macOS)
private struct SettingsBackButton: ViewModifier {
    @Environment(\.dismiss) private var dismiss

    func body(content: Content) -> some View {
        content
            .navigationBarBackButtonHidden()
            .toolbar {
                ToolbarItem(placement: .navigation) {
                    Button {
                        dismiss()
                    } label: {
                        Label("Back", systemImage: "chevron.backward")
                            .labelStyle(.iconOnly)
                    }
                    .keyboardShortcut("[", modifiers: .command)
                    .help("Back")
                }
            }
    }
}
#endif
