import AppKit
import SwiftUI

final class ContentViewState: ObservableObject {
    @Published var wallpaperPendingDeletion: Wallpaper?
    @Published var wallpaperForRename: Wallpaper?
    @Published var isBatchSelecting = false
    @Published var batchSelection: Set<String> = []
    @Published var isBatchDeleteConfirmationPresented = false
    @Published var isSettingsPresented = false
}

struct ContentView: View {
    @EnvironmentObject private var store: WallpaperStore
    @StateObject private var viewState = ContentViewState()

    var body: some View {
        VStack(spacing: 0) {
            header
            Divider()
            content
            if viewState.isBatchSelecting {
                Divider()
                batchFooter
            } else if store.selectedWallpaper != nil {
                Divider()
                footer
            }
        }
        .frame(minWidth: 720, minHeight: 500)
        .alert(
            "操作失败",
            isPresented: Binding(
                get: { store.errorMessage != nil },
                set: { if !$0 { store.errorMessage = nil } }
            )
        ) {
            Button("好") { store.errorMessage = nil }
        } message: {
            Text(store.errorMessage ?? "未知错误")
        }
        .confirmationDialog(
            "删除这张壁纸？",
            isPresented: Binding(
                get: { viewState.wallpaperPendingDeletion != nil },
                set: { if !$0 { viewState.wallpaperPendingDeletion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let wallpaper = viewState.wallpaperPendingDeletion {
                    store.delete(wallpaper)
                    viewState.batchSelection.remove(wallpaper.id)
                }
                viewState.wallpaperPendingDeletion = nil
            }
            Button("取消", role: .cancel) {
                viewState.wallpaperPendingDeletion = nil
            }
        } message: {
            Text("图片会从 App 的壁纸库中移除，原始文件不受影响。")
        }
        .confirmationDialog(
            "删除选中的壁纸？",
            isPresented: $viewState.isBatchDeleteConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                store.delete(ids: deletableBatchSelection)
                viewState.batchSelection.removeAll()
                viewState.isBatchSelecting = false
            }
            Button("取消", role: .cancel) {}
        } message: {
            Text("将删除选中的 \(deletableBatchSelection.count) 张图片，原始文件不受影响。")
        }
        .sheet(
            item: Binding(
                get: { viewState.wallpaperForRename },
                set: { viewState.wallpaperForRename = $0 }
            )
        ) { wallpaper in
            RenameWallpaperView(wallpaper: wallpaper, store: store)
        }
        .sheet(isPresented: $viewState.isSettingsPresented) {
            AppSettingsView(store: store)
        }
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 3) {
                Text("桌面壁纸")
                    .font(.title2.bold())
                Text("壁纸库中有 \(store.wallpapers.count) 张图片")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            Spacer()
            if !viewState.isBatchSelecting {
                Button {
                    viewState.isSettingsPresented = true
                } label: {
                    Image(systemName: "gearshape")
                }
                .help("设置")
                .accessibilityLabel("设置")
            }
            Button(viewState.isBatchSelecting ? "完成" : "批量选择") {
                viewState.isBatchSelecting.toggle()
                viewState.batchSelection.removeAll()
                store.clearSelection()
            }
            if !viewState.isBatchSelecting {
                Button {
                    store.importWallpapers()
                } label: {
                    Label("添加图片", systemImage: "plus")
                }
                .keyboardShortcut("o", modifiers: .command)
            }
        }
        .padding(20)
    }

