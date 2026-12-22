import AppKit
import SwiftUI

@Observable
final class DockViewModel {
    let runningAppsService = RunningAppsService()
    let pinnedAppsStore = PinnedAppsStore()

    /// Shared by every display's dock so a pin can be dragged between them.
    var draggedItemID: String?

    @ObservationIgnored private var iconCache: [String: Image] = [:]

    var dockItems: [DockItem] {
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

    var pinnedItems: [DockItem] {
        dockItems.filter(\.isPinned)
    }

    var runningOnlyItems: [DockItem] {
        dockItems.filter { !$0.isPinned && $0.isRunning }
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

    func activateApp(_ item: DockItem) {
        if item.isRunning {
            if let app = runningAppsService.runningApps.first(where: {
                $0.bundleIdentifier == item.id
            }) {
                app.activate()
            }
        } else {
            NSWorkspace.shared.open(item.bundleURL)
        }
    }

    func quitApp(_ item: DockItem) {
        if let app = runningAppsService.runningApps.first(where: {
            $0.bundleIdentifier == item.id
        }) {
            app.terminate()
        }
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
