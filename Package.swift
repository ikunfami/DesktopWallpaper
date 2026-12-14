// swift-tools-version: 5.9
import PackageDescription

let package = Package(
    name: "DesktopWallpaper",
    platforms: [.macOS(.v13)],
    targets: [
        .executableTarget(
            name: "DesktopWallpaper",
            path: "Sources/DesktopWallpaper"
        )
    ]
)
