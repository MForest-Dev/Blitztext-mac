import SwiftUI

struct MenuBarView: View {
    @Bindable var appState: AppState

    var body: some View {
        VStack(spacing: 0) {
            switch appState.page {
            case .main: mainPage
            case .onboarding: onboardingPage
            case .settings: settingsPage
            case .workflow: workflowPage
            }
        }
        .frame(width: 380)
        .background { background.ignoresSafeArea() }
        .environment(\.colorScheme, .dark)
        .tint(BlitzPalette.blue)
        .animation(.easeInOut(duration: 0.18), value: appState.page)
    }

    // MARK: - Background

    private var background: some View {
        ZStack {
            VisualEffectBackground(material: .hudWindow)
            BlitzPalette.surface.opacity(0.84)
            RadialGradient(
                colors: [glowColor.opacity(0.13), .clear],
                center: .top,
                startRadius: 0,
                endRadius: 240
            )
            .animation(.easeInOut(duration: 0.4), value: glowColor)
        }
        .allowsHitTesting(false)
    }

    private var glowColor: Color {
        switch appState.menuBarStatus {
        case .recording(let type), .processing(let type): return type.color
        case .success: return BlitzPalette.green
        case .error: return BlitzPalette.red
        case .idle: return appState.appSettings.secureLocalModeEnabled ? BlitzPalette.green : BlitzPalette.blue
        }
    }

    // MARK: - Main Page

    private var mainPage: some View {
        VStack(spacing: 0) {
            mainHeader
            Hairline()

            VStack(alignment: .leading, spacing: 0) {
                notices

                sectionTitle("Diktieren")
                ForEach(WorkflowType.mainMenuCases) { type in
                    WorkflowRowView(
                        type: type,
                        enabled: appState.isWorkflowAvailable(type),
                        title: appState.displayName(for: type),
                        subtitle: appState.workflowSubtitle(for: type)
                    ) {
                        appState.startWorkflow(type)
                    }
                }

                sectionTitle("Verarbeitung")
                transcriptionModeSection

                historySection
            }
            .padding(.horizontal, 8)
            .padding(.top, 2)
            .padding(.bottom, 8)

            actionBar
        }
    }

    private var mainHeader: some View {
        HStack(spacing: 8) {
            BlitzMark()
                .fill(
                    LinearGradient(
                        colors: [BlitzPalette.yellow, BlitzPalette.orange],
                        startPoint: .top,
                        endPoint: .bottom
                    )
                )
                .frame(width: 18, height: 18)

            Text("Blitztext")
                .font(.system(size: 13.5, weight: .semibold))
                .foregroundStyle(BlitzPalette.text)

            Spacer()

            Circle()
                .fill(appState.isConfigured ? BlitzPalette.green : BlitzPalette.orange)
                .frame(width: 6, height: 6)
            Text(appState.isConfigured ? "Bereit" : "Einrichtung nötig")
                .font(.system(size: 11.5, weight: .medium))
                .foregroundStyle(BlitzPalette.muted)
        }
        .padding(.horizontal, 16)
        .frame(height: 44)
    }

    @ViewBuilder
    private var notices: some View {
        VStack(spacing: 6) {
            if !appState.isConfigured {
                NoticeCard(
                    icon: "key.fill",
                    title: "Noch kein Zugang hinterlegt.",
                    detail: "Trage deinen OpenAI API Key ein oder installiere ein lokales Modell.",
                    actionTitle: "Einrichten"
                ) { appState.page = .settings }
            }
            if BlitztextInstallLocationService.shouldOfferMoveToApplications {
                NoticeCard(
                    icon: "externaldrive.badge.plus",
                    title: "Bitte nach /Applications verschieben.",
                    detail: "Sonst entstehen leichter doppelte Login-Items oder uneinheitliche Updates.",
                    actionTitle: "Prüfen"
                ) { appState.page = .settings }
            }
            if !appState.accessibilityPermissionGranted {
                NoticeCard(
                    icon: "hand.raised.fill",
                    title: "Einfügen braucht Bedienungshilfen.",
                    detail: "Nach Updates kann macOS die Freigabe neu verlangen.",
                    actionTitle: "Öffnen"
                ) { appState.requestAccessibilityPermission() }
            }
            if let errorText = appState.lastHotkeyErrorText {
                NoticeCard(
                    icon: "exclamationmark.triangle.fill",
                    title: "Letzte Aufnahme",
                    detail: errorText
                )
            }
        }
        .padding(.top, hasNotices ? 8 : 0)
    }

    private var hasNotices: Bool {
        !appState.isConfigured
            || !appState.accessibilityPermissionGranted
            || appState.lastHotkeyErrorText != nil
            || BlitztextInstallLocationService.shouldOfferMoveToApplications
    }

    private func sectionTitle(_ text: String) -> some View {
        Text(text)
            .font(.system(size: 11, weight: .medium))
            .foregroundStyle(BlitzPalette.muted)
            .padding(.horizontal, 8)
            .padding(.top, 10)
            .padding(.bottom, 4)
    }

