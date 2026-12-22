import SwiftUI

struct PreferencesView: View {
    let preferencesManager: PreferencesManager
    let screenManager: ScreenManager

    var body: some View {
        Form {
            Section("Show dock on") {
                ForEach(screenManager.screens, id: \.displayID) { screen in
                    Toggle(screen.localizedName, isOn: Binding(
                        get: { preferencesManager.isDockEnabled(on: screen) },
                        set: { preferencesManager.setDockEnabled($0, on: screen) }
                    ))
                }
            }

            Picker("Position", selection: Binding(
                get: { preferencesManager.dockPosition },
                set: {
                    preferencesManager.setDockPosition($0)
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
                }
            ))

            Toggle("Launch at login", isOn: Binding(
                get: { preferencesManager.launchAtLogin },
                set: { preferencesManager.setLaunchAtLogin($0) }
            ))
        }
        .formStyle(.grouped)
        .frame(width: 380, height: 360)
    }
}
