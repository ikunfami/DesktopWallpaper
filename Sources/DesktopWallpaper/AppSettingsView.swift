import SwiftUI

struct AppSettingsView: View {
    let store: WallpaperStore

    @Environment(\.dismiss) private var dismiss

    var body: some View {
        VStack(alignment: .leading, spacing: 12) {
            HStack(spacing: 8) {
                Image(systemName: "gearshape")
                Text("设置")
                    .font(.headline)
                Spacer()
                Button("打开访达") {
                    store.openLibrary()
                }
                Button("关闭") { dismiss() }
            }

            Text("日志")
                .font(.callout.bold())

            ScrollView {
                Text(WallpaperLogger.shared.read())
                    .font(.caption.monospaced())
                    .foregroundStyle(.secondary)
                    .frame(maxWidth: .infinity, alignment: .leading)
                    .textSelection(.enabled)
                    .padding(10)
            }
            .background(Color.secondary.opacity(0.08), in: RoundedRectangle(cornerRadius: 10))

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
        .frame(width: 480, height: 420)
    }

    private var version: String {
        Bundle.main.object(forInfoDictionaryKey: "CFBundleShortVersionString") as? String ?? "--"
    }
}
