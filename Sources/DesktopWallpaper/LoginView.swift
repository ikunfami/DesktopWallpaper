import SwiftUI

final class LoginViewState: ObservableObject {
    @Published var email = ""
    @Published var code = ""
}

struct RootView: View {
    @EnvironmentObject private var authStore: WallpaperAuthStore

    var body: some View {
        if authStore.isAuthenticated {
            ContentView()
        } else {
            LoginView(store: authStore)
        }
    }
}

private struct LoginView: View {
    @ObservedObject var store: WallpaperAuthStore
    @StateObject private var viewState = LoginViewState()

    var body: some View {
        VStack(spacing: 22) {
            VStack(spacing: 10) {
                Image(systemName: "envelope.circle.fill")
                    .font(.system(size: 46))
                    .foregroundStyle(Color.cyan)
                Text("邮箱登录")
                    .font(.title2.bold())
                Text("使用邮箱验证码登录后管理和上传壁纸")
                    .font(.callout)
                    .foregroundStyle(Color.white.opacity(0.65))
            }

            VStack(alignment: .leading, spacing: 14) {
                VStack(alignment: .leading, spacing: 7) {
                    Text("邮箱")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.65))
                    TextField("name@example.com", text: $viewState.email)
                        .textFieldStyle(.plain)
                        .foregroundStyle(Color.white)
                        .padding(11)
                        .background(Color.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 8))
                        .overlay {
                            RoundedRectangle(cornerRadius: 8)
                                .stroke(Color.cyan.opacity(0.2), lineWidth: 1)
                        }
                }
                VStack(alignment: .leading, spacing: 7) {
                    Text("验证码")
                        .font(.caption)
                        .foregroundStyle(Color.white.opacity(0.65))
                    HStack(spacing: 10) {
                        TextField("6 位数字或大写字母", text: $viewState.code)
                            .textFieldStyle(.plain)
                            .foregroundStyle(Color.white)
                            .padding(11)
                            .background(Color.black.opacity(0.2), in: RoundedRectangle(cornerRadius: 8))
                            .overlay {
                                RoundedRectangle(cornerRadius: 8)
                                    .stroke(Color.cyan.opacity(0.2), lineWidth: 1)
                            }
                            .onChange(of: viewState.code) { value in
                                let filtered = value.uppercased().filter { $0.isNumber || ($0.isLetter && $0.isASCII) }
                                viewState.code = String(filtered.prefix(6))
                            }
                        SciFiButton(
                            title: store.countdown > 0 ? "\(store.countdown) 秒" : "发送验证码",
                            systemImage: "paperplane",
                            isDisabled: store.isSendingCode || store.countdown > 0 || viewState.email.isEmpty,
                            height: 38
                        ) {
                            store.sendCode(email: viewState.email)
                        }
                    }
                }
            }

            if let errorMessage = store.errorMessage {
                Text(errorMessage)
                    .font(.caption)
                    .foregroundStyle(Color.red.opacity(0.85))
                    .frame(maxWidth: .infinity, alignment: .leading)
            }
            if let infoMessage = store.infoMessage {
                Text(infoMessage)
                    .font(.caption)
                    .foregroundStyle(Color.cyan)
                    .frame(maxWidth: .infinity, alignment: .leading)
            }

            SciFiButton(
                title: store.isLoggingIn ? "登录中…" : "登录",
                systemImage: "arrow.right.circle",
                isDisabled: store.isLoggingIn || viewState.code.count != 6
            ) {
                store.login(email: viewState.email, code: viewState.code)
            }
            .frame(maxWidth: .infinity)
        }
        .padding(30)
        .frame(width: 420)
        .background(Color(red: 0.04, green: 0.07, blue: 0.12).opacity(0.94), in: RoundedRectangle(cornerRadius: 16))
        .overlay {
            RoundedRectangle(cornerRadius: 16)
                .stroke(Color.cyan.opacity(0.2), lineWidth: 1)
        }
        .frame(maxWidth: .infinity, maxHeight: .infinity)
        .background(SciFiBackground())
        .foregroundStyle(Color.white)
    }
}
