import AppKit
import SwiftUI

@Observable
final class DockViewModel {
    let runningAppsService = RunningAppsService()
    let screenAppsService = ScreenAppsService()
    let pinnedAppsStore = PinnedAppsStore()

    /// Shared by every display's dock so a pin can be dragged between them.
    var draggedItemID: String?

    @ObservationIgnored private var iconCache: [String: Image] = [:]

    private var allItems: [DockItem] {
        var items: [DockItem] = []

        for var pinned in pinnedAppsStore.pinnedApps {
            pinned.isLaunching = runningAppsService.launchingBundleIDs.contains(pinned.id)
            if runningAppsService.runningApps.contains(where: { $0.bundleIdentifier == pinned.id }) {
                pinned.isRunning = true
            }
            items.append(pinned)
        }

        let pinnedIds = Set(pinnedAppsStore.pinnedApps.map(\.id))
        for app in runningAppsService.runningApps {
            guard
                let bundleId = app.bundleIdentifier,
                !pinnedIds.contains(bundleId),
                let bundleURL = app.bundleURL
            else { continue }

            items.append(
                DockItem(
                    id: bundleId,
                    name: app.localizedName ?? "Unknown",
                    bundlePath: bundleURL.path,
                    isPinned: false,
                    isRunning: true
                ))
        }

        return items
    }

    /// Pinned apps first. With a display, only the apps that have a window on it.
    func items(openOn displayID: CGDirectDisplayID?) -> [DockItem] {
        guard let displayID else { return allItems }
        let openApps = runningAppsService.runningApps.filter { isOpen($0, on: displayID) }
        let openIDs = Set(openApps.compactMap(\.bundleIdentifier))
        return allItems.filter { openIDs.contains($0.id) }
    }

    private func isOpen(_ app: NSRunningApplication, on displayID: CGDirectDisplayID) -> Bool {
        screenAppsService.openApps[displayID]?.contains(app.processIdentifier) == true
    }

    /// The 128 pt bitmap of the app icon, which the native Dock uses at every size. SwiftUI would
    /// replace an `NSImage` with a smaller version of the icon that looks soft.
    func icon(for item: DockItem, scale: CGFloat, colorScheme: ColorScheme) -> Image {
        let key = "\(item.id) \(scale) \(colorScheme)"
        if let cached = iconCache[key] { return cached }

        let icon = NSWorkspace.shared.icon(forFile: item.bundlePath)
        var image = Image(nsImage: icon)
        NSAppearance(named: colorScheme == .dark ? .darkAqua : .aqua)?.performAsCurrentDrawingAppearance {
            var frame = CGRect(x: 0, y: 0, width: 128, height: 128)
            let transform = NSAffineTransform()
            transform.scale(by: scale)
            if let bitmap = icon.cgImage(forProposedRect: &frame, context: nil, hints: [.ctm: transform]) {
                image = Image(decorative: bitmap, scale: scale)
            }
        }
        iconCache[key] = image
        return image
    }

    /// With a display, this shows the app's window there instead of the one it used last.
    func activateApp(_ item: DockItem, openOn displayID: CGDirectDisplayID?) {
        // The window can have been minimized a moment ago.
        screenAppsService.refresh()
        let app = runningApp(for: item, openOn: displayID)
        if let app, let displayID, isOpen(app, on: displayID) {
            screenAppsService.raiseWindow(of: app.processIdentifier, on: displayID)
            app.activate()
        } else if !NSWorkspace.shared.open(app?.bundleURL ?? item.bundleURL) {
            // As in the native Dock, opening a running app brings back its minimized window. Activating
            // it does not, but still works when the app was moved or deleted.
            app?.activate()
        }
    }

    func quitApp(_ item: DockItem, openOn displayID: CGDirectDisplayID?) {
        runningApp(for: item, openOn: displayID)?.terminate()
    }

    /// An app can run more than once. With a display, this prefers the one that has a window on it.
    private func runningApp(for item: DockItem, openOn displayID: CGDirectDisplayID?) -> NSRunningApplication? {
        let instances = runningAppsService.runningApps.filter { $0.bundleIdentifier == item.id }
        guard let displayID else { return instances.first }
        return instances.first { isOpen($0, on: displayID) } ?? instances.first
    }

    func showInFinder(_ item: DockItem) {
        NSWorkspace.shared.selectFile(item.bundlePath, inFileViewerRootedAtPath: "")
    }

    func togglePin(_ item: DockItem) {
        if item.isPinned {
            pinnedAppsStore.removePin(id: item.id)
        } else {
            pinnedAppsStore.addPin(item)
        }
    }

    func pinAppFromURL(_ url: URL) {
        guard let bundle = Bundle(url: url),
            let bundleId = bundle.bundleIdentifier
        else { return }

        guard !pinnedAppsStore.pinnedApps.contains(where: { $0.id == bundleId }) else { return }

        let name =
            FileManager.default.displayName(atPath: url.path)
            .replacingOccurrences(of: ".app", with: "")
        let item = DockItem(id: bundleId, name: name, bundlePath: url.path, isPinned: true)
        pinnedAppsStore.addPin(item)
    }

    func reorderPinned(draggedId: String, targetId: String) {
        guard
            let fromIndex = pinnedAppsStore.pinnedApps.firstIndex(where: { $0.id == draggedId }),
            let toIndex = pinnedAppsStore.pinnedApps.firstIndex(where: { $0.id == targetId })
        else { return }
        pinnedAppsStore.reorder(fromIndex: fromIndex, toIndex: toIndex)
    }
}