    @ViewBuilder
    private var content: some View {
        if store.wallpapers.isEmpty {
            VStack(spacing: 14) {
                Spacer()
                Image(systemName: "photo.badge.plus")
                    .font(.system(size: 42))
                    .foregroundStyle(.secondary)
                Text("还没有壁纸")
                    .font(.headline)
                Text("选择本地图片，复制到 App 的壁纸库后即可管理和设置。")
                    .font(.callout)
                    .foregroundStyle(.secondary)
                Button("添加图片") { store.importWallpapers() }
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(perform: clearSelection)
        } else {
            ScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    if !viewState.isBatchSelecting && !currentWallpapers.isEmpty {
                        wallpaperSection(title: "当前壁纸", wallpapers: currentWallpapers)
                    }
                    ForEach(dateGroups) { group in
                        wallpaperSection(title: group.title, wallpapers: group.wallpapers)
                    }
                }
                .padding(18)
            }
            .contentShape(Rectangle())
            .onTapGesture(perform: clearSelection)
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text(store.selectedWallpaper.map { "\($0.name) · \($0.formattedFileSize)" } ?? "")
                .lineLimit(1)
                .foregroundStyle(.secondary)
            Spacer()
            Button("删除") {
                viewState.wallpaperPendingDeletion = store.selectedWallpaper
            }
            .foregroundStyle(.red)
            .disabled(store.selectedWallpaper.map { store.isActive($0) } == true)
            Button("设为桌面背景") {
                store.setDesktopBackground()
            }
            .keyboardShortcut(.defaultAction)
        }
        .padding(16)
    }

    private var batchFooter: some View {
        HStack(spacing: 12) {
            Text("已选择 \(viewState.batchSelection.count) 张图片")
                .foregroundStyle(.secondary)
            Spacer()
            Button(isAllSelected ? "取消全选" : "全选") {
                if isAllSelected {
                    viewState.batchSelection.removeAll()
                    viewState.isBatchSelecting = false
                } else {
                    viewState.batchSelection = Set(visibleWallpapers.map(\.id))
                }
            }
            Button("删除所选") {
                viewState.isBatchDeleteConfirmationPresented = true
            }
            .foregroundStyle(.red)
            .disabled(deletableBatchSelection.isEmpty)
        }
        .padding(16)
    }

    private var currentWallpapers: [Wallpaper] {
        store.wallpapers.filter { store.isActive($0) }
    }

    private var dateGroups: [WallpaperDateGroup] {
        let library = visibleWallpapers.filter { viewState.isBatchSelecting || !store.isActive($0) }
        let grouped = Dictionary(grouping: library) {
            Calendar.current.startOfDay(for: $0.addedAt)
        }
        return grouped.map { date, wallpapers in
            WallpaperDateGroup(date: date, wallpapers: wallpapers)
        }.sorted { $0.date > $1.date }
    }

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14), count: 3)
    }

    private func wallpaperSection(title: String, wallpapers: [Wallpaper]) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            Text(title)
                .font(.headline)
            LazyVGrid(columns: gridColumns, spacing: 14) {
                ForEach(wallpapers) { wallpaper in
                    wallpaperCard(wallpaper)
                }
            }
        }
    }

    private func wallpaperCard(_ wallpaper: Wallpaper) -> some View {
        WallpaperCard(
            wallpaper: wallpaper,
            isSelected: viewState.isBatchSelecting
                ? viewState.batchSelection.contains(wallpaper.id)
                : wallpaper.id == store.selectedWallpaperID,
            isActive: store.isActive(wallpaper),
            showsCheckbox: viewState.isBatchSelecting,
            isChecked: viewState.batchSelection.contains(wallpaper.id)
        ) {
            select(wallpaper)
        }
        .overlay(RightClickMenu(
            items: [
                RightClickMenuItem(title: "查看") {
                    NSWorkspace.shared.open(wallpaper.url)
                },
                RightClickMenuItem(
                    title: "设为壁纸",
                    isEnabled: !store.isActive(wallpaper)
                ) {
                    store.setDesktopBackground(wallpaper)
                },
                RightClickMenuItem(
                    title: "重命名",
                    isEnabled: !store.isActive(wallpaper)
                ) {
                    viewState.wallpaperForRename = wallpaper
                },
                RightClickMenuItem(title: "访达打开") {
                    NSWorkspace.shared.activateFileViewerSelecting([wallpaper.url])
                },
                .separator(),
                RightClickMenuItem(
                    title: "删除",
                    isEnabled: !store.isActive(wallpaper),
                    isDestructive: true
                ) {
                    viewState.wallpaperPendingDeletion = wallpaper
                }
            ]
        ) {
            select(wallpaper)
        })
    }

    private var visibleWallpapers: [Wallpaper] {
        viewState.isBatchSelecting
            ? store.wallpapers.filter { !store.isActive($0) }
            : store.wallpapers
    }

    private var isAllSelected: Bool {
        !visibleWallpapers.isEmpty && viewState.batchSelection.count == visibleWallpapers.count
    }

    private var deletableBatchSelection: Set<String> {
        viewState.batchSelection.filter { id in
            guard let wallpaper = store.wallpapers.first(where: { $0.id == id }) else { return false }
            return !store.isActive(wallpaper)
        }
    }

    private func select(_ wallpaper: Wallpaper) {
        if viewState.isBatchSelecting {
            if viewState.batchSelection.contains(wallpaper.id) {
                viewState.batchSelection.remove(wallpaper.id)
            } else {
                viewState.batchSelection.insert(wallpaper.id)
            }
        } else {
            store.select(wallpaper)
        }
    }

    private func clearSelection() {
        store.clearSelection()
        viewState.batchSelection.removeAll()
    }
}

private struct WallpaperDateGroup: Identifiable {
    let date: Date
    let wallpapers: [Wallpaper]

    var id: Date { date }

    var title: String {
        let formatter = DateFormatter()
        formatter.dateFormat = "yyyy年M月d日"
        return formatter.string(from: date)
    }
}

