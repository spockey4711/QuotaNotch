//
//  SettingsView.swift
//  QuotaNotch
//

import Defaults
import LaunchAtLogin
import Sparkle
import SwiftUI

struct SettingsView: View {
    @State private var selectedTab = "General"
    let updaterController: SPUStandardUpdaterController?

    init(updaterController: SPUStandardUpdaterController? = nil) {
        self.updaterController = updaterController
    }

    var body: some View {
        NavigationSplitView {
            List(selection: $selectedTab) {
                NavigationLink(value: "General") {
                    Label("General", systemImage: "gear")
                }
                NavigationLink(value: "About") {
                    Label("About", systemImage: "info.circle")
                }
            }
            .listStyle(.sidebar)
            .toolbar(removing: .sidebarToggle)
            .navigationSplitViewColumnWidth(180)
        } detail: {
            switch selectedTab {
            case "About":
                About(updaterController: updaterController)
            default:
                GeneralSettings()
            }
        }
        .navigationSplitViewStyle(.balanced)
        .toolbar(removing: .sidebarToggle)
        .formStyle(.grouped)
        .frame(width: 700)
        .background(Color(nsColor: .windowBackgroundColor))
        .tint(.accentColor)
    }
}

struct GeneralSettings: View {
    @State private var screens = Self.availableScreens
    @ObservedObject private var coordinator = BoringViewCoordinator.shared

    @Default(.minimumHoverDuration) private var minimumHoverDuration
    @Default(.nonNotchHeight) private var nonNotchHeight
    @Default(.nonNotchHeightMode) private var nonNotchHeightMode
    @Default(.notchHeight) private var notchHeight
    @Default(.notchHeightMode) private var notchHeightMode
    @Default(.showOnAllDisplays) private var showOnAllDisplays
    @Default(.automaticallySwitchDisplay) private var automaticallySwitchDisplay
    @Default(.openNotchOnHover) private var openNotchOnHover

    private static var availableScreens: [(uuid: String, name: String)] {
        NSScreen.screens.compactMap { screen in
            guard let uuid = screen.displayUUID else { return nil }
            return (uuid, screen.localizedName)
        }
    }

    var body: some View {
        Form {
            Section("System") {
                Defaults.Toggle(key: .menubarIcon) {
                    Text("Show menu bar icon")
                }
                LaunchAtLogin.Toggle("Launch at login")

                Defaults.Toggle(key: .showOnAllDisplays) {
                    Text("Show on all displays")
                }
                .onChange(of: showOnAllDisplays) {
                    NotificationCenter.default.post(name: .showOnAllDisplaysChanged, object: nil)
                }

                Picker("Preferred display", selection: $coordinator.preferredScreenUUID) {
                    ForEach(screens, id: \.uuid) { screen in
                        Text(screen.name).tag(screen.uuid as String?)
                    }
                }
                .disabled(showOnAllDisplays)

                Defaults.Toggle(key: .automaticallySwitchDisplay) {
                    Text("Automatically switch displays")
                }
                .onChange(of: automaticallySwitchDisplay) {
                    NotificationCenter.default.post(
                        name: .automaticallySwitchDisplayChanged,
                        object: nil
                    )
                }
                .disabled(showOnAllDisplays)
            }

            Section("Notch sizing") {
                Picker("Notch height on notch displays", selection: $notchHeightMode) {
                    Text("Match real notch height").tag(WindowHeightMode.matchRealNotchSize)
                    Text("Match menu bar height").tag(WindowHeightMode.matchMenuBar)
                    Text("Custom height").tag(WindowHeightMode.custom)
                }
                .onChange(of: notchHeightMode) {
                    notchHeight = notchHeightMode == .matchMenuBar ? 44 : 38
                    notifyNotchSizeChanged()
                }

                if notchHeightMode == .custom {
                    Slider(value: $notchHeight, in: 15...45, step: 1) {
                        Text("Custom notch size - \(notchHeight, specifier: "%.0f")")
                    }
                    .onChange(of: notchHeight, notifyNotchSizeChanged)
                }

                Picker("Notch height on non-notch displays", selection: $nonNotchHeightMode) {
                    Text("Match menu bar height").tag(WindowHeightMode.matchMenuBar)
                    Text("Match real notch height").tag(WindowHeightMode.matchRealNotchSize)
                    Text("Custom height").tag(WindowHeightMode.custom)
                }
                .onChange(of: nonNotchHeightMode) {
                    nonNotchHeight = nonNotchHeightMode == .matchMenuBar ? 24 : 32
                    notifyNotchSizeChanged()
                }

                if nonNotchHeightMode == .custom {
                    Slider(value: $nonNotchHeight, in: 15...40, step: 1) {
                        Text("Custom notch size - \(nonNotchHeight, specifier: "%.0f")")
                    }
                    .onChange(of: nonNotchHeight, notifyNotchSizeChanged)
                }
            }

            Section("Notch behavior") {
                Defaults.Toggle(key: .openNotchOnHover) {
                    Text("Open notch on hover")
                }

                if openNotchOnHover {
                    Slider(value: $minimumHoverDuration, in: 0...1, step: 0.1) {
                        HStack {
                            Text("Hover delay")
                            Spacer()
                            Text("\(minimumHoverDuration, specifier: "%.1f")s")
                                .foregroundStyle(.secondary)
                        }
                    }
                }
            }
        }
        .navigationTitle("General")
        .toolbar {
            Button("Quit app") {
                NSApp.terminate(nil)
            }
        }
        .onReceive(NotificationCenter.default.publisher(for: NSApplication.didChangeScreenParametersNotification)) { _ in
            screens = Self.availableScreens
        }
    }

    private func notifyNotchSizeChanged() {
        NotificationCenter.default.post(name: .notchHeightChanged, object: nil)
    }
}

struct About: View {
    let updaterController: SPUStandardUpdaterController?

    var body: some View {
        Form {
            Section {
                HStack(spacing: 14) {
                    Image("QuotaNotchIcon")
                        .resizable()
                        .aspectRatio(contentMode: .fit)
                        .frame(width: 56, height: 56)
                    VStack(alignment: .leading, spacing: 3) {
                        Text("QuotaNotch")
                            .font(.title2.weight(.semibold))
                        Text("Media controls and AI usage limits in the notch")
                            .foregroundStyle(.secondary)
                    }
                }
            }

            Section("Version info") {
                LabeledContent("Version", value: Bundle.main.releaseVersionNumber ?? "Unknown")
                LabeledContent("Build", value: Bundle.main.buildVersionNumber ?? "Unknown")
            }

            if let updaterController {
                UpdaterSettingsView(updater: updaterController.updater)
                CheckForUpdatesView(updater: updaterController.updater)
            }

            Section {
                HStack {
                    Link("QuotaNotch on GitHub", destination: productPage)
                    Spacer()
                    Link("Boring Notch upstream", destination: upstreamPage)
                }
            }

            Text("QuotaNotch is a GPLv3 fork based on Boring Notch")
                .foregroundStyle(.secondary)
                .frame(maxWidth: .infinity)
        }
        .navigationTitle("About")
    }
}
