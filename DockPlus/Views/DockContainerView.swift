import SwiftUI
import UniformTypeIdentifiers

struct DockContainerView: View {
    let viewModel: DockViewModel
    let preferencesManager: PreferencesManager
    let layout: DockPanelLayout
    let onSizeChange: (CGSize) -> Void

    private var isVertical: Bool { preferencesManager.dockPosition.isVertical }

    var body: some View {
        let pinnedItems = viewModel.pinnedItems
        let runningItems = viewModel.runningOnlyItems
        let hasSeparator = !pinnedItems.isEmpty && !runningItems.isEmpty
        let iconSize = DockGeometry.fittedIconSize(
            preferred: preferencesManager.iconSize,
            itemCount: pinnedItems.count + runningItems.count,
            hasSeparator: hasSeparator,
            availableLength: layout.availableLength
        )
        let stack = isVertical
            ? AnyLayout(VStackLayout(spacing: DockGeometry.itemSpacing))
            : AnyLayout(HStackLayout(spacing: DockGeometry.itemSpacing))

        stack {
            ForEach(pinnedItems) { item in
                DockItemView(
                    item: item, icon: viewModel.icon(for: item),
                    iconSize: iconSize, isVertical: isVertical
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
                        viewModel: viewModel
                    )
                )
                .contextMenu { contextMenu(for: item) }
            }

            if hasSeparator {
                SeparatorView(isVertical: isVertical, length: iconSize)
            }

            ForEach(runningItems) { item in
                DockItemView(
                    item: item, icon: viewModel.icon(for: item),
                    iconSize: iconSize, isVertical: isVertical
                ) {
                    viewModel.activateApp(item)
                }
                .contextMenu { contextMenu(for: item) }
            }
        }
        .padding(isVertical ? .vertical : .horizontal, DockGeometry.endPadding)
        .padding(isVertical ? .horizontal : .vertical, 4)
        .fixedSize()
        .onGeometryChange(for: CGSize.self) { $0.size } action: { onSizeChange($0) }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .onDrop(of: [UTType.fileURL], isTargeted: nil) { providers in
            handleFinderDrop(providers)
        }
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

    func performDrop(info: DropInfo) -> Bool {
        viewModel.draggedItemID = nil
        return true
    }

    func dropEntered(info: DropInfo) {
        guard let draggedId = viewModel.draggedItemID, draggedId != targetItem.id else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            viewModel.reorderPinned(draggedId: draggedId, targetId: targetItem.id)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}
