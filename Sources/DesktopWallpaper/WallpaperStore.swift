import AppKit
import CryptoKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

struct Wallpaper: Identifiable, Equatable {
    let id: String
    let name: String
    let url: URL
    let fileSize: Int64
    let addedAt: Date

    var isSolid: Bool {
        id.hasPrefix("Solid-")
    }

    var formattedFileSize: String {
        ByteCountFormatter.string(fromByteCount: fileSize, countStyle: .file)
    }
}

@MainActor
final class WallpaperStore: ObservableObject {
    @Published private(set) var wallpapers: [Wallpaper] = []
    @Published private(set) var selectedWallpaperID: String?
    @Published private(set) var activeWallpaperIDs: Set<String> = []
    @Published private(set) var thumbnails: [String: NSImage] = [:]
    @Published var errorMessage: String?
    @Published var isSolidWallpaperEnabled: Bool {
        didSet {
            if shouldPersistSettings {
                UserDefaults.standard.set(isSolidWallpaperEnabled, forKey: "solidWallpapersEnabled")
            }
        }
    }

    let uploadStore = WallpaperUploadStore()
    let authStore = WallpaperAuthStore()

    private let wallpapersDirectory: URL
    private let addedDatesFile: URL
    private var addedDates: [String: Date] = [:]
    private var thumbnailTasks: Set<String> = []
    private var shouldPersistSettings = true
    private var libraryGeneration = 0

    var selectedWallpaper: Wallpaper? {
        wallpapers.first { $0.id == selectedWallpaperID }
    }

    var regularWallpapers: [Wallpaper] {
        wallpapers.filter { !$0.isSolid }
    }

    var solidWallpapers: [Wallpaper] {
        wallpapers.filter(\.isSolid)
    }

    init() {
        wallpapersDirectory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DesktopWallpaper/Wallpapers", isDirectory: true)
        addedDatesFile = wallpapersDirectory
            .deletingLastPathComponent()
            .appendingPathComponent("AddedDates.json")
        if let enabled = UserDefaults.standard.object(forKey: "solidWallpapersEnabled") as? Bool {
            isSolidWallpaperEnabled = enabled
        } else {
            isSolidWallpaperEnabled = true
        }
        loadAddedDates()
        installSolidWallpapersIfNeeded()
        loadWallpapers()
    }

    func importWallpapers() {
        let panel = NSOpenPanel()
        panel.title = "选择壁纸图片"
        panel.prompt = "添加到壁纸库"
        panel.allowedContentTypes = [.image]
        panel.allowsMultipleSelection = true
        panel.canChooseDirectories = false
        panel.canChooseFiles = true

        guard panel.runModal() == .OK else { return }
        importWallpapers(at: panel.urls)
    }

    func importWallpapers(at urls: [URL], shouldUpload: Bool = true) {
        do {
            var hashes = try Set(wallpapers.map { try fileHash(for: $0.url) })
            var lastImportedID: String?
            for url in urls {
                let hash = try fileHash(for: url)
                guard !hashes.contains(hash) else {
                    WallpaperLogger.shared.log("跳过重复图片：\(url.lastPathComponent)")
                    continue
                }
                let imported = try copyToLibrary(url)
                lastImportedID = imported.id
                hashes.insert(hash)
                WallpaperLogger.shared.log("导入图片：\(url.lastPathComponent)")
                if shouldUpload {
                    uploadStore.uploadIfEnabled(
                        at: imported.url,
                        originalName: url.lastPathComponent,
                        token: authStore.token
                    )
                }
            }
            loadWallpapers()
            if let lastImportedID {
                selectedWallpaperID = lastImportedID
            }
        } catch {
            errorMessage = error.localizedDescription
            WallpaperLogger.shared.log("导入失败：\(error.localizedDescription)")
        }
    }

    func select(_ wallpaper: Wallpaper) {
        selectedWallpaperID = wallpaper.id
    }

    func clearSelection() {
        selectedWallpaperID = nil
    }

    func isActive(_ wallpaper: Wallpaper) -> Bool {
        activeWallpaperIDs.contains(wallpaper.id)
    }

    func thumbnail(for wallpaper: Wallpaper) -> NSImage? {
        thumbnails[wallpaper.id]
    }

