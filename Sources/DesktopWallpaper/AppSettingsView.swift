import SwiftUI

struct AppSettingsView: View {
    let store: WallpaperStore
    @ObservedObject var websiteStore: WallpaperWebsiteStore
    let onClose: () -> Void

    init(
        store: WallpaperStore,
        websiteStore: WallpaperWebsiteStore,
        onClose: @escaping () -> Void = {}
    ) {
        self.store = store
        self.websiteStore = websiteStore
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
                HStack(spacing: 10) {
                    Image(systemName: "globe")
                        .frame(width: 22)
                        .foregroundStyle(Color.accentColor)
                    VStack(alignment: .leading, spacing: 2) {
                        Text("开启网站")
                        Text("在首页显示壁纸网站标签页")
                            .font(.caption)
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                    Spacer()
                    Toggle("", isOn: $websiteStore.isHomepageEnabled)
                        .toggleStyle(.switch)
                        .labelsHidden()
                }
                .padding(12)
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
                Text("版本 v\(version)")
                Text("作者 @ikunfami")
                Spacer()
            }
            .font(.caption)
            .foregroundStyle(.secondary)
        }
        .padding(20)
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SciFiBackground())
        .foregroundStyle(Color.white)
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "--"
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
