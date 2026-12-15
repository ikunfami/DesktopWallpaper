import AppKit
import Foundation
import ImageIO
import UniformTypeIdentifiers

enum SolidWallpaperGenerator {
    private struct Preset {
        let fileName: String
        let colors: [UInt32]
    }

    private static let presets = [
        Preset(fileName: "Solid-01-暮光玫粉.png", colors: [0x191020, 0x75064F, 0xD92C64, 0xD8D4CC]),
        Preset(fileName: "Solid-02-青蓝极光.png", colors: [0x2A075B, 0x254D83, 0x20C4C8]),
        Preset(fileName: "Solid-03-晴空青蓝.png", colors: [0x65E9CF, 0x20A9E5]),
        Preset(fileName: "Solid-04-青翠绿意.png", colors: [0x12DDB1, 0xC9E86B]),
        Preset(fileName: "Solid-05-落日珊瑚.png", colors: [0xF69973, 0xE76791]),
        Preset(fileName: "Solid-06-薄荷幻蓝.png", colors: [0x9CFED8, 0x4F7DE0]),
        Preset(fileName: "Solid-07-夜幕青蓝.png", colors: [0x142144, 0x2CB6B1]),
        Preset(fileName: "Solid-08-紫罗兰雾.png", colors: [0xA5ECE0, 0x7751DD])
    ]

    static func install(into directory: URL) throws {
        try FileManager.default.createDirectory(at: directory, withIntermediateDirectories: true)
        for preset in presets {
            let url = directory.appendingPathComponent(preset.fileName)
            guard !FileManager.default.fileExists(atPath: url.path) else { continue }
            try write(preset, to: url)
        }
    }

    private static func write(_ preset: Preset, to url: URL) throws {
        let width = 3840
        let height = 2160
        let colorSpace = CGColorSpaceCreateDeviceRGB()
        guard let context = CGContext(
            data: nil,
            width: width,
            height: height,
            bitsPerComponent: 8,
            bytesPerRow: 0,
            space: colorSpace,
            bitmapInfo: CGImageAlphaInfo.noneSkipLast.rawValue
        ) else {
            throw SolidWallpaperError.generationFailed
        }

        let colors = preset.colors.map { value in
            CGColor(
                red: CGFloat((value >> 16) & 0xFF) / 255,
                green: CGFloat((value >> 8) & 0xFF) / 255,
                blue: CGFloat(value & 0xFF) / 255,
                alpha: 1
            )
        }
        let locations = preset.colors.indices.map {
            CGFloat($0) / CGFloat(preset.colors.count - 1)
        }
        guard let gradient = CGGradient(
            colorsSpace: colorSpace,
            colors: colors as CFArray,
            locations: locations
        ) else {
            throw SolidWallpaperError.generationFailed
        }
        context.drawLinearGradient(
            gradient,
            start: CGPoint(x: 0, y: height),
            end: CGPoint(x: 0, y: 0),
            options: [.drawsBeforeStartLocation, .drawsAfterEndLocation]
        )
        guard let image = context.makeImage() else {
            throw SolidWallpaperError.generationFailed
        }

        let temporaryURL = url.deletingLastPathComponent()
            .appendingPathComponent("\(UUID().uuidString).png")
        defer { try? FileManager.default.removeItem(at: temporaryURL) }
        guard let destination = CGImageDestinationCreateWithURL(
            temporaryURL as CFURL,
            UTType.png.identifier as CFString,
            1,
            nil
        ) else {
            throw SolidWallpaperError.generationFailed
        }
        CGImageDestinationAddImage(destination, image, nil)
        guard CGImageDestinationFinalize(destination) else {
            throw SolidWallpaperError.generationFailed
        }
        try FileManager.default.moveItem(at: temporaryURL, to: url)
    }
}

private enum SolidWallpaperError: LocalizedError {
    case generationFailed

    var errorDescription: String? {
        "无法生成内置纯色壁纸。"
    }
}
