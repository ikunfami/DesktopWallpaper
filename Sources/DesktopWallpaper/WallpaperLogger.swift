import AppKit
import Foundation

@MainActor
final class WallpaperLogger {
    static let shared = WallpaperLogger()

    private let logFile: URL
    private let formatter: DateFormatter
    private let isoFormatter = ISO8601DateFormatter()

    private init() {
        let directory = FileManager.default
            .urls(for: .applicationSupportDirectory, in: .userDomainMask)[0]
            .appendingPathComponent("DesktopWallpaper", isDirectory: true)
        logFile = directory.appendingPathComponent("Wallpaper.log")
        formatter = DateFormatter()
        formatter.locale = Locale(identifier: "en_US_POSIX")
        formatter.timeZone = .current
        formatter.dateFormat = "yyyy-MM-dd HH:mm:ss"
    }

    func log(_ message: String) {
        let line = "\(formatter.string(from: Date())) \(message)\n"
        guard let data = line.data(using: .utf8) else { return }
        let directory = logFile.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if FileManager.default.fileExists(atPath: logFile.path) {
            guard let handle = try? FileHandle(forWritingTo: logFile) else { return }
            defer { try? handle.close() }
            _ = try? handle.seekToEnd()
            try? handle.write(contentsOf: data)
        } else {
            try? data.write(to: logFile)
        }
    }

    func open() {
        let directory = logFile.deletingLastPathComponent()
        try? FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        if !FileManager.default.fileExists(atPath: logFile.path) {
            try? Data().write(to: logFile)
        }
        NSWorkspace.shared.open(logFile)
    }

    func read() -> String {
        guard let text = try? String(contentsOf: logFile, encoding: .utf8), !text.isEmpty else {
            return "暂无日志"
        }
        return text.split(separator: "\n").map { line in
            guard let separator = line.firstIndex(of: " ") else { return String(line) }
            let timestamp = String(line[..<separator])
            guard let date = isoFormatter.date(from: timestamp) else { return String(line) }
            return formatter.string(from: date) + String(line[separator...])
        }.reversed().joined(separator: "\n")
    }
}
