import MindropCore
import MindropDomain
import SwiftUI
#if os(iOS)
import MindropFeatures
import MindropTheme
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
    static let expiryReminders = "expiryReminders"
    static var remindsBeforeExpiry: Bool {
        UserDefaults.standard.object(forKey: expiryReminders) as? Bool ?? true
    }
}

struct SettingsView: View {
    let repository: MemoryRepository
    let session: MindropSession

    #if os(iOS)
    @Environment(\.dismiss) private var dismiss
    #endif
    @AppStorage(Preference.syncsWithICloud) private var syncsWithICloud = true
    @AppStorage(Preference.expiryReminders) private var remindsBeforeExpiry = true
    #if os(iOS)
    @Environment(SupportModel.self) private var support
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
                    NavigationLink("Export and Import") {
                        ExportImportView(repository: repository, session: session)
                            .settingsBackButton()
                    }
                } footer: {
                    Text("Plain files to take your memories to another app, or to bring notes in from Google Keep, Obsidian and others.")
                }

                Section {
                    Toggle("Expiry Reminders", isOn: $remindsBeforeExpiry)
                        .themeTint()
                        .onChange(of: remindsBeforeExpiry) { session.expiryReminderPreferenceChanged() }
                } footer: {
                    Text("A notification an hour before a temporary memory expires. A sensitive memory’s value is never shown.")
                }

                Section {
                    NavigationLink("How Mindrop Works") {
                        HowMindropWorksView(repository: repository)
                            .settingsBackButton()
                    }
                }

                #if os(iOS)
                // Mindrop Supporter, with its themes and icons (`SupporterPerks`).
                if SupporterPerks.isEnabled {
                    Section {
                        NavigationLink {
                            SupportView(support: support)
                        } label: {
                            if support.isSupporter {
                                Label("Mindrop Supporter", systemImage: "heart.fill")
                            } else {
                                Label("Become a Supporter", systemImage: "heart")
                            }
                        }
                    }
                }
                #endif

                Section {
                    Link("Privacy Policy", destination: URL(string: "https://mfsaglam.github.io/mindrop/privacy.html")!)
                    Link("Terms of Use", destination: URL(string: "https://mfsaglam.github.io/mindrop/terms.html")!)
                    Link("Help", destination: URL(string: "https://mfsaglam.github.io/mindrop/support.html")!)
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
                } header: {
                    Text(verbatim: "Debug")
                }
                #endif

                // No rows: the version is a line of text under everything else.
                Section {
                } footer: {
                    Text("Version \(Self.appVersion)")
                        .textSelection(.enabled)
                        .frame(maxWidth: .infinity)
                }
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

    /// The version and build, as in "1.3 (4)": what a support email or a TestFlight
    /// report needs.
    private static var appVersion: String {
        let info = Bundle.main.infoDictionary
        let version = info?["CFBundleShortVersionString"] as? String ?? "?"
        let build = info?["CFBundleVersion"] as? String ?? "?"
        return "\(version) (\(build))"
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