    func setDesktopBackground(_ wallpaper: Wallpaper? = nil) {
        guard let wallpaper = wallpaper ?? selectedWallpaper else { return }
        do {
            for screen in NSScreen.screens {
                try NSWorkspace.shared.setDesktopImageURL(wallpaper.url, for: screen, options: [:])
            }
            refreshActiveWallpapers()
            DispatchQueue.main.asyncAfter(deadline: .now() + 0.5) {
                self.refreshActiveWallpapers()
            }
            WallpaperLogger.shared.log("设置桌面壁纸：\(wallpaper.name)")
        } catch {
            errorMessage = "无法设置桌面背景：\(error.localizedDescription)"
            WallpaperLogger.shared.log(errorMessage!)
        }
    }

    func rename(_ wallpaper: Wallpaper, to newName: String) -> Bool {
        let trimmed = newName.trimmingCharacters(in: .whitespacesAndNewlines)
        do {
            guard !isActive(wallpaper) else { throw WallpaperError.activeRename }
            guard !trimmed.isEmpty, trimmed != ".", trimmed != ".." else {
                throw WallpaperError.invalidName
            }
            guard !trimmed.contains("/"), !trimmed.contains(":") else {
                throw WallpaperError.invalidName
            }
            guard trimmed != wallpaper.name else { return true }

            let oldFileName = wallpaper.url.lastPathComponent
            let fileName: String
            if wallpaper.isSolid {
                fileName = "\(oldFileName.prefix(9))\(trimmed).\(wallpaper.url.pathExtension)"
            } else {
                let prefix = oldFileName.count > 37 ? String(oldFileName.prefix(36)) : UUID().uuidString
                fileName = "\(prefix)-\(trimmed).\(wallpaper.url.pathExtension)"
            }
            let destination = wallpapersDirectory.appendingPathComponent(fileName)
            guard !FileManager.default.fileExists(atPath: destination.path) else {
                throw WallpaperError.duplicateName
            }

            try FileManager.default.moveItem(at: wallpaper.url, to: destination)
            addedDates[destination.lastPathComponent] = addedDates.removeValue(forKey: wallpaper.id) ?? wallpaper.addedAt
            saveAddedDates()
            selectedWallpaperID = destination.lastPathComponent
            loadWallpapers()
            WallpaperLogger.shared.log("重命名：\(wallpaper.name) → \(trimmed)")
            return true
        } catch {
            errorMessage = error.localizedDescription
            WallpaperLogger.shared.log("重命名失败：\(error.localizedDescription)")
            return false
        }
    }

    func delete(_ wallpaper: Wallpaper) {
        delete(ids: [wallpaper.id])
    }

    func delete(ids: Set<String>) {
        let targets = wallpapers.filter { ids.contains($0.id) }
        let deletable = targets.filter { !isActive($0) }
        guard !deletable.isEmpty else {
            if !targets.isEmpty {
                errorMessage = WallpaperError.activeDeletion.localizedDescription
            }
            return
        }

        do {
            for wallpaper in deletable {
                try FileManager.default.removeItem(at: wallpaper.url)
                WallpaperLogger.shared.log("删除壁纸：\(wallpaper.name)")
            }
            for wallpaper in targets where isActive(wallpaper) {
                WallpaperLogger.shared.log("保留当前桌面壁纸：\(wallpaper.name)")
            }
            if let selectedWallpaperID, ids.contains(selectedWallpaperID) {
                self.selectedWallpaperID = nil
            }
            for id in ids {
                addedDates.removeValue(forKey: id)
            }
            saveAddedDates()
            loadWallpapers()
        } catch {
            errorMessage = "无法删除壁纸：\(error.localizedDescription)"
            WallpaperLogger.shared.log(errorMessage!)
        }
    }

    func openLibrary() {
        try? FileManager.default.createDirectory(
            at: wallpapersDirectory,
            withIntermediateDirectories: true
        )
        NSWorkspace.shared.open(wallpapersDirectory)
        WallpaperLogger.shared.log("打开壁纸库目录")
    }

