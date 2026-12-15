import SwiftUI

final class WebsiteViewState: ObservableObject {
    @Published var websiteForEditing: WallpaperWebsite?
    @Published var websitePendingDeletion: WallpaperWebsite?
}

struct WebsiteSection: View {
    @ObservedObject var store: WallpaperWebsiteStore
    let isAdding: Binding<Bool>
    @StateObject private var viewState = WebsiteViewState()

    var body: some View {
        VStack(alignment: .leading, spacing: 10) {
            Text("壁纸网站")
                .font(.headline)

            LazyVGrid(
                columns: Array(repeating: GridItem(.flexible(), spacing: 14), count: 3),
                spacing: 14
            ) {
                ForEach(store.websites) { website in
                    WebsiteCard(website: website) {
                        store.open(website)
                    }
                    .contextMenu {
                        if !website.isBuiltIn {
                            Button("修改") {
                                viewState.websiteForEditing = website
                            }
                            Button("删除", role: .destructive) {
                                viewState.websitePendingDeletion = website
                            }
                        }
                    }
                }
            }
        }
        .sheet(isPresented: isAdding) {
            WebsiteEditorView(store: store, website: nil)
        }
        .sheet(
            item: Binding(
                get: { viewState.websiteForEditing },
                set: { viewState.websiteForEditing = $0 }
            )
        ) { website in
            WebsiteEditorView(store: store, website: website)
        }
        .confirmationDialog(
            "删除这个网站？",
            isPresented: Binding(
                get: { viewState.websitePendingDeletion != nil },
                set: { if !$0 { viewState.websitePendingDeletion = nil } }
            ),
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive) {
                if let website = viewState.websitePendingDeletion {
                    store.delete(website)
                }
                viewState.websitePendingDeletion = nil
            }
            Button("取消", role: .cancel) {
                viewState.websitePendingDeletion = nil
            }
        } message: {
            Text("仅删除自定义网站卡片，不影响浏览器或网站内容。")
        }
    }
}

final class WebsiteCardHoverState: ObservableObject {
    @Published var isHovered = false
}

private struct WebsiteCard: View {
    let website: WallpaperWebsite
    let action: () -> Void

    @StateObject private var hoverState = WebsiteCardHoverState()

    var body: some View {
        Button(action: action) {
            VStack(alignment: .leading, spacing: 8) {
                HStack {
                    Image(systemName: "globe")
                        .foregroundStyle(Color.accentColor)
                    Spacer()
                    if website.isBuiltIn {
                        Text("内置")
                            .font(.caption2)
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }
                Text(website.title)
                    .font(.headline)
                    .lineLimit(1)
                Text(website.url)
                    .font(.caption2)
                    .foregroundStyle(Color.white.opacity(0.65))
                    .lineLimit(1)
            }
            .foregroundStyle(.white)
            .padding(12)
            .frame(maxWidth: .infinity, minHeight: 105, alignment: .leading)
            .background(Color(red: 0.06, green: 0.09, blue: 0.14).opacity(0.88), in: RoundedRectangle(cornerRadius: 12))
            .overlay {
                RoundedRectangle(cornerRadius: 12)
                    .stroke(hoverState.isHovered ? Color.accentColor : Color.clear, lineWidth: 2)
            }
            .onHover { hoverState.isHovered = $0 }
            .contentShape(Rectangle())
        }
        .buttonStyle(.plain)
        .help(website.url)
    }
}

final class WebsiteEditorState: ObservableObject {
    @Published var title: String
    @Published var url: String
    @Published var errorMessage: String?

    init(website: WallpaperWebsite?) {
        title = website?.title ?? ""
        url = website?.url ?? "https://"
    }
}

private struct WebsiteEditorView: View {
    let store: WallpaperWebsiteStore
    let website: WallpaperWebsite?

    @Environment(\.dismiss) private var dismiss
    @StateObject private var state: WebsiteEditorState

    init(store: WallpaperWebsiteStore, website: WallpaperWebsite?) {
        self.store = store
        self.website = website
        _state = StateObject(wrappedValue: WebsiteEditorState(website: website))
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 18) {
            HStack(spacing: 10) {
                Image(systemName: "globe")
                    .font(.title2)
                    .foregroundStyle(Color.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text("WEBSITE MODULE")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .tracking(1.5)
                        .foregroundStyle(Color.cyan.opacity(0.7))
                    Text(website == nil ? "添加网站" : "修改网站")
                        .font(.headline)
                }
                Spacer()
            }

            VStack(alignment: .leading, spacing: 7) {
                Text("网站名称")
                    .font(.caption)
                    .foregroundStyle(Color.cyan.opacity(0.8))
                TextField("例如：彼岸图网", text: $state.title)
                    .textFieldStyle(.plain)
                    .padding(11)
                    .background(Color(red: 0.04, green: 0.08, blue: 0.13), in: RoundedRectangle(cornerRadius: 9))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9)
                            .stroke(Color.cyan.opacity(0.22), lineWidth: 1)
                    }
            }

            VStack(alignment: .leading, spacing: 7) {
                Text("网址")
                    .font(.caption)
                    .foregroundStyle(Color.cyan.opacity(0.8))
                TextField("https://example.com", text: $state.url)
                    .textFieldStyle(.plain)
                    .padding(11)
                    .background(Color(red: 0.04, green: 0.08, blue: 0.13), in: RoundedRectangle(cornerRadius: 9))
                    .overlay {
                        RoundedRectangle(cornerRadius: 9)
                            .stroke(Color.cyan.opacity(0.22), lineWidth: 1)
                    }
            }

            if let errorMessage = state.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(.red)
            }

            HStack {
                Spacer()
                Button("取消") { dismiss() }
                    .foregroundStyle(Color.white.opacity(0.65))
                Button("保存") {
                    let success = if let website {
                        store.update(website, title: state.title, url: state.url)
                    } else {
                        store.add(title: state.title, url: state.url)
                    }
                    if success {
                        dismiss()
                    } else {
                        state.errorMessage = "请检查名称和网址，网址不能重复或格式错误。"
                    }
                }
                .keyboardShortcut(.defaultAction)
                .tint(.cyan)
            }
        }
        .padding(22)
        .frame(width: 420)
        .background(SciFiBackground())
        .foregroundStyle(Color.white)
    }
}
