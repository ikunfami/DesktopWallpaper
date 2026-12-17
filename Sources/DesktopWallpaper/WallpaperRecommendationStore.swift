import AppKit
import Foundation

@MainActor
final class WallpaperRecommendationStore: ObservableObject {
    @Published private(set) var wallpaper: BackendWallpaper?
    @Published private(set) var image: NSImage?
    @Published private(set) var isLoading = false
    @Published private(set) var errorMessage: String?

    private var refreshTask: Task<Void, Never>?

    func refreshIfNeeded() {
        guard wallpaper == nil, !isLoading else { return }
        refresh()
    }

    func refresh() {
        refreshTask?.cancel()
        isLoading = true
        errorMessage = nil
        refreshTask = Task {
            do {
                let wallpaper = try await WallpaperBackendService.randomWallpaper()
                let data = try await WallpaperBackendService.download(wallpaper)
                guard !Task.isCancelled, let image = NSImage(data: data) else { return }
                self.wallpaper = wallpaper
                self.image = image
                self.isLoading = false
            } catch {
                guard !Task.isCancelled else { return }
                self.errorMessage = error.localizedDescription
                self.isLoading = false
            }
        }
    }
}
