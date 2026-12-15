import Foundation

enum AppDataCleaner {
    static func removeFiles(at applicationSupportDirectory: URL) throws {
        var isDirectory: ObjCBool = false
        guard FileManager.default.fileExists(
            atPath: applicationSupportDirectory.path,
            isDirectory: &isDirectory
        ) else {
            return
        }
        guard isDirectory.boolValue else {
            throw AppDataCleanerError.invalidDirectory
        }
        try FileManager.default.removeItem(at: applicationSupportDirectory)
    }

    static func removeDefaults(domain: String) {
        UserDefaults.standard.removePersistentDomain(forName: domain)
    }
}

private enum AppDataCleanerError: LocalizedError {
    case invalidDirectory

    var errorDescription: String? {
        "App 数据目录无效，无法清空。"
    }
}
