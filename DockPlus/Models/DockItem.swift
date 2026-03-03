import AppKit

struct DockItem: Identifiable, Equatable, Codable, Sendable {
    let id: String
    let name: String
    let bundlePath: String
    var isPinned: Bool
    var isRunning: Bool
    var isActive: Bool
    var isLaunching: Bool
    var displayOrder: Int

    var bundleURL: URL {
        URL(fileURLWithPath: bundlePath)
    }

    enum CodingKeys: String, CodingKey {
        case id, name, bundlePath, isPinned, displayOrder
    }

    init(
        id: String,
        name: String,
        bundlePath: String,
        isPinned: Bool = false,
        isRunning: Bool = false,
        isActive: Bool = false,
        isLaunching: Bool = false,
        displayOrder: Int = 0
    ) {
        self.id = id
        self.name = name
        self.bundlePath = bundlePath
        self.isPinned = isPinned
        self.isRunning = isRunning
        self.isActive = isActive
        self.isLaunching = isLaunching
        self.displayOrder = displayOrder
    }

    nonisolated init(from decoder: Decoder) throws {
        let container = try decoder.container(keyedBy: CodingKeys.self)
        id = try container.decode(String.self, forKey: .id)
        name = try container.decode(String.self, forKey: .name)
        bundlePath = try container.decode(String.self, forKey: .bundlePath)
        isPinned = try container.decode(Bool.self, forKey: .isPinned)
        displayOrder = try container.decode(Int.self, forKey: .displayOrder)
        isRunning = false
        isActive = false
        isLaunching = false
    }

    nonisolated func encode(to encoder: Encoder) throws {
        var container = encoder.container(keyedBy: CodingKeys.self)
        try container.encode(id, forKey: .id)
        try container.encode(name, forKey: .name)
        try container.encode(bundlePath, forKey: .bundlePath)
        try container.encode(isPinned, forKey: .isPinned)
        try container.encode(displayOrder, forKey: .displayOrder)
    }
}