    // MARK: - Transcription Mode

    private var transcriptionModeSection: some View {
        let isLocal = appState.appSettings.secureLocalModeEnabled

        return VStack(alignment: .leading, spacing: 8) {
            HStack(spacing: 10) {
                IconTile(
                    systemName: isLocal ? "lock.fill" : "network",
                    color: isLocal ? BlitzPalette.green : BlitzPalette.blue
                )

                Text(isLocal ? "Lokal" : "Online")
                    .font(.system(size: 13, weight: .medium))
                    .foregroundStyle(BlitzPalette.text)

                Text(modeSubtitle)
                    .font(.system(size: 12))
                    .foregroundStyle(BlitzPalette.faint)
                    .lineLimit(1)

                Spacer(minLength: 4)

                Toggle("Sicherer lokaler Modus", isOn: Binding(
                    get: { appState.appSettings.secureLocalModeEnabled },
                    set: { newValue in
                        if newValue {
                            appState.enableSecureLocalMode()
                        } else {
                            appState.appSettings.secureLocalModeEnabled = false
                        }
                    }
                ))
                .labelsHidden()
                .toggleStyle(.switch)
                .controlSize(.mini)
                .tint(BlitzPalette.green)
                .disabled(appState.isDownloadingLocalModel)
                .help("Sicherer lokaler Modus: Nichts verlässt diesen Mac")
            }
            .frame(height: 38)

            if isLocal {
                localModelControls
            }
        }
        .padding(.horizontal, 8)
    }

    @ViewBuilder
    private var localModelControls: some View {
        HStack(spacing: 8) {
            Text("Modell")
                .font(.system(size: 11.5))
                .foregroundStyle(BlitzPalette.muted)

            Picker("Modell", selection: Binding(
                get: { appState.selectedLocalModelName },
                set: { appState.appSettings.selectedLocalTranscriptionModelName = $0 }
            )) {
                ForEach(LocalTranscriptionService.modelOptions()) { model in
                    Text(model.shortDisplayName).tag(model.id)
                }
            }
            .labelsHidden()
            .controlSize(.small)
            .frame(maxWidth: .infinity)
            .disabled(appState.isDownloadingLocalModel)
        }
        .padding(.leading, 34)

        if let progress = appState.localModelDownloadProgress {
            ProgressView(value: progress)
                .padding(.leading, 34)
        } else if !appState.selectedLocalModelIsInstalled {
            Button(appState.localModelDownloadButtonTitle) {
                appState.installSelectedLocalModel()
            }
            .buttonStyle(ChipButtonStyle())
            .padding(.leading, 34)
        }

        if let errorText = appState.localModelDownloadErrorText {
            Text(errorText)
                .font(.system(size: 10.5))
                .foregroundStyle(BlitzPalette.red)
                .fixedSize(horizontal: false, vertical: true)
                .padding(.leading, 34)
        }
    }

    private var modeSubtitle: String {
        guard appState.appSettings.secureLocalModeEnabled else {
            return "Läuft über OpenAI."
        }
        if appState.isDownloadingLocalModel {
            return appState.localModelDownloadStatusText ?? "Modell wird geladen."
        }
        return appState.selectedLocalModelIsInstalled
            ? "Nichts verlässt diesen Mac."
            : "Modell fehlt noch."
    }

    // MARK: - Clipboard History

    @ViewBuilder
    private var historySection: some View {
        if !appState.clipboardHistory.isEmpty {
            HStack {
                sectionTitle("Verlauf")
                Spacer()
                Button("Leeren") { appState.clearHistory() }
                    .font(.system(size: 11, weight: .medium))
                    .foregroundStyle(BlitzPalette.faint)
                    .buttonStyle(SubtleButtonStyle())
                    .padding(.trailing, 8)
                    .padding(.top, 6)
            }

            ForEach(appState.clipboardHistory.prefix(3)) { item in
                HistoryRow(item: item, isCopied: appState.lastCopiedHistoryID == item.id) {
                    appState.copyHistoryItem(item)
                }
            }
        }
    }

    // MARK: - Action Bar

    private var actionBar: some View {
        VStack(spacing: 0) {
            Hairline()
            HStack {
                Button {
                    appState.page = .settings
                } label: {
                    HStack(spacing: 6) {
                        Image(systemName: "gearshape.fill")
                            .font(.system(size: 11))
                        Text("Einstellungen")
                        if !appState.accessibilityPermissionGranted {
                            Circle()
                                .fill(BlitzPalette.orange)
                                .frame(width: 6, height: 6)
                        }
                    }
                    .contentShape(Rectangle())
                }

                Spacer()

                Button("Beenden") {
                    NSApplication.shared.terminate(nil)
                }
            }
            .font(.system(size: 11.5, weight: .medium))
            .foregroundStyle(BlitzPalette.muted)
            .buttonStyle(SubtleButtonStyle())
            .padding(.horizontal, 16)
            .frame(height: 38)
            .background(Color.white.opacity(0.03))
        }
    }

