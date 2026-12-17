import AppKit
import SwiftUI

@MainActor
final class DesktopWallpaperApp: NSObject, NSApplicationDelegate {
    private var window: NSWindow?
    private let store = WallpaperStore()
    private let websiteStore = WallpaperWebsiteStore()

    static func main() {
        let application = NSApplication.shared
        let delegate = DesktopWallpaperApp()
        application.delegate = delegate
        application.setActivationPolicy(.regular)
        application.run()
    }

    func applicationDidFinishLaunching(_ notification: Notification) {
        let window = NSWindow(
            contentRect: NSRect(x: 0, y: 0, width: 900, height: 620),
            styleMask: [.titled, .closable, .miniaturizable, .resizable],
            backing: .buffered,
            defer: false
        )
        window.title = "桌面壁纸"
        window.titleVisibility = .hidden
        window.titlebarAppearsTransparent = true
        window.backgroundColor = NSColor(red: 0.025, green: 0.04, blue: 0.075, alpha: 1)
        window.contentMinSize = NSSize(width: 720, height: 500)
        window.contentView = NSHostingView(
            rootView: RootView()
                .environmentObject(store)
                .environmentObject(store.authStore)
                .environmentObject(store.uploadStore)
                .environmentObject(websiteStore)
        )
        window.center()
        window.makeKeyAndOrderFront(nil)
        NSApplication.shared.activate(ignoringOtherApps: true)
        self.window = window
        DispatchQueue.main.async {
            self.presentUploadConsentIfNeeded()
        }
    }

    private func presentUploadConsentIfNeeded() {
        guard store.uploadStore.needsConsent else { return }
        let alert = NSAlert()
        alert.alertStyle = .informational
        alert.messageText = "是否开启图片自动上传？"
        alert.informativeText = "开启后，添加图片会自动上传到远程腾讯云 COS。本地会保存上传记录，方便查看图片网络地址。"
        alert.addButton(withTitle: "是")
        alert.addButton(withTitle: "否")
        let response = alert.runModal()
        store.uploadStore.resolveConsent(enabled: response == .alertFirstButtonReturn)
    }

    func application(_ application: NSApplication, open urls: [URL]) {
        store.importWallpapers(at: urls)
    }

    func applicationShouldTerminateAfterLastWindowClosed(_ sender: NSApplication) -> Bool {
        true
    }
}
