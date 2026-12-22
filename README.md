# DockPlus

A second dock for macOS that shows on every screen, for multi-monitor setups where only one screen gets the native dock.

![macOS](https://img.shields.io/badge/macOS-14.0+-blue)
![Swift](https://img.shields.io/badge/Swift-6.0-orange)

## Features

- **Every screen** - The dock appears on all connected screens, including newly plugged-in ones; turn off any screen in Preferences
- **Fits the screen** - Icons shrink when the app list is longer than the screen, and very long lists scroll
- **Dock position** - Bottom or left side of screen
- **Pinned apps** - Pin/unpin apps, reorder via drag-and-drop, drag `.app` files from Finder to pin
- **Running apps** - Shows all running apps with active indicator dots
- **Auto-hide** - Dock hides when mouse moves away, reappears at screen edge
- **Resizable icons** - Adjustable icon size (24-64px)
- **Light and dark** - Monochrome translucent look that follows the system appearance
- **Context menu** - Right-click to pin/unpin, show in Finder, or quit apps
- **Launch bounce** - Pinned icons bounce when their app launches
- **Launch at login** - Optional auto-start via SMAppService
- **Menu bar app** - Runs as a menu bar app, doesn't appear in its own dock

## Requirements

- macOS 14.0 (Sonoma) or later
- Xcode 16+ (for building from source)

## Install

### From DMG

Download the latest `.dmg` from Releases, open it, and drag DockPlus to Applications.

### Build from source

```bash
# Clone
git clone https://github.com/your-username/DockPlus.git
cd DockPlus

# Build and create DMG
chmod +x build.sh
./build.sh
```

The DMG will be created at `DockPlus.dmg` in the project root.

Alternatively, open `DockPlus.xcodeproj` in Xcode and run (Cmd+R).

## Usage

1. Launch DockPlus - it appears as a menu bar icon
2. The dock appears on every connected screen
3. Click the menu bar icon to access **Preferences**:
   - **Show dock on** - Turn the dock on or off per screen
   - **Position** - Bottom or Left
   - **Icon size** - Slider from 24px to 64px
   - **Auto-hide** - Toggle automatic hiding
   - **Launch at login** - Start automatically on login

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
│   └── AutoHideController
├── ScreenManager
└── PreferencesManager
```

## License

MIT. The bundled Google Sans Flex font is licensed under the [SIL Open Font License 1.1](DockPlus/Resources/Fonts/GoogleSansFlex-OFL.txt).