private struct WallpaperCard: View {
    let wallpaper: Wallpaper
    let isSelected: Bool
    let isActive: Bool
    let showsCheckbox: Bool
    let isChecked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                if let image = NSImage(contentsOf: wallpaper.url) {
                    GeometryReader { geometry in
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geometry.size.width, height: 135)
                            .clipped()
                    }
                    .frame(height: 135)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                }
                Text(wallpaper.name)
                    .font(.callout)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .foregroundStyle(.primary)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .frame(height: 190)
            .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isActive ? Color.green : isSelected ? Color.accentColor : Color.clear, lineWidth: 2)
            }
            .overlay(alignment: .topLeading) {
                if showsCheckbox {
                    Image(systemName: isChecked ? "checkmark.circle.fill" : "circle")
                        .font(.title3)
                        .foregroundStyle(isSelected ? Color.accentColor : Color.secondary)
                        .padding(18)
                }
            }
            .overlay(alignment: .topTrailing) {
                if isActive {
                    Text("当前壁纸")
                        .font(.caption2.bold())
                        .foregroundStyle(.white)
                        .padding(.horizontal, 7)
                        .padding(.vertical, 3)
                        .background(Color.green, in: Capsule())
                        .padding(18)
                }
            }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
    }
}

final class RenameViewState: ObservableObject {
    @Published var name: String

    init(name: String) {
        self.name = name
    }
}

private struct RenameWallpaperView: View {
    let wallpaper: Wallpaper
    let store: WallpaperStore

    @Environment(\.dismiss) private var dismiss
    @StateObject private var state: RenameViewState

    init(wallpaper: Wallpaper, store: WallpaperStore) {
        self.wallpaper = wallpaper
        self.store = store
        _state = StateObject(wrappedValue: RenameViewState(name: wallpaper.name))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            Text("重命名壁纸")
                .font(.headline)
            TextField("名称", text: $state.name)
                .textFieldStyle(.roundedBorder)
            HStack {
                Spacer()
                Button("取消") { dismiss() }
                Button("保存") {
                    if store.rename(wallpaper, to: state.name) {
                        dismiss()
                    }
                }
                .keyboardShortcut(.defaultAction)
            }
        }
        .padding(20)
        .frame(width: 360)
    }
}

private struct RightClickMenuItem {
    let title: String
    let isEnabled: Bool
    let isDestructive: Bool
    let isSeparator: Bool
    let action: () -> Void

    init(
        title: String,
        isEnabled: Bool = true,
        isDestructive: Bool = false,
        action: @escaping () -> Void
    ) {
        self.title = title
        self.isEnabled = isEnabled
        self.isDestructive = isDestructive
        isSeparator = false
        self.action = action
    }

    private init(separator: Bool) {
        title = ""
        isEnabled = true
        isDestructive = false
        isSeparator = separator
        action = {}
    }

    static func separator() -> RightClickMenuItem {
        RightClickMenuItem(separator: true)
    }
}

private final class ClosureMenuItem: NSMenuItem {
    private let handler: () -> Void

    init(item: RightClickMenuItem) {
        handler = item.action
        super.init(title: item.title, action: #selector(run), keyEquivalent: "")
        target = self
        isEnabled = item.isEnabled
        if item.isDestructive {
            attributedTitle = NSAttributedString(
                string: item.title,
                attributes: [.foregroundColor: NSColor.systemRed]
            )
        }
    }

    required init(coder: NSCoder) {
        fatalError()
    }

    @objc private func run() {
        handler()
    }
}

private final class RightClickView: NSView {
    var onSelect: () -> Void
    var contextMenu = NSMenu()

    init(onSelect: @escaping () -> Void) {
        self.onSelect = onSelect
        super.init(frame: .zero)
        contextMenu.autoenablesItems = false
    }

    required init?(coder: NSCoder) {
        nil
    }

    override func hitTest(_ point: NSPoint) -> NSView? {
        NSApplication.shared.currentEvent?.type == .rightMouseDown ? self : nil
    }

    override func rightMouseDown(with event: NSEvent) {
        onSelect()
        NSMenu.popUpContextMenu(contextMenu, with: event, for: self)
    }
}

private struct RightClickMenu: NSViewRepresentable {
    let items: [RightClickMenuItem]
    let onSelect: () -> Void

    func makeNSView(context: Context) -> RightClickView {
        RightClickView(onSelect: onSelect)
    }

    func updateNSView(_ nsView: RightClickView, context: Context) {
        nsView.onSelect = onSelect
        let menu = NSMenu()
        menu.autoenablesItems = false
        for item in items {
            if item.isSeparator {
                menu.addItem(.separator())
            } else {
                menu.addItem(ClosureMenuItem(item: item))
            }
        }
        nsView.contextMenu = menu
    }
}