    func saveRecommendation(_ recommendation: BackendWallpaper, apply: Bool) {
        Task {
            let directory = FileManager.default.temporaryDirectory
                .appendingPathComponent("DesktopWallpaper-Recommendation-\(UUID().uuidString)", isDirectory: true)
            do {
                let data = try await WallpaperBackendService.download(recommendation)
                try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
                let originalName = URL(fileURLWithPath: recommendation.originalName).lastPathComponent
                let file = directory.appendingPathComponent(originalName)
                try data.write(to: file, options: .atomic)
                let hash = try fileHash(for: file)
                if !wallpapers.contains(where: { (try? fileHash(for: $0.url)) == hash }) {
                    importWallpapers(at: [file], shouldUpload: false)
                }
                guard let saved = wallpapers.first(where: { (try? fileHash(for: $0.url)) == hash }) else {
                    throw WallpaperError.invalidImage
                }
                selectedWallpaperID = saved.id
                if apply {
                    setDesktopBackground(saved)
                }
                WallpaperLogger.shared.log("\(apply ? "应用" : "下载")推荐图片：\(recommendation.originalName)")
            } catch {
                errorMessage = "保存推荐图片失败：\(error.localizedDescription)"
                WallpaperLogger.shared.log(errorMessage!)
            }
            try? FileManager.default.removeItem(at: directory)
        }
    }

    func clearAllData(websiteStore: WallpaperWebsiteStore) throws {
        let applicationSupportDirectory = wallpapersDirectory.deletingLastPathComponent()
        try AppDataCleaner.removeFiles(at: applicationSupportDirectory)

        libraryGeneration += 1
        addedDates.removeAll()
        thumbnailTasks.removeAll()
        wallpapers.removeAll()
        selectedWallpaperID = nil
        activeWallpaperIDs.removeAll()
        thumbnails.removeAll()
        errorMessage = nil
        shouldPersistSettings = false
        isSolidWallpaperEnabled = false
        shouldPersistSettings = true
        websiteStore.resetAfterDataClear()
        uploadStore.resetAfterDataClear()
        authStore.resetAfterDataClear()

        let defaultsDomain = Bundle.main.bundleIdentifier ?? "com.ikunfami.DesktopWallpaper"
        AppDataCleaner.removeDefaults(domain: defaultsDomain)
        UserDefaults.standard.set(false, forKey: "solidWallpapersEnabled")
        UserDefaults.standard.set(false, forKey: "wallpaperWebsitesEnabled")
        UserDefaults.standard.set(true, forKey: "builtInSolidWallpapersCreated")
    }

    private func installSolidWallpapersIfNeeded() {
        let defaults = UserDefaults.standard
        guard !defaults.bool(forKey: "builtInSolidWallpapersCreated") else { return }
        do {
            try SolidWallpaperGenerator.install(into: wallpapersDirectory)
            defaults.set(true, forKey: "builtInSolidWallpapersCreated")
            WallpaperLogger.shared.log("已创建 8 张内置纯色壁纸")
        } catch {
            errorMessage = error.localizedDescription
            WallpaperLogger.shared.log("创建内置纯色壁纸失败：\(error.localizedDescription)")
        }
    }

    private func copyToLibrary(_ sourceURL: URL) throws -> Wallpaper {
        guard NSImage(contentsOf: sourceURL) != nil else {
            throw WallpaperError.invalidImage
        }
        try FileManager.default.createDirectory(
            at: wallpapersDirectory,
            withIntermediateDirectories: true
        )

        let id = UUID().uuidString
        let fileName = "\(id)-\(sourceURL.lastPathComponent)"
        let destination = wallpapersDirectory.appendingPathComponent(fileName)
        try FileManager.default.copyItem(at: sourceURL, to: destination)
        addedDates[fileName] = Date()
        saveAddedDates()
        let attributes = try FileManager.default.attributesOfItem(atPath: destination.path)
        let fileSize = (attributes[.size] as? NSNumber)?.int64Value ?? 0
        return Wallpaper(
            id: fileName,
            name: sourceURL.deletingPathExtension().lastPathComponent,
            url: destination,
            fileSize: fileSize,
            addedAt: addedDates[fileName] ?? Date()
        )
    }

    private func fileHash(for url: URL) throws -> String {
        let data = try Data(contentsOf: url)
        return SHA256.hash(data: data).map { String(format: "%02x", $0) }.joined()
    }

