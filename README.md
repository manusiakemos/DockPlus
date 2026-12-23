# DockPlus

A second dock for macOS, for multi-monitor setups where only one screen gets the native dock.

![macOS](https://img.shields.io/badge/macOS-14.0+-blue)
![Swift](https://img.shields.io/badge/Swift-6.0-orange)

## Features

- **A dock per screen** - Every extra screen gets its own dock, including newly plugged-in ones. The main display keeps the native Dock
- **Looks like the native Dock** - Same size, spacing and glass, and it follows the icon size set in System Settings
- **Makes room** - Maximized and tiled windows stop at the dock instead of sliding under it
- **Full screen** - The dock hides while an app is in full screen and reappears at the screen edge
- **Fits the screen** - Icons shrink when the app list is longer than the screen, and very long lists scroll
- **Position per screen** - Left, bottom, right or off, chosen separately for each screen
- **Apps per screen** - A dock can show only the apps with a window on its screen. Icons follow windows to other screens
- **Pinned apps** - Pin/unpin apps, reorder via drag-and-drop, drag `.app` files from Finder to pin
- **Running apps** - Shows all running apps with indicator dots. Clicking one whose windows are all minimized brings a window back
- **Auto-hide** - Dock hides when mouse moves away, reappears at screen edge
- **Resizable icons** - Or choose your own icon size (16-128px)
- **Light and dark** - Follows the system appearance
- **Context menu** - Right-click to pin/unpin, show in Finder, or quit apps
- **Launch bounce** - Pinned icons bounce when their app launches
- **Launch at login** - Optional auto-start via SMAppService
- **Automatic updates** - Checks GitHub Releases at launch and daily, and installs new versions from within the app
- **Menu bar app** - Runs as a menu bar app, doesn't appear in its own dock

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 26+ (for building from source)

## Install

### From DMG

1. Download the `.dmg` from the [latest release](https://github.com/manusiakemos/DockPlus/releases/latest). It runs on Apple silicon and Intel Macs.
2. Open it and drag DockPlus to Applications.
3. Open DockPlus. If macOS blocks it, go to **System Settings > Privacy & Security** and click **Open Anyway**. This is needed once, because the app is not notarized yet.

DockPlus 1.0 has no updater, so replace it with this version by hand once.

### Build from source

```bash
# Clone
git clone https://github.com/manusiakemos/DockPlus.git
cd DockPlus

# Build and create DMG
./build.sh
```

The DMG is written to `dist/`.

Alternatively, open `DockPlus.xcodeproj` in Xcode and run (Cmd+R).

## Usage

1. Launch DockPlus - it appears as a menu bar icon
2. The dock appears on the left of every screen except the main display. With a single screen, pick a position in Preferences to show it
3. Allow **Accessibility** access when macOS asks for it. macOS only reserves space for its own Dock, so DockPlus needs this access to move maximized windows, and to pick the window on the right screen when an app is open on several. Everything else works without it
4. Open **Preferences** by right-clicking the dock, from the menu bar icon, or by opening DockPlus again:
   - **Screens** - Choose Off, Left, Bottom or Right for each screen
   - **Only apps open on this screen** - Show the apps with a window on that screen, and nothing else. Minimized windows do not count, and the dock disappears while the screen is empty
   - **Match the Dock** - Turn off to choose your own icon size
   - **Auto-hide** - Toggle automatic hiding
   - **Launch at login** - Start automatically on login
   - **Updates** - Check for and install new versions automatically

See [docs/release.md](docs/release.md) for publishing a release.

## Architecture

Hybrid AppKit + SwiftUI:

- **AppKit** - Window management via `NSPanel` (floating, non-activating, borderless)
- **SwiftUI** - UI rendering via `NSHostingView`
- **@Observable** - State management with Swift Observation framework

```
AppDelegate
├── StatusBarController (menu bar icon)
├── DockManager
│   ├── DockPanelController (one per screen)
│   │   └── DockPanel (NSPanel)
│   │       └── NSHostingView
│   │           └── DockContainerView (SwiftUI)
│   │               ├── Pinned Apps
│   │               ├── Separator
│   │               └── Running Apps
│   ├── AutoHideController
│   └── WindowFitter (keeps other apps' windows clear of the docks)
├── DockViewModel
│   ├── RunningAppsService
│   ├── ScreenAppsService (which apps have a window on which screen)
│   └── PinnedAppsStore
├── AccessibilityAccess
├── AppUpdater (Sparkle)
├── ScreenManager
└── PreferencesManager
```

## License

MIT. The bundled Google Sans Flex font is licensed under the [SIL Open Font License 1.1](DockPlus/Resources/Fonts/GoogleSansFlex-OFL.txt).
