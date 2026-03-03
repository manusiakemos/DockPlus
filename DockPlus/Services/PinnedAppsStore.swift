import AppKit

@Observable
final class PinnedAppsStore {
    private(set) var pinnedApps: [DockItem] = []

    private let fileURL: URL = {
        let appSupport = FileManager.default.urls(for: .applicationSupportDirectory, in: .userDomainMask).first!
        let dir = appSupport.appendingPathComponent("com.tabalongtech.DockPlus")
        try? FileManager.default.createDirectory(at: dir, withIntermediateDirectories: true)
        return dir.appendingPathComponent("pinned-apps.json")
    }()

    init() {
        loadPinnedApps()
    }

    private func loadPinnedApps() {
        if FileManager.default.fileExists(atPath: fileURL.path) {
            do {
                let data = try Data(contentsOf: fileURL)
                pinnedApps = try JSONDecoder().decode([DockItem].self, from: data)
            } catch {
                print("Failed to load pinned apps: \(error)")
                importFromNativeDock()
            }
        } else {
            importFromNativeDock()
        }
    }

    func save() {
        do {
            let data = try JSONEncoder().encode(pinnedApps)
            try data.write(to: fileURL, options: .atomic)
        } catch {
            print("Failed to save pinned apps: \(error)")
        }
    }

    func addPin(_ item: DockItem) {
        var pinned = item
        pinned.isPinned = true
        pinned.displayOrder = pinnedApps.count
        pinnedApps.append(pinned)
        save()
    }

    func removePin(id: String) {
        pinnedApps.removeAll { $0.id == id }
        reindex()
        save()
    }

    func movePin(from source: IndexSet, to destination: Int) {
        var items = pinnedApps
        let moving = source.map { items[$0] }
        items.removeAll { item in source.contains(pinnedApps.firstIndex(where: { $0.id == item.id }) ?? -1) }
        let insertAt = min(destination, items.count)
        items.insert(contentsOf: moving, at: insertAt)
        pinnedApps = items
        reindex()
        save()
    }

    func reorder(fromIndex: Int, toIndex: Int) {
        guard fromIndex != toIndex,
            fromIndex >= 0, fromIndex < pinnedApps.count,
            toIndex >= 0, toIndex < pinnedApps.count
        else { return }
        let item = pinnedApps.remove(at: fromIndex)
        pinnedApps.insert(item, at: toIndex)
        reindex()
        save()
    }

    private func reindex() {
        for i in pinnedApps.indices {
            pinnedApps[i].displayOrder = i
        }
    }

    private func importFromNativeDock() {
        let plistPath = NSHomeDirectory() + "/Library/Preferences/com.apple.dock.plist"
        guard
            let plistData = FileManager.default.contents(atPath: plistPath),
            let plist = try? PropertyListSerialization.propertyList(from: plistData, format: nil)
                as? [String: Any],
            let persistentApps = plist["persistent-apps"] as? [[String: Any]]
        else {
            return
        }

        var items: [DockItem] = []
        for (index, entry) in persistentApps.enumerated() {
            guard
                let tileData = entry["tile-data"] as? [String: Any],
                let fileData = tileData["file-data"] as? [String: Any],
                let urlString = fileData["_CFURLString"] as? String
            else {
                continue
            }

            let path: String
            if urlString.hasPrefix("file://") {
                path =
                    urlString
                    .replacingOccurrences(of: "file://", with: "")
                    .removingPercentEncoding ?? urlString
            } else {
                path = urlString
            }

            let cleanPath = path.hasSuffix("/") ? String(path.dropLast()) : path

            guard
                let bundle = Bundle(path: cleanPath),
                let bundleId = bundle.bundleIdentifier
            else {
                continue
            }

            let name =
                FileManager.default.displayName(atPath: cleanPath)
                .replacingOccurrences(of: ".app", with: "")

            items.append(
                DockItem(
                    id: bundleId,
                    name: name,
                    bundlePath: cleanPath,
                    isPinned: true,
                    displayOrder: index
                ))
        }

        pinnedApps = items
        save()
    }
}
