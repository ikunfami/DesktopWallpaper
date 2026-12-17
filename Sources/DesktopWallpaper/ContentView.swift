import AppKit
import SwiftUI

enum HomepageMode {
    case wallpapers
    case recommended
    case solidWallpapers
    case websites
}

final class ContentViewState: ObservableObject {
    @Published var homepageMode: HomepageMode = .wallpapers
    @Published var isAddingWebsite = false
    @Published var wallpaperPendingDeletion: Wallpaper?
    @Published var wallpaperForRename: Wallpaper?
    @Published var isBatchSelecting = false
    @Published var batchSelection: Set<String> = []
    @Published var isBatchDeleteConfirmationPresented = false
    @Published var collapsedDates: Set<Date> = []
}

struct ContentView: View {
    @EnvironmentObject private var store: WallpaperStore
    @EnvironmentObject private var websiteStore: WallpaperWebsiteStore
    @EnvironmentObject private var uploadStore: WallpaperUploadStore
    @StateObject private var viewState = ContentViewState()
    @StateObject private var recommendationStore = WallpaperRecommendationStore()

    var body: some View {
        VStack(spacing: 0) {
            header
            SciFiDivider()
            content
            if viewState.isBatchSelecting {
                SciFiDivider()
                batchFooter
            } else if isLibraryMode && store.selectedWallpaper != nil {
                SciFiDivider()
                footer
            } else if viewState.homepageMode == .recommended {
                SciFiDivider()
                recommendationFooter
            }
        }
        .frame(minWidth: 720, minHeight: 500)
        .background(SciFiBackground())
        .foregroundStyle(Color.white)
        .onChange(of: viewState.homepageMode) { _ in
            viewState.isBatchSelecting = false
            viewState.batchSelection.removeAll()
            store.clearSelection()
        }
        .onChange(of: websiteStore.isHomepageEnabled) { enabled in
            if !enabled && viewState.homepageMode == .websites {
                viewState.homepageMode = .wallpapers
            }
        }
        .onChange(of: store.isSolidWallpaperEnabled) { enabled in
            if !enabled && viewState.homepageMode == .solidWallpapers {
                viewState.homepageMode = .wallpapers
            }
        }
        .onChange(of: uploadStore.isAutoUploadEnabled) { enabled in
            if !enabled && viewState.homepageMode == .recommended {
                viewState.homepageMode = .wallpapers
            }
        }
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
    }

