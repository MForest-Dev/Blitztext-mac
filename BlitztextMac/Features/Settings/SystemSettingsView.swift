import AppKit
import SwiftUI

/// Zugang, Rechte, Autostart und Entfernen.
struct SystemSettingsView: View {
    private static let openAIAPIKeyPattern = #"^sk-[A-Za-z0-9_-]{20,}$"#

    @Bindable var appState: AppState

    @State private var launchAtLoginService = LaunchAtLoginService()
    @State private var openAIAPIKey = ""
    @State private var editingAPIKey = false
    @State private var saved = false
    @State private var saveErrorText: String?
    @State private var installActionErrorText: String?
    @State private var showCleanupOptions = false
    @State private var deleteLocalDataOnCleanup = true
    @State private var cleanupStatusText: String?
    @State private var cleanupErrorText: String?
    @FocusState private var isKeyFieldFocused: Bool

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            accessSection
            permissionSection
            appSection
            cleanupSection
        }
        .onAppear {
            launchAtLoginService.refresh()
            if !appState.hasValue(for: .openAIAPIKey) {
                editingAPIKey = true
                isKeyFieldFocused = true
            }
        }
    }

    // MARK: - Zugang

    private var accessSection: some View {
        SettingsSection(
            "Zugang",
            footer: "Key bleibt lokal. Audio und Text gehen direkt an OpenAI."
        ) {
            if editingAPIKey {
                SettingsRow("OpenAI API Key") {
                    if appState.hasValue(for: .openAIAPIKey) {
                        Button("Abbrechen") {
                            openAIAPIKey = ""
                            saveErrorText = nil
                            editingAPIKey = false
                        }
                        .buttonStyle(ChipButtonStyle(tint: BlitzPalette.muted))
                    }
                    Button("Speichern") { saveAPIKey() }
                        .buttonStyle(ChipButtonStyle())
                        .disabled(trimmedAPIKey.isEmpty)
                }

                HStack(spacing: 8) {
                    SecureField("OpenAI API Key", text: $openAIAPIKey, prompt: Text(""))
                        .fieldStyle(placeholder: openAIAPIKey.isEmpty ? "sk-..." : nil)
                        .focused($isKeyFieldFocused)
                        .onSubmit { saveAPIKey() }
                    Button("Einfügen") { pasteAPIKeyFromClipboard() }
                        .buttonStyle(ChipButtonStyle())
                        .help("Key aus der Zwischenablage einfügen")
                }
                .padding(.horizontal, 12)
                .padding(.bottom, 12)
            } else {
                SettingsRow("OpenAI API Key") {
                    if saved {
                        StatusLabel(text: "Gespeichert", color: BlitzPalette.green)
                    } else {
                        Text(appState.apiKeyDisplayValue(for: .openAIAPIKey))
                            .font(.system(size: 11, design: .monospaced))
                            .foregroundStyle(BlitzPalette.muted)
                            .lineLimit(1)
                    }
                    Button("Ändern") {
                        editingAPIKey = true
                        isKeyFieldFocused = true
                    }
                    .buttonStyle(ChipButtonStyle())
                }
            }

            if let saveErrorText {
                SettingsMessage(text: saveErrorText, color: BlitzPalette.red)
            }
        }
    }

    // MARK: - Rechte

    private var permissionSection: some View {
        SettingsSection(
            "Rechte",
            footer: appState.accessibilityPermissionGranted
                ? nil
                : "Damit fügt Blitztext den Text direkt ein. Ist es schon aktiv, einmal aus- und wieder einschalten."
        ) {
            SettingsRow("Bedienungshilfen") {
                if appState.accessibilityPermissionGranted {
                    StatusLabel(text: "Erlaubt", color: BlitzPalette.green)
                } else {
                    Button("Erneut prüfen") { appState.refreshAccessibilityPermission() }
                        .buttonStyle(ChipButtonStyle(tint: BlitzPalette.muted))
                    Button("Erlauben") { appState.requestAccessibilityPermission() }
                        .buttonStyle(ChipButtonStyle(tint: BlitzPalette.orange))
                }
            }
        }
    }

    // MARK: - App

    private var appSection: some View {
        SettingsSection("App") {
            SettingsRow("Beim Anmelden starten", detail: launchAtLoginService.attentionText) {
                SettingsToggle(title: "Beim Anmelden starten", isOn: Binding(
                    get: { launchAtLoginService.isEnabled },
                    set: { launchAtLoginService.setEnabled($0) }
                ))
            }
            if let errorText = launchAtLoginService.errorText {
                SettingsMessage(text: errorText, color: BlitzPalette.red)
            }

            SettingsDivider()
            SettingsRow("Version") {
                Text(Self.version)
                    .font(.system(size: 11.5))
                    .foregroundStyle(BlitzPalette.muted)
                Button("Im Finder zeigen") {
                    revealInFinder(urls: [BlitztextInstallLocationService.bundleURL])
                }
                .buttonStyle(ChipButtonStyle())
            }

            if BlitztextInstallLocationService.shouldOfferMoveToApplications {
                SettingsDivider()
                SettingsRow("Liegt nicht in „Programme“", detail: "Kürzel und Autostart laufen dort stabiler.") {
                    Button("Verschieben") { moveToApplications() }
                        .buttonStyle(ChipButtonStyle(tint: BlitzPalette.orange))
                }
            }

            if !BlitztextInstallLocationService.otherInstalledBundleURLs.isEmpty {
                SettingsDivider()
                SettingsRow("Weitere Kopien gefunden", detail: "Können doppelt starten.") {
                    Button("Zeigen") {
                        revealInFinder(urls: BlitztextInstallLocationService.otherInstalledBundleURLs)
                    }
                    .buttonStyle(ChipButtonStyle(tint: BlitzPalette.orange))
                }
            }

            if let installActionErrorText {
                SettingsMessage(text: installActionErrorText, color: BlitzPalette.red)
            }
        }
    }

    private static var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "–"
    }

    // MARK: - Entfernen

    private var cleanupSection: some View {
        SettingsSection(
            "Entfernen",
            footer: showCleanupOptions
                ? "Danach Blitztext beenden und die App aus „Programme“ löschen."
                : nil
        ) {
            if showCleanupOptions {
                SettingsRow("Key und Einstellungen löschen") {
                    SettingsToggle(title: "Key und Einstellungen löschen", isOn: $deleteLocalDataOnCleanup)
                }
                SettingsDivider()
                SettingsRow("Autostart abschalten") {
                    Button("Abbrechen") { showCleanupOptions = false }
                        .buttonStyle(ChipButtonStyle(tint: BlitzPalette.muted))
                    Button("Bereinigen") { runCleanup() }
                        .buttonStyle(ChipButtonStyle(tint: BlitzPalette.red))
                }
            } else {
                SettingsRow("Blitztext von diesem Mac entfernen") {
                    Button("Vorbereiten") { showCleanupOptions = true }
                        .buttonStyle(ChipButtonStyle())
                }
            }

            if let cleanupStatusText {
                SettingsMessage(text: cleanupStatusText, color: BlitzPalette.green)
            }
            if let cleanupErrorText {
                SettingsMessage(text: cleanupErrorText, color: BlitzPalette.red)
            }
        }
    }

    // MARK: - Aktionen

    private var trimmedAPIKey: String {
        openAIAPIKey.trimmingCharacters(in: .whitespacesAndNewlines)
    }

    private func saveAPIKey() {
        saveErrorText = nil
        guard !trimmedAPIKey.isEmpty else {
            saveErrorText = "Bitte trage deinen OpenAI API Key ein."
            return
        }
        do {
            try KeychainService.save(key: .openAIAPIKey, value: trimmedAPIKey)
        } catch {
            saveErrorText = "OpenAI API Key konnte nicht gespeichert werden."
            return
        }

        KeychainService.invalidateCache()
        guard appState.hasValue(for: .openAIAPIKey) else {
            saveErrorText = "OpenAI API Key wurde nicht dauerhaft gespeichert. Bitte App neu starten und erneut versuchen."
            return
        }

        openAIAPIKey = ""
        editingAPIKey = false
        saved = true
        DispatchQueue.main.asyncAfter(deadline: .now() + 2) { saved = false }
    }

    private func pasteAPIKeyFromClipboard() {
        guard let rawText = NSPasteboard.general.string(forType: .string) else {
            saveErrorText = "Zwischenablage enthält keinen Text."
            return
        }

        let firstLine = rawText.components(separatedBy: .newlines).first ?? rawText
        let trimmedKey = firstLine.trimmingCharacters(in: .whitespacesAndNewlines)
        guard trimmedKey.range(of: Self.openAIAPIKeyPattern, options: .regularExpression) != nil else {
            saveErrorText = "Zwischenablage enthält keinen plausiblen OpenAI API Key."
            return
        }

        openAIAPIKey = trimmedKey
        NSPasteboard.general.clearContents()
        saveErrorText = nil
    }

    private func moveToApplications() {
        installActionErrorText = nil

        do {
            try BlitztextInstallLocationService.moveToApplicationsAndRelaunch()
        } catch {
            installActionErrorText = error.localizedDescription
        }
    }

    private func runCleanup() {
        cleanupStatusText = nil
        cleanupErrorText = nil

        let report = deleteLocalDataOnCleanup
            ? BlitztextCleanupService.cleanupUserData()
            : BlitztextCleanupService.removeLaunchAtLoginRegistration()

        KeychainService.invalidateCache()
        launchAtLoginService.refresh()
        installActionErrorText = nil

        if deleteLocalDataOnCleanup {
            openAIAPIKey = ""
            editingAPIKey = true
        }

        if report.failedItems.isEmpty {
            cleanupStatusText = deleteLocalDataOnCleanup
                ? "Anmeldestart und lokale Daten wurden bereinigt. Jetzt Blitztext beenden und aus /Applications löschen."
                : "Anmeldestart wurde deaktiviert. Jetzt Blitztext beenden und aus /Applications löschen."
            showCleanupOptions = false

            let urlsToReveal = report.knownInstallBundleURLs.isEmpty
                ? [BlitztextInstallLocationService.bundleURL]
                : report.knownInstallBundleURLs
            revealInFinder(urls: urlsToReveal)
            return
        }

        let failureSummary = report.failedItems
            .map { "\($0.url.lastPathComponent): \($0.errorDescription)" }
            .joined(separator: "\n")
        cleanupErrorText = "Nicht alles konnte bereinigt werden:\n\(failureSummary)"
    }

    private func revealInFinder(urls: [URL]) {
        guard !urls.isEmpty else { return }
        NSWorkspace.shared.activateFileViewerSelecting(urls)
    }
}

private struct StatusLabel: View {
    let text: String
    let color: Color

    var body: some View {
        HStack(spacing: 5) {
            Image(systemName: "checkmark.circle.fill")
                .font(.system(size: 11, weight: .semibold))
            Text(text)
                .font(.system(size: 11.5, weight: .medium))
        }
        .foregroundStyle(color)
    }
}
