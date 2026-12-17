import AppKit
import Foundation

@MainActor
final class WallpaperUploadStore: ObservableObject {
    @Published var isAutoUploadEnabled: Bool {
        didSet {
            if shouldPersistSettings {
                UserDefaults.standard.set(isAutoUploadEnabled, forKey: Self.autoUploadEnabledKey)
            }
        }
    }

    private let recordsFile: URL
    private var shouldPersistSettings = true

    private static let autoUploadEnabledKey = "autoImageUploadEnabled"
    private static let consentDecisionKey = "uploadConsentDecisionMade"
    private static let header = "上传时间\t上传前名称\t网络地址"

    var needsConsent: Bool {
        !UserDefaults.standard.bool(forKey: Self.consentDecisionKey)
    }

    init() {
        let directory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DesktopWallpaper", isDirectory: true)
        recordsFile = directory.appendingPathComponent("UploadRecords.log")
        isAutoUploadEnabled = UserDefaults.standard.bool(forKey: Self.autoUploadEnabledKey)

        let legacyRecordsFile = directory.appendingPathComponent("UploadRecords.tsv")
        if !FileManager.default.fileExists(atPath: recordsFile.path),
           FileManager.default.fileExists(atPath: legacyRecordsFile.path) {
            try? FileManager.default.moveItem(at: legacyRecordsFile, to: recordsFile)
        }
    }

    func resolveConsent(enabled: Bool) {
        UserDefaults.standard.set(true, forKey: Self.consentDecisionKey)
        isAutoUploadEnabled = enabled
        WallpaperLogger.shared.log(enabled ? "已开启图片自动上传" : "已关闭图片自动上传")
    }

    func uploadIfEnabled(at url: URL, originalName: String, token: String?) {
        guard isAutoUploadEnabled else { return }
        guard let token else {
            WallpaperLogger.shared.log("未登录，跳过上传：\(originalName)")
            return
        }
        Task.detached(priority: .utility) {
            do {
                let result = try await WallpaperBackendService.upload(
                    fileAt: url,
                    originalName: originalName,
                    token: token
                )
                await MainActor.run {
                    self.appendRecord(
                        date: Self.recordDateFormatter.string(from: Date()),
                        originalName: originalName,
                        url: result.imageUrl
                    )
                    WallpaperLogger.shared.log(
                        result.deduplicated == true
                            ? "图片已存在，跳过重复上传：\(originalName)"
                            : "上传图片成功：\(originalName)"
                    )
                }
            } catch {
                await MainActor.run {
                    WallpaperLogger.shared.log("上传图片失败：\(originalName)，\(error.localizedDescription)")
                }
            }
        }
    }

    func openRecords() {
        do {
            try ensureRecordsFile()
            NSWorkspace.shared.open(recordsFile)
            WallpaperLogger.shared.log("打开图片上传记录")
        } catch {
            WallpaperLogger.shared.log("打开图片上传记录失败：\(error.localizedDescription)")
        }
    }

    func resetAfterDataClear() {
        shouldPersistSettings = false
        isAutoUploadEnabled = false
        shouldPersistSettings = true
    }

    private func appendRecord(date: String, originalName: String, url: String) {
        do {
            try ensureRecordsFile()
            if let text = try? String(contentsOf: recordsFile, encoding: .utf8),
               text.split(separator: "\n").contains(where: { $0.hasSuffix("\t\(url)") }) {
                return
            }
            let safeName = originalName
                .replacingOccurrences(of: "\t", with: " ")
                .replacingOccurrences(of: "\n", with: " ")
            let line = "\(date)\t\(safeName)\t\(url)\n"
            guard let data = line.data(using: .utf8) else { return }
            let handle = try FileHandle(forWritingTo: recordsFile)
            defer { try? handle.close() }
            _ = try handle.seekToEnd()
            try handle.write(contentsOf: data)
        } catch {
            WallpaperLogger.shared.log("写入图片上传记录失败：\(error.localizedDescription)")
        }
    }

    private func ensureRecordsFile() throws {
        let directory = recordsFile.deletingLastPathComponent()
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        guard !FileManager.default.fileExists(atPath: recordsFile.path) else { return }
        guard let data = "\(Self.header)\n".data(using: .utf8) else { return }
        try data.write(to: recordsFile, options: .atomic)
    }

    private static let recordDateFormatter: DateFormatter = {
        let formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
        return formatter
    }()
}
