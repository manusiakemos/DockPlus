import SwiftUI
import UniformTypeIdentifiers

struct DockContainerView: View {
    let viewModel: DockViewModel
    let preferencesManager: PreferencesManager
    let layout: DockPanelLayout
    let onSizeChange: (CGSize) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion
    @Environment(\.displayScale) private var displayScale
    @Environment(\.colorScheme) private var colorScheme

    private var isVertical: Bool { layout.position.isVertical }

    /// The dock's display if it only shows the apps open there.
    private var filteredDisplayID: CGDirectDisplayID? {
        preferencesManager.showsOnlyOpenApps(on: layout.screen) ? layout.screen.displayID : nil
    }

    var body: some View {
        let allItems = viewModel.items(openOn: filteredDisplayID)
        let pinnedItems = allItems.filter(\.isPinned)
        let runningItems = allItems.filter { !$0.isPinned }
        let itemCount = allItems.count
        let hasSeparator = !pinnedItems.isEmpty && !runningItems.isEmpty
        let iconSize = DockGeometry.fittedIconSize(
            preferred: preferencesManager.iconSize,
            itemCount: itemCount,
            hasSeparator: hasSeparator,
            availableLength: layout.availableLength
        )
        let length = DockGeometry.dockLength(
            iconSize: iconSize, itemCount: itemCount, hasSeparator: hasSeparator)

        Group {
            if length > layout.availableLength {
                ScrollView(isVertical ? .vertical : .horizontal, showsIndicators: false) {
                    items(pinned: pinnedItems, running: runningItems, iconSize: iconSize)
                }
                .frame(
                    width: isVertical ? nil : layout.availableLength,
                    height: isVertical ? layout.availableLength : nil
                )
            } else {
                items(pinned: pinnedItems, running: runningItems, iconSize: iconSize)
            }
        }
        .fixedSize()
        .onGeometryChange(for: CGSize.self) { itemCount == 0 ? .zero : $0.size } action: { onSizeChange($0) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .contentShape(Rectangle())
        .contextMenu { preferencesButton }
        .onDrop(of: [UTType.fileURL], isTargeted: nil) { providers in
            handleFinderDrop(providers)
        }
    }

    private func items(pinned: [DockItem], running: [DockItem], iconSize: Double) -> some View {
        let stack = isVertical
            ? AnyLayout(VStackLayout(spacing: 0))
            : AnyLayout(HStackLayout(spacing: 0))

        return stack {
            ForEach(pinned) { item in
                DockItemView(
                    item: item,
                    icon: viewModel.icon(for: item, scale: displayScale, colorScheme: colorScheme),
                    iconSize: iconSize, position: layout.position
                ) {
                    viewModel.activateApp(item, openOn: filteredDisplayID)
                }
                .onDrag {
                    viewModel.draggedItemID = item.id
                    return NSItemProvider(object: item.id as NSString)
                }
                .onDrop(
                    of: [UTType.text],
                    delegate: PinnedItemDropDelegate(
                        targetItem: item,
                        viewModel: viewModel,
                        reduceMotion: reduceMotion
                    )
                )
                .contextMenu { contextMenu(for: item) }
            }

            if !pinned.isEmpty && !running.isEmpty {
                SeparatorView(isVertical: isVertical, iconSize: iconSize)
            }

            ForEach(running) { item in
                DockItemView(
                    item: item,
                    icon: viewModel.icon(for: item, scale: displayScale, colorScheme: colorScheme),
                    iconSize: iconSize, position: layout.position
                ) {
                    viewModel.activateApp(item, openOn: filteredDisplayID)
                }
                .contextMenu { contextMenu(for: item) }
            }
        }
        .padding(isVertical ? .vertical : .horizontal, DockGeometry.endPadding(iconSize: iconSize))
    }

    @ViewBuilder
    private func contextMenu(for item: DockItem) -> some View {
        if item.isPinned {
            Button("Remove from Dock") { viewModel.togglePin(item) }
        } else {
            Button("Pin to Dock") { viewModel.togglePin(item) }
        }

        Button("Show in Finder") { viewModel.showInFinder(item) }

        if item.isRunning {
            Divider()
            Button("Quit") { viewModel.quitApp(item, openOn: filteredDisplayID) }
        }

        Divider()
        preferencesButton
    }

    private var preferencesButton: some View {
        Button("DockPlus Preferences…") {
            NSApp.sendAction(#selector(AppDelegate.showPreferences), to: nil, from: nil)
        }
    }

    private func handleFinderDrop(_ providers: [NSItemProvider]) -> Bool {
        var didHandle = false
        for provider in providers {
            if provider.hasItemConformingToTypeIdentifier(UTType.fileURL.identifier) {
                provider.loadItem(forTypeIdentifier: UTType.fileURL.identifier, options: nil) {
                    item, _ in
                    guard let data = item as? Data,
                        let url = URL(dataRepresentation: data, relativeTo: nil),
                        url.pathExtension == "app"
                    else { return }
                    DispatchQueue.main.async {
                        viewModel.pinAppFromURL(url)
                    }
                }
                didHandle = true
            }
        }
        return didHandle
    }
}

struct PinnedItemDropDelegate: DropDelegate {
    let targetItem: DockItem
    let viewModel: DockViewModel
    let reduceMotion: Bool

    func performDrop(info: DropInfo) -> Bool {
        viewModel.draggedItemID = nil
        return true
    }

    func dropEntered(info: DropInfo) {
        guard let draggedId = viewModel.draggedItemID, draggedId != targetItem.id else { return }
        withAnimation(reduceMotion ? nil : Theme.move) {
            viewModel.reorderPinned(draggedId: draggedId, targetId: targetItem.id)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}