    private var header: some View {
        HStack(spacing: 12) {
            Image(nsImage: NSApplication.shared.applicationIconImage)
                .resizable()
                .frame(width: 38, height: 38)
            VStack(alignment: .leading, spacing: 3) {
                Text("WALLPAPER CONTROL")
                    .font(.system(size: 8, weight: .medium, design: .monospaced))
                    .tracking(1.6)
                    .foregroundStyle(Color.cyan.opacity(0.75))
                Text("桌面壁纸")
                    .font(.title2.bold())
                Text(librarySummary)
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.65))
            }
            Spacer()
            if !viewState.isBatchSelecting {
                SettingsButton(store: store, websiteStore: websiteStore)
            }
            if viewState.homepageMode == .websites {
                SciFiButton(title: "添加网站", systemImage: "plus") {
                    viewState.isAddingWebsite = true
                }
            }
            if isLibraryMode {
                SciFiButton(
                    title: viewState.isBatchSelecting ? "完成" : "批量选择",
                    systemImage: viewState.isBatchSelecting ? "checkmark.circle.fill" : "checkmark.circle"
                ) {
                    viewState.isBatchSelecting.toggle()
                    viewState.batchSelection.removeAll()
                    store.clearSelection()
                }
                if viewState.homepageMode == .wallpapers && !viewState.isBatchSelecting {
                    SciFiButton(title: "添加图片", systemImage: "plus") {
                        store.importWallpapers()
                    }
                    .keyboardShortcut("o", modifiers: .command)
                }
            }
        }
        .padding(20)
    }

    @ViewBuilder
    private var content: some View {
        if isLibraryMode && categoryWallpapers.isEmpty {
            VStack(spacing: 14) {
                Spacer()
                Image(systemName: viewState.homepageMode == .solidWallpapers ? "paintpalette" : "photo.badge.plus")
                    .font(.system(size: 42))
                    .foregroundStyle(Color.white.opacity(0.65))
                Text(viewState.homepageMode == .solidWallpapers ? "还没有纯色壁纸" : "还没有壁纸")
                    .font(.headline)
                Text(
                    viewState.homepageMode == .solidWallpapers
                        ? "内置纯色壁纸已被移除。"
                        : "选择本地图片，复制到 App 的壁纸库后即可管理和设置。"
                )
                .font(.callout)
                .foregroundStyle(Color.white.opacity(0.65))
                if viewState.homepageMode == .wallpapers {
                    SciFiButton(title: "添加图片", systemImage: "plus") {
                        store.importWallpapers()
                    }
                }
                Spacer()
            }
            .frame(maxWidth: .infinity)
            .contentShape(Rectangle())
            .onTapGesture(perform: clearSelection)
        } else {
            SciFiScrollView {
                LazyVStack(alignment: .leading, spacing: 20) {
                    HStack(spacing: 4) {
                        SciFiTabButton(
                            title: "壁纸库",
                            systemImage: "photo",
                            isSelected: viewState.homepageMode == .wallpapers
                        ) {
                            viewState.homepageMode = .wallpapers
                        }
                        if uploadStore.isAutoUploadEnabled {
                            SciFiTabButton(
                                title: "推荐",
                                systemImage: "sparkles",
                                isSelected: viewState.homepageMode == .recommended
                            ) {
                                viewState.homepageMode = .recommended
                            }
                        }
                        if store.isSolidWallpaperEnabled {
                            SciFiTabButton(
                                title: "纯色壁纸",
                                systemImage: "paintpalette",
                                isSelected: viewState.homepageMode == .solidWallpapers
                            ) {
                                viewState.homepageMode = .solidWallpapers
                            }
                        }
                        if websiteStore.isHomepageEnabled {
                            SciFiTabButton(
                                title: "网站",
                                systemImage: "globe",
                                isSelected: viewState.homepageMode == .websites
                            ) {
                                viewState.homepageMode = .websites
                            }
                        }
                    }
                    .padding(4)
                    .background(Color(red: 0.025, green: 0.05, blue: 0.08), in: RoundedRectangle(cornerRadius: 11))
                    .overlay {
                        RoundedRectangle(cornerRadius: 11)
                            .stroke(Color.cyan.opacity(0.16), lineWidth: 1)
                    }
                    .frame(maxWidth: .infinity)
                    if viewState.homepageMode == .websites && websiteStore.isHomepageEnabled {
                        WebsiteSection(store: websiteStore, isAdding: $viewState.isAddingWebsite)
                    } else if viewState.homepageMode == .recommended {
                        RecommendationSection(store: recommendationStore)
                    } else {
                        if !viewState.isBatchSelecting && !currentWallpapers.isEmpty {
                            wallpaperSection(title: "当前壁纸", wallpapers: currentWallpapers)
                        }
                        if viewState.homepageMode == .solidWallpapers {
                            wallpaperSection(title: "纯色壁纸", wallpapers: libraryWallpapers)
                        } else {
                            ForEach(dateGroups) { group in
                                wallpaperSection(
                                    title: group.title,
                                    wallpapers: group.wallpapers,
                                    collapseDate: group.date
                                )
                            }
                        }
                    }
                }
                .padding(18)
            }
            .id(viewState.homepageMode)
            .contentShape(Rectangle())
            .onTapGesture(perform: clearSelection)
        }
    }

    private var footer: some View {
        HStack(spacing: 12) {
            Text(store.selectedWallpaper.map { "\($0.name) · \($0.formattedFileSize)" } ?? "")
                .lineLimit(1)
                .foregroundStyle(Color.white.opacity(0.65))
            Spacer()
            SciFiButton(
                title: "删除",
                systemImage: "trash",
                isDestructive: true,
                isDisabled: store.selectedWallpaper.map { store.isActive($0) } == true
            ) {
                viewState.wallpaperPendingDeletion = store.selectedWallpaper
            }
            SciFiButton(title: "设为桌面背景", systemImage: "desktopcomputer") {
                store.setDesktopBackground()
            }
            .keyboardShortcut(.defaultAction)
        }
        .padding(16)
    }

    private var recommendationFooter: some View {
        HStack(spacing: 12) {
            Text(
                recommendationStore.wallpaper.map {
                    "\($0.originalName) · \($0.formattedFileSize)"
                } ?? "正在获取推荐壁纸"
            )
            .lineLimit(1)
            .foregroundStyle(Color.white.opacity(0.65))
            Spacer()
            SciFiButton(
                title: "刷新",
                systemImage: "arrow.clockwise",
                isDisabled: recommendationStore.isLoading,
                action: recommendationStore.refresh
            )
            SciFiButton(
                title: "下载",
                systemImage: "arrow.down.circle",
                isDisabled: recommendationStore.wallpaper == nil || recommendationStore.isLoading
            ) {
                if let wallpaper = recommendationStore.wallpaper {
                    store.saveRecommendation(wallpaper, apply: false)
                }
            }
            SciFiButton(
                title: "应用",
                systemImage: "desktopcomputer",
                isDisabled: recommendationStore.wallpaper == nil || recommendationStore.isLoading
            ) {
                if let wallpaper = recommendationStore.wallpaper {
                    store.saveRecommendation(wallpaper, apply: true)
                }
            }
        }
        .padding(16)
    }

    private var batchFooter: some View {
        HStack(spacing: 12) {
            Text("已选择 \(viewState.batchSelection.count) 张图片")
                .foregroundStyle(Color.white.opacity(0.65))
            Spacer()
            SciFiButton(
                title: isAllSelected ? "取消全选" : "全选",
                systemImage: isAllSelected ? "xmark.circle" : "checklist"
            ) {
                if isAllSelected {
                    viewState.batchSelection.removeAll()
                    viewState.isBatchSelecting = false
                } else {
                    viewState.batchSelection = Set(visibleWallpapers.map(\.id))
                }
            }
            SciFiButton(
                title: "删除所选",
                systemImage: "trash",
                isDestructive: true,
                isDisabled: deletableBatchSelection.isEmpty
            ) {
                viewState.isBatchDeleteConfirmationPresented = true
            }
        }
        .padding(16)
    }

    private var isLibraryMode: Bool {
        viewState.homepageMode == .wallpapers || viewState.homepageMode == .solidWallpapers
    }

    private var librarySummary: String {
        switch viewState.homepageMode {
        case .wallpapers:
            "壁纸库中有 \(store.regularWallpapers.count) 张图片"
        case .recommended:
            "从云端图库随机推荐"
        case .solidWallpapers:
            "纯色壁纸共 \(store.solidWallpapers.count) 张"
        case .websites:
            "壁纸网站共 \(websiteStore.websites.count) 个"
        }
    }

    private var categoryWallpapers: [Wallpaper] {
        switch viewState.homepageMode {
        case .wallpapers, .recommended, .websites:
            store.regularWallpapers
        case .solidWallpapers:
            store.solidWallpapers
        }
    }

    private var currentWallpapers: [Wallpaper] {
        categoryWallpapers.filter { store.isActive($0) }
    }

    private var libraryWallpapers: [Wallpaper] {
        visibleWallpapers.filter { viewState.isBatchSelecting || !store.isActive($0) }
    }

    private var dateGroups: [WallpaperDateGroup] {
        let grouped = Dictionary(grouping: libraryWallpapers) {
            Calendar.current.startOfDay(for: $0.addedAt)
        }
        return grouped.map { date, wallpapers in
            WallpaperDateGroup(date: date, wallpapers: wallpapers)
        }.sorted { $0.date > $1.date }
    }

    private var gridColumns: [GridItem] {
        Array(repeating: GridItem(.flexible(), spacing: 14), count: 3)
    }

    private func wallpaperSection(
        title: String,
        wallpapers: [Wallpaper],
        collapseDate: Date? = nil
    ) -> some View {
        VStack(alignment: .leading, spacing: 10) {
            if let collapseDate {
                let isCollapsed = viewState.collapsedDates.contains(collapseDate)
                Button {
                    if isCollapsed {
                        viewState.collapsedDates.remove(collapseDate)
                    } else {
                        viewState.collapsedDates.insert(collapseDate)
                    }
                } label: {
                    HStack(spacing: 8) {
                        Capsule()
                            .fill(Color.cyan)
                            .frame(width: 3, height: 16)
                        Text(title)
                            .font(.headline)
                        Spacer()
                        Image(systemName: isCollapsed ? "chevron.right" : "chevron.down")
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                    .contentShape(Rectangle())
                }
                .buttonStyle(.plain)
                .accessibilityLabel("\(isCollapsed ? "展开" : "折叠") \(title)")
            } else {
                HStack(spacing: 8) {
                    Capsule()
                        .fill(Color.cyan)
                        .frame(width: 3, height: 16)
                    Text(title)
                        .font(.headline)
                }
            }
            if let collapseDate, viewState.collapsedDates.contains(collapseDate) {
                EmptyView()
            } else {
                LazyVGrid(columns: gridColumns, spacing: 14) {
                    ForEach(wallpapers) { wallpaper in
                        wallpaperCard(wallpaper)
                    }
                }
            }
        }
    }

    private func wallpaperCard(_ wallpaper: Wallpaper) -> some View {
        WallpaperCard(
            wallpaper: wallpaper,
            thumbnail: store.thumbnail(for: wallpaper),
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
            ? categoryWallpapers.filter { !store.isActive($0) }
            : categoryWallpapers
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
    let thumbnail: NSImage?
    let isSelected: Bool
    let isActive: Bool
    let showsCheckbox: Bool
    let isChecked: Bool
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                if let image = thumbnail {
                    GeometryReader { geometry in
                        Image(nsImage: image)
                            .resizable()
                            .scaledToFill()
                            .frame(width: geometry.size.width, height: 135)
                            .clipped()
                    }
                    .frame(height: 135)
                    .clipShape(RoundedRectangle(cornerRadius: 9))
                } else {
                    ProgressView()
                        .frame(maxWidth: .infinity, minHeight: 135)
                }
                Text(wallpaper.name)
                    .font(.callout)
                    .lineLimit(1)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .foregroundStyle(.white)
            }
            .padding(10)
            .frame(maxWidth: .infinity)
            .frame(height: 190)
            .background(Color(red: 0.06, green: 0.09, blue: 0.14).opacity(0.88), in: RoundedRectangle(cornerRadius: 12))
            .shadow(color: isSelected ? Color.cyan.opacity(0.28) : .clear, radius: 8)
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(isSelected ? Color.accentColor : Color.white.opacity(0.06), lineWidth: isSelected ? 2 : 1)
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

private struct SettingsButton: View {
    let store: WallpaperStore
    let websiteStore: WallpaperWebsiteStore

    var body: some View {
        SciFiButton(title: "设置", systemImage: "gearshape", showsTitle: false) {
            SettingsWindowController.shared.show(store: store, websiteStore: websiteStore)
        }
    }
}
