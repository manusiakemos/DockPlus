import SwiftUI

struct PreferencesView: View {
    let preferencesManager: PreferencesManager
    let screenManager: ScreenManager
    let updater: AppUpdater
    let accessibilityAccess: AccessibilityAccess

    var body: some View {
        ViewThatFits(in: .vertical) {
            content
            ScrollView { content }
        }
        .frame(width: 460)
        .frame(maxHeight: maxHeight)
        .background(Theme.surface.ignoresSafeArea())
    }

    /// Leaves room for the title bar on the smallest connected screen.
    private var maxHeight: CGFloat {
        (screenManager.screens.map(\.visibleFrame.height).min() ?? 800) - 48
    }

    private var content: some View {
        VStack(alignment: .leading, spacing: Theme.spaceMD) {
            header
            screens
            appearance
            behavior
            updates
        }
        .padding([.horizontal, .bottom], Theme.spaceLG)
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
                VStack(alignment: .leading, spacing: Theme.spaceSM) {
                    SettingLabel(title: screen.localizedName, detail: detail(for: screen))
                    SegmentedPills(
                        label: "Dock position on \(screen.localizedName)",
                        options: positionOptions,
                        selection: Binding(
                            get: { preferencesManager.dockPosition(on: screen) },
                            set: { preferencesManager.setDockPosition($0, on: screen) }
                        )
                    )
                    SettingToggle(
                        title: "Only apps open on this screen",
                        detail: "Hides pinned apps without a window here",
                        isOn: Binding(
                            get: { preferencesManager.showsOnlyOpenApps(on: screen) },
                            set: { preferencesManager.setShowsOnlyOpenApps($0, on: screen) }
                        )
                    )
                    .disabled(preferencesManager.dockPosition(on: screen) == nil)
                    .accessibilityLabel("Only apps open on \(screen.localizedName)")
                    .accessibilityHint("Hides pinned apps without a window there")
                }
            }
        }
    }

    private var positionOptions: [(value: DockPosition?, title: String)] {
        [(nil, "Off")] + DockPosition.allCases.map { ($0, $0.label) }
    }

    private var appearance: some View {
        let matchesDock = preferencesManager.customIconSize == nil
        return Card(title: "Appearance") {
            SettingToggle(
                title: "Match the Dock",
                detail: "Use the icon size from System Settings",
                isOn: Binding(
                    get: { matchesDock },
                    set: { preferencesManager.setCustomIconSize($0 ? nil : preferencesManager.iconSize) }
                )
            )
            SettingRow(title: "Icon size") {
                Slider(
                    value: Binding(
                        get: { preferencesManager.iconSize },
                        set: { preferencesManager.setCustomIconSize($0.rounded()) }
                    ),
                    in: DockGeometry.iconSizes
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
            .disabled(matchesDock)
            .opacity(matchesDock ? 0.5 : 1)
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
            if !accessibilityAccess.isGranted && !preferencesManager.autoHideEnabled {
                SettingRow(
                    title: "Make room for the dock",
                    detail: "Allow Accessibility access so that maximized windows stop at the dock"
                ) {
                    Button("Allow…") { accessibilityAccess.openSettings() }
                        .buttonStyle(SecondaryPillButtonStyle())
                }
            }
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
            SettingToggle(
                title: "Check for updates automatically",
                isOn: Binding(
                    get: { updater.checksAutomatically },
                    set: { updater.setChecksAutomatically($0) }
                )
            )
            SettingToggle(
                title: "Install updates automatically",
                detail: "Downloads in the background and installs when DockPlus quits",
                isOn: Binding(
                    get: { updater.installsAutomatically },
                    set: { updater.setInstallsAutomatically($0) }
                )
            )
            .disabled(!updater.checksAutomatically)
            Button("Check for Updates…") { updater.checkForUpdates() }
                .buttonStyle(SecondaryPillButtonStyle())
                .disabled(!updater.canCheckForUpdates)
        }
    }

    private func detail(for screen: NSScreen) -> String {
        let size = "\(Int(screen.frame.width)) × \(Int(screen.frame.height))"
        return screen.isMainDisplay ? "\(size), main display" : size
    }
}

extension Bundle {
    var shortVersion: String {
        object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "unknown"
    }
}
