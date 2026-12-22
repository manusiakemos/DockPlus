import SwiftUI

struct PreferencesView: View {
    let preferencesManager: PreferencesManager
    let screenManager: ScreenManager
    @Bindable var updater: AppUpdater

    var body: some View {
        VStack(alignment: .leading, spacing: Theme.spaceMD) {
            header
            screens
            appearance
            behavior
            updates
        }
        .padding([.horizontal, .bottom], Theme.spaceLG)
        .frame(width: 460)
        .fixedSize(horizontal: false, vertical: true)
        .background(Theme.surface.ignoresSafeArea())
    }

    private var header: some View {
        HStack(spacing: Theme.spaceMD) {
            Image(nsImage: NSApp.applicationIconImage)
                .resizable()
                .frame(width: 48, height: 48)
                .accessibilityHidden(true)
            VStack(alignment: .leading, spacing: 2) {
                Text("DockPlus")
                    .textStyle(Theme.title)
                    .foregroundStyle(Theme.onSurface)
                Text("Version \(Bundle.main.shortVersion)")
                    .textStyle(Theme.caption)
                    .foregroundStyle(Theme.onSurfaceVariant)
            }
        }
        .padding(.bottom, Theme.spaceSM)
    }

    private var screens: some View {
        Card(title: "Screens") {
            ForEach(screenManager.screens, id: \.displayID) { screen in
                SettingToggle(
                    title: screen.localizedName,
                    detail: detail(for: screen),
                    isOn: Binding(
                        get: { preferencesManager.isDockEnabled(on: screen) },
                        set: { preferencesManager.setDockEnabled($0, on: screen) }
                    )
                )
            }
        }
    }

    private var appearance: some View {
        Card(title: "Appearance") {
            SettingRow(title: "Position") {
                SegmentedPills(
                    label: "Position",
                    options: DockPosition.allCases.map { ($0, $0.label) },
                    selection: Binding(
                        get: { preferencesManager.dockPosition },
                        set: { preferencesManager.setDockPosition($0) }
                    )
                )
            }

            SettingRow(title: "Icon size") {
                Slider(
                    value: Binding(
                        get: { preferencesManager.iconSize },
                        set: { preferencesManager.setIconSize($0) }
                    ),
                    in: 24...64,
                    step: 4
                ) {
                    Text("Icon size")
                }
                .labelsHidden()
                .tint(Theme.onSurfaceVariant)
                .frame(width: 180)
                Text("\(Int(preferencesManager.iconSize)) px")
                    .textStyle(Theme.caption)
                    .monospacedDigit()
                    .foregroundStyle(Theme.onSurfaceVariant)
                    .frame(width: 40, alignment: .trailing)
            }
        }
    }

    private var behavior: some View {
        Card(title: "Behavior") {
            SettingToggle(
                title: "Auto-hide",
                detail: "Show the dock when the pointer reaches the screen edge",
                isOn: Binding(
                    get: { preferencesManager.autoHideEnabled },
                    set: { preferencesManager.setAutoHide($0) }
                )
            )
            SettingToggle(
                title: "Launch at login",
                isOn: Binding(
                    get: { preferencesManager.launchAtLogin },
                    set: { preferencesManager.setLaunchAtLogin($0) }
                )
            )
        }
    }

    private var updates: some View {
        Card(title: "Updates") {
            SettingToggle(title: "Check for updates automatically", isOn: $updater.checksAutomatically)
            SettingToggle(
                title: "Install updates automatically",
                detail: "Downloads in the background and installs when DockPlus quits",
                isOn: $updater.installsAutomatically
            )
            .disabled(!updater.checksAutomatically)
            Button("Check for Updates…") { updater.checkForUpdates() }
                .buttonStyle(SecondaryPillButtonStyle())
        }
    }

    private func detail(for screen: NSScreen) -> String {
        let size = "\(Int(screen.frame.width)) × \(Int(screen.frame.height))"
        return screen.displayID == CGMainDisplayID() ? "\(size), main display" : size
    }
}

extension Bundle {
    var shortVersion: String {
        object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
    }
}
