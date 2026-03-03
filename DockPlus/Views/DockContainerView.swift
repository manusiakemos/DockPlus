import SwiftUI
import UniformTypeIdentifiers

struct DockContainerView: View {
    let viewModel: DockViewModel
    let preferencesManager: PreferencesManager
    @State private var draggedItemId: String?

    private var iconSize: Double { preferencesManager.iconSize }
    private var isVertical: Bool { preferencesManager.dockPosition.isVertical }

    var body: some View {
        let layout = isVertical
            ? AnyLayout(VStackLayout(spacing: 2))
            : AnyLayout(HStackLayout(spacing: 2))

        layout {
            ForEach(viewModel.pinnedItems) { item in
                DockItemView(
                    item: item, icon: viewModel.icon(for: item),
                    iconSize: iconSize
                ) {
                    viewModel.activateApp(item)
                }
                .onDrag {
                    draggedItemId = item.id
                    return NSItemProvider(object: item.id as NSString)
                }
                .onDrop(
                    of: [UTType.text],
                    delegate: PinnedItemDropDelegate(
                        targetItem: item,
                        viewModel: viewModel,
                        draggedItemId: $draggedItemId
                    )
                )
                .contextMenu { contextMenu(for: item) }
            }

            if !viewModel.pinnedItems.isEmpty && !viewModel.runningOnlyItems.isEmpty {
                SeparatorView(isVertical: isVertical)
            }

            ForEach(viewModel.runningOnlyItems) { item in
                DockItemView(
                    item: item, icon: viewModel.icon(for: item),
                    iconSize: iconSize
                ) {
                    viewModel.activateApp(item)
                }
                .contextMenu { contextMenu(for: item) }
            }
        }
        .padding(isVertical ? .vertical : .horizontal, 12)
        .padding(isVertical ? .horizontal : .vertical, 4)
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
    @Binding var draggedItemId: String?

    func performDrop(info: DropInfo) -> Bool {
        draggedItemId = nil
        return true
    }

    func dropEntered(info: DropInfo) {
        guard let draggedId = draggedItemId, draggedId != targetItem.id else { return }
        withAnimation(.easeInOut(duration: 0.2)) {
            viewModel.reorderPinned(draggedId: draggedId, targetId: targetItem.id)
        }
    }

    func dropUpdated(info: DropInfo) -> DropProposal? {
        DropProposal(operation: .move)
    }
}
