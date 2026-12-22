import SwiftUI
import UniformTypeIdentifiers

struct DockContainerView: View {
    let viewModel: DockViewModel
    let preferencesManager: PreferencesManager
    let layout: DockPanelLayout
    let onSizeChange: (CGSize) -> Void
    @Environment(\.accessibilityReduceMotion) private var reduceMotion

    private var isVertical: Bool { layout.position.isVertical }

    var body: some View {
        let pinnedItems = viewModel.pinnedItems
        let runningItems = viewModel.runningOnlyItems
        let itemCount = pinnedItems.count + runningItems.count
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
        .onGeometryChange(for: CGSize.self) { $0.size } action: { onSizeChange($0) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background {
            GeometryReader { proxy in
                let shape = RoundedRectangle(
                    cornerRadius: DockGeometry.cornerRadius(for: proxy.size), style: .circular)
                shape.fill(Theme.overlay)
                shape.strokeBorder(Theme.outline)
            }
        }
        .contentShape(Rectangle())
        .contextMenu { preferencesButton }
        .onDrop(of: [UTType.fileURL], isTargeted: nil) { providers in
            handleFinderDrop(providers)
        }
    }

    private func items(pinned: [DockItem], running: [DockItem], iconSize: Double) -> some View {
        let stack = isVertical
            ? AnyLayout(VStackLayout(spacing: DockGeometry.itemSpacing))
            : AnyLayout(HStackLayout(spacing: DockGeometry.itemSpacing))

        return stack {
            ForEach(pinned) { item in
                DockItemView(
                    item: item, icon: viewModel.icon(for: item),
                    iconSize: iconSize, position: layout.position
                ) {
                    viewModel.activateApp(item)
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
                SeparatorView(isVertical: isVertical, length: iconSize)
            }

            ForEach(running) { item in
                DockItemView(
                    item: item, icon: viewModel.icon(for: item),
                    iconSize: iconSize, position: layout.position
                ) {
                    viewModel.activateApp(item)
                }
                .contextMenu { contextMenu(for: item) }
            }
        }
        .padding(isVertical ? .vertical : .horizontal, DockGeometry.endPadding)
        .padding(isVertical ? .horizontal : .vertical, DockGeometry.sidePadding)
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
            Button("Quit") { viewModel.quitApp(item) }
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
