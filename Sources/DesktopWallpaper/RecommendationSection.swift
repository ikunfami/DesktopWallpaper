import SwiftUI

struct RecommendationSection: View {
    @ObservedObject var store: WallpaperRecommendationStore

    var body: some View {
        VStack(alignment: .leading, spacing: 14) {
            HStack(spacing: 8) {
                Capsule()
                    .fill(Color.cyan)
                    .frame(width: 3, height: 16)
                Text("推荐壁纸")
                    .font(.headline)
                Spacer()
                if store.isLoading {
                    ProgressView()
                        .controlSize(.small)
                }
            }

            if let image = store.image {
                Image(nsImage: image)
                    .resizable()
                    .scaledToFill()
                    .frame(maxWidth: .infinity)
                    .frame(height: 340)
                    .clipped()
                .frame(maxWidth: .infinity)
                .frame(height: 340)
                .background(Color(red: 0.06, green: 0.09, blue: 0.14))
                .clipShape(RoundedRectangle(cornerRadius: 14))
                .overlay {
                    RoundedRectangle(cornerRadius: 14)
                        .stroke(Color.cyan.opacity(0.2), lineWidth: 1)
                }
            } else {
                VStack(spacing: 12) {
                    if store.isLoading {
                        ProgressView()
                        Text("正在获取推荐壁纸…")
                            .foregroundStyle(Color.white.opacity(0.65))
                    } else {
                        Image(systemName: "sparkles")
                            .font(.system(size: 34))
                            .foregroundStyle(Color.cyan.opacity(0.7))
                        Text(store.errorMessage ?? "暂无推荐壁纸")
                            .foregroundStyle(Color.white.opacity(0.65))
                    }
                }
                .frame(maxWidth: .infinity)
                .frame(height: 260)
                .background(Color(red: 0.06, green: 0.09, blue: 0.14), in: RoundedRectangle(cornerRadius: 14))
            }

            if let errorMessage = store.errorMessage, store.image != nil {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Color.red.opacity(0.85))
            }
        }
        .onAppear(perform: store.refreshIfNeeded)
    }
}
