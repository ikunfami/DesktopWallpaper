import AppKit
import Foundation

struct WallpaperWebsite: Identifiable, Equatable, Codable {
    let id: String
    var title: String
    var url: String
    let isBuiltIn: Bool
}

@MainActor
final class WallpaperWebsiteStore: ObservableObject {
    @Published private(set) var customWebsites: [WallpaperWebsite] = []
    @Published var isHomepageEnabled: Bool {
        didSet {
            if shouldPersistSettings {
                UserDefaults.standard.set(isHomepageEnabled, forKey: "wallpaperWebsitesEnabled")
            }
        }
    }

    private let storageFile: URL
    private var shouldPersistSettings = true

    var websites: [WallpaperWebsite] {
        Self.builtInWebsites + customWebsites
    }

    init() {
        storageFile = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DesktopWallpaper/Websites.json")
        isHomepageEnabled = UserDefaults.standard.bool(forKey: "wallpaperWebsitesEnabled")
        load()
    }

    func open(_ website: WallpaperWebsite) {
        guard let url = URL(string: website.url) else { return }
        NSWorkspace.shared.open(url)
        WallpaperLogger.shared.log("打开壁纸网站：\(website.title)")
    }

    func add(title: String, url: String) -> Bool {
        do {
            let title = try Self.validateTitle(title)
            let url = try Self.validateURL(url)
            guard !websites.contains(where: { $0.url == url }) else { throw WebsiteError.duplicateURL }
            customWebsites.append(
                WallpaperWebsite(id: UUID().uuidString, title: title, url: url, isBuiltIn: false)
            )
            save()
            WallpaperLogger.shared.log("新增壁纸网站：\(title)")
            return true
        } catch {
            return false
        }
    }

    func update(_ website: WallpaperWebsite, title: String, url: String) -> Bool {
        guard !website.isBuiltIn, let index = customWebsites.firstIndex(where: { $0.id == website.id }) else {
            return false
        }
        do {
            let title = try Self.validateTitle(title)
            let url = try Self.validateURL(url)
            guard !websites.contains(where: { $0.id != website.id && $0.url == url }) else {
                throw WebsiteError.duplicateURL
            }
            customWebsites[index].title = title
            customWebsites[index].url = url
            save()
            WallpaperLogger.shared.log("修改壁纸网站：\(title)")
            return true
        } catch {
            return false
        }
    }

    func delete(_ website: WallpaperWebsite) {
        guard !website.isBuiltIn else { return }
        customWebsites.removeAll { $0.id == website.id }
        save()
        WallpaperLogger.shared.log("删除壁纸网站：\(website.title)")
    }

    func resetAfterDataClear() {
        customWebsites.removeAll()
        shouldPersistSettings = false
        isHomepageEnabled = false
        shouldPersistSettings = true
    }

    private static func validateTitle(_ title: String) throws -> String {
        let value = title.trimmingCharacters(in: .whitespacesAndNewlines)
        guard !value.isEmpty else { throw WebsiteError.invalidTitle }
        return value
    }

    private static func validateURL(_ url: String) throws -> String {
        let value = url.trimmingCharacters(in: .whitespacesAndNewlines)
        guard let parsed = URL(string: value), let scheme = parsed.scheme,
              ["http", "https"].contains(scheme), parsed.host != nil else {
            throw WebsiteError.invalidURL
        }
        return value
    }

    private func load() {
        guard let data = try? Data(contentsOf: storageFile) else { return }
        customWebsites = (try? JSONDecoder().decode([WallpaperWebsite].self, from: data)) ?? []
    }

    private func save() {
        guard let data = try? JSONEncoder().encode(customWebsites) else { return }
        let directory = storageFile.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: storageFile, options: .atomic)
    }

    private static let builtInWebsites = [
        WallpaperWebsite(id: "builtin-netbian", title: "彼岸图网", url: "https://pic.netbian.com/", isBuiltIn: true),
        WallpaperWebsite(id: "builtin-bizhi99", title: "壁纸网", url: "https://www.bizhi99.com/3840x2160/2.html", isBuiltIn: true),
        WallpaperWebsite(id: "builtin-zzzmh", title: "极简壁纸", url: "https://bz.zzzmh.cn/", isBuiltIn: true),
        WallpaperWebsite(id: "builtin-wallhere", title: "wallhere", url: "https://wallhere.com/", isBuiltIn: true)
    ]
}

enum WebsiteError: LocalizedError {
    case invalidTitle
    case invalidURL
    case duplicateURL

    var errorDescription: String? {
        switch self {
        case .invalidTitle: "网站名称不能为空。"
        case .invalidURL: "请输入有效的 HTTP 或 HTTPS 网址。"
        case .duplicateURL: "该网址已经存在。"
        }
    }
}
