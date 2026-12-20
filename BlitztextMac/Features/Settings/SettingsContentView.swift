import SwiftUI

struct SettingsContentView: View {
    enum Tab { case general, modes, system }

    @Bindable var appState: AppState
    @State private var selectedTab = Tab.general

    var body: some View {
        VStack(spacing: 0) {
            SegmentedControl(
                selection: $selectedTab,
                options: [(.general, "Allgemein"), (.modes, "Modi"), (.system, "System")]
            )
            .padding(.horizontal, 12)
            .padding(.vertical, 10)
            Hairline()

            ScrollView {
                Group {
                    switch selectedTab {
                    case .general: GeneralSettingsView(appState: appState)
                    case .modes: ModeSettingsView(appState: appState)
                    case .system: SystemSettingsView(appState: appState)
                    }
                }
                .padding(.horizontal, 12)
                .padding(.vertical, 14)
            }
            .frame(height: 460)
            .id(selectedTab)
        }
        .onAppear {
            appState.refreshAccessibilityPermission()
            selectedTab = needsSetup ? .system : .general
        }
    }

    private var needsSetup: Bool {
        !appState.accessibilityPermissionGranted
            || !appState.isConfigured
            || BlitztextInstallLocationService.shouldOfferMoveToApplications
    }
}
