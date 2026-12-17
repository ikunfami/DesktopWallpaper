import SwiftUI

final class AppSettingsViewState: ObservableObject {
    @Published var isClearConfirmationPresented = false
    @Published var errorMessage: String?
}

struct AppSettingsView: View {
    @ObservedObject var store: WallpaperStore
    @ObservedObject var websiteStore: WallpaperWebsiteStore
    @ObservedObject var uploadStore: WallpaperUploadStore
    @ObservedObject var authStore: WallpaperAuthStore
    @StateObject private var viewState = AppSettingsViewState()
    @StateObject private var authorLinkHoverState = SciFiHoverState()
    let onClose: () -> Void

    init(
        store: WallpaperStore,
        websiteStore: WallpaperWebsiteStore,
        onClose: @escaping () -> Void = {}
    ) {
        self.store = store
        self.websiteStore = websiteStore
        self.uploadStore = store.uploadStore
        self.authStore = store.authStore
        self.onClose = onClose
    }

    var body: some View {
        VStack(alignment: .leading, spacing: 16) {
            HStack(spacing: 8) {
                Image(systemName: "gearshape")
                    .foregroundStyle(Color.cyan)
                VStack(alignment: .leading, spacing: 2) {
                    Text("SYSTEM SETTINGS")
                        .font(.system(size: 8, weight: .medium, design: .monospaced))
                        .tracking(1.5)
                        .foregroundStyle(Color.cyan.opacity(0.7))
                    Text("设置")
                        .font(.headline)
                }
                Spacer()
                SciFiButton(title: "关闭", systemImage: "xmark", showsTitle: false, action: onClose)
            }

            VStack(spacing: 0) {
                SettingsActionRow(
                    title: "打开日志",
                    subtitle: "使用默认文档应用查看操作记录",
                    systemImage: "doc.text"
                ) {
                    WallpaperLogger.shared.open()
                }
                Divider()
                    .padding(.leading, 36)
                SettingsActionRow(
                    title: "打开访达",
                    subtitle: "在访达中显示 App 的壁纸库目录",
                    systemImage: "folder"
                ) {
                    store.openLibrary()
                }
                Divider()
                    .padding(.leading, 36)
                SettingsToggleRow(
                    title: "开启网站",
                    subtitle: "在首页显示壁纸网站标签页",
                    systemImage: "globe",
                    isOn: $websiteStore.isHomepageEnabled
                )
                Divider()
                    .padding(.leading, 36)
                SettingsToggleRow(
                    title: "纯色壁纸",
                    subtitle: "在首页显示纯色壁纸分类",
                    systemImage: "paintpalette",
                    isOn: $store.isSolidWallpaperEnabled
                )
                Divider()
                    .padding(.leading, 36)
                SettingsToggleRow(
                    title: "自动上传",
                    subtitle: "上传用户添加的图片到远程",
                    systemImage: "icloud.and.arrow.up",
                    isOn: $uploadStore.isAutoUploadEnabled
                )
                Divider()
                    .padding(.leading, 36)
                SettingsActionRow(
                    title: "上传记录",
                    subtitle: "开启上传后，记录上传的图片",
                    systemImage: "arrow.up.doc",
                    action: uploadStore.openRecords
                )
                Divider()
                    .padding(.leading, 36)
                SettingsAccountRow(user: authStore.user) {
                    authStore.logout()
                    onClose()
                }
                Divider()
                    .padding(.leading, 36)
                SettingsDangerRow(
                    title: "清空数据",
                    subtitle: "删除壁纸、网站、日志和设置记录"
                ) {
                    viewState.isClearConfirmationPresented = true
                }
            }
            .background(Color(red: 0.06, green: 0.09, blue: 0.14).opacity(0.9), in: RoundedRectangle(cornerRadius: 10))
            .overlay {
                RoundedRectangle(cornerRadius: 10)
                    .stroke(Color.cyan.opacity(0.16), lineWidth: 1)
            }

            Spacer(minLength: 0)
            Divider()

            HStack(spacing: 10) {
                Spacer()
                Link(destination: URL(string: "https://github.com/ikunfami/DesktopWallpaper")!) {
                    Text("版本 v\(version) 作者 @ikunfami")
                        .underline(authorLinkHoverState.isHovered)
                }
                .onHover { authorLinkHoverState.isHovered = $0 }
                Spacer()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SciFiBackground())
        .foregroundStyle(Color.white)
        .confirmationDialog(
            "清空全部数据？",
            isPresented: $viewState.isClearConfirmationPresented,
            titleVisibility: .visible
        ) {
            Button("删除", role: .destructive, action: clearData)
            Button("取消", role: .cancel) {}
        } message: {
            Text("将删除所有壁纸、纯色壁纸、自定义网站、日志和设置记录。此操作无法撤销。")
        }
        .alert(
            "清空失败",
            isPresented: Binding(
                get: { viewState.errorMessage != nil },
                set: { if !$0 { viewState.errorMessage = nil } }
            )
        ) {
            Button("好") { viewState.errorMessage = nil }
        } message: {
            Text(viewState.errorMessage ?? "未知错误")
        }
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "--"
    }

    @MainActor
    private func clearData() {
        do {
            try store.clearAllData(websiteStore: websiteStore)
            onClose()
        } catch {
            viewState.errorMessage = error.localizedDescription
        }
    }
}

private struct SettingsAccountRow: View {
    let user: BackendUser?
    let action: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "person.crop.circle")
                .frame(width: 22)
                .foregroundStyle(Color.accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(user?.account ?? "当前账号")
                Text(user?.email ?? "")
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.65))
            }
            Spacer()
            SciFiButton(title: "退出", systemImage: "rectangle.portrait.and.arrow.right", action: action)
        }
        .padding(12)
    }
}

private struct SettingsDangerRow: View {
    let title: String
    let subtitle: String
    let action: () -> Void

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: "trash")
                .frame(width: 22)
                .foregroundStyle(Color.red.opacity(0.9))
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.65))
            }
            Spacer()
            SciFiButton(
                title: "删除",
                systemImage: "trash",
                isDestructive: true,
                action: action
            )
        }
        .padding(12)
    }
}

private struct SettingsToggleRow: View {
    let title: String
    let subtitle: String
    let systemImage: String
    @Binding var isOn: Bool

    var body: some View {
        HStack(spacing: 10) {
            Image(systemName: systemImage)
                .frame(width: 22)
                .foregroundStyle(Color.accentColor)
            VStack(alignment: .leading, spacing: 2) {
                Text(title)
                Text(subtitle)
                    .font(.caption)
                    .foregroundStyle(Color.white.opacity(0.65))
            }
            Spacer()
            Toggle("", isOn: $isOn)
                .toggleStyle(.switch)
                .labelsHidden()
        }
        .padding(12)
    }
}

private struct SettingsActionRow: View {
    let title: String
    let subtitle: String
    let systemImage: String
    let action: () -> Void

    var body: some View {
        Button(action: action) {
            HStack(spacing: 10) {
                Image(systemName: systemImage)
                    .frame(width: 22)
                    .foregroundStyle(Color.accentColor)
                VStack(alignment: .leading, spacing: 2) {
                    Text(title)
                        .foregroundStyle(.white)
                    Text(subtitle)
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.65))
                }
                Spacer()
                Image(systemName: "chevron.right")
                    .font(.caption)
                    .foregroundStyle(.secondary)
            }
            .contentShape(Rectangle())
            .padding(12)
        }
        .buttonStyle(.plain)
    }
}
