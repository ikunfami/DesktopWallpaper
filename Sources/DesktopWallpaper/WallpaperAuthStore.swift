import Foundation

@MainActor
final class WallpaperAuthStore: ObservableObject {
    @Published private(set) var user: BackendUser?
    @Published private(set) var token: String?
    @Published private(set) var isSendingCode = false
    @Published private(set) var isLoggingIn = false
    @Published private(set) var countdown = 0
    @Published var errorMessage: String?
    @Published var infoMessage: String?

    private var countdownTimer: Timer?

    var isAuthenticated: Bool {
        user != nil && token != nil
    }

    init() {
        token = UserDefaults.standard.string(forKey: "authToken")
        if let data = UserDefaults.standard.data(forKey: "authUser") {
            user = try? JSONDecoder().decode(BackendUser.self, from: data)
        }
        if user == nil {
            token = nil
        }
    }

    func sendCode(email: String) {
        let email = normalizedEmail(email)
        guard !email.isEmpty, email.contains("@") else {
            errorMessage = "请输入有效邮箱地址"
            return
        }
        isSendingCode = true
        errorMessage = nil
        infoMessage = nil
        Task {
            do {
                let response = try await WallpaperBackendService.sendEmailCode(email)
                startCountdown(response.retryAfter)
                infoMessage = "验证码已发送，5 分钟内有效"
            } catch {
                errorMessage = error.localizedDescription
            }
            isSendingCode = false
        }
    }

    func login(email: String, code: String) {
        let email = normalizedEmail(email)
        let code = code.trimmingCharacters(in: .whitespacesAndNewlines).uppercased()
        guard !email.isEmpty, !code.isEmpty else {
            errorMessage = "请输入邮箱和验证码"
            return
        }
        isLoggingIn = true
        errorMessage = nil
        Task {
            do {
                let response = try await WallpaperBackendService.login(email: email, code: code)
                user = response.user
                token = response.token
                UserDefaults.standard.set(response.token, forKey: "authToken")
                if let data = try? JSONEncoder().encode(response.user) {
                    UserDefaults.standard.set(data, forKey: "authUser")
                }
                countdownTimer?.invalidate()
                countdown = 0
            } catch {
                errorMessage = error.localizedDescription
            }
            isLoggingIn = false
        }
    }

    func logout() {
        let currentToken = token
        resetAfterDataClear()
        guard let currentToken else { return }
        Task {
            try? await WallpaperBackendService.logout(token: currentToken)
        }
    }

    func resetAfterDataClear() {
        countdownTimer?.invalidate()
        countdown = 0
        user = nil
        token = nil
        errorMessage = nil
        infoMessage = nil
        UserDefaults.standard.removeObject(forKey: "authToken")
        UserDefaults.standard.removeObject(forKey: "authUser")
    }

    private func normalizedEmail(_ email: String) -> String {
        email.trimmingCharacters(in: .whitespacesAndNewlines).lowercased()
    }

    private func startCountdown(_ seconds: Int) {
        countdownTimer?.invalidate()
        countdown = seconds
        countdownTimer = Timer.scheduledTimer(withTimeInterval: 1, repeats: true) { [weak self] _ in
            Task { @MainActor in
                guard let self else { return }
                if self.countdown <= 1 {
                    self.countdownTimer?.invalidate()
                    self.countdown = 0
                } else {
                    self.countdown -= 1
                }
            }
        }
    }
}