    private func loadWallpapers() {
        guard let urls = try? FileManager.default.contentsOfDirectory(
            at: wallpapersDirectory,
            includingPropertiesForKeys: nil,
            options: [.skipsHiddenFiles]
        ) else {
            wallpapers = []
            selectedWallpaperID = nil
            activeWallpaperIDs = []
            return
        }

        wallpapers = urls.compactMap { url in
            guard NSImage(contentsOf: url) != nil else { return nil }
            let fileName = url.lastPathComponent
            let baseName = url.deletingPathExtension().lastPathComponent
            let name: String
            if fileName.hasPrefix("Solid-") {
                name = String(baseName.dropFirst(9))
            } else {
                name = baseName.count > 37 ? String(baseName.dropFirst(37)) : baseName
            }
            let attributes = try? FileManager.default.attributesOfItem(atPath: url.path)
            let fileSize = (attributes?[.size] as? NSNumber)?.int64Value ?? 0
            let addedAt = addedDates[fileName] ?? (attributes?[.creationDate] as? Date) ?? .distantPast
            return Wallpaper(id: fileName, name: name, url: url, fileSize: fileSize, addedAt: addedAt)
        }.sorted { $0.name.localizedCaseInsensitiveCompare($1.name) == .orderedAscending }

        if let selectedWallpaperID, wallpapers.contains(where: { $0.id == selectedWallpaperID }) {
            self.selectedWallpaperID = selectedWallpaperID
        } else {
            selectedWallpaperID = nil
        }
        var addedMissingDates = false
        for wallpaper in wallpapers where addedDates[wallpaper.id] == nil {
            addedDates[wallpaper.id] = wallpaper.addedAt
            addedMissingDates = true
        }
        if addedMissingDates { saveAddedDates() }
        refreshActiveWallpapers()
        prepareThumbnails()
    }

    private func prepareThumbnails() {
        let currentIDs = Set(wallpapers.map(\.id))
        thumbnails = thumbnails.filter { currentIDs.contains($0.key) }
        for wallpaper in wallpapers {
            let id = wallpaper.id
            guard thumbnails[id] == nil, !thumbnailTasks.contains(id) else { continue }
            thumbnailTasks.insert(id)
            let url = wallpaper.url
            let generation = libraryGeneration
            Task.detached(priority: .utility) {
                let thumbnail = Self.makeThumbnail(at: url)
                await MainActor.run {
                    self.thumbnailTasks.remove(id)
                    if generation == self.libraryGeneration, let thumbnail {
                        self.thumbnails[id] = thumbnail
                    }
                }
            }
        }
    }

    nonisolated private static func makeThumbnail(at url: URL) -> NSImage? {
        guard let source = CGImageSourceCreateWithURL(url as CFURL, nil) else { return nil }
        let options: [CFString: Any] = [
            kCGImageSourceCreateThumbnailFromImageAlways: true,
            kCGImageSourceCreateThumbnailWithTransform: true,
            kCGImageSourceThumbnailMaxPixelSize: 600
        ]
        guard let image = CGImageSourceCreateThumbnailAtIndex(source, 0, options as CFDictionary) else {
            return nil
        }
        return NSImage(cgImage: image, size: NSSize(width: image.width, height: image.height))
    }

    private func loadAddedDates() {
        guard let data = try? Data(contentsOf: addedDatesFile) else { return }
        let decoder = JSONDecoder()
        decoder.dateDecodingStrategy = .iso8601
        addedDates = (try? decoder.decode([String: Date].self, from: data)) ?? [:]
    }

    private func saveAddedDates() {
        let encoder = JSONEncoder()
        encoder.dateEncodingStrategy = .iso8601
        encoder.outputFormatting = [.sortedKeys]
        guard let data = try? encoder.encode(addedDates) else { return }
        let directory = addedDatesFile.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        try? data.write(to: addedDatesFile, options: .atomic)
    }

    private func refreshActiveWallpapers() {
        var ids: Set<String> = []
        for screen in NSScreen.screens {
            guard let url = NSWorkspace.shared.desktopImageURL(for: screen) else { continue }
            let id = url.lastPathComponent
            if wallpapers.contains(where: { $0.id == id }) {
                ids.insert(id)
            }
        }
        activeWallpaperIDs = ids
        wallpapers.sort { left, right in
            let leftActive = ids.contains(left.id)
            let rightActive = ids.contains(right.id)
            if leftActive != rightActive { return leftActive }
            return left.name.localizedCaseInsensitiveCompare(right.name) == .orderedAscending
        }
    }
}

enum WallpaperError: LocalizedError {
    case invalidImage
    case invalidName
    case duplicateName
    case activeRename
    case activeDeletion

    var errorDescription: String? {
        switch self {
        case .invalidImage:
            "所选文件不是可读取的图片。"
        case .invalidName:
            "名称不能为空，也不能包含斜杠或冒号。"
        case .duplicateName:
            "壁纸库中已存在同名图片。"
        case .activeRename:
            "当前桌面背景正在使用中，不能重命名。"
        case .activeDeletion:
            "当前桌面背景正在使用中，不能删除。"
        }
    }
}