    // MARK: - Sub Page Header

    private func pageHeader<Trailing: View>(
        title: String,
        onBack: @escaping () -> Void,
        @ViewBuilder trailing: () -> Trailing
    ) -> some View {
        VStack(spacing: 0) {
            HStack(spacing: 10) {
                Button(action: onBack) {
                    Image(systemName: "chevron.left")
                        .font(.system(size: 10.5, weight: .bold))
                        .foregroundStyle(BlitzPalette.muted)
                        .frame(width: 24, height: 24)
                        .background(BlitzPalette.control, in: RoundedRectangle(cornerRadius: 6, style: .continuous))
                        .contentShape(Rectangle())
                }
                .buttonStyle(SubtleButtonStyle())
                .accessibilityLabel("Zurück")

                Text(title)
                    .font(.system(size: 13.5, weight: .semibold))
                    .foregroundStyle(BlitzPalette.text)

                Spacer()
                trailing()
            }
            .padding(.horizontal, 12)
            .frame(height: 44)
            Hairline()
        }
    }

    // MARK: - Settings Page

    private var settingsPage: some View {
        VStack(spacing: 0) {
            pageHeader(title: "Einstellungen", onBack: { appState.page = .main }) { EmptyView() }
            SettingsContentView(appState: appState)
        }
    }

    // MARK: - Workflow Page

    @ViewBuilder
    private var workflowPage: some View {
        if let workflow = appState.activeWorkflow {
            pageHeader(
                title: appState.displayName(for: workflow.type),
                onBack: { appState.resetCurrentWorkflow() }
            ) {
                IconTile(systemName: workflow.type.icon, color: workflow.type.color)
            }
            WorkflowActiveView(workflow: workflow) {
                appState.cancelCurrentWorkflow()
            }
        }
    }

    // MARK: - Onboarding Page

    private var onboardingPage: some View {
        VStack(spacing: 0) {
            pageHeader(title: "Willkommen bei Blitztext", onBack: { appState.page = .main }) {
                EmptyView()
            }

            VStack(alignment: .leading, spacing: 14) {
                if BlitztextInstallLocationService.shouldOfferMoveToApplications {
                    NoticeCard(
                        icon: "arrow.down.app",
                        title: "Lege Blitztext zuerst nach /Applications.",
                        detail: "So bleiben Anmeldestart, Updates und Entfernen auf einer einzigen App-Kopie."
                    )
                }

                onboardingStep("1", title: "OpenAI Key speichern", detail: "Trage in den Einstellungen deinen eigenen OpenAI API Key ein.")
                onboardingStep("2", title: "Berechtigungen erlauben", detail: "Gib Mikrofon und Bedienungshilfen für das Einfügen frei.")
                onboardingStep("3", title: "Lossprechen", detail: "Starte einen Modus aus der Menüleiste oder per Tastenkürzel.")

                Button("Jetzt einrichten") { appState.page = .settings }
                    .buttonStyle(ChipButtonStyle(isWide: true))
            }
            .padding(16)
        }
    }

    private func onboardingStep(_ number: String, title: String, detail: String) -> some View {
        HStack(alignment: .top, spacing: 10) {
            KeyCap(label: number)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                    .font(.system(size: 12.5, weight: .medium))
                    .foregroundStyle(BlitzPalette.text)
                Text(detail)
                    .font(.system(size: 11.5))
                    .foregroundStyle(BlitzPalette.muted)
                    .fixedSize(horizontal: false, vertical: true)
            }
        }
    }
}

// MARK: - History Row

private struct HistoryRow: View {
    let item: ClipboardHistoryItem
    let isCopied: Bool
    let action: () -> Void

    @State private var isHovered = false

    private static let relativeFormatter: RelativeDateTimeFormatter = {
        let formatter = RelativeDateTimeFormatter()
        formatter.unitsStyle = .short
        return formatter
    }()

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: isCopied ? "checkmark" : item.workflowType.icon)
                    .font(.system(size: 11, weight: .semibold))
                    .foregroundStyle(isCopied ? BlitzPalette.green : item.workflowType.color)
                    .frame(width: 24)

                Text(item.text)
                    .font(.system(size: 12))
                    .foregroundStyle(BlitzPalette.text)
                    .lineLimit(1)

                Spacer(minLength: 6)

                Text(isCopied ? "Kopiert" : Self.relativeFormatter.localizedString(for: item.createdAt, relativeTo: Date()))
                    .font(.system(size: 11))
                    .foregroundStyle(isCopied ? BlitzPalette.green : BlitzPalette.faint)
                    .fixedSize()
            }
            .padding(.horizontal, 8)
            .frame(height: 30)
            .background(
                isHovered ? BlitzPalette.hover : .clear,
                in: RoundedRectangle(cornerRadius: 8, style: .continuous)
            )
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help("Erneut kopieren")
        .onHover { isHovered = $0 }
    }
}
