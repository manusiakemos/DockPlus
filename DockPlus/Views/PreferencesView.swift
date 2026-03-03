import SwiftUI

struct PreferencesView: View {
    let preferencesManager: PreferencesManager
    let screenManager: ScreenManager
    var onScreenChanged: (() -> Void)?
    var onAutoHideChanged: (() -> Void)?
    var onIconSizeChanged: (() -> Void)?
    var onPositionChanged: (() -> Void)?

    var body: some View {
        Form {
            Picker("Show dock on", selection: Binding(
                get: { preferencesManager.targetScreenID },
                set: {
                    preferencesManager.setTargetScreen($0)
                    onScreenChanged?()
                }
            )) {
                ForEach(screenManager.screens, id: \.displayID) { screen in
                    Text(screen.localizedName).tag(screen.displayID)
                }
            }

            Picker("Position", selection: Binding(
                get: { preferencesManager.dockPosition },
                set: {
                    preferencesManager.setDockPosition($0)
                    onPositionChanged?()
                }
            )) {
                ForEach(DockPosition.allCases) { position in
                    Text(position.label).tag(position)
                }
            }

            HStack {
                Text("Icon size")
                Slider(
                    value: Binding(
                        get: { preferencesManager.iconSize },
                        set: {
                            preferencesManager.setIconSize($0)
                            onIconSizeChanged?()
                        }
                    ),
                    in: 24...64,
                    step: 4
                )
                Text("\(Int(preferencesManager.iconSize))px")
                    .monospacedDigit()
                    .frame(width: 40)
            }

            Toggle("Auto-hide dock", isOn: Binding(
                get: { preferencesManager.autoHideEnabled },
                set: {
                    preferencesManager.setAutoHide($0)
                    onAutoHideChanged?()
                }
            ))

            Toggle("Launch at login", isOn: Binding(
                get: { preferencesManager.launchAtLogin },
                set: { preferencesManager.setLaunchAtLogin($0) }
            ))
        }
        .padding()
        .frame(width: 380, height: 240)
    }
}
